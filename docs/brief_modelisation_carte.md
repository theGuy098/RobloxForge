# Brief commun : modélisation Blender de la refonte de la carte

Document lu par **chaque** sous-agent avant d'écrire une ligne. Contexte : jeu Roblox « Orrevane » (Luau). Refonte décrite dans `docs/carte/` et dans le doc 05 du créateur (`C:\Users\Utilisateur\.claude\uploads\b0ce9344-79d8-432a-b2e8-80d027296599\dcf3d299-05_refonte_carte_biomes.md`, sections 5 à 9 : biomes, villes, repères).

## 1. Règles absolues

1. **Un fichier = un propriétaire.** Tu écris uniquement dans les fichiers de ta liste fermée (script, dossier d'export, aperçu, notes). Tu LIS librement `art/blender/*.py` (common.py, trees.py, bushes.py, weapons.py, buildings.py…), mais tu ne les modifies pas : importe-les (`sys.path.insert`) et réutilise leurs fonctions.
2. **Rien d'externe** : aucun asset téléchargé, aucune dépendance nouvelle, aucun upload Roblox, aucun commit git. Modèles 100 % procéduraux (bpy, bmesh, mathutils, numpy).
3. **Aucun nom, lieu ni personnage d'Overgeared ou de Sword Art Online.** Noms français, inventés.
4. **Lance Blender uniquement ainsi** (limiteur à 3 exécutions simultanées sur la machine) : `bash tools/blender_run.sh art/blender/carte/<ton_script>.py -- <options>` depuis `C:\Users\Utilisateur\Documents\RobloxForge` (Git Bash). Jamais `blender.exe` directement. Un run doit durer moins de 10 minutes : prévois `--only`, `--no-render`, `--fast`. Pas de boucle de relance.
5. **Dis la vérité** : dans ton rapport, sépare « fait et vérifié », « fait non vérifié », « non fait ». Ne dis jamais « prêt » sans avoir exécuté ton script jusqu'au bout et relu les GLB produits.
6. Français pour tous les textes (docs, noms affichés), identifiants de code en anglais. Python 3.11 (`python`), Blender 5.3 (bpy). Pas de caractère spécial dans les noms de fichiers (ASCII, snake_case).

## 2. Convention de modèles (identique aux arbres et armes existants)

- **1 unité Blender = 1 stud**, Z vers le haut, origine au point d'ancrage au sol (centre de la base, base à z = 0). Un personnage fait ~5 studs de haut : un arbre « normal » fait 25 à 60 studs, une maison 30 à 60, un repère géant 400 à 2000.
- Export `glb` via les fonctions de `trees.py` (`export_glb`, `instantiate`) ou `common.py` (`Builder`, `material`, `reset`). Nœud racine = nom du modèle ; dessous, **au plus 6 MeshPart** aux noms exacts de la liste de pièces du domaine (section 4). **Une pièce = un matériau uniforme** : pas de texture, pas de vertex color (la teinte se règle en jeu par `Color` et `Material`).
- **Budget** : au plus 10 000 triangles par pièce et 20 000 par modèle « courant » (arbre, bâtiment, rocher) ; **repères géants et bâtiments uniques : 6 pièces de 10 000 maximum**. Les pièces lumineuses s'appellent `Glow` (futur Neon), le verre `Glass`.
- **LOD** : pour tout modèle destiné à être répété (arbres, buissons, rochers, modules de bâtiments), exporte aussi `<nom>_LOD1.glb` à environ 30 % des triangles (modificateur Decimate, ratio ~0,3, ou version simplifiée par construction), mêmes noms de pièces.
- **Niveau de détail visé** : celui des armes (`art/blender/weapons.py`, `docs/art_pipeline.md`) et des arbres existants (`docs/arbres.md`, photo `art/references/arbres_reference.png` : style dessin animé saturé, silhouettes lisibles, feuillage en masses denses à bord déchiqueté). Pas de boules lisses, pas de cubes nus : chaque modèle a des **détails secondaires et tertiaires** (planches et clous, fissures, mousse, racines, rochers à facettes, gravures, rebords, ferrures). Reste dans le budget en les concentrant là où ils se voient.
- Reproductible : graine par modèle (`random.Random("<nom>-<n>")`), même graine = même GLB.
- **Sorties** : GLB dans `art/export/carte/<domaine>/`, un `manifeste.json` dans ce même dossier (liste de modèles : `nom`, `fichier`, `lod_fichier`, `triangles` par pièce, `taille` [x,y,z] en studs, `couleurs_defaut` par pièce, `biomes` slugs où il s'emploie, `notes`), un aperçu `art/preview/carte/<domaine>.png` (rendu EEVEE ou Workbench, 1600 x 900 maximum, peu d'échantillons, planche de tous les modèles ou de leur sélection).

## 3. Slugs des 42 biomes (clé commune pour les manifestes et la teinte)

Tempérés : `prairie_vallonnee`, `bocage_agricole`, `foret_feuillus`, `foret_coniferes`, `vallee_fluviale`, `marais_tempere`, `lande_bruyere`, `falaises_calcaires`.
Froids : `taiga`, `toundra`, `glacier`, `hauts_pics_enneiges`, `foret_givree`, `fjords`.
Arides : `desert_dunes`, `desert_rocheux`, `canyons_mesas`, `savane`, `steppe`, `oasis`, `salines`.
Tropicaux : `jungle`, `mangrove`, `foret_bambous`, `archipel_tropical`, `foret_nuages`.
Volcaniques : `volcan_actif`, `plaine_cendres`, `champs_geothermiques`, `plateau_foudroye`, `foret_petrifiee`.
Côtes : `cote_rocheuse`, `plages_dunes_cotieres`, `recifs`, `lacs_altitude`.
Souterrains : `grottes_cristallines`, `gouffres_profonds`.
Fantastiques : `foret_champignons`, `bois_feerique`, `iles_flottantes`, `terres_corrompues`, `champ_bataille_ancien`.

Les biomes sombres (`terres_corrompues`, `gouffres_profonds`, `plaine_cendres`) restent lisibles : couleur d'accent forte.

## 4. Pièces nommées par domaine

- **Arbres et buissons** (compatibles `docs/arbres.md` et le futur module de teinte) : `Trunk`, `Foliage_A` (sombre, dessous), `Foliage_B` (clair, dessus), `Accent` (fruits, fleurs, baies, champignons, braises) ; `Glow` si lumineux.
- **Roches, décors naturels** : `Rock` (masse), `RockB` (variation de ton), `Moss` ou `Snow` ou `Sand` ou `Ice` (surface couvrante selon le biome), `Accent`, `Glow`.
- **Bâtiments et mobilier** : `Wall`, `Roof`, `Wood`, `Stone`, `Trim` (ferrures, bordures), `Glass`, `Glow`, `Accent`.
- Pièces absentes si inutiles : le jeu teste `FindFirstChild`.

## 5. Régions et styles (pour l'ambiance et la palette)

Plan dans `docs/carte/plan_regions.json` : Val d'Aube (centre, style existant dans `buildings.py`), Marches Sylvestres, Côte des Brisants, Steppes d'Ocre, Mer de Sable, Basses-Fanges, Terres de Braise, Couronne Blanche, Verte Démesure, Confins Brisés. Chaque région est reconnaissable à une maison : matériaux, forme de toit, couleurs, décors.

## 6. Rapport attendu (court, 15 lignes maximum)

Fichiers créés · commande lancée et résultat (nombre de modèles, triangles max, durée) · ce qui est vérifié (relecture des GLB, aperçu regardé) · ce qui est douteux ou non fait · idées de suite.
