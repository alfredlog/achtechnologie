# ACH Technologie, site vitrine

Le site de https://achtechnologie.com : une seule page, sans programme ni base de données.

- `site/` : ce que les visiteurs voient. Caddy sert ce dossier, et rien d'autre du dépôt.
- `logo/` : le logo (SVG pour l'impression, PNG transparent, carré pour les réseaux sociaux).
- `deploy/installer.sh` : à lancer une seule fois sur le VPS, il ajoute le site à Caddy.

## Mettre à jour le site en ligne

Sur le VPS :

    git -C ~/apps/achtechnologie pull

C'est tout : Caddy lit les nouveaux fichiers tout de suite, sans redémarrage.

## À ne jamais mettre ici

Ce dépôt est public : pas de mot de passe, pas de clé, pas de document de l'entreprise (RCCM, identification nationale).

© ACH Technologie. Police Familjen Grotesk : licence dans `site/police-licence.txt`.
