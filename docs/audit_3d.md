# Audit 3D : modèles GLB de art/export

Audit en lecture seule, hors ligne, produit par `tools/assets/audit_3d.py` (commande :
`python3 -I tools/assets/audit_3d.py`, `--detail` pour la liste complète). Aucun fichier du dépôt n'a été modifié.

## 1. Synthèse

| Mesure | Valeur |
|---|---:|
| Fichiers GLB dans `art/export` (récursif) | 1 620 |
| Poids total | 563,5 Mo |
| Maillages déduits des chunks JSON (`meshes`) | 18 754 |
| Fichiers GLB invalides | 0 |
| Erreurs (anomalies à corriger) | 0 |
| Alertes (à examiner) | 4 catégories, voir section 3 |

Registres `*model_ids.json` contrôlés : `art/export/monstres_model_ids.json` (9 entrées, 9 fichiers présents),
`art/export/quadrupedes_model_ids.json` (9 entrées, 9 fichiers présents). Aucun identifiant absent ni mal formé.

## 2. Répartition par dossier

| Dossier | Fichiers | Mo | Maillages | Invalides |
|---|---:|---:|---:|---:|
| (racine) | 29 | 4,7 | 645 | 0 |
| arbres | 79 | 7,3 | 245 | 0 |
| armes | 12 | 60,2 | 1 873 | 0 |
| carte/arbres_a | 36 | 18,7 | 138 | 0 |
| carte/arbres_b | 36 | 16,3 | 150 | 0 |
| carte/arbres_c | 36 | 9,8 | 132 | 0 |
| carte/arbres_d | 46 | 21,2 | 174 | 0 |
| carte/archi_a | 158 | 12,3 | 498 | 0 |
| carte/archi_b | 154 | 19,4 | 666 | 0 |
| carte/aride | 90 | 11,1 | 420 | 0 |
| carte/buissons_a | 48 | 2,6 | 186 | 0 |
| carte/buissons_b | 48 | 2,6 | 181 | 0 |
| carte/buissons_c | 48 | 4,7 | 190 | 0 |
| carte/ciel | 22 | 0,5 | 86 | 0 |
| carte/cotes | 40 | 13,9 | 194 | 0 |
| carte/fantastique | 26 | 5,3 | 152 | 0 |
| carte/glace_cristaux | 78 | 16,1 | 370 | 0 |
| carte/mobilier | 114 | 13,5 | 476 | 0 |
| carte/reperes_a | 10 | 4,6 | 54 | 0 |
| carte/reperes_b | 10 | 7,6 | 60 | 0 |
| carte/rochers | 86 | 17,2 | 256 | 0 |
| carte/ruines_bataille | 88 | 22,8 | 400 | 0 |
| carte/souterrain | 28 | 0,6 | 70 | 0 |
| carte/terres_corrompues | 26 | 0,6 | 90 | 0 |
| carte/tropical | 94 | 24,0 | 482 | 0 |
| carte/volcan | 72 | 21,6 | 298 | 0 |
| decors | 41 | 1,5 | 145 | 0 |
| monstres | 9 | 89,5 | 1 447 | 0 |
| monstres_quadrupedes | 11 | 1,3 | 290 | 0 |
| pnj | 29 | 6,7 | 435 | 0 |
| pnj_modules | 6 | 9,7 | 2 173 | 0 |
| rigs | 1 | 57,5 | 2 889 | 0 |
| rigs/quadrupedes_split | 9 | 58,2 | 2 889 | 0 |

## 3. Alertes

**3.1 Fichiers supérieurs à 10 Mo (7).** Les six monstres de `art/export/monstres/` pèsent 10,1 à 10,4 Mo, juste
au-dessus du seuil. `art/export/rigs/quadrupedes.glb` pèse 57,5 Mo.
- Recommandation : vérifier si `rigs/quadrupedes.glb` est une source de découpage. Si oui, le retirer de l'envoi
  vers Roblox : les neuf morceaux `rigs/quadrupedes_split/` couvrent ses 2 889 maillages. Pour les monstres,
  envisager une réduction de polygones. Le seuil de 10 Mo est un seuil interne de l'audit, pas une limite Roblox.

**3.2 Doublons de nom (4 paires, contenus différents).** Les empreintes MD5 diffèrent dans chaque paire.
- `Buisson_genet_01.glb` et `Buisson_genet_02.glb` : `arbres/` et `carte/buissons_a/`.
- `cotes_geantes.glb` et `cotes_geantes_LOD1.glb` : `carte/aride/` et `carte/terres_corrompues/`.
- Risque : tout registre qui indexe par nom de base (comme le contrôle de `*model_ids.json`) peut confondre les deux
  versions. Recommandation : préfixer le nom par le domaine, ou ajouter le domaine à la clé d'identifiant.

**3.3 Fichiers orphelins (108).** Aucun JSON de `art/` ni module Lua de `src/` ne les cite.
- 104 fichiers de `carte/archi_a/` (pièces `couronne_*`, `brisants_*`, etc.). `carte/inventaire.json` ne
  référence que 27 modèles de ce domaine, soit 54 fichiers avec LOD. 158 - 54 = 104. Recommandation : soit les
  inscrire à l'inventaire (domaine `archi_a`), soit les sortir de `art/export` si elles sont abandonnées.
- `kit_18.glb`, `kit_24.glb`, `kit_30.glb`, `kit_38.glb` (racine) : pas de véritables orphelins. Ils sont cités par
  `tools/studio/organize_kit.luau`, hors du périmètre scanné. Ce script ne lit ni `tools/` ni `docs/`.

**3.4 Références par nom seul (1 290, informatif).** `carte/inventaire.json` cite chaque modèle deux fois : par nom
nu (`fichier`, `lod_fichier`) et par chemin complet (`chemin`, `chemin_lod`). Les chemins complets existent tous
(le champ `existe` de l'inventaire est vrai pour les 645 entrées). Aucune correction nécessaire.

## 4. Contrôles croisés

- Monstres : les neuf espèces de `art/export/monstres_model_ids.json` apparaissent dans
  `src/shared/data/MonsterModelIds.lua` et dans `art/export/monstres.json` (champ `file`, tous résolus).
- Quadrupèdes : les neuf fichiers découpés totalisent 2 889 maillages, comme `rigs/quadrupedes.glb`. Les neuf
  entrées de `quadrupedes_model_ids.json` ont leur fichier. Les `fichier` de `monstres_quadrupedes/*.json` sont
  résolus par rapport à leur dossier.
- Aucun identifiant Roblox mal formé dans les registres contrôlés.

## 5. Limites

- Périmètre : `art/export` uniquement. Les 108 armures de `art/armor/glb` ne sont pas couvertes ici ; les contrôles
  de `tools/assets/verify_assets.py` les couvrent (en mode `--offline`).
- Le comptage des maillages vient du champ `meshes` du chunk JSON du GLB, pas du nombre de primitives.
- Les références sont recherchées comme chaînes entre guillemets dans les JSON de `art/` et les Lua de `src/`.
  Un fichier cité seulement dans `tools/` ou `docs/` apparaît donc comme orphelin.
- Aucune requête réseau : la disponibilité ou la modération des assets Roblox reste à vérifier avec
  `verify_assets.py` en ligne.
- `verify_assets.py` n'a pas été lancé : il réécrit `docs/assets_registre.md`, hors du périmètre de cet audit.
