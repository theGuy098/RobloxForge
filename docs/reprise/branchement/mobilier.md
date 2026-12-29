# Branchement : meubles des services

Aucun code ni drapeau neuf ici : ce sont des modèles. Fichiers dans `art/export/carte/<dossier>/`, réglages dans chaque `manifeste.json`. Échelle 1 partout. Positions : `ServicesVilleData` (villes, tour, cellules), `PostesValDAubeData`, `CuisineData.places`.

| Service | Modèle | Étiquette du repère | Position |
|---|---|---|---|
| Coffre de ville | `mobilier_services/coffre_de_ville` | `CoffreVille` | `villes.*.coffre` |
| Marché | `mobilier_services/comptoir_marche` | `MarcheVille` | à 10 studs à côté du coffre (voir 3) |
| Passeur | `mobilier_services/poste_passeur` | `Passeur` | `villes.*.passeur` |
| Poste de garde | `mobilier_services/guerite_garde` | `PosteDeGarde` | `villes.*.poste` ; dehors, près de la porte s'il y a déjà un bâtiment |
| Tableau des primes | `mobilier_services/tableau_primes` | `TableauDesPrimes` | `tour.tableau` |
| Guichet de guilde | `mobilier_services/guichet_guilde` | `GuichetGuilde` | `tour.guichet` |
| Tableau des contrats | `mobilier_ville/panneau_affichage` | aucune trouvée dans le code | à côté du guichet, à choisir |
| Cellules | `mobilier_services/cellule_prison` | `CellulePrison` (la pièce porte le nom de la cellule) | `cellules`, tant que la cathédrale n'est pas posée : elle a ses propres cellules |
| Sortie d'égout | `mobilier_services/grille_egout` | `SortieEgout` | `sortie`, dos à un mur ou un talus |
| Enclume | `mobilier_services/enclume_forge` | `Forge` | forges sans intérieur. Val d'Aube : rien à poser, déjà dans `forge_haldren_atelier` |
| Foyer, bac de trempe, meule | `foyer_forge`, `bac_trempe`, `meule_aiguiser` (même dossier) | aucune (décor des gestes) | en arc à 7 ou 9 studs de l'enclume |
| Établi | `mobilier_services/etabli_artisan` | `Workstation` | ateliers sans intérieur. Val d'Aube : déjà dans la forge |
| Marmite, foyer de la halle | `meubles_villes/foyer_marmite` | `FeuCuisine` + attribut `StationId` | `places` : `marmite`, `foyer_halle` |
| Table du village | `val_daube_village/table_fete` | `TableRepas` + attribut `TableId` | `places.table_du_village` |
| Boutique, livres, âtre du Val d'Aube | rien à poser : comptoir et âtre dans `auberge_lueur_salle`, halle avec ses étals | `PotionShop`, `ClassShop`, `FeuDeRepos` | `PostesValDAubeData` |

## Comment poser
1. **Garder les repères invisibles et leurs étiquettes** : poser le meuble autour, sans l'étiqueter. Étiqueter le meuble ferait sauter le repère (`dejaPose`, 300 studs), et le guichet de guilde perdrait son invite, créée seulement avec le repère.
2. **Poser le meuble après son repère**, à `repere.Position - (0, 1, 0)`. Posé avant, il fausserait la recherche du sol (`SafeTeleport.find`) : le repère peut se décaler ou monter sur le toit. Endroit naturel : fin de la boucle de `ServicesVilleService.start` et de `MarketService.placeCounters`, derrière un drapeau éteint.
3. **Marché** : l'écart actuel `marche.dx = 6` fait entrer le comptoir (9,4 de large) dans le coffre (8). Prendre 10 studs vers la droite du coffre une fois tourné, pas toujours vers x.
4. **Orientation** : l'avant du GLB est +Z. Vers le centre de la ville (`CarteNoms.villes`) : `CFrame.new(p) * CFrame.Angles(0, math.atan2(cx - p.X, cz - p.Z), 0)`.
5. `teintes` : `chaud` pour Selvent, Cantelame, Brasillon ; `froid` pour Hautépine, Vigile-sur-Neige, Dernier-Feu ; `base` ailleurs. LOD1 au-delà d'environ 60 studs.
6. Collisions : boîtes du manifeste, maillages sans collision. `Glow` en Neon, `Water` en Glass (0,35).

## À regarder dans Studio
Aucun meuble dans un mur ou une rue (plusieurs positions sont notées « inventé »), invite accessible depuis l'avant, passage de 4 studs de la cellule, texte du jeu au point `affiche` des deux tableaux.

## Non testé
Tout ce qui se passe dans Roblox : import, collisions, invites, positions. Contrôles faits : faces (0 défaut) et règles Studio (0 erreur).
