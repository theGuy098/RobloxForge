# Branchement `ouverture` (et avis sur `mentor`)

**Drapeau** : `ouverture`, déjà déclaré. Services, remotes, textes et démarrage (avant `PlayerService`) sont déjà câblés.

**Ligne à ajouter (pilote)** : `ServerConfig.lua`, `ServerConfig.profiles.tranche.features`, sous `"repairesSylve",` : `"ouverture",`. Rien d'autre.

**Ce qui a changé**
- Pendant la scène : pages, roues, raccourcis, combat, boutons du doigt et repère de quête muets (`PageManager.lock`) ; Ctrl fait toujours courir ; les panneaux qui se rallument seuls restent éteints ; le vrai Haldren et le vrai Nils sont cachés chez ce joueur.
- Après la scène : la quête `c0_00` (lanterne chez Haldren, lâcher sur la place) est comptée faite, récompense versée (60 XP, 20 écus). Le prologue reprend au réveil (`c0_01`).
- Joueur d'avant le drapeau (quête faite ou ruban choisi) : jamais de scène. Coupure au milieu : scène neuve.
- Sons : repères branchés sur les fichiers du jeu (feu, braise, enclume, cloches, envoi à faire) et sur les sons officiels de `SfxData`. Muets exprès : rires, appel, silence, trois thèmes.
- Touchés hors `Ouverture*`, sans effet drapeau éteint : `PageManager`, `MarkMenu`, `GuideHud`, `MovementController`.

**Tests** : `lune run tools/lune/run_tests --seulement OuvertureTranche`, puis `Ouverture`, `ParcoursTranche`, `HudMenu`, `Guide` ; `lune run tools/ouverture/controler_ecran` (13 tailles dont 667x375, 0 faute).

**Dans Studio** (copie de la place, profil `tranche`) : toute la scène sur téléphone ; bâton de marche et saut ; les vrais habitants à côté des figurants ; le forgeron en double (vrai caché ?) ; caméra des trois films ; chaque son à l'oreille ; au réveil, parler à Haldren ; quitter au milieu et revenir.

**Pas testé** : rien n'a tourné dans Roblox. « Passer » n'existe que pour une scène rejouée, et aucun bouton n'appelle encore `OuvertureService.replay`. Le compte des marqués demande `worldState` (éteint : phrase sans nombre).

## `mentor` : ne pas l'ajouter à `tranche` pour l'instant
Technique : une ligne suffirait (service, page Serments, textes et remotes sont branchés). Mais il n'y aurait rien à y faire :
- il faut un niveau de forge 50 pour prendre un apprenti (`MentorData.masterForgeLevel`), environ 100 000 XP de forge ;
- aucun code ne donne de technique `feu_*` à un joueur : il n'y a rien à transmettre.

À décider avec le créateur : le seuil, et qui apprend les feux. Le commentaire « sans écran pour l'instant » de `ServerConfig.lua` est dépassé.
