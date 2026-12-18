# Maison personnelle, coffre et points d'intérêt supplémentaires

Périmètre : suggestions n° 69 (maison / atelier personnel) et n° 47 (points d'intérêt). Logique pure et données
uniquement : aucun service Roblox n'est écrit ici. Tout ce qui est décrit comme « intégration » reste à brancher
et à valider en Studio, car Roblox Studio n'est pas disponible pour ce travail. Les tests sont exécutés sous Lune.

## 1. Fichiers

| Fichier | Rôle |
|---|---|
| `src/shared/data/HouseData.lua` | Niveaux de maison, catégories et limites, catalogue de 33 meubles |
| `src/shared/logic/HousePlan.lua` | Pose, retrait, déplacement, validation, sérialisation d'un plan (pur) |
| `src/shared/logic/Storage.lua` | Coffre personnel : dépôt, retrait, transfert, piles, tri (pur) |
| `src/shared/data/PoiExtraData.lua` | 22 points d'intérêt supplémentaires, avec zone réelle |
| `src/shared/logic/PoiExtra.lua` | Placement déterministe par graine et contrôle de cohérence (pur) |
| `tests/HousePlan.spec.lua`, `tests/Storage.spec.lua`, `tests/PoiExtra.spec.lua` | 37, 20 et 18 tests |

## 2. Maison personnelle

Chaque joueur a une maison privée. Elle comporte trois niveaux. La maison de base fait **40 x 40 studs** ; les
deux agrandissements ajoutent de la place et de la capacité de coffre. Une cellule de la grille mesure
**2 studs** : la pièce de base compte donc 20 x 20 cellules.

| Niveau | Nom | Taille (cellules) | Taille (studs) | Coffre | Agrandissement |
|---|---|---|---|---|---|
| I | Cabane | 20 x 20 | 40 x 40 | 60 emplacements | - |
| II | Maison | 20 x 28 | 40 x 56 | 120 emplacements | 1 500 écus + 40 planche_cendre + 20 fer_brut |
| III | Manoir | 28 x 28 | 56 x 56 | 200 emplacements | 4 000 écus + 80 planche_cendre + 30 lingot_fer |

Interprétation retenue : « plan fixe 40 x 40 avec 3 tiers d'agrandissement » est lu comme trois niveaux (I, II,
III), alignés sur les trois capacités de coffre 60, 120 et 200. Si le créateur voulait quatre tailles, il faut
ajouter un niveau dans `HouseData.tiers` et une capacité correspondante.

### Plan (niveau I, exemple de disposition)

La porte est sur le mur du bas, en deux cellules (x 9 et 10). La cellule juste devant elle reste toujours
libre, et le seuil aussi : aucun meuble ne peut les recouvrir.

```
       +--------------------+   z=0  mur du fond
  z= 0  |.....AAA.......HH...|
  z= 1  |....................|
  z= 2  |....................|
  z= 3  |....................|
  z= 4  |..FFFF........CC....|
  z= 5  |..FFFF........CC....|
  z= 6  |....................|
  z= 7  |....................|
  z= 8  |........TTT.........|
  z= 9  |........TTT.........|
  z=10  |....................|
  z=11  |....................|
  z=12  |..LL................|
  z=13  |..LL................|
  z=14  |..LL................|
  z=15  |....................|
  z=16  |....................|
  z=17  |....................|
  z=18  |.........oo.........|
  z=19  |.........++.........|
       +--------------------+
                 ^ porte : seuil '+' (x 9-10, z 19), 'o' devant la porte (z 18) reste libre

Légende : F établi de forge (anchre) · C coffre (ancre) · L lit · T table · A rayonnage et H armoire (contre le mur)
```

Légende : F établi de forge (ancre) · C coffre (ancre) · L lit · T table · A rayonnage et H armoire (contre le mur).
`o` : cellules devant la porte, à garder libres. `+` : seuil.

## 3. Règles de pose

1. Le meuble tient entièrement dans la pièce.
2. Il ne recouvre ni un autre meuble, ni le seuil, ni la cellule devant la porte.
3. Un meuble `mur` (armoire, rayonnage, trophée…) doit toucher un bord de la pièce.
4. Chaque catégorie a une limite : atelier 4, stockage 6, armures et armes 8, repos 2, mobilier 12, décor 20,
   trophées 8. Leur somme vaut 60, la limite globale (`MAX_ITEMS`).
5. Les meubles `ancre` (établi de forge, coffre, grand coffre) doivent rester atteignables à pied depuis la porte.
   Le contrôle est un parcours en largeur : une cellule libre adjacente à l'ancre doit être atteinte depuis la
   porte. Un meuble qui couperait la pièce en deux est donc refusé.
6. Rotation : 0, 1, 2 ou 3 quarts de tour. Un quart de tour échange largeur et profondeur.
7. Chaque opération renvoie un nouveau plan. Le plan reçu n'est jamais modifié, donc une annulation côté
   client ne demande aucune copie supplémentaire.
8. `validate` rejoue les poses dans l'ordre. Comme retirer un meuble ne fait qu'ouvrir de la place, un plan
   valide reste valide à chaque étape de ce rejeu.

## 4. Sérialisation

`HousePlan.encode` produit un texte court : `niveau;index,x,z,rot;...`. L'index est la position du meuble dans
`HouseData.items`. Il faut donc **n'ajouter les meubles qu'à la fin de la liste**, jamais au milieu, sans quoi les
maisons sauvegardées pointent vers les mauvais meubles. `HousePlan.decode` re-valide le plan lu : un texte
falsifié (meuble sur la porte, index inconnu, niveau absurde) est refusé. Pour 60 meubles, la sérialisation
tient bien sous 2 Ko (le test le vérifie).

## 5. Catalogue (33 meubles)

Les coûts sont en écus et en matériaux réels de `MaterialData.lua` (les tests vérifient que chaque identifiant
existe). Dimensions en cellules, à la rotation 0.

| Identifiant | Nom | Catégorie | Taille | Placement | Écus | Matériaux |
|---|---|---|---|---|---|---|
| `forge_etabli` | Établi de forge | Atelier | 4×2 | sol (ancre) | 180 | 6 fer_brut, 4 planche_cendre |
| `forge_enclume` | Enclume | Atelier | 2×2 | sol | 150 | 4 lingot_fer |
| `forge_fourneau` | Fourneau | Atelier | 2×2 | mur | 220 | 8 fer_brut, 6 bois_cendre |
| `atelier_tannerie` | Bac de tannerie | Atelier | 2×3 | sol | 160 | 4 cuir_gris |
| `atelier_alchimie` | Table d'alchimie | Atelier | 3×2 | sol | 200 | 6 herbe_pale, 1 cristal_givre |
| `atelier_couture` | Table de couture | Atelier | 3×2 | sol | 140 | 6 fil_lin, 2 tissu_lin |
| `coffre` | Coffre personnel | Stockage | 2×2 | sol (ancre) | 90 | 6 bois_cendre |
| `coffre_grand` | Grand coffre | Stockage | 3×2 | sol (ancre) | 260 | 10 planche_cendre |
| `armoire` | Armoire | Stockage | 2×1 | mur | 110 | 6 planche_cendre |
| `tonneau` | Tonneau | Stockage | 1×1 | sol | 30 | 2 bois_cendre |
| `caisse` | Caisse | Stockage | 1×1 | sol | 25 | 1 bois_cendre |
| `rayonnage` | Rayonnage | Stockage | 3×1 | mur | 70 | 4 bois_cendre |
| `mannequin_armure` | Mannequin d'armure | Armures et armes | 1×1 | sol | 120 | 3 cuir_gris, 2 fer_brut |
| `etagere_armes` | Étagère d'armes | Armures et armes | 4×1 | mur | 150 | 3 lingot_fer |
| `ratelier` | Râtelier | Armures et armes | 3×1 | mur | 110 | 4 planche_cendre |
| `porte_bouclier` | Porte-bouclier | Armures et armes | 1×1 | mur | 60 | 2 planche_cendre |
| `lit` | Lit | Repos | 2×3 | sol | 200 | 6 tissu_lin, 4 fil_lin |
| `lit_baldaquin` | Lit à baldaquin | Repos | 3×3 | sol | 420 | 10 tissu_lin, 10 bois_cendre |
| `table` | Table | Mobilier | 3×2 | sol | 80 | 4 planche_cendre |
| `chaise` | Chaise | Mobilier | 1×1 | sol | 30 | 1 planche_cendre |
| `banc` | Banc | Mobilier | 3×1 | sol | 45 | 3 bois_cendre |
| `bibliotheque` | Bibliothèque | Mobilier | 3×1 | mur | 130 | 6 planche_cendre |
| `tapis` | Tapis tissé | Décor | 3×4 | sol | 60 | 3 tissu_lin |
| `tapis_fourrure` | Tapis de fourrure | Décor | 2×2 | sol | 95 | 4 cuir_tanne |
| `lampe` | Applique | Décor | 1×1 | mur | 40 | 1 braise_pure |
| `chandelier` | Chandelier | Décor | 1×1 | sol | 35 | 1 braise_pure |
| `plante` | Plante en pot | Décor | 1×1 | sol | 25 | 3 herbe_pale |
| `jardiniere` | Jardinière | Décor | 2×1 | sol | 45 | 5 herbe_pale |
| `vitrail` | Vitrail | Décor | 2×1 | mur | 180 | 2 cristal_givre |
| `horloge` | Horloge | Décor | 1×1 | mur | 140 | 3 planche_cendre |
| `trophee_boss` | Trophée de boss | Trophées | 2×1 | mur | 300 | 2 braise_pure, 1 cristal_givre |
| `trophee_monstre` | Tête de monstre | Trophées | 1×1 | mur | 90 | 3 cuir_gris |
| `blason` | Blason | Trophées | 1×1 | mur | 50 | 2 fer_brut |

Le trophée de boss est décrit comme gagné en combat. La condition de déblocage n'est pas codée dans ce module :
elle se branchera côté serveur, avec le système de boss.

## 6. Coffre personnel

- Capacité en **emplacements** selon le niveau de maison : 60, 120 ou 200. Un emplacement contient jusqu'à
  **99** objets identiques (`Storage.STACK_MAX`), donc 100 objets occupent deux emplacements.
- L'état est un seul objet plat, compatible avec `Transaction` : `sac:<objet>` et `coffre:<objet>`. Un transfert
  est une paire d'opérations (retrait d'un côté, ajout de l'autre) appliquée tout ou rien.
  `Storage.transferOps` renvoie ces opérations pour qu'un appelant les combine à d'autres (fabrication, achat).
- `Storage.deposit` (sac vers coffre) refuse si le nombre d'emplacements dépasserait la capacité.
  `Storage.withdraw` (coffre vers sac) n'a pas de limite, le sac n'étant pas plafonné dans ce module.
- `Storage.list` trie par rang fourni par l'appelant, puis par identifiant. L'ordre d'affichage ne change jamais
  la logique de stockage.
- Refus sûrs : montant nul, négatif ou fractionnaire, identifiant vide ou contenant `:`, magasin inconnu,
  capacité invalide. Chaque refus renvoie une raison et laisse l'état intact.
- Invariant de conservation : `Transaction.conserved` est vérifié sur 300 séquences aléatoires déterministes
  (graine fixe par séquence), avec le contrôle de capacité à chaque étape.

## 7. Points d'intérêt supplémentaires (suggestion 47)

`PoiExtraData` complète `PoiData` sans le modifier. Les identifiants des types de `PoiData` (`grotte`, `bosquet`,
`forteresse`, `ruines`) ne sont pas réutilisés : le type « ruines » devient `vestiges`. Chaque entrée a une zone
réelle, centrée sur le centre d'une région de `ContinentData.regions`, avec un niveau, une récompense et, pour les
sources, un soin en pourcentage des points de vie max.

Types : vestiges (2 gardes), camp de monstres (6 gardes), tour de guet, trésor caché (1 garde), énigme, autel,
source de soin.

| Identifiant | Type | Région | Niveau | Soin | Récompense |
|---|---|---|---|---|---|
| `vestiges_rives` | vestiges | rives | 5 | - | 60 écus + 3 fil_lin |
| `source_rives` | source | rives | 5 | 40 | 10 écus + 2 herbe_pale |
| `camp_champs` | camp | champs_de_sel | 9 | - | 120 écus + 4 fer_brut |
| `tour_champs` | tour | champs_de_sel | 8 | - | 80 écus + 2 cuir_gris |
| `enigme_sylve` | enigme | sylve_grise | 12 | - | 200 écus + 1 cristal_givre |
| `autel_sylve` | autel | sylve_grise | 12 | - | 150 écus + 1 braise_pure |
| `tresor_sylve` | tresor | sylve_grise | 11 | - | 260 écus + 4 tissu_lin |
| `camp_brume` | camp | brume_noire | 16 | - | 350 écus + 4 lingot_fer |
| `vestiges_brume` | vestiges | brume_noire | 15 | - | 280 écus + 4 planche_cendre |
| `source_brume` | source | brume_noire | 15 | 35 | 40 écus + 3 herbe_pale |
| `tour_col` | tour | col_noir | 18 | - | 420 écus + 6 fer_brut |
| `tresor_col` | tresor | col_noir | 19 | - | 500 écus + 2 braise_pure |
| `autel_col` | autel | col_noir | 20 | - | 450 écus + 2 cristal_givre |
| `vestiges_sable` | vestiges | sablerune | 22 | - | 600 écus + 4 cuir_tanne |
| `enigme_sable` | enigme | sablerune | 23 | - | 650 écus + 2 braise_pure |
| `camp_cendres` | camp | cendres_vives | 26 | - | 800 écus + 6 lingot_fer |
| `source_cendres` | source | cendres_vives | 25 | 30 | 80 écus + 3 farine_cendre |
| `tour_couronne` | tour | couronne_blanche | 30 | - | 900 écus + 3 cristal_givre |
| `enigme_couronne` | enigme | couronne_blanche | 31 | - | 1000 écus + 3 braise_pure |
| `tresor_couronne` | tresor | couronne_blanche | 32 | - | 1200 écus + 4 cristal_givre |
| `autel_antique` | autel | antique_couronne | 14 | - | 240 écus + 5 tissu_lin |
| `vestiges_antique` | vestiges | antique_couronne | 13 | - | 220 écus + 6 bois_cendre |

Placement : `PoiExtra.place(zone, seed, count, isBlocked)` renvoie des positions déterministes à l'intérieur de la
zone (rectangle `minX, maxX, minZ, maxZ`), espacées d'au moins `PoiExtraData.spacing` (160 studs). `isBlocked(x, z)`
est fourni par l'appelant pour écarter routes, villes, rampes et eau. Le module n'en connaît pas la géométrie.
La même graine et la même zone donnent toujours les mêmes positions. Le nombre demandé est plafonné à 50, et le
nombre d'essais est borné : une zone saturée rend moins de points sans boucler.

`PoiExtra.problems(poiKinds, regions)` liste les incohérences : identifiants en double ou en collision avec
`PoiData`, type ou région inconnus, zone décalée du centre de sa région, niveau ou récompense absurdes.

## 8. Intégration proposée (non branchée)

Aucun des fichiers suivants ne doit être modifié par ce travail. Ils sont décrits pour l'orchestrateur.

**Maison en instance privée.** Une maison est une instance privée par joueur. Le serveur de jeu la réserve avec
`TeleportService:ReserveServer(placeId)`, qui renvoie le code d'accès et l'identifiant du serveur privé. Le joueur
y est envoyé avec `TeleportService:TeleportToPrivateServer(placeId, accessCode, {player})`. Il faut stocker le
code d'accès avec les données du joueur, pour que la même maison soit rouverte la fois suivante. Cette partie
n'est pas testable sous Lune et reste à valider en Studio.

**Remotes proposés** (à déclarer dans `RemoteDefinitions.lua` par l'orchestrateur, à valider côté serveur) :

| Remote | Sens | Charge utile | Validation serveur |
|---|---|---|---|
| `HouseEnter` | client vers serveur | aucune | le joueur possède une maison ; réservation de serveur privé |
| `HousePlace` | client vers serveur | identifiant, cellule, rotation | `HousePlan.place` ; coût débité par `Transaction` |
| `HouseMove` | client vers serveur | indice, cellule, rotation | `HousePlan.move` |
| `HouseRemove` | client vers serveur | indice | `HousePlan.remove` |
| `StorageMove` | client vers serveur | sens, identifiant, quantité | `Storage.transferOps` puis `Transaction.apply` |
| `HouseState` | serveur vers client | texte de `HousePlan.encode` | aucune (lecture) |

**Points d'intérêt.** `PoiService` appellerait `PoiExtra.place` pour chaque entrée de `PoiExtraData.list`, avec
`isBlocked` fourni par `ChestPlan` (routes, villes) et le contrôle d'eau de `PoiService`. Les gardes et la
construction restent à faire avec `PoiBuilder`, comme pour les POI existants.

## 9. Limites et points à valider en Studio

- Aucun test n'a été fait en Studio. Les tests tournent sous Lune avec le chargeur de tests du dépôt.
- Le placement des meubles sur la grille ne tient pas compte de la hauteur du terrain ni de la géométrie réelle
  des modèles : l'empreinte est celle du catalogue.
- Les meubles « mur » vérifient seulement qu'ils touchent un bord, pas que leur dos est tourné vers ce bord.
  Pour l'affichage, il faudra choisir la rotation qui met le dos au mur.
- Le parcours d'accessibilité ne traite que la pièce de base. Un meuble ne peut pas se trouver à l'extérieur.
- Pas de contrôle de propriété ni de niveau requis pour les meubles : ce sont des règles de jeu à brancher.
- Les coûts sont provisoires et doivent être équilibrés avec `docs/economie.md` avant la mise en ligne.
