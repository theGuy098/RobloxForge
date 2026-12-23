# État de la livraison (22 décembre 2026)

## Chiffres vérifiés hors de Studio
| | Bibliothèque | Tour | Cathédrale | Plafond fixé |
|---|---|---|---|---|
| Kits | 238 | 217 | 184 | 240 |
| MeshParts posés | 31 972 | 28 057 | 31 448 | 32 000 |
| Triangles posés | 17,99 M | 17,97 M | 17,52 M | 18 M |
| Collisions | 13 439 | 5 046 | 8 351 | 18 000 |
| Lumières | 531 | 561 | 692 | 700 |
| Points atteints à pied | 235/235 | 175/175 | 244/244 | |
| Pose simulée | 0 erreur | 0 erreur | 0 erreur | |

Les plafonds de triangles sont atteints : **tout nouvel ornement demande d'en alléger un autre.**

## Fait
- 2 294 matériaux : données, butin, recettes, fiches, modèles 3D, icônes.
- 41 textures, appliquées à toutes les matières des trois bâtiments sauf verre, néons, flammes et eau.
- **Bibliothèque** : parvis, portail, entrée, rayonnages variés, piliers, arcs, statues, armures, fauteuils, jardins, archives.
- **Tour** : pont, portail, façades, atrium, balcons, plafonds, lustres, mobilier, armures, monstres, griffons, bains, fresques.
- **Cathédrale** : parvis, portail, nef, chœur, vitraux, autel, prison, jardins, fontaines, presque tout le mobilier.

## Texturé, mais aux formes encore simples
- **Bibliothèque** : tables d'atelier, machines, maquettes, tableaux, vitrines, pupitres, sol de la rotonde ; bas des murs en pierre dans toutes les salles ; toits sans ardoises en relief.
- **Tour** : arène et gradins, forge, bar, piano, dirigeable, terrasse d'envol, rubans de plafond, restaurant.
- **Cathédrale** : toits, arcs-boutants, triforium, voûtes, égout, tas d'os, une partie des décors muraux.

## Défauts connus
- Facettes visibles de très près sur certaines statues, cruches et meubles de la cathédrale (dortoir, `cellule_1`).
- Petites fentes entre certains livres de la bibliothèque ; armures un peu mates.
- Fresque du dragon de la tour : tête en os sur un corps d'écailles, héros trop petit.
- `pile_os` et `galerie_voute` (cathédrale) ont donné un avertissement à l'export : à surveiller à l'import.
- Aucun modèle simplifié pour la vue de très loin.

## Pas vérifié
- **Rien dans Roblox Studio** : import, textures, éclairage, ascenseurs, fluidité sur téléphone.
- La plupart des salles secondaires n'ont pas été regardées une par une depuis l'ajout des textures. Visite-les toutes et note les défauts, surtout dans la cathédrale : sacristie, salle capitulaire, banquets, cuisines, hospice, thermes, forge, nécropole, ossuaire, Fosse du Silence.
- Les vitraux seront sans doute plus ternes dans Roblox : leur lueur vient en partie du rendu Blender.

## Animations
Aucune. Le script `Ascenseurs` de la tour est livré désactivé et n'a jamais tourné.
