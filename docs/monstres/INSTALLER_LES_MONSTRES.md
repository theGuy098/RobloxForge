# Installer les monstres des fiches dans la place

Pour Studio. L'Atelier livre le modèle, la texture, les articulations, le style et les effets. **Les mouvements viennent de ton moteur** (`logic/monstres/Poses`) : pas d'animation à importer. Liste à jour : `docs/monstres/SUIVI_BESTIAIRE.md`.

## Fichiers
| Quoi | Où |
|---|---|
| Modèle, texture incluse | `art/export/bestiaire/<id>/<id>.glb` (et `<id>.png` à part) |
| Données pour ton installateur, tous les monstres prêts | `art/export/bestiaire/studio/rigs_bestiaire.lua`, `couleurs_bestiaire.lua`, `styles_bestiaire.lua`, `effets_bestiaire.lua` |
| Aperçus | `art/preview/bestiaire/<id>.png` et `<id>_poses.jpg` (le modèle dans tes poses, calculé hors de Roblox) |

Ces quatre fichiers sont refaits à chaque livraison : copie-les, ne les modifie pas.

## Installer, en reprenant `InstallateurRigsFiches.lua`
1. Envoie les GLB comme les 38 premiers et garde les numéros dans `rigs_bestiaire_assets.lua`.
2. Copie l'installateur et change cinq choses :
   - `ECHELLE = 1` : ces modèles sont déjà en studs ;
   - rôle du maillage : `"^Monstre_.-__(%w+)__([%w_]+)"`, car un rôle peut s'écrire `lueur_rose_c` ;
   - squelette : `rig.squelette` au lieu de `squelettes[rig.morphotype]`, car il contient les articulations propres au monstre (chapeau, liane, ailes d'un dragon à quatre pattes) ;
   - rôle `peau` : **garder `TextureID`** ; vérifier qu'il n'est pas vide, sinon mettre l'image `<id>.png` ;
   - `DoubleSided = true` sur les pièces `peau` : le contrôle de l'Atelier laisse passer de petits jours, 3 % au plus.
3. Ajoute l'entrée du catalogue (`taille` = `hauteur`), le style et les effets.
4. Vérifie avec `planche_debutant.luau` : pieds au sol, tête et bras attachés, 0 maillage libre.
5. Ajoute l'identifiant à `prets` dans `remplacements.lua` : les anciens monstres prennent alors le nouveau modèle.

Commence par trois monstres très différents : `lynx_mousseux` (quadrupède), `sylvain_ronceux` (bipède), `hibou_augure` (volant). Dis-nous ce qui cloche avant d'installer les autres.

## Animations faites à la main
Quelques monstres ont aussi un `animations.json` (colonne du suivi). C'est un plus, à lire plus tard si tu le veux : `apparition`, `colere` et `ultime` de `reine_mycelienne` et `dragon_coeur_racine` valent le coup. Sans elles, ces boss marchent avec ton moteur.

## Mieux fait dans Roblox Studio, une fois pour tous les monstres
| Quoi | Pourquoi | Comment |
|---|---|---|
| **Mort** | Tous tombent raides sur le flanc, membres en l'air, yeux allumés | Dans `poses/*.lua`, `mort` : genoux qui cèdent (0 à 0,4 s), chute (0,4 à 0,9 s), membres ramenés vers le corps, petit rebond, tête posée. Pièces `lueur*` : `Transparency` vers 1 en 0,8 s. Puis tout s'efface avec `death_<id>`. |
| **Oiseau mort** | Le `Volant` finit tête en bas | Limiter la rotation du corps à 90°, ailes ouvertes à plat. |
| **Serpents** | `Serpentiforme` ne bouge que d'un bloc | Onde de S1 à S7 : `ry = 0,35 × sin(2π(t − i/7))`, plus ample en course ; à l'attaque, S1 à S3 se redressent puis la tête part. |
| **Bras des flottants** | Ils suivent le corps sans bouger | `BrasG`, `BrasD` : balancement lent au repos, tendus vers la cible à l'attaque. |
| **Chapeaux, lianes, queues, capes** | Les articulations en plus restent fixes | Pour toute articulation absente du morphotype : suivre son parent avec 0,12 s de retard et 25 % d'amplitude. |
| **Compétences des boss** | Une pose générale manque de force | Garder ta pose, ajouter caméra qui tremble, zone au sol et les effets `special_` et `ultimate_`. |

La mort et les serpents d'abord : ils se voient le plus, et la Mer de Sable et les Basses-Fanges ont plusieurs serpents.
