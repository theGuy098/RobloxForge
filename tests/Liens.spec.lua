--!nocheck
-- La matrice des liens (PD §22.3). Seuls les contrôles que les données actuelles permettent sont écrits ;
-- ceux qui attendent un autre chantier sont listés à la fin du fichier.
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local SystemLinks = Loader.load("data", "SystemLinks")
local RegionMap = Loader.load("data", "RegionMap")
local NpcData = Loader.load("data", "NpcData")
local MainQuestData = Loader.load("data", "MainQuestData")
local SideQuestData = Loader.load("data", "SideQuestData")
local Bestiary = Loader.load("data", "Bestiary")
local MaterialData = Loader.load("data", "MaterialData")
local Strings = Loader.load("data", "Strings")
local StringsEn = Loader.load("data", "StringsEn")
local StringsExtra = Loader.load("data", "StringsExtra")
local Locale = Loader.load("logic", "Locale")
local Monde = (require :: any)(
	if game ~= nil
		then game:GetService("ReplicatedStorage").Shared.data.textes.Monde
		else "../src/shared/data/textes/Monde"
)

-- Défaut connu : les douze matières de base de MaterialData n'ont pas de source. La liste ne doit que rétrécir.
local NO_SOURCE_YET = {
	fer_brut = true,
	lingot_fer = true,
	bois_cendre = true,
	planche_cendre = true,
	cuir_gris = true,
	fil_lin = true,
	braise_pure = true,
	cristal_givre = true,
	herbe_pale = true,
	farine_cendre = true,
	tissu_lin = true,
	cuir_tanne = true,
}

local function none(problems)
	assert(
		#problems == 0,
		`{#problems} : {table.concat(problems, ", ", 1, math.min(#problems, 20))}`
	)
end

-- Lieux, zones et créatures connus des données actuelles.
local function known()
	local places, zones = {}, {}
	for _, npc in NpcData.npcs do
		places[npc.place] = true
	end
	for _, zone in Bestiary.zones do
		zones[zone.id] = true
	end
	return places, zones
end

return function()
	describe("Liens", function()
		it(
			"règle 7 : chaque système a au moins trois liens, vers des systèmes qui existent",
			function()
				local ids, problems = {}, {}
				for _, system in SystemLinks.list do
					assert(ids[system.id] == nil, "doublon " .. system.id)
					ids[system.id] = {}
				end
				for _, system in SystemLinks.list do
					for _, list in { system.receives, system.gives } do
						for _, other in list do
							if ids[other] == nil then
								table.insert(problems, `{system.id} -> {other} inconnu`)
							elseif other ~= system.id then
								ids[system.id][other] = true
								ids[other][system.id] = true
							end
						end
					end
				end
				for id, links in ids do
					local count = 0
					for _ in links do
						count += 1
					end
					if count < 3 then
						table.insert(problems, `{id} : {count} liens`)
					end
				end
				none(problems)
			end
		)

		it("règle 8 : aucun texte d'interface ne manque dans une des deux langues", function()
			local problems = {}
			local function check(name, fr, en)
				for kind, list in Locale.verify(fr, en) do
					for _, key in list do
						table.insert(problems, `{name} {kind} {key}`)
					end
				end
			end
			for name, pack in StringsExtra.packs do
				check(name, pack.fr, pack.en)
			end
			check("Monde", Monde.fr, Monde.en)
			-- Textes d'origine : la table française ne se parcourt pas d'ici, on vérifie le sens anglais -> français.
			-- L'autre sens est couvert, pour l'interface, par tests/UiStringsCoverage.spec.lua.
			for key in StringsEn do
				if not Strings.has(key) then
					table.insert(problems, "StringsEn sans français " .. key)
				end
			end
			none(problems)
		end)

		it(
			"règle 6 : chaque quête vise un PNJ, un lieu, une zone ou une matière qui existe",
			function()
				local places, zones = known()
				local problems = {}
				local function need(ok, quest, what)
					if not ok then
						table.insert(problems, `{quest} -> {tostring(what)}`)
					end
				end
				for _, quest in MainQuestData.quests do
					need(NpcData.byId[quest.giver], quest.id, quest.giver)
					for _, objective in quest.objectives do
						local target = objective.target
						if objective.type == "talk" or objective.type == "deliver" then
							need(NpcData.byId[target], quest.id, target)
						elseif objective.type == "reach" then
							need(places[target], quest.id, target)
						elseif objective.type == "kill" then
							need(zones[target], quest.id, target)
						elseif objective.type == "gather" then
							need(MaterialData.byId[target], quest.id, target)
						end
						if objective.item ~= nil then
							need(MaterialData.byId[objective.item], quest.id, objective.item)
						end
					end
				end
				for _, quest in SideQuestData.quests do
					need(NpcData.byId[quest.giver], quest.id, quest.giver)
					if quest.target ~= nil then
						need(NpcData.byId[quest.target], quest.id, quest.target)
					end
					if quest.material ~= nil then
						need(MaterialData.byId[quest.material], quest.id, quest.material)
					end
				end
				none(problems)
			end
		)

		it("règle 3 (en partie) : chaque espèce a une zone, et un nom unique", function()
			local seen, problems = {}, {}
			for _, zone in Bestiary.zones do
				for _, species in zone.species do
					if seen[species.id] then
						table.insert(problems, species.id)
					end
					seen[species.id] = zone.id
				end
			end
			none(problems)
		end)

		it(
			"règle 2 (en partie) : chaque matière a une source, et celle d'une créature la nomme",
			function()
				local problems = {}
				for _, material in MaterialData.materials do
					local sourceless = (material.source == nil or material.source == "")
						and not NO_SOURCE_YET[material.id]
					local anonymous = material.source == "creature" and material.species == nil
					if sourceless or anonymous then
						table.insert(problems, material.id)
					end
				end
				none(problems)
			end
		)

		it("règle 1 (en partie) : chaque ville est dans une région connue", function()
			local regions = {}
			for _, region in RegionMap.regions do
				regions[region.id] = true
			end
			for _, town in RegionMap.towns do
				assert(regions[town.region], town.id)
			end
		end)
	end)
end

-- En attente d'autres chantiers :
--  1. artisanat, matière signature, maître, fête et lieu à voir de chacune des 14 villes (données des villes) ;
--  2. recette et acheteur de chaque matière active (liste des matières « actives » : refonte de l'artisanat) ;
--  3. repaire et matière utile de chaque espèce active (nouveau bestiaire sur les dix régions) ;
--  4. quête, horaire et secret d'ami des 40 grands rôles (FriendshipData) ;
--  5. chaque choix d'histoire relu plus tard (StoryService) ;
--  8. dialogues, quêtes, noms, succès et matières, encore en français seulement (PD §24.7).
