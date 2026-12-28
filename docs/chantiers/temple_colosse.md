# Chantier : Temple-Colosse (donjon géant de la Verte Démesure)

Planche : `art/preview/batiments/temple_colosse.png`. Plans : `art/preview/batiments/temple_colosse/plan_niveau_*.png`. Fiche d'intégration en fin de note.

## Fait
- Matières propres au lieu (10 textures `forgeron_*`).
- Le colosse assis (peau) : maquette v2, six remarques de relecture appliquées à la pose (bras hors des jambes, main d'entrée agrandie, main gauche sur le genou, grands blocs, visage ancien).
- Plan complet en données : `temple_colosse_plan.py` (47 salles sur trame, 21 lieux hors trame, 99 portes, chemin de l'histoire, points d'apparition), six plans cotés.
- Vocabulaire d'architecture : `temple_colosse_archi.py`.
- Murs, sols, toits et collisions tirés du plan : `temple_colosse_structure.py`.

## Étape 1 faite (27/12) : structure et marche
- Script d'assemblage `temple_colosse.py` (il manquait) ; escaliers bas <-> noble <-> citernes ; Porte du Tablier ouverte.
- Marche 71/71 points, 0 bord donnant sur le vide (`temple_colosse_controles.py`) ; quelques sauts de balcon à étage (voulus).
- 139 pièces, 5 000 poses. Vues `face` et `entree` bonnes.

## Étape 2 faite : silhouette lointaine
- `temple_colosse_loin.py` (60 000 triangles au plus, exportée en `temple_colosse_loin.glb`). Vue `loin_leger` validée.

## Étape 3 faite : mobilier et décor
- `temple_colosse_meubles.py` (gabarits), `temple_colosse_decor.py` (pose salle par salle et lieux du corps, lampes).
- 204 pièces, 7 102 poses, 23 660 MeshParts (budgets 240 et 32 000) ; marche 71/71, 0 vide après décor.
- Textures `forgeron_*` produites dans `art/export/batiments/textures/`.

## Étape 4 faite : lumière, contrôles, export
- Marche 71/71 ; 0 bord donnant sur le vide ; 0 volume retourné ; 204 pièces, 703 maillages uniques, 7 101 poses, 23 654 MeshParts, 10,9 M de triangles posés, 4 226 collisions, 337 lumières ; version lointaine 59 432 triangles.
- Assemblage relu par `verifier_assemblage.py` : 23 654 MeshParts comparés, écart maximal 0,009 stud, 0 erreur.
- Jamais essayé dans Studio.

## Limites connues
- Sauts possibles de plus de 28 studs (balcons de la forge, chambres du puits, escaliers des citernes) : aucun ne mène au vide.
- Peau du géant : 9 787 triangles étaient à l'envers là où la pierre est ébréchée ; remis à l'endroit par `temple_colosse_sens.py`. Le noyau de métal qui cachait la Salle du Regard est retiré. Il reste de petites ébréchures sombres autour des yeux et deux petits triangles noirs au plafond.
- Portes et grilles fixes, ouvertes. Énigmes, scènes, herses : à scripter, rien n'est animé.

## Fiche d'intégration (session Studio)
Dossier `nouveautés à intégrer/batiments/temple_colosse/`, repère Roblox, origine au centre, sol de la jungle à y = 0, façade vers +Z. Emprise 2 400 x 2 400 studs.
1. Importer (3D Importer) les 8 fichiers `kit_*.glb` (colosse, corps, decor, dehors, jungle, mobilier, murs, structure), en gardant les cubes REPERE.
2. Importer `plan_temple_colosse.rbxmx` dans ServerStorage, puis `require(game.ServerStorage.Plan_temple_colosse.Assembleur).construire({ position = ..., creuser = true })` (voir `docs/batiments/RECONSTRUCTION.md`). `creuser` vide le terrain sous les citernes (jusqu'à y = -84), **sans retour** : enregistre avant, et seulement avec l'accord du créateur.
3. Secteurs A1 à C3 (les plus lourds : B3 5 492 MeshParts, A3 3 289). `StreamingEnabled` obligatoire.
4. Matières : envoyer `nouveautés à intégrer/batiments/textures/forgeron_*` (10 jeux) et créer les MaterialVariant `RF_forgeron_*` ; les autres (`pierre_lisse`, `pierre_sombre`, `metal_martele`, `feuillage`, `ecorce`, `bois`, `tissu_damas`, `gazon`, `papier`, `ivoire`) sont celles des autres bâtiments.
5. Loin : `temple_colosse_loin.glb` (mêmes coordonnées) pour le continent, à retirer quand le bâtiment complet est chargé.
6. `donnees.json` : `lieux` (71 points accessibles), `apparitions` (lieu, monstre, position), `portes` (89).
7. Réglages de départ : `Lighting.Technology = Future`, `ClockTime = 14`, `Ambient = (90, 96, 84)`, `OutdoorAmbient = (130, 140, 130)`, ombres désactivées sur les lumières ponctuelles.

Histoire et usage des salles : `art/blender/batiments/temple_colosse_plan.py` (nom, usage H/C/D/P, texte de chaque salle) et les plans cotés.

## Comment reprendre
`sh tools/blender/file4.sh art/blender/batiments/temple_colosse.py -- --rapide --budget` (marche, chutes, faces, budget), `--rendu face,loin,entree,...` (VUES, 2 à 4 min par vue), `--final` (marche et export). Textures : `python3 art/blender/batiments/temple_colosse_textures.py`.
