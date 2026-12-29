# Parcours de la tranche : menu, tutoriel, prologue, chapitre 1 (drapeau `histoireSecours`)

Test : `lune run tools/lune/run_tests ParcoursTranche` (moins de 10 s ; `PARCOURS_DETAIL=1` affiche les durées).

## Blocages corrigés (tous derrière `histoireSecours`, déjà dans `tranche`)
- Tutoriel « Ouvrir la carte » : jamais validé (la carte du nouveau monde est `CartePage`, pas « Expanded »).
- Tutoriel : la ville (3 400 studs) retenait la fin ; elle devient facultative. Ordre faisable (`TutorialData.stepsFor`).
- Aucun monstre ni gisement hors du Val d'Aube : contrat d'Auréval, bois de Hautépine, racines et moulin ont un
  remplaçant à toucher (domaines `chasse_loin`, `bois_loin` de `StoryFlow.readiness`, à passer à vrai plus tard).
- Verrous de niveau loin du Val (moulin, tout le chapitre 1, niveaux 11 à 28) : levés (`chasse = "chasse_loin"`).
  **À dire au créateur** : sinon il fallait refaire des milliers de studs et des heures de chasse.

## Donjons (`dungeons`, `bossTelegraph`, `social` allumés)
- Cave (niveau 8 demandé) : atteinte au niveau 9 (le verrou de niveau 8 de `c0_05` le garantit). Sylve (20) : niveau 21,
  marge d'un seul niveau. En dessous de la barrière, `StoryFlow` passe au remplaçant (jamais d'impasse).
- La visite de la Cave compte 17 min ; son expérience n'est pas comptée dans les estimations.

## Lignes à ajouter (pilote)
- `ServerConfig.lua`, profil `tranche` : `"terrainContinent",` (sol entre les villes ; ne touche pas les zones déjà
  sculptées). Sans lui, vérifier à pied la route, Auréval et Hautépine.
- `Strings.lua` puis `StringsEn.lua`, textes du vieux port (le bandeau lit ces clés, pas `TutorialData`) :
  - `ui_tuto_etape_pnj` = « Haldren se tient à sa forge, à l'est de la place du village. » / "Haldren is at his forge, east of the village square."
  - `ui_tuto_etape_ville` = « La Route du Festival mène à Brèchemoulin, à l'ouest ; l'histoire t'y conduira. » / "The Festival Road leads west to Brèchemoulin; the story will take you there."
  - `ui_tuto_etape_recolte` = « Touche l'invite, puis touche encore quand le trait est dans la zone claire. » / "Tap the prompt, then tap again when the line is in the bright zone."

## Durées estimées (marche 16 studs/s, scène 25 s, combat 6 s ; non mesurées en jeu)
- Premier niveau 4 min, premier combat 6 min, première arme 9 min. Aucun trajet de plus de 2 min avant le combat.
  L'ordre actuel tient donc la cible ; rien à déplacer dans le prologue.
- Chasse imposée par les niveaux : environ 50 min (dont 40 entre les niveaux 10 et 17). Prologue fini vers 1 h 50,
  chapitre 1 vers 2 h 55 (donjons compris). À régler avec l'agent d'équilibrage (récompenses de quêtes ou niveaux demandés).
- Trajets de plus de 2 min après le combat : vers la capitale (2 à 4 min), Hautépine vers Val d'Aube (17 min, c1_08).
  Un passeur ou un retour rapide manque.

## À regarder dans Studio
Carte ouverte (M et menu) coche le tutoriel ; « La prendre en main » coche « Équiper » ; points neufs posés au sol
(Auréval, Hautépine) ; Haldren et les habitants présents la nuit ; sol partout.

## Non prouvé
Services et interfaces Roblox (le test simule les services) ; reprise : le joueur réapparaît au Val d'Aube (position
non sauvegardée dans le test), donc long retour à pied si c'est aussi le cas en jeu.
