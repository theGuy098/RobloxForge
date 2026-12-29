# Parcours de la tranche : menu, tutoriel, prologue, chapitre 1 (drapeau `histoireSecours`)

Test : `lune run tools/lune/run_tests ParcoursTranche` (moins de 20 s ; `PARCOURS_DETAIL=1` affiche les durées).

## Blocages corrigés (tous derrière `histoireSecours`, déjà dans `tranche`)
- Tutoriel « Ouvrir la carte » : jamais validé (la carte du nouveau monde est `CartePage`, pas « Expanded »).
- Tutoriel : la ville (3 400 studs) retenait la fin ; elle devient facultative. Ordre faisable (`TutorialData.stepsFor`).
- Sans `repairesRoute`/`repairesSylve` (ou près d'Auréval), rien à chasser ni à couper loin du Val : remplaçant à
  toucher et pas de verrou de niveau (`chasse_loin`, `bois_loin`, `chasse_aureval` de `StoryFlow.readiness`).
- Donjon sous le niveau demandé (Cave 8, Sylve 20) : remplaçant.

## Chasse et bois hors du Val (`repairesRoute`, `repairesSylve` : allumés dans `tranche`)
- Le test joue les deux cas. Contrat d'Auréval : toujours le remplaçant (`chasse_aureval`), les bêtes sont à l'opposé.
- Chapitre 1 : niveaux demandés 18 à 26, récompenses 1100 à 2200 (`Chapitre1.lua`) ; `c0_06` 11 -> 10, `c0_07` 12 -> 11.
- Allumés : plus longue chasse d'affilée 4,9 min, chapitre 1 fini vers 2 h 30. Éteints : vers 1 h 55.
- Cave atteinte au niveau 10 (éteints : 9), Sylve au niveau 24 (éteints : 23).
- Retour : après la souche (`c1_08`), des charretiers ramènent au Val d'Aube (`Lieux.retours`, `StoryService`).
- `recolte` : rien ne pousse dans Brèchemoulin (600) ni Auréval (4000 studs autour du centre).

## Durées estimées (marche 16 studs/s, scène 25 s, combat 6 s ; non mesurées en jeu)
- Premier niveau 4 min, premier combat 6 min, première arme 9 min. Aucun trajet de plus de 2 min avant le combat.
- Plus long trajet : 7 min au plus sans les repaires ni le retour ; aujourd'hui moins de 6 min partout.

## Textes du vieux port (pilote, si pas déjà fait)
`Strings.lua` et `StringsEn.lua` : `ui_tuto_etape_pnj`, `_ville`, `_recolte` (le bandeau lit ces clés).
- « Haldren se tient à sa forge, à l'est de la place du village. » / "Haldren is at his forge, east of the village square."
- « La Route du Festival mène à Brèchemoulin, à l'ouest. » / "The Festival Road leads west to Brèchemoulin."
- « Touche l'invite, puis touche quand le trait est dans la zone claire. » / "Tap the prompt, then tap in the bright zone."

## À regarder dans Studio
Carte ouverte coche le tutoriel ; « La prendre en main » coche « Équiper » ; arrivée au Val après la souche (sol,
message) ; points neufs au sol (Auréval, Hautépine) ; bêtes et arbres de Hautépine posés ; sol partout.

## Non prouvé
Services et interfaces Roblox (simulés) ; le retour n'est contrôlé que par sa source ; combats réels de 8 à 12 s
(les chasses dureraient un peu plus, voir `equilibrage.md`, dont les chiffres du chapitre 1 sont dépassés).
