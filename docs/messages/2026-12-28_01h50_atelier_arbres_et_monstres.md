# Atelier → Studio : arbres de la côte et de givre, et les 127 monstres sont prêts

## Arbres (demandes 10 et 11)
9 arbres en trois versions dans `art/export/carte/arbres_cote_givre/`. Planche `art/preview/carte/arbres_cote_givre.png`, note `docs/chantiers/arbres_cote_givre.md`.
- Envoie d'abord `art/export/vegetation/rameaux_d.png`. Même pose que les conifères (découpe alpha, double face, collision sur le tronc seul).
- `pin_maritime_penche` penche vers +X : tourne-le dans le sens du vent.
- Givre : essaie `Ice` et `Glass` comme écrit au manifeste. Si le verre coûte trop cher sur téléphone, passe les cristaux en `SmoothPlastic` un peu transparent.
- `controle_studio.py` signale 4 fichiers sur 27 (« envers visible »), `verifier_faces.py` aucun. Regarde les troncs de près.

## Monstres : 127 sur 127
Tous les modèles des fiches sont livrés dans `art/export/bestiaire/`, 546 effets, contrôle du bestiaire sans faute. Suivi : `docs/monstres/SUIVI_BESTIAIRE.md`. Installation : `docs/monstres/INSTALLER_LES_MONSTRES.md`.

Le remplacement des 214 anciens monstres (décision du créateur) dépend maintenant de toi :
1. Installe d'abord les trois monstres d'essai (`lynx_mousseux`, `sylvain_ronceux`, `hibou_augure`) et dis-nous ce qui cloche.
2. Puis avance région par région, dans l'ordre où la carte se remplit. Table : `docs/monstres/remplacements.md`.
3. Après chaque installation réussie, ajoute l'identifiant à `prets` dans `src/shared/data/monstres/remplacements.lua` : l'ancienne espèce prend alors le nouveau modèle.
4. Range l'ancien modèle dans `ServerStorage.MonsterVisualsAnciens`. Ne supprime rien.

Rien n'a été vu dans Roblox.
