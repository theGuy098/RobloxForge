# Meubles de ville (demande 25) : 24 pièces pour Auréval, Hautépine, Croquevase, Selvent, Cantelame et Feuillancre

Script : `art/blender/carte/meubles_villes.py`. Exports : `art/export/carte/meubles_villes/` (GLB, LOD1, `manifeste.json`). Planche : `art/preview/carte/meubles_villes.png`.

## Choix
Le dépôt n'avait pas de meuble d'intérieur isolé (mobilier existant : rue et plein air ; le reste est soudé aux intérieurs déjà modélisés). La liste vient des usages des six villes : boutiques, auberges, officine, yourtes, maisons sur l'eau et dans les arbres.

## Pièces (triangles complet / LOD1 ; une pièce = une matière)
| Meuble | Régions | Triangles | Pièces | Seconde teinte |
|---|---|---|---|---|
| `comptoir_bois` | toutes | 610 / 212 | Wood, Metal | clair |
| `etagere_taverne` | toutes | 2485 / 1117 | Wood, Metal, Clay, Glow | noyer |
| `etagere_marchandises` | toutes | 1496 / 647 | Wood, Cloth, Straw, Clay | peinte |
| `etagere_fioles` | croq, aure, feui | 2125 / 951 | Wood, Metal, Clay, Leaf | sombre |
| `armoire_chene` | aure, haut, croq | 736 / 258 | Wood, Metal | peinte |
| `vaisselier` | aure, haut, selv | 2457 / 1080 | Wood, Metal, Clay | clair |
| `lit_bois` | aure, croq | 546 / 245 | Wood, Cloth | vert |
| `lit_fourrures` | haut, selv | 683 / 304 | Wood, Cloth | gris |
| `couchage_feutre` | selv | 763 / 342 | Wood, Cloth | indigo |
| `banquette_coussins` | cant, selv | 894 / 399 | Wood, Cloth | turquoise |
| `hamac_liane` | feui | 899 / 402 | Wood, Leaf, Cloth | mousse |
| `lit_roseaux` | croq | 987 / 441 | Wood, Straw, Cloth | teint |
| `poele_fonte` | aure, haut, croq | 1190 / 528 | Stone, Metal, Glow | faience |
| `foyer_marmite` | selv, haut, cant | 808 / 360 | Stone, Wood, Glow, Metal | sombre |
| `coffre_ferre` | toutes | 494 / 180 | Wood, Metal | clair |
| `coffre_peint` | selv, cant | 546 / 242 | Wood, Cloth, Metal | safran |
| `table_ronde` | toutes | 859 / 330 | Wood, Metal | noire |
| `chaise_bois` | toutes | 447 / 196 | Wood, Straw | peinte |
| `table_basse_plateau` | cant, selv, feui | 1320 / 594 | Wood, Metal, Clay, Cloth | argent |
| `tapis_tisse` | aure, haut, croq, feui | 461 / 202 | Cloth | vert |
| `tapis_feutre` | selv, cant | 859 / 386 | Cloth | indigo |
| `vaisselle_table` | toutes | 1403 / 630 | Wood, Clay, Metal | emaillee |
| `jarres_provisions` | cant, selv, croq | 1192 / 521 | Clay, Wood, Cloth | sombre |
| `pupitre_ecriture` | aure, feui, cant | 744 / 326 | Wood, Paper, Metal, Glow | acajou |

## Pose
- Devant vers -Y, dos vers +Y (contre le mur) ; origine au milieu, base à z = 0, **sans socle**.
- `teintes` au manifeste : `base` et une seconde, une couleur par pièce. `Glow` en Neon.
- Points `assise_*`, `couchage`, `marchand` (derrière le comptoir) ; lumières sur `etagere_taverne`, `poele_fonte`, `foyer_marmite`, `pupitre_ecriture`.
- `vaisselle_table` : base = dessus de la table (table ronde : z = 3,2). `tapis_*` : sans collision.
- `poele_fonte` : tuyau jusqu'à 14, à couper ou traverser le toit. `hamac_liane` : sur chevalet, long de 11 (axe X).

## Contrôles et réserves
- `controle_studio.py -- meubles_villes` et `-- ouvrages` : 0 erreur ; `verifier_faces.py --sans-dessous --seuil 3` : 0 objet au-dessus.
- Pas d'essai de marche simulée (meubles isolés) ; collisions en boîtes simples. Rien n'a été essayé dans Roblox Studio.
- Les murs et planchers des trois pièces de la planche sont un décor de rendu, non exporté.
