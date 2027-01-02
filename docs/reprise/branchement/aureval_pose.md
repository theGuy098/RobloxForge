# Auréval : ce qui manquait à la capitale, prêt à poser

**Rien n'est creusé ni remblayé**, rien n'est branché au jeu, rien n'a été vu dans Studio. Vue : `art/preview/carte/aureval_plan.png`.

## État trouvé (2 janvier 2027)
| | Quoi |
|---|---|
| Posé dans la place | **Aucune trace** dans le dépôt (`05_CARTE.md` le liste encore « à faire »). Pas vérifiable d'ici : **regarder `Workspace.Carte.Aureval` avant tout** |
| Envoyé | 5 GLB d'immeubles `ville_*` et `mobilier_aureval` (`aureval_envois.json`) |
| Prêt, pas envoyé | immeubles **réparés** le 28/12 (les 5 GLB diffèrent de ceux en ligne), portes et muraille, Halle des Échos, Tour et Bibliothèque vues de loin |
| Déjà dessiné par Studio | 5 quartiers (880 immeubles), sur un sol **retaillé** par leur outil |
| Manquait | 7 quartiers, pose de l'enceinte et de la halle, chemins entre quartiers, coin des guildes |

## Ce que ce lot prépare
1 893 immeubles (les 880 de Studio rassis sur le relief figé, moins 106 qui ne tenaient plus ; 1 119 dans les Savoirs, Quais du Miroir, Tisserands, Ville Basse, Lices, Colline des Veilleurs, Vieille Ville), 3 portes, 14 pièces de muraille, halle, corps de garde, bureau d'inscription, chemins, 736 meubles, 1 305 arbres, 2 565 marches, coin des guildes.

## Pose (PC, sous verrou ; `tools/studio/LISEZMOI_POSE.md`)
Avant : copie de la place. **Ne pas lancer `aureval_lot` / `aureval_terrain`** (ils retaillent le sol et reposent les mêmes immeubles).
1. Immeubles : renvoyer les 5 GLB de `art/export/premium/villes/ville_0*.glb`, mettre leurs numéros dans `tools/studio/villes/aureval_bibliotheque.luau`, le lancer (il garde les modèles déjà là : renommer d'abord un ancien `ModelesAureval`). Mobilier : `aureval_meubles.luau`.
2. Envoyer `art/export/envoi/pose/aur_1_maillages.glb` à `aur_5_maillages.glb`, noter chacun, `python3 tools/carte/aureval_lots.py`, envoyer et noter les 5 `.rbxm`, Fabrique avec `bib = "ModelesAur"`.
3. Lancer un par un les 14 `docs/plans_villes/aureval/poser_*.luau` (≤ 111 Ko). Commencer par `poser_grand_marche`. Un quartier déjà posé par Studio est refusé.

**Retirer** : détruire les dossiers `aur_*` (attribut `aur`) de `Workspace.Carte.Aureval`.

## À regarder
- **Porte sud** à (-743 ; 234,7 ; 1960), dans le col, **sans muraille** (la montagne ferme). Studio la voulait à y 193 en taillant le col : non fait. Corps de garde et bureau sont 15 à 21 studs au-dessus (marches).
- **Rues du quartier des Portes** dessinées pour un sol taillé : 8 tronçons à plus de 27° (jusqu'à 46°) ; 2 tronçons de chemin jusqu'à 32°.
- **Portes sans vantaux ni herses** (ouvertes) : `lots_village.py` ne les range pas ; modèles présents, à brancher.
- Collisions à relire (pierre traversable) : porte ouest haut 22 %, bas 16 %, porte sud haut 15 %, tour de muraille 11 %, autres portes 3 à 8 %.
- Triangles vus au calcul : 389 000 au pire (faubourgs) pour 500 000. Environ 1 900 immeubles et 9 000 pièces : streaming obligatoire.
- Les 7 quartiers neufs réemploient les mêmes immeubles `ville_*` : répétitions à juger.

## Tour de la Guilde et guildes de joueurs
La Tour est au lac (-3800 ; -5400), à 5 km ; le modèle complet (18 millions de triangles) est impossible sur téléphone et **aucun chemin à pied** n'y mène (eau). `poser_tour.luau` pose au sol un **coin des guildes** à l'ascenseur prévu par `EtageData` : parvis, estrade, portail lumineux, bannières, bancs. Le guichet et le tableau sont posés par le jeu. Si une vraie Tour est posée, son rez-de-chaussée est 12 studs au-dessus de sa base : caler la base à y 39,5.

## Modèles manquants
| P | Modèle | Emprise (studs) |
|---|---|---|
| 1 | Tour de la Guilde légère, rez-de-chaussée visitable avec salle des guildes (≤ 60 k triangles) | 160 × 120 |
| 1 | Grande Bibliothèque légère, entrée et étages publics (la complète : 18 millions) | 400 × 300 |
| 2 | Enceinte en ruine et porte au Sceau (Vieille Ville) | travée 48 × 12, porte 60 × 20 |
| 2 | Arène publique, barrières et tribunes du champ de courses (Lices) | 200 × 130 ; barrière 12 × 2 |
| 3 | Cuves et séchoirs de teinturiers (Tisserands) | 12 × 8 |
Existent mais non placés : quais (`cote_port/quai_*`), bac vers la Tour (`ponts_route/bac_*`).

## Inventé, à valider
Noms des rues et places des 7 quartiers, leurs formes, la place des portes nord et ouest, le coin des guildes, les repères d'habitants (Verane, Sol, Reis, Ilda, « Personne »).

## Contrôles
`python3 tools/carte/aureval_ville.py` (environ 2 min) : **0 faute** (chevauchements, eau, planchers, points du récit libres et reliés à pied au Grand Marché, portes, chemins, budget). Les routes sont évitées par construction. Les 14 scripts sont lus par StyLua, jamais exécutés. `ServicesVille` 10/10 et `MobilierServices` 9/9.
