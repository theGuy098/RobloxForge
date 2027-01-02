# mobilier_services : les meubles des services

Script `art/blender/carte/mobilier_services.py` (`--only a,b`, `--planche`, `--cases 0,3`). Exports `art/export/carte/mobilier_services/` : 13 modèles + LOD1, `manifeste.json`. Planche `art/preview/carte/mobilier_services.png` (personnage de 5 studs ; dernière case : complet devant, simplifié derrière).

## Repris sans rien refaire
| Service | Modèle existant |
|---|---|
| Tableau des contrats | `mobilier_ville/panneau_affichage` (1 280 triangles) |
| Marmite du village, foyers de cuisine | `meubles_villes/foyer_marmite` (808) ; `val_daube_village/etal_soupe` pour la halle |
| Table de repas | `val_daube_village/table_fete` |
| Forge, établi, comptoir et âtre du Val d'Aube | déjà dans `forge_haldren_atelier` et `auberge_lueur_salle` |
| Petit coffre d'intérieur | `meubles_villes/coffre_ferre` : trop petit pour se voir sur une place, d'où `coffre_de_ville` |

`premium/mobilier_premium` (`atelier_a`, `forge_a`, `panneau_quete_*`) : aplats sans texture et sans version simplifiée. Laissés en place, non repris ici.

## Fabriqués (triangles complet / LOD1)
| Modèle | Triangles | Ce qui le fait reconnaître |
|---|---|---|
| `coffre_de_ville` | 2 085 / 935 | coffre bombé sous abri, clé d'or |
| `comptoir_marche` | 2 367 / 1 059 | auvent vert et crème, grande balance d'or |
| `tableau_primes` | 1 246 / 559 | drap rouge, épées croisées, avis à silhouette |
| `guichet_guilde` | 1 952 / 878 | loge à arche, bannières bleues, écu à étoile |
| `poste_passeur` | 1 986 / 891 | mât à roue de chariot, lanterne, pesée des malles |
| `guerite_garde` | 1 607 / 723 | toit pointu, écu, hallebarde, cloche |
| `enclume_forge` | 715 / 316 | enclume sur billot, lame rouge |
| `foyer_forge` | 1 787 / 799 | braises, hotte, cheminée, soufflet |
| `meule_aiguiser` | 885 / 397 | roue de pierre, manivelle, épée |
| `bac_trempe` | 1 459 / 655 | cuve cerclée, lames plongées, râtelier |
| `etabli_artisan` | 1 965 / 863 | panneau d'outils, étau |
| `cellule_prison` | 2 675 / 1 202 | cage de pierre, grille ouverte, paillasse, blocs à casser |
| `grille_egout` | 1 205 / 532 | bouche voûtée, barreaux écartés |

## Pose
- Avant vers -Y (GLB : +Z), pivot au sol. `points`, `collisions`, `lumieres` au manifeste ; `teintes` : `base`, `chaud`, `froid`.
- `Glow` en Neon ; `Water` en Glass, transparence 0,35, sans collision.
- Aucun texte dans les modèles.

## Contrôles et limites
- `verifier_faces.py` : 0 objet au-dessus de 0,4 %. `controle_studio.py -- mobilier_services` : 0 erreur.
- Jamais vus dans Roblox Studio ; collisions non testées à la marche.
- La roue de la meule, le soufflet et la porte de cellule sont fondus dans leur modèle : pas d'animation.
- Teintes `chaud` et `froid` vues seulement de loin, sur les versions simplifiées.
