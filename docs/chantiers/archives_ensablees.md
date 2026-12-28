# Chantier : Archives Ensablées (donjon géant, Mer de Sable)

Reprise : lire `art/blender/batiments/archives_plan.py` (plan, données), puis `archives_ensablees.py` (`--rapide`, `--rendu`, `--final`).

| Étape | État |
|---|---|
| 1. Plan (71 salles, 5 niveaux), plans cotés, maquette | fait |
| 2. Structure, circulation, test de marche | fait |
| 3. Décor et mobilier | fait : 8 lieux du joueur vus et corrigés ; planche des 71 lieux revue |
| 4. Budget, lumière, matières, extérieur allégé | fait |
| 5. Contrôles, export, fiche d'intégration | fait (27 décembre) |

Reste : essai dans Studio (jamais fait), comportements (portes, énigmes, apparitions).

## Mesures

| | Avant | Livré | Plafond |
|---|---|---|---|
| Kits | 261 (sans extérieur) | **222** (extérieur compris) | 240 |
| MeshParts | 31 643 (sans extérieur) | **25 029** | 32 000 |
| Triangles posés | 14,8 M | **14,76 M** | 18 M |
| Lampes | 671 | **667** | 700 |
| Version lointaine | - | **30 356 triangles**, 46 pièces | 60 000 triangles |

6 758 collisions. Marche 91/91 points. Faces de la version lointaine : 0,22 % d'envers (yeux au-dessus du sable).
Gain de budget avant l'extérieur : 213 kits et 24 840 MeshParts (variantes peu visibles fusionnées dans `archives_base.canon`, matières dans `archives_budget`).

## Modules
`archives_plan` données, `archives_structure` murs et plafonds, `archives_puits` Grand Puits, `archives_coques` montage des salles, `archives_mobilier` et `archives_heros` meubles, `archives_meubles` vis et arène, `archives_salles` pose salle par salle, `archives_dehors` extérieur, `archives_budget` plafonds, `archives_vues` points de vue et planche, `archives_livraison` export et contrôles.

Refaire : `sh tools/blender/file4.sh art/blender/batiments/archives_ensablees.py -- --final` (2 à 4 min).
Vues : `ESSAIS=<dossier> ... -- --rendu nom1,nom2` ; planche : `PLANCHE=1 ESSAIS=<dossier> ... --` (environ 28 s par lieu).

# Fiche d'intégration

## Fichiers (`art/export/batiments/archives_ensablees/`)

| Fichier | Rôle | Dans Studio |
|---|---|---|
| `kit_*.glb` (13) | les 222 pièces uniques (arene, dehors, escaliers, feux, heros, mobilier, murs, puits, sable, sablier, scenes, statues, structure) | oui, tous |
| `plan_archives_ensablees.rbxmx` | assembleur, poses, collisions, lumières, par secteur | oui |
| `archives_ensablees_loin.glb` | silhouette pour le continent (extérieur seul, une pièce par matière et par quart) | dans la carte, pas avec le bâtiment complet |
| `apparitions.json` | 8 ailes de chasse et 4 zones de donjon, repère Roblox relatif au centre | données serveur |
| `secteur_*.glb` (25, A1 à E5) | secours sans script | non |
| `manifeste.json`, `controle.json`, `.blend` | mesures, source | non |

Tout ce qui sert dans Studio est dans le dépôt : `nouveautés à intégrer/batiments/archives_ensablees/`. Les secteurs de secours et le `.blend` se refont avec `--final`.

## Ordre de pose

1. Textures d'abord. 12 matières sont nouvelles : `boue_craquelee, ecriture, email, faience_ecailles, faience_etoiles, gres_brique, gres_poli, gres_strates, pave_gres, rayon_rouleaux, rayon_tablettes, sable_rides`. Leurs 4 cartes sont déjà dans `nouveautés à intégrer/batiments/textures/` ; suivre `docs/batiments/RECONSTRUCTION.md` (§ Textures). `gen_outils_textures.py` les connaît (53 matières, 212 images).
2. Dans une copie de la place : retirer de ServerStorage les kits d'un autre bâtiment (noms de pièces communs possibles), puis importer les 13 `kit_*.glb` sans fusion des meshes, les ranger dans ServerStorage, insérer le `.rbxmx`.
3. Essayer un secteur : `require(game.ServerStorage.Plan_archives_ensablees.Assembleur).construire({ position = Vector3.new(x, y, z), secteurs = { "C1" } })`.
4. Poser le reste (même commande sans `secteurs`), avec `creuser = true` sur terrain plein : les salles sont enterrées jusqu'à 450 studs sous le sable. Cette option vide le terrain sans retour : enregistrer avant. Il faut donc au moins 450 studs de terrain (ou de vide) sous `position`.
5. Carte du continent : `archives_ensablees_loin.glb` à la même `position`, retiré (ou masqué en streaming) quand le bâtiment complet est chargé.

## Repères

- Emprise 2 480 x 2 480 studs ; sol du désert à y = 0 ; entrée (Porte de Midi) côté +Z, départ vers (0, 0, 1290).
- `StreamingEnabled = true` (min 256, cible 1 024). Lighting `Future` ou `ShadowMap`, `ClockTime 14`, `Ambient (110, 84, 62)`, `OutdoorAmbient (150, 135, 120)` : valeurs de départ, non essayées. Ombres des lumières ponctuelles désactivées.

## Limites

- Jamais ouvert dans Studio ; assemblage vérifié hors de Studio (`verifier_assemblage.py` : 25 029 pièces, écart maximal 0,014 stud, 0 erreur) ; performances sur téléphone inconnues (bâtiment lourd).
- Portes, herses, monte-charge et passages secrets sont fixes ; aucune énigme ni apparition n'est scriptée.
- Terrain non fourni : le sable des aperçus extérieurs n'est pas exporté (seules les dunes le sont). Les trois puits de jour au ras du sol se verront dans le sable.
- Variantes fusionnées : des murs, jarres et lampes se répètent davantage qu'avant.
- Version lointaine plus large que 2 048 studs : importer pièce par pièce sans fusion.
- Vues en 800 x 450, et planche des autres salles en basse définition : des défauts fins peuvent y échapper.

Vues : `art/preview/batiments/archives_ensablees.png` (détail dans le dossier du même nom).
