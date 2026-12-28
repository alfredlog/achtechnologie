#!/bin/bash
# À lancer une seule fois sur le VPS : ajoute le site d'ACH Technologie à Caddy. Le relancer est sans danger.
set -u
DOM=achtechnologie.com
DIR="$(cd "$(dirname "$0")/../site" && pwd)"
ANCIEN=/var/www/achtechnologie   # le premier fichier d'installation, avant le dépôt
F=/etc/caddy/Caddyfile
stop() { echo; echo "ARRÊT : $1"; exit 1; }

echo "1/4 Je vérifie que le domaine pointe vers ce serveur"
MOI=" $(hostname -I) "
ici() { local ip ok=1; for ip in $(getent ahostsv4 "$1" | awk '{print $1}' | sort -u); do case "$MOI" in *" $ip "*) ok=0;; *) return 1;; esac; done; return $ok; }
ici "$DOM" || stop "$DOM ne pointe pas (ou pas seulement) vers ce serveur. Trouvé : $(getent ahostsv4 "$DOM" | awk '{print $1}' | sort -u | tr '\n' ' '). Règle l'enregistrement A chez le vendeur, attends un peu, puis relance."
for ip in $(getent ahostsv6 "$DOM" | awk '{print $1}' | grep -vi '^::ffff:' | sort -u); do
  case "$MOI" in *" $ip "*) ;; *) stop "$DOM a aussi un enregistrement AAAA ($ip) vers un autre serveur. Supprime-le chez le vendeur, attends un peu, puis relance.";; esac
done

echo "2/4 Je vérifie que Caddy peut lire $DIR"
sudo -u caddy test -r "$DIR/index.html" || stop "Caddy ne peut pas lire $DIR. Envoie-moi ce que montre : namei -l $DIR/index.html"

echo "3/4 J'ajoute le site à Caddy, sans toucher aux autres"
dans() { sudo grep -qE "^[[:space:]]*(https?://)?$1([[:space:],{:]|\$)" "$F"; }
AJOUT=""
DEPLACE=non
sudo grep -qF "root * $ANCIEN" "$F" && DEPLACE=oui
dans "$DOM" || AJOUT+=$(printf '\n%s {\n\troot * %s\n\tencode gzip\n\theader Cache-Control "no-cache"\n\theader X-Content-Type-Options nosniff\n\tfile_server\n}\n.' "$DOM" "$DIR")
AJOUT=${AJOUT%.}
if ! dans "www.$DOM"; then
  if ici "www.$DOM"; then AJOUT+=$(printf '\nwww.%s {\n\tredir https://%s{uri} permanent\n}\n' "$DOM" "$DOM")
  else echo "    (www.$DOM ne pointe pas ici : je ne l'ajoute pas, tu pourras relancer plus tard)"; fi
fi
if [ -z "$AJOUT" ] && [ $DEPLACE = non ]; then echo "    Déjà dans Caddy : rien à changer."; else
  COPIE="$F.avant-ach"
  sudo cp "$F" "$COPIE" || stop "impossible de copier $F"
  [ $DEPLACE = oui ] && sudo sed -i "s|root \* $ANCIEN\$|root * $DIR|" "$F"
  [ -n "$AJOUT" ] && printf '%s\n' "$AJOUT" | sudo tee -a "$F" >/dev/null
  if sudo caddy validate --adapter caddyfile --config "$F" >/dev/null 2>&1 && sudo systemctl reload caddy; then
    echo "    Fait."; [ $DEPLACE = oui ] && sudo rm -rf "$ANCIEN"
  else
    sudo cp "$COPIE" "$F"; sudo systemctl reload caddy; stop "Caddy a refusé. J'ai remis l'ancien réglage, tes autres sites ne changent pas."
  fi
fi

echo "4/4 J'attends le certificat HTTPS (une minute au plus)"
for _ in $(seq 1 20); do
  if curl -fsS -m 5 "https://$DOM/" 2>/dev/null | grep -q "ACH Technologie"; then echo; echo "C'EST EN LIGNE : https://$DOM"; exit 0; fi
  sleep 3
done
echo; echo "Le site est installé, mais HTTPS ne répond pas encore. Envoie-moi ce que montre :"
echo "sudo journalctl -u caddy --since '5 min ago' --no-pager | grep -i $DOM | tail -5"
exit 1
