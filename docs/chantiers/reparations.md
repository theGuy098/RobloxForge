# Réparations des anciens modèles 3D

Planche avant / après : `art/preview/carte/reparations.png` (magenta = face vue de dos ; magenta pâle = reflet du rendu).

## braise_cruxmont
| Modèle | Défaut | Correction |
|---|---|---|
| 4 maisons `cruxmont_*` | 21 à 29 % d'envers (roche ouverte) | déjà corrigé dans le script, jamais réexporté : réexportées ; dos de la roche borné (`arriere`) pour garder la taille ; carillon de l'encorbellement remis à son point |
| `cruxmont_fonderie_oda` | `Trim` 15 038 triangles | wagonnets et rivets allégés : 9 994 (intérieur d'origine gardé) |

Ajout : `_LOD2` pour ces 5 modèles (notés au manifeste). `maison_wagons` : 1 stud de moins en largeur (rocher tiré au hasard).

## cote_port
| Modèle | Défaut | Correction |
|---|---|---|
| maisons 1, 2, chapelle | trous triangulaires à l'étrave, mur arrière absent, coque sans doublure | quadrilatères, murs `n`, doublure, tableau arrière à la chapelle |
| maison 5, filets, casiers, oyats | rubans à deux feuilles, envers visible par la tranche | section triangulaire fermée (`brin`, `lame`) |
| poissons | queue repliée | corps et queue fermés à part |
| fumoir | étage haut sans doublure, lanterneau vide de loin | doublure, boîte en LOD2 |
| séchoirs (LOD) | 8 à 34 % d'envers après simplification | versions lointaines construites à part (LOD1 sous 30 % des triangles) |
| autres LOD | volumes ouverts par la simplification | passe `repare` (retourne ou double) |

## Immeubles `ville_*` (ligne 9) : `art/blender/premium/villes_geo.py`, `fermer()`
Reliefs sans chants. Toute face vue de dos reçoit son envers (mêmes façades, mêmes emprises).
Pire vue (hors dessous, grille 320) : 1,76 % avant, 0,78 % après ; immeubles au-dessus de 0,4 % : 111 avant, 24 après.
Réserves : +10 % de triangles (max 2 656) ; 92 immeubles dépassent le budget propre à la famille (1 500 à 1 700) ; versions `_loin` inchangées (120 triangles).
Regénérer un lot par lancement : `python3 art/blender/premium/villes_immeubles.py --lot n`. Studio doit renvoyer les 5 GLB.

Rien n'a été vu dans Roblox Studio.
