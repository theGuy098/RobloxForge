# Branchement : factions des villes, dites « bannières » (drapeau `factionsVilles`, éteint)

Fichiers neufs : `data/FactionsVillesData`, `data/remotes/FactionsVilles`, `data/textes/FactionsVilles`,
`logic/FactionsVilles`, `services/FactionsVillesService`, `services/FactionsVillesPiece`, `client/ui/pages/BannierePage`,
`tests/FactionsVilles.spec`, `tools/interface/{scene,controler}_bannieres`.
Modifiés : `logic/DataSchema` (champ facultatif `factionOutbox`, dans `PENDING_FIELDS`), `tests/ProfilChampsNeufs`
(ce champ ajouté au profil complet). Guildes : `services/EtageService`, `data/EtageData`, `data/textes/Etage`.

## Lignes pour le pilote
- `ServerConfig.features` : `factionsVilles = false,`
- `RemoteDefinitionsExtra` : `require("./remotes/FactionsVilles") :: any,`
- `StringsExtra.packs` : `FactionsVilles = optional("FactionsVilles", "factionsVilles"),`
- `init.server.lua` : `startFeature("factionsVilles", "FactionsVillesService", function() return require(script.services.FactionsVillesService) end)`
- `Hud.lua`, `PLACE_PAGES` : `{ flag = "factionsVilles", name = "BannierePage", load = function() return require(script.Parent.pages.BannierePage) end },`
- `MenuEntries.lua`, facultatif (voir sa faction de partout) : `{ id = "bannieres", key = "banniere_menu", shortcut = "Unknown", feature = "factionsVilles" },`
- `GameEvents.emit`, juste après le bloc `reputation` :
```lua
	local bannieres = serviceNamed("FactionsVillesService", "receive", "factionsVilles")
	if bannieres ~= nil then
		local ok, err = pcall(bannieres.receive, player, eventName, payload)
		if not ok then
			warn("[GameEvents] bannière en erreur : " .. tostring(err))
		end
	end
```
- `logic/Pvp.zoneAt` traite déjà x > 50000 en zone sûre : rien à faire.

## Comment c'est gardé
Magasin `FactionsVilles` : `f/<ville>` (trésor, puissance, numéro du dernier don par donateur), `m/<joueur>`
(bannière, plafonds du jour, solde, mérite). Classement : OrderedDataStore `BanniereMerite`, une portée par ville.
Aucune liste de membres. Don : intention écrite dans le profil, puis envoi ; le numéro empêche de compter deux fois.
Guerres : non faites ; `f/<ville>` pourra recevoir leur champ.

## Guildes (point 6)
La limite de 60 étages ouverts par serveur est levée : au-delà, une rangée de plus (z + 200). Avant, la 61e guilde
recevait le message faux « étage illisible ». L'ascenseur dit « L'étage de ta guilde », « Coin des guildes ».

## Chiffres et noms inventés, à valider
Onze bannières (capitale, Val d'Aube, neuf villes ; pas les deux villages ni Dernier-Feu), noms, devises, visages,
couleurs. Niveaux (richesse / puissance) : 0, 5000/2000, 25000/10000, 100000/40000, 400000/150000. Matériau = 5
de richesse. Points : récolte 1 par unité, monstre 2, boss 30, quête 10, livraison 10, fabrication 3, arme 5 ;
plafond 200 par jour. Mérite de don : 1 par 10 écus ou par matériau, plafond 200. Rangs : 0, 100, 600, 2500,
Conseil = 5 premiers avec 2500. Avantage : solde du jour 5/10/15/20/30 écus (écus créés, pas pris au trésor).
Attente 7 jours après un départ, mérite perdu. Porte : repère du coffre de la ville, 8 studs à l'ouest.

## Tests
`--seulement FactionsVilles` (11 verts). Après branchement : `WiringStatic`, `RemotesCroises`, `RemotesAudit`,
`FeatureFlags`, `PagesStrings`, `HudMenuEntries`. Page : `lune run tools/interface/controler_bannieres 640x360 tout`.

## Non prouvé ou limité
- Rien vu dans Studio : portes (peuvent tomber dans un mur de halle), étage, vrai DataStore et OrderedDataStore.
- La page n'est dessinée que hors Roblox (polices approchées), en 640x360.
- Puissance d'une ville : perdue si le serveur meurt dans les 60 s, peut être comptée deux fois si la réponse du
  magasin se perd. Les écus et matériaux donnés, eux, ne le sont ni l'un ni l'autre.
- Le document d'une ville grossit d'environ 25 octets par donateur : limite vers 150 000 donateurs par ville.
- Le nouveau niveau se voit à la montée suivante. Les contrats entre joueurs ne donnent pas encore de points.
- Une arme ou un livre ne se donne pas : écus et matériaux seulement.
