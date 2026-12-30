# Chapitre 8 « Ce qui tombe a droit au repos » : branchement

Fichiers : `src/server/histoire/Chapitre8.lua`, `tests/Chapitre8.spec.lua`, cette note. Pas de drapeau propre : il suit `story` (éteint), comme les chapitres 2 et 3. Rien dans `shared/` ni `client/`, aucun remote.

## Lignes à ajouter, dans `src/server/histoire/Chapitre2Recit.lua`
**Seulement avec ou après les chapitres 4 à 7, dans l'ordre** : sinon `RecitComplet` range le 8 avant le 4.
1. Avec les autres `local` : `local Chapitre8: any`
2. Branche Roblox : `Chapitre8 = (require :: any)(here.Chapitre8)`
3. Branche tests : `Chapitre8 = (require :: any)("./Chapitre8")`
4. Ajouter `Chapitre8` en dernier dans la boucle des `centres` et dans `Recit.build({ ... })`.
5. Commentaire « chapitres 2 et 3 » à mettre à jour.

`Suite.lua`, `RecitComplet.lua`, `Drapeaux.lua` : **rien à changer** (les quêtes écrites remplacent le squelette par identifiant ; les drapeaux disent déjà vrai).
`tests/HistoireSimulation.spec.lua` : ajouter les drapeaux `severin` et `marques` au plan, et `c8` à la fin attendue (plus de quête `coming`). Les gestes du 8 y sont déjà gérés.

## Choix faits, à connaître
- Aucun donjon, monstre ou bâtiment pour l'Enclume Fendue, la crypte et le gardien : gestes et scènes. Aucune étape du 8 ne demande un service. Quand un donjon existera, il remplacera les gestes.
- Thessa, Orsa, les pêcheurs et la Khane sont des **points** près de la cathédrale (`porte_de_thessa`, `*_a_la_crypte`), au lieu des personnages du squelette : ceux-ci vivent dans leurs villes (chapitres 2, 4, 6) et les déplacer les enlèverait à leur chapitre. `lison`, `voix`, `cathedrale_primat` sont aussi des points.
- Choix sans drapeau (cellules) : aucune suite, comme le squelette.
- Récompenses (13 000 à 18 000 XP) : proposition non équilibrée.

## Non fait ou non prouvé
- Rien joué dans Studio ; `StoryService` n'est pas exécuté par les tests. Positions contrôlées seulement « pas dans l'eau » : hauteur, pente et sol de la cathédrale à voir.
- PD §5.12 non mis en scène : titre redouté et haine du peuple (texte seulement), sept pages d'Ysaline (aucun drapeau n'existe), alliés visibles dans le combat.
- À regarder : invites des points proches dans la crypte, arrivée au repère `crypte`, chute des hauteurs aux Confins.

## Tests
`lune run tools/lune/run_tests --seulement Chapitre8` (10 passés, 30 s).
