# Cantelame : prête à poser en une séance

**Rien n'est creusé ni remblayé** : les deux plateformes du plan (cadran à 42, atelier à 46,6) ne sont pas faites. Chaque bâtiment est assis sur le terrain figé, avec un socle de grès et des marches. Rien n'est branché au jeu, aucun drapeau.

## Pose (PC, sous verrou ; mode d'emploi : `tools/studio/LISEZMOI_POSE.md`)
Avant : copie de sécurité de la place.
1. Envoyer `art/export/envoi/pose/cnt_1_maillages.glb` à `cnt_8_maillages.glb` (1,4 à 6,3 Mo). Noter chacun : `python tools/carte/lots_village.py noter cnt_1_maillages <numéro>`.
2. `python3 tools/carte/cantelame_lots.py` (écrit les huit `.rbxm`). Toujours ce script, pas `lots_village.py preparer` : les vantaux de Cantelame n'ont pas de couleurs à eux.
3. Envoyer les 8 `.rbxm`, noter chacun (`noter cnt_1 <numéro>`).
4. Fabrique, une fois par numéro de lot : `(NUMERO, { secondes = 100, bib = "ModelesCantelame" })`, jusqu'à « 0 restent ».
5. Lancer `docs/plans_villes/cantelame/poser.luau` en un seul appel (128 Ko ; sinon en ModuleScript puis `require`). Tout va dans `Workspace.Carte.Cantelame`.
6. Verif sur quelques bâtiments, puis à pied : porte du pont, cadran, chaque service, citerne, porte des dunes.

**Retirer** : détruire `Workspace.Carte.Cantelame`. Le terrain et le reste ne sont pas touchés. Relancer remplace ce dossier ; un dossier du même nom venu d'ailleurs est mis dans `ServerStorage.cnt_anciens`.

## Posé
255 bâtiments (48 décalés de 16 studs au plus ; le lot 240 « écrasée » devient « porteur »), 62 pièces de rempart (`mobilier/rempart_*`, recolorées grès), 62 meubles (lampadaires, fontaines, puits, étals, bancs, panneau, abreuvoir), 137 arbres sur 139, pavage des rues et de la place, traits de cuivre, 81 voiles, 30 repères invisibles.

## À regarder dans Studio
- **Budget de triangles dépassé au calcul** : jusqu'à 700 000 vus pour 500 000 (6 points sur 7), en comptant les versions lointaines d'Atelier jusqu'à 768 studs. Avec un rayon de streaming de 512 : 500 046 au plus. La pose utilise la version lointaine de Studio (SLIM) : à mesurer sur téléphone.
- Environ 2 300 maillages et 5 100 boîtes pour les bâtiments, 1 700 pièces simples : vérifier que le streaming est actif.
- **Collisions à relire** (pierre ou mur sans boîte, on pourrait traverser) : tour de Midi 35 % (en hauteur, le long de l'escalier : à monter jusqu'au balcon), atelier de Mina 6 %, caravansérail et souk 5 %, comptoir, échoppe et une maison 2 à 3 %. La liste sort de `cantelame_lots.py`.
- Rempart : 266 studs sans mur (pentes, bâtiments, rues), en plus du côté oued ouvert. Aspect des pièces médiévales à juger.
- Les plateformes manquent : la place du Cadran est en pente (dalles couchées sur le sol, sans collision).
- Voiles et traits posés par calcul : à juger à l'œil. Deux lampadaires de la Route du Midi n'ont pas de place.
- Non posés : jardins, clos, vergers et champs des `zones` du plan (pas de modèle demandé ; `aride/jardin_oasis_*` pourrait servir).

## Lignes pour le pilote
- `Chapitre5.lua` : **toutes les positions de Cantelame sont bonnes** (3 personnages, citerne, sable fin, établi, comptoir) : libres, à pied, dans le rempart. Rien à changer.
- `ServicesVilleData.cantelame` : bonnes aussi. Marché calculé à côté du coffre : (-1548,2 ; 38,5 ; 20410,9).
- `tools/carte/cantelame_lots.py` est nouveau ; aucun outil partagé modifié.

## Refaire et contrôler
`python3 tools/carte/cantelame_ville.py` (environ 5 min) : **0 faute** le 1er janvier 2027. Contrôlés : emprises sans chevauchement (bâtiments, meubles, rempart) ; rien dans l'oued ; terrain jamais au-dessus d'un plancher ; socles ; portes et ouvertures libres et atteintes à pied ; rues libres et pente de 0,23 par stud au plus ; bâtiments, services, habitants et histoire reliés à la porte du pont ; arbres hors des toits et des rues. Vue : `art/preview/carte/cantelame_plan.png`. **Rien n'a été vu dans Studio** : sol, collisions et triangles sont calculés. Aucun test de jeu lancé.
