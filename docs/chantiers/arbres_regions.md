# Arbres et plantes des régions (demandes 3D n° 14, 30, 31)

## Avancement : terminé côté Blender (16 modèles), pas vu dans Roblox

Planche : `art/preview/carte/arbres_regions.png`. `DEMANDES_3D.md` non modifié (lignes 14, 30, 31 à passer à PRÊT).

## Fichiers

- Modèles : `art/export/carte/arbres_regions/<nom>.glb` (proche, os de vent), `_LOD1.glb`, `_LOD2.glb`, `manifeste.json`
- Texture neuve : `art/export/vegetation/rameaux_e.png` (avec `ecorces_couleur.png` et `ecorces_relief.png` existantes)
- Sources : `art/blender/vegetation/regions_gen.py` (`atlas`, puis `glb [nom...]`, Python + numpy), `regions_planche.py`

## Modèles (studs ; triangles proche / moyen / loin)

| Modèle | Haut | Triangles | Région |
|---|---|---|---|
| `palmier_dattier` | 32 | 8850 / 1232 / 208 | Mer de Sable |
| `palmier_penche` | 27 | 8850 / 1232 / 208 | Mer de Sable ; penche vers +X |
| `cypres_fin` | 32 | 5484 / 916 / 212 | Mer de Sable |
| `acacia_parasol` | 26 | 8624 / 1598 / 344 | Steppes d'Ocre |
| `acacia_bas` | 14 | 5356 / 948 / 208 | Steppes d'Ocre |
| `arbre_contreforts` | 56 | 8698 / 1616 / 416 | Verte Démesure |
| `fromager_lianes` | 46 | 8692 / 1648 / 420 | Verte Démesure |
| `bambous_geants` | 42 | 7660 / 868 / 232 | Verte Démesure |
| `bambous_petits` | 13 | 5510 / 1000 / 290 | Verte Démesure |
| `paletuvier` | 21 | 5638 / 1152 / 264 | Basses-Fanges |
| `arbre_marais_mousses` | 31 | 7276 / 1300 / 294 | Basses-Fanges |
| `nenuphars` | 1 | 3588 / 720 / 88 | carreau 8 x 8, eau à z = 0 |
| `joncs_iris` | 6 | 4182 / 906 / 316 | carreau 8 x 8, rive |
| `arbre_brule` | 35 | 8432 / 1578 / 346 | Terres de Braise |
| `souche_brulee` | 7 | 4274 / 892 / 282 | Terres de Braise |
| `arbre_corrompu` | 24 | 7648 / 1580 / 290 | Confins Brisés |

## Branchement

Comme les autres lots d'arbres : couleur par pièce et matière dans le manifeste, DoubleSided sur tout sauf `Tronc`,
découpe alpha à 0,5. `Braises` et `Lueur` en Neon, `Cristaux` en Glass. Collisions en boîtes dans le manifeste.
Proche jusqu'à 60 studs, moyen jusqu'à 180, loin au-delà.

## Contrôles et réserves

- `verifier_faces.py --sans-dessous --seuil 3` : 0 objet au-dessus du seuil sur les 48 GLB.
- `controle_studio.py` : 4 fichiers proches signalés (0,5 à 1,0 %) : `bambous_petits`, `joncs_iris`, les deux palmiers.
  Ce sont les cartes et lames de feuilles qui touchent des tiges fines : avec un pas de reprise de 0,0002 stud au lieu
  de 0,01 après une feuille, ces mêmes fichiers tombent à 0,09 % au plus (essai sur une copie du contrôle).
- Non vérifié dans Studio : découpe alpha, couleurs, Neon, os de vent.
- Au loin, les houppiers géants deviennent de grosses feuilles découpées, palmiers et bambous sont maigres.
- Contreforts : évasement anguleux à la texture étirée, plus que de vraies lames. Nénuphars et iris : formes simples à facettes.
- La souche est très sombre : ses braises se voient surtout entre les racines.
