# Montures : trois modèles 3D neufs (rien de branché)

| Monture | Triangles | Pièces | Hauteur / garrot (studs) | Assise (repère du jeu) |
|---|---|---|---|---|
| `mule_de_bat` | 3 900 | 20 | 6,55 / 4,10 | 0 ; 4,17 ; 0,12 |
| `jument_des_plaines` | 3 833 | 20 | 6,55 / 4,44 | 0 ; 4,48 ; 0,06 |
| `cerf_des_sylves` | 4 042 | 20 | 8,75 / 4,79 | 0 ; 4,83 ; -0,05 |

**Existant regardé, aucun repris** : `faune_cheval` (`art/export/faune/lot_04.glb`, 1 250 triangles) a de bonnes proportions, mais un corps en blocs, sans vraie crinière ni selle ; `licorne_noire`, `pegase_foudroye`, `cerf_lunaire`, `loup_devoreur_dhiver` et `yack_caravanier` (bestiaire) sont au niveau, mais ce sont des monstres reconnaissables. Le loup et le yack restent de bonnes bases pour `loup_des_futaies`, `bete_des_neiges` et `buffle_des_tourbieres`.

## Fichiers
- `art/blender/montures/` : `outils_montures.py` (tronc, membres, oreilles, selle qui suit la peau), un script par monture, `kit_montures.py` (construit), `controle_montures.py` et `poses.luau` (relit et pose).
- `art/export/montures/<id>/` : `<id>.glb`, `<id>.png` (texture 1024), `rig.json`.
- `art/preview/montures/<id>.jpg` : profil, face, trois quarts, cavalier, pas, galop.

Refaire : `bash tools/verrou_blender.sh blender -b -P art/blender/montures/kit_montures.py -- <id> --exporter`, puis `controle_montures.py -- <id> <sortie.jpg>`.

## Brancher
1. **Envoyer** les trois GLB : aucun numéro d'asset n'existe encore (« à envoyer »).
2. Monter les Motor6D depuis `rig.json` (`articulations` : `C0 = CFrame.new(c0)`, `C1` identité), comme le bestiaire. Mêmes noms de pièces (`Monstre_<id>__<Articulation>__peau`) et même squelette `Quadrupede`.
3. **Cavalier** : `rig.json` a un bloc `cavalier`. Attachment dans `Colonne` à `cavalier.c0` ; y poser le **bas du LowerTorso**, personnage assis, cuisses écartées d'environ 45 degrés. Le cavalier suit alors le dos.
4. **Allure** : demander `allure = "fuite"` à `Poses.params` : c'est le seul galop à tête haute. Les autres allures donnent un trot. Pas : `marche`.
5. Modèle affiché par le client, sans collision ; `MountData` et `MountService` n'ont pas été touchés. Drapeau existant : `mounts`.

## Contrôles
- Kit : 0 erreur. GLB relu : triangles, noms, pivots (écart nul) et une seule image. `tools/verifier_faces.py` : 0,1 % au pire angle (limite 0,4).
- Articulé avec les vraies poses du jeu (`marche`, `course`), cavalier témoin R15 de 5 studs.

## À savoir
- Un peu plus lourd que les 38 (3 000) : l'écart est la selle, les harnais et le chargement.
- Défauts vus : fines lignes entre croupe et dos au galop ; les pieds du cavalier passent devant les étriers au lieu de s’y poser ; vu de face, la ramure du cerf encadre la tête du cavalier.
- Pas de rênes jusqu'aux mains, volontairement : il faudrait une corde posée en jeu (Beam).
- Au galop, un sabot peut s'enfoncer ou flotter d'environ 0,2 stud avant la correction de sol du jeu (`ModelAnimator.colle`).
- **Non testé** : tout Studio (envoi, éclairage, pose assise réelle, avatars très larges, poids en mémoire de trois textures 1024).
- Restent six montures : étalon, chameau, loup, bête des neiges, lézard, buffle.
