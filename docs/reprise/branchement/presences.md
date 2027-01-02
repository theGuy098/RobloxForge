# Présence des personnages d'histoire (drapeau `presenceRecit`, demande `story`)

Fichiers neufs : `src/shared/logic/PresenceRecit.lua`, `src/server/histoire/Presences.lua`, `src/server/services/PresenceRecitService.lua`, `src/client/controllers/PresenceRecitController.lua`, `src/shared/data/remotes/PresenceRecit.lua`, `src/shared/data/textes/PresenceRecit.lua`, `tests/PresenceRecit.spec.lua`. `StoryService` : rien à changer.

## Branchement
1. `ServerConfig.features` : `presenceRecit = false, -- personnages présents selon l'avancement de chaque joueur` ; `tests/FeatureFlags.spec.lua` : ajouter `"presenceRecit"` à la liste, compte + 1.
2. `RemoteDefinitionsExtra`, `builders` : `require("./remotes/PresenceRecit") :: any,`
3. `StringsExtra`, `packs` : `PresenceRecit = require("./textes/PresenceRecit"),`
4. `init.server.lua`, juste après le bloc `startFeature("story", …)` :
```lua
startFeature("presenceRecit", "PresenceRecitService", function()
	return require(script.services.PresenceRecitService)
end)
```
5. `init.client.lua`, à côté de `dialogue` :
```lua
startOptional("presenceRecit", "PresenceRecitController", function()
	return require(script.controllers.PresenceRecitController)
end)
```
6. `NpcService.lua` (essayé sur une copie : selene, stylua, types sans erreur). Sans ces lignes le service avertit et ne cache rien.
```diff
@@ -388,6 +388,25 @@
 -- raconter à ce joueur.
 local storyProvider: ((Player, string) -> any?)? = nil
 
+-- Présence propre à chaque joueur (PresenceRecitService) : nil = présent, false = absent, table = sa forge.
+local presenceRule: ((Player, string) -> any)? = nil
+local function presenceOf(player: Player, npcId: string): any
+	if presenceRule == nil then
+		return nil
+	end
+	return presenceRule(player, npcId)
+end
+
+local function presented(stand: any, result: any): any
+	if stand and result ~= nil then
+		result.name, result.job = stand.name, stand.job
+		result.text, result.textKey = stand.text, stand.textKey
+		result.choices, result.quests, result.tree = {}, {}, false
+		result.story, result.destinations = nil, nil
+	end
+	return result
+end
+
 local function view(
 	data: DataService.PlayerData,
 	npc: NpcData.Npc,
@@ -478,10 +497,14 @@
 	if not isNear(player, npc) then
 		return { ok = false, reason = "too_far" }
 	end
+	local stand = presenceOf(player, npc.id)
+	if stand == false then
+		return { ok = false, reason = "too_far" }
+	end
 	-- Chaque réplique rappelle NpcTalk : seule l'ouverture de la conversation compte comme un fait de jeu.
-	local opening = talking[player] ~= npc.id
+	local opening = stand == nil and talking[player] ~= npc.id
 	attend(player, npc)
-	local result = view(data, npc, nodeId, player)
+	local result = presented(stand, view(data, npc, nodeId, player))
 	if result == nil then
 		return { ok = false, reason = "unknown_node" }
 	end
@@ -497,6 +520,9 @@
 	if data == nil or npc == nil then
 		return nil
 	end
+	if presenceOf(player, npc.id) ~= nil then
+		return { ok = false, reason = "too_far" }
+	end
 	if not isNear(player, npc) then
 		return { ok = false, reason = "too_far" }
 	end
@@ -934,6 +960,14 @@
 		end
 		local data = DataService.get(player)
 		if data ~= nil and isNear(player, npc) then
+			local stand = presenceOf(player, npc.id)
+			if stand ~= nil then
+				if stand then
+					local shownView = view(data, npc, Dialogue.start, player)
+					RemoteService.push(player, "NpcOpen", presented(stand, shownView))
+				end
+				return
+			end
 			attend(player, npc)
 			-- Une scène d'histoire peut prendre la conversation ; sinon le panneau ordinaire.
 			local ok, taken = false, false
@@ -1147,7 +1181,7 @@
 -- Le joueur est-il assez près de ce PNJ pour lui parler (marchand : ouvrir sa boutique) ?
 function NpcService.isNearNpc(player: Player, npcId: string): boolean
 	local npc = NpcData.byId[npcId]
-	return npc ~= nil and isNear(player, npc)
+	return npc ~= nil and presenceOf(player, npcId) == nil and isNear(player, npc)
 end
 
 -- Remotes et suivi des quêtes de chasse.
@@ -1304,6 +1338,10 @@
 end
 
 -- Branche le récit de l'intrigue (appelé par QuestService au démarrage).
+function NpcService.setPresenceRule(rule: ((Player, string) -> any)?)
+	presenceRule = rule
+end
+
 function NpcService.setStoryProvider(provider: ((Player, string) -> any?)?)
 	storyProvider = provider
 end
```

## Règles (détail dans `Presences.lua`)
Haldren au Val : parti dès c6_01, l'invite devient « La forge » (on forge toujours). Atelier : absent avant c7_07, forge seule après sa mort (c7_09, objectif 3). Visiteur : c7_08. Nils : absent c6_04 à c6_07 (et c6_08 si convoi arrêté). Aubin : seulement si `cachette=dite`. Ronan : dès c2_08. Envoyé : c4_05 à c4_08. À relire par le créateur : départ de Haldren dès c6_01, retour de Nils après c6, départ de l'envoyé (déduits des textes).

## Studio
Deux joueurs à des chapitres différents devant la forge ; forger avec « La forge » ; bulles et voix d'un personnage caché ; apparition visible moins d'1 s à la création du corps.

## Non testé
Service et contrôleur (jamais tournés dans Roblox). `Chapitre2Recit` ne monte que les chapitres 2 et 3 : les règles c4 à c8 jouent quand le pilote assemble ces chapitres.
