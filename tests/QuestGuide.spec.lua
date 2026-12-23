--!nocheck
-- Fil conducteur : quête liée, repère de chaque type d'objectif, montée de niveau conseillée, et preuve que
-- l'intrigue de la place n'a plus d'impasse (récolte, zones de chasse, paliers de niveau).
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local QuestGuide = Loader.load("logic", "QuestGuide")
local QuestFlow = Loader.load("logic", "QuestFlow")
local QuestJournal = Loader.load("logic", "QuestJournal")
local LocalZones = Loader.load("logic", "LocalZones")
local MainQuestData = Loader.load("data", "MainQuestData")
local SideQuestData = Loader.load("data", "SideQuestData")
local SideQuests = Loader.load("logic", "SideQuests")
local WorldData = Loader.load("data", "WorldData")
local Camps = Loader.load("data", "monstres/camps_supplementaires")
local CreaturesRares = Loader.load("data", "monstres/creatures_rares")
local NpcData = Loader.load("data", "NpcData")

local logic = SideQuests.new(SideQuestData)
local texts = {
	kill = function(q)
		return "tuer " .. q.monsterLevel
	end,
	harvest = function(q)
		return "récolter " .. q.material
	end,
	message = function(q)
		return "message " .. q.target
	end,
	back = function(id)
		return "retour " .. id
	end,
	pickup = function(id)
		return "parler " .. id
	end,
	train = function(level)
		return "niveau " .. level
	end,
	titleKey = function()
		return nil
	end,
}
local lookup = {
	npc = function(id)
		return if string.find(id, "anse")
				or string.find(id, "breche")
				or string.find(id, "port")
			then { x = 1, z = #id }
			else nil
	end,
	harvest = function(material)
		if material == "fer_brut" then
			return { x = 300, z = -520 }
		elseif material == "bois_cendre" or material == "herbe_pale" then
			return { x = -200, z = 400 }
		end
		return nil
	end,
	forge = function()
		return { x = 9, z = 9 }
	end,
}
-- Camps de la place : les trois de départ, puis les sept supplémentaires.
local camps = {
	{
		key = "monster_gelatin",
		x = 230,
		z = 200,
		level = 1,
		zone = LocalZones.ofCamp("monster_gelatin"),
	},
	{ key = "monster_crab", x = 330, z = 640, level = 5, zone = LocalZones.ofCamp("monster_crab") },
	{
		key = "monster_wolf",
		x = -420,
		z = -330,
		level = 12,
		zone = LocalZones.ofCamp("monster_wolf"),
	},
}
for index, camp in Camps.camps do
	table.insert(camps, {
		key = "monster_" .. camp.species,
		x = index * 100,
		z = 0,
		level = camp.level,
		zone = LocalZones.ofCamp("monster_" .. camp.species),
		boss = camp.boss == true,
	})
end
-- Repaires des créatures rares : un camp `monster_<id>`, marqué « boss » comme le fait le relevé du monde
-- (QuestService.scanWorld : Boss ou Rare). Ils ne sont jamais des camps d'entraînement.
local lairs = {}
for index, rare in CreaturesRares.list do
	local camp = {
		key = CreaturesRares.nameKey(rare.id),
		x = 5000 + index * 10,
		z = 5000,
		level = rare.level,
		zone = LocalZones.ofCamp(CreaturesRares.nameKey(rare.id)),
		boss = true,
	}
	table.insert(lairs, camp)
end
local campsWithLairs = table.clone(camps)
for _, lair in lairs do
	table.insert(campsWithLairs, lair)
end
local function byId(list, id)
	for _, entry in list do
		if entry.id == id then
			return entry
		end
	end
	return nil
end

return function()
	describe("camp conseillé", function()
		it("choisit le plus haut niveau que le joueur peut affronter, jamais un boss", function()
			expect(QuestGuide.trainingCamp(camps, 1).level).to.equal(3)
			expect(QuestGuide.trainingCamp(camps, 12).level).to.equal(14)
			expect(QuestGuide.trainingCamp(camps, 60).boss).never.to.equal(true)
		end)
		it("respecte le niveau minimal d'une chasse, même trop haut", function()
			expect(QuestGuide.trainingCamp(camps, 1, 8).level).to.equal(8)
			expect(QuestGuide.trainingCamp({}, 1)).to.equal(nil)
		end)
	end)

	describe("quêtes secondaires dans le menu", function()
		local function entriesFor(state, materials)
			return QuestGuide.sideEntries(
				SideQuestData.quests,
				logic,
				state,
				3,
				materials or {},
				lookup,
				texts
			)
		end
		it("sépare proposées, en cours et prêtes à rendre", function()
			local list = entriesFor(
				{ active = { breche_fer_forge = 0, anse_crabes = 2 }, done = {} },
				{ fer_brut = 99 }
			)
			local iron = byId(list, "breche_fer_forge")
			expect(iron.status).to.equal("active")
			expect(iron.ready).to.equal(true)
			local crabs = byId(list, "anse_crabes")
			expect(crabs.status).to.equal("active")
			expect(crabs.count).to.equal(2)
			expect(byId(list, "anse_herbes_clemence").status).to.equal("available")
		end)
		it("ne montre pas une quête dont le donneur est absent du monde", function()
			expect(byId(entriesFor({ active = {}, done = {} }), "salines_route")).to.equal(nil)
		end)
		it("produit des lignes que le journal et l'envoi acceptent", function()
			local list =
				entriesFor({ active = { anse_crabes = 0 }, done = { breche_fer_forge = true } })
			local compact =
				QuestFlow.compactJournal(QuestJournal.new(list):entries(), "anse_crabes")
			expect(#compact.journal).to.equal(#list)
			expect(compact.trackedId).to.equal("anse_crabes")
			expect(byId(compact.journal, "anse_crabes").xp > 0).to.equal(true)
		end)
		it("mène au bon endroit selon l'état", function()
			local kill = SideQuestData.byId.anse_crabes
			expect(QuestGuide.sideTarget(kill, "available", 1, camps, lookup).x).to.equal(1)
			expect(QuestGuide.sideTarget(kill, "active", 1, camps, lookup).x).to.equal(100)
			local iron = SideQuestData.byId.breche_fer_forge
			expect(QuestGuide.sideTarget(iron, "active", 1, camps, lookup).x).to.equal(300)
			expect(QuestGuide.sideTarget(iron, "ready", 1, camps, lookup).x).to.equal(1)
		end)
	end)

	describe("quête liée", function()
		local list = {
			{ id = "m", source = "main", status = "active" },
			{ id = "s", source = "side", status = "active" },
			{ id = "d", source = "side", status = "done" },
		}
		it("suit le choix du joueur, sinon l'intrigue", function()
			expect(QuestGuide.linked(list, "s", "m").id).to.equal("s")
			expect(QuestGuide.linked(list, nil, "m").id).to.equal("m")
		end)
		it("revient à l'intrigue quand la quête choisie est finie ou inconnue", function()
			expect(QuestGuide.linked(list, "d", "m").id).to.equal("m")
			expect(QuestGuide.linked(list, "zzz", "m").id).to.equal("m")
		end)
		it("l'empreinte change quand une quête avance", function()
			local before = QuestGuide.signature({ { id = "a", status = "active", count = 1 } })
			expect(QuestGuide.signature({ { id = "a", status = "active", count = 2 } })).never.to.equal(
				before
			)
		end)
	end)

	describe("intrigue de la place, sans impasse", function()
		local data = MainQuestData.forWorld(false)
		it("chaque étape a un repère, et chaque palier de niveau devient un objectif", function()
			for _, quest in data.quests do
				for _, objective in quest.objectives do
					local target = QuestGuide.mainTarget(objective, quest.level, camps, lookup)
					if
						objective.type == "kill"
						or objective.type == "gather"
						or objective.type == "craft"
					then
						assert(target ~= nil, quest.id .. " sans repère : " .. objective.type)
					end
				end
				local state = {
					current = quest.id,
					index = 1,
					count = 0,
					done = {},
					level = math.max(1, quest.level - 1),
				}
				local entries = QuestGuide.openTraining(
					QuestFlow.journalEntries(state, { mainData = data }),
					quest.id,
					state.level,
					texts
				)
				expect(byId(entries, quest.id).status).to.equal("active")
				expect(QuestGuide.linked(entries, nil, quest.id).id).to.equal(quest.id)
			end
		end)
		it(
			"les chasses de zone ont un camp dont les monstres comptent, au niveau de la quête",
			function()
				for _, quest in data.quests do
					for _, objective in quest.objectives do
						if
							objective.type == "kill"
							and string.sub(objective.target, 1, 5) == "zone_"
						then
							local camp =
								QuestGuide.trainingCamp(camps, quest.level, nil, objective.target)
							assert(camp ~= nil, objective.target .. " sans camp")
							expect(LocalZones.ofCamp(camp.key)).to.equal(objective.target)
							expect(camp.level <= quest.level + 3).to.equal(true)
						elseif objective.type == "kill" then
							-- Un boss précis : le repère est son repaire, niveau compris.
							local lair = QuestGuide.lairOf(camps, objective.target)
							assert(lair ~= nil, objective.target .. " sans repaire")
							expect(lair.boss).to.equal(true)
							expect(lair.level <= quest.level).to.equal(true)
							local point =
								QuestGuide.mainTarget(objective, quest.level, camps, lookup)
							expect(point.x).to.equal(lair.x)
							expect(point.z).to.equal(lair.z)
						end
					end
				end
			end
		)
		it("chaque matériau demandé se récolte sur un gisement de la place", function()
			local found = {}
			for _, harvest in WorldData.harvest do
				found[harvest.material] = true
			end
			for _, quest in data.quests do
				for _, objective in quest.objectives do
					if objective.type == "gather" then
						expect(found[objective.target]).to.equal(true)
					end
				end
			end
		end)
	end)
	describe("avis de recherche : une créature nommée, un repère", function()
		local avis = {}
		for _, quest in SideQuestData.quests do
			if quest.hunt ~= nil then
				table.insert(avis, quest)
			end
		end

		it("la guilde en donne une série, une par créature rare, sans doublon", function()
			expect(#avis >= 8).to.equal(true)
			local seen = {}
			for _, quest in avis do
				expect(seen[quest.hunt]).to.equal(nil)
				seen[quest.hunt] = true
				expect(quest.giver).to.equal("anse_aux_mouettes_maitre_guilde")
				expect(CreaturesRares.byKey[CreaturesRares.nameKey(quest.hunt)] ~= nil).to.equal(
					true
				)
			end
		end)

		it(
			"chaque avis mène au repaire de sa créature, jamais à un camp d'entraînement",
			function()
				for _, quest in avis do
					local lair = QuestGuide.lairOf(campsWithLairs, quest.hunt)
					assert(lair ~= nil, quest.hunt .. " sans repaire")
					for _, status in { "active" } do
						local point = QuestGuide.sideTarget(
							quest,
							status,
							quest.level,
							campsWithLairs,
							lookup
						)
						expect(point.x).to.equal(lair.x)
						expect(point.z).to.equal(lair.z)
					end
					-- Au rendu, comme à la prise, c'est la guilde.
					expect(
						QuestGuide.sideTarget(quest, "ready", quest.level, campsWithLairs, lookup).x
					).to.equal(1)
					expect(
						QuestGuide.sideTarget(
							quest,
							"available",
							quest.level,
							campsWithLairs,
							lookup
						).x
					).to.equal(1)
				end
			end
		)

		it("une créature sans repaire posé ne donne aucun repère plutôt qu'un faux", function()
			local quest = SideQuestData.byId.avis_rongeur_gris_creme
			expect(QuestGuide.sideTarget(quest, "active", 2, camps, lookup)).to.equal(nil)
		end)

		it("l'avis suivant reste caché tant que le précédent n'est pas rendu", function()
			local first, second = avis[1], avis[2]
			expect(second.after).to.equal(first.id)
			local entries = QuestGuide.sideEntries(
				avis,
				logic,
				{ active = {}, done = {} },
				30,
				{},
				lookup,
				texts
			)
			expect(byId(entries, first.id) ~= nil).to.equal(true)
			expect(byId(entries, second.id)).to.equal(nil)
			entries = QuestGuide.sideEntries(
				avis,
				logic,
				{ active = {}, done = { [first.id] = true } },
				30,
				{},
				lookup,
				texts
			)
			expect(byId(entries, second.id).status).to.equal("available")
		end)
	end)

	describe("chaque quête secondaire de la place a un repère à chaque étape", function()
		local localNpc = function(id)
			local npc = NpcData.byId[id]
			if npc == nil then
				return nil
			end
			for _, place in NpcData.startPlaces do
				if place.id == npc.place then
					return { x = 1, z = #id }
				end
			end
			return nil
		end
		local placeLookup = {
			npc = localNpc,
			harvest = lookup.harvest,
			forge = lookup.forge,
		}
		it("proposée, en cours et à rendre", function()
			local checked = 0
			for _, quest in SideQuestData.quests do
				if
					localNpc(quest.giver) == nil
					or (quest.target ~= nil and localNpc(quest.target) == nil)
				then
					continue
				end
				checked += 1
				for _, status in { "available", "active", "ready" } do
					local point = QuestGuide.sideTarget(
						quest,
						status,
						quest.level,
						campsWithLairs,
						placeLookup
					)
					assert(point ~= nil, quest.id .. " sans repère (" .. status .. ")")
				end
			end
			-- Les douze quêtes d'origine, treize nouvelles, neuf avis.
			expect(checked >= 34).to.equal(true)
		end)
	end)
end
