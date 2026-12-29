# Branchement `sons`

**Drapeau** : `sonsActions` (éteint). Éteint : aucune écoute, aucun son en plus.

**Pilote** : une ligne dans `src/shared/data/ServerConfig.lua`, table `features`, et dans le profil `tranche` pour l'essayer :
`sonsActions = false, -- un son net par action (SfxController)`
Rien à ajouter dans les `init` : `SfxController` démarre déjà avec `val_daube` et `tranche` (pas avec `balade`).
`FeatureFlags.spec.lua` : déclarer `sonsActions` si la liste des drapeaux y est tenue.

**Ce que le drapeau branche** : invites (récolte par genre, sinon simple appui), roue du menu, arme sortie ou rangée, butin, succès, coffre, mort, finisseur, annonces des boss de donjon, pêche, cuisine et repas, sac (forge, équiper, achat, potion), et les sons de la forge en gestes. Déjà audibles avant : coups, compétences, monstres, armure, boutons, pages, écus, niveau.

**Envoi (PC)** : `art/export/audio/a_envoyer_actions.txt`. Tant que rien n'est envoyé, `act_grille`, `act_manger`, `act_trinquer` restent muets ; le reste joue un son Roblox existant.

**Tests** : `lune run tools/lune/run_tests --seulement SonsActions` (puis `AudioEvents`, `Sfx`, `Ouverture`).
Sons refaits par `python -m tools.sfx.actions` (numpy et ffmpeg) ; mesures dans `art/export/audio/mesures_actions.json` (pic de -4,2 à -2,7 dBFS, 0,22 à 0,90 s, silence de début sous 2 ms, 34 ms pour le soufflet qui monte en douceur).

**Dans Studio** : miner, couper, cueillir ; ouvrir la roue ; sortir l'arme ; ramasser un butin ; équiper ; boire ; mourir. Surveiller les doublons (butin et objet neuf, roue et page).

**Pas testé** : rien n'a été entendu (ni par écoute ni dans Studio) ; le choix des sons et des hauteurs est à juger à l'oreille.

**Restent muets** : compétence refusée pendant la recharge (aucun signal dans le territoire), échos des grottes (`cave_drip`, `cave_echo_stone`, `cave_wind_low`), 27 repères de la scène d'ouverture sans son, pas (ceux du moteur tant que `bande_pas` n'est pas envoyée).
