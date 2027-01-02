# Chambre du joueur (drapeau `chambre`)

Nouveaux : `data/ChambreData`, `logic/Chambre`, `data/remotes/Chambre`, `data/textes/Chambre`, `services/ChambreService` et `ChambrePiece`, `ui/PlanDePose` (pose partagée avec l'étage), `ui/pages/ChambrePage`, `tests/Chambre.spec`, `tools/interface/scene_chambre` et `controler_chambre`. Touchés : `HouseData` (4e niveau), `HousePlan.spec` (3 niveaux attendus devenus 4), `EtagePiece` (`shell`), `EtagePage`, `CoffresService.setLocator`.

## Lignes pour le pilote
- `ServerConfig.features` : `chambre = false, -- chambre du joueur, à part ; ChambreData.placeId = 0 : sur le même serveur`
- `RemoteDefinitionsExtra` : `require("./remotes/Chambre") :: any,`
- `StringsExtra` : `Chambre = optional("Chambre", "chambre"),`
- `init.server`, après `etageGuilde` : `startFeature("chambre", "ChambreService", function() return require(script.services.ChambreService) end)`
- `Hud`, `PLACE_PAGES` : `{ flag = "chambre", name = "ChambrePage", load = function() return require(script.Parent.pages.ChambrePage) end },`
- Le PvP est déjà sûr à x > 50000.
- Agent `sauvegarde` (facultatif, le schéma accepte déjà le champ) : si `data.chambre` existe : table ; `carton` = table id -> entier 0..999 ; `style`, `jardin` = entiers ou absents.
- Seconde place seulement, `ServerConfig.profiles` (`storeName` DOIT être celui du jeu, sinon profil vide) :
```lua
chambre = { storeName = "PlayerData_v1", features = { "chambre", "coffres", "cuisine", "settingsScreen" },
	services = with({ "AntiCheatService", "ErrorTelemetryService" }, PLAYER_SERVICES),
	controllers = PLAYER_CONTROLLERS, menu = false, slimeIntro = false, oldWorld = false },
```
  Forge et ateliers dans la chambre : ajouter les drapeaux de ces pages au profil. Vérifier au premier essai que rien d'autre ne manque.

## Créer la seconde place (créateur, plus tard)
1. Dans Studio, ouvre le jeu, puis « Fichier », « Publier sur Roblox sous... », choisis TON jeu, puis « Ajouter comme nouveau lieu ».
2. Donne-moi le numéro (Place ID) de ce nouveau lieu. Envoie une capture.
3. C'est tout : nous le mettons dans `ChambreData.placeId`, et l'attribut `Profil` = `chambre` sur `ReplicatedStorage.Shared` du nouveau lieu.

Tant que `placeId = 0`, rien à créer.

## Valeurs inventées
4e niveau « Grande maison » (36×36, coffre 200, 9000 écus, 150 planches de cendre, 60 lingots de fer) ; porte devant l'auberge du Val d'Aube (-316, 72, 7112 : hauteur et place à vérifier) ; 40 meubles ; carton de départ (lit, coffre, table, établi) ; 4 couleurs ; jardin 3 herbes pâles par jour ; 24 plaques de trophées ; 100 chambres par serveur.

## Studio et limites
- Testé sous Lune avec des doubles : `Chambre`, `HousePlan`, `HouseFlow`, `Etage`, `Coffres`, `TextesEnDur` ; page contrôlée en fr et en, 0 faute (la plus petite taille : 640×360 ; dessin approché, pas une capture Studio).
- PAS prouvé : la pièce 3D, la porte, les invites, le coffre, le repas, l'établi ; `ReserveServer`, `TeleportAsync`, `TeleportInitFailed`, `MemoryStore`, l'attente du verrou ProfileStore entre les deux places. La téléportation ne marche pas dans Studio : essai sur le jeu publié (en privé), à deux.
- Démarrage complet avec le drapeau allumé non rejoué (le drapeau n'existe pas encore) : après branchement, `Essai.lance(profil, nil, { "chambre" })`.
- Les meubles utilisent les modèles `Models/Meubles` de la place : ils doivent exister aussi dans la seconde.
- Sur le plan d'une grande maison, le petit meuble en cours de pose est petit à l'écran : les flèches restent le plus sûr.
