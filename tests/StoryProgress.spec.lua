--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local StoryProgress = Loader.load("logic", "StoryProgress")
local StoryChapters = Loader.load("data", "StoryChapters")
local MainQuestData = Loader.load("data", "MainQuestData")
local NpcData = Loader.load("data", "NpcData")
local ContinentData = Loader.load("data", "ContinentData")
local Bestiary = Loader.load("data", "Bestiary")
local MaterialData = Loader.load("data", "MaterialData")
local AchievementData = Loader.load("data", "AchievementData")

-- Catalogue réel du jeu : chaque identifiant de l'intrigue doit exister dans ces ensembles.
local function realCatalog()
	local npcs, places, zones, materials, bosses, titles, mainQuests = {}, {}, {}, {}, {}, {}, {}
	for id in NpcData.byId do
		npcs[id] = true
	end
	for _, city in ContinentData.cities do
		places[city.id] = true
	end
	for _, zone in Bestiary.zones do
		zones[zone.id] = true
		for _, boss in zone.bosses or {} do
			bosses[boss.id] = zone.id
		end
	end
	for _, material in MaterialData.materials do
		materials[material.id] = true
	end
	for _, achievement in AchievementData.achievements do
		if achievement.title ~= nil then
			titles[achievement.title] = true
		end
	end
	for _, quest in MainQuestData.quests do
		mainQuests[quest.id] = true
	end
	return {
		npcs = npcs,
		places = places,
		zones = zones,
		materials = materials,
		bosses = bosses,
		titles = titles,
		mainQuests = mainQuests,
	}
end

-- Copie profonde, pour tester des données volontairement fausses sans toucher aux vraies.
local function deepCopy(value)
	if typeof(value) ~= "table" then
		return value
	end
	local copy = {}
	for key, item in value do
		copy[deepCopy(key)] = deepCopy(item)
	end
	return copy
end

local function questIndex(id)
	for index, quest in StoryChapters.quests do
		if quest.id == id then
			return index
		end
	end
	error("quête absente des données : " .. id)
end

-- Événement qui réalise un objectif tel quel.
local function eventsFor(objective)
	return {
		type = objective.type,
		target = objective.target,
		item = objective.item,
		amount = objective.count,
	}
end

-- Joue toute l'intrigue de bout en bout, niveau joueur au maximum.
local function playAll(progress)
	local changes = {}
	progress:advance({ type = "level", level = 200 })
	for _, quest in StoryChapters.quests do
		for _, objective in quest.objectives do
			for _, change in progress:advance(eventsFor(objective)) do
				table.insert(changes, change)
			end
		end
	end
	return changes
end

local function kinds(changes)
	local list = {}
	for _, change in changes do
		table.insert(list, change.kind)
	end
	return list
end

local function hasKind(changes, kind)
	return table.find(kinds(changes), kind) ~= nil
end

-- Données minimales pour les cas limites de `advance`.
local function miniData(objectives, extra)
	local data = {
		startAfter = "prologue_aureval",
		firstId = "ch1_q1",
		chapters = {
			{
				id = "ch1",
				title = "Titre",
				regionName = "Région",
				zone = "zone_brume_noire",
				levelMin = 1,
				levelMax = 10,
				boss = "mere_des_noyes",
				synopsis = { "a", "b", "c", "d", "e" },
				reveal = "r",
				epilogue = "e",
				reward = { xp = 1, ecus = 1, title = "titre_vainqueur_mere_des_noyes" },
			},
		},
		quests = {
			{
				id = "ch1_q1",
				chapter = "ch1",
				title = "Quête",
				level = 1,
				giver = "croquevase_habitant",
				dialogue = { "Une réplique." },
				objectives = objectives,
				reward = { xp = 10, ecus = 5 },
			},
		},
	}
	for key, value in extra or {} do
		data[key] = value
	end
	return data
end

return function()
	describe("données réelles", function()
		it("passent la validation structurelle", function()
			expect(#StoryProgress.validate(StoryChapters)).to.equal(0)
		end)

		it("passent la validation contre le catalogue réel du jeu", function()
			local errors = StoryProgress.validate(StoryChapters, realCatalog())
			expect(#errors).to.equal(0)
		end)

		it("contiennent six chapitres dans l'ordre des régions", function()
			local ids = {}
			for _, chapter in StoryChapters.chapters do
				table.insert(ids, chapter.id .. ":" .. chapter.regionName)
			end
			expect(#ids).to.equal(6)
			expect(ids[1]).to.equal("ch1:Brume-Noire")
			expect(ids[6]).to.equal("ch6:Antique Couronne")
		end)

		it("ont entre 8 et 12 quêtes par chapitre", function()
			local counts = {}
			for _, quest in StoryChapters.quests do
				counts[quest.chapter] = (counts[quest.chapter] or 0) + 1
			end
			for _, chapter in StoryChapters.chapters do
				expect(counts[chapter.id] >= 8).to.be.ok()
				expect(counts[chapter.id] <= 12).to.be.ok()
			end
		end)

		it("ont des identifiants de quête uniques et de la forme ch<N>_q<M>", function()
			local seen = {}
			for _, quest in StoryChapters.quests do
				expect(string.match(quest.id, "^ch%d+_q%d+$")).to.be.ok()
				expect(seen[quest.id]).to.never.be.ok()
				seen[quest.id] = true
			end
		end)

		it("se prolongent après la dernière quête du prologue", function()
			expect(StoryChapters.startAfter).to.equal("prologue_aureval")
			expect(MainQuestData.quests[#MainQuestData.quests].id).to.equal(
				StoryChapters.startAfter
			)
			expect(StoryChapters.firstId).to.equal("ch1_q1")
		end)

		it(
			"ont un boss final réel, dans la zone du chapitre, visé par sa dernière quête",
			function()
				local bosses = realCatalog().bosses
				for _, chapter in StoryChapters.chapters do
					expect(bosses[chapter.boss]).to.equal(chapter.zone)
					local last = nil
					for _, quest in StoryChapters.quests do
						if quest.chapter == chapter.id then
							last = quest
						end
					end
					local final = last.objectives[#last.objectives]
					expect(final.type).to.equal("kill")
					expect(final.target).to.equal(chapter.boss)
				end
			end
		)

		it("ont des plages de niveaux qui suivent les régions de la bible", function()
			local ranges = {}
			for _, chapter in StoryChapters.chapters do
				ranges[chapter.id] = { chapter.levelMin, chapter.levelMax }
			end
			expect(ranges.ch1[1]).to.equal(55)
			expect(ranges.ch1[2]).to.equal(80)
			expect(ranges.ch6[2]).to.equal(199)
		end)

		it("ont des répliques de 160 caractères au plus, en 1 à 3 lignes", function()
			for _, quest in StoryChapters.quests do
				expect(#quest.dialogue >= 1).to.be.ok()
				expect(#quest.dialogue <= 3).to.be.ok()
				for _, line in quest.dialogue do
					expect((utf8.len(line) or 999) <= 160).to.be.ok()
				end
			end
		end)

		it("ont des synopsis de 5 à 8 lignes et une révélation par chapitre", function()
			for _, chapter in StoryChapters.chapters do
				expect(#chapter.synopsis >= 5).to.be.ok()
				expect(#chapter.synopsis <= 8).to.be.ok()
				expect(#chapter.reveal > 0).to.be.ok()
				expect(#chapter.epilogue > 0).to.be.ok()
			end
		end)

		it("n'ont aucun écart de niveau supérieur à 8 entre quêtes consécutives", function()
			for index = 2, #StoryChapters.quests do
				local gap = StoryChapters.quests[index].level
					- StoryChapters.quests[index - 1].level
				expect(gap > 0).to.be.ok()
				expect(gap <= 8).to.be.ok()
			end
		end)

		it(
			"ne marquent placeholder que les quêtes dont le lieu ou le PNJ reste à créer",
			function()
				local placeholders = {}
				for _, quest in StoryChapters.quests do
					if quest.placeholder then
						table.insert(placeholders, quest.id)
					end
				end
				expect(#placeholders).to.equal(7)
				expect(table.find(placeholders, "ch1_q4") ~= nil).to.be.ok()
				expect(table.find(placeholders, "ch6_q3") ~= nil).to.be.ok()
			end
		)

		it("ont des titres de récompense qui existent dans AchievementData", function()
			local titles = realCatalog().titles
			for _, chapter in StoryChapters.chapters do
				expect(titles[chapter.reward.title]).to.equal(true)
			end
		end)

		it("se jouent de bout en bout jusqu'à l'épilogue", function()
			local progress = StoryProgress.new(StoryChapters)
			local changes = playAll(progress)
			expect(progress:isFinished()).to.equal(true)
			expect(progress:currentObjective()).to.equal(nil)
			expect(hasKind(changes, "storyDone")).to.equal(true)
		end)

		it("émettent six récompenses de chapitre et quarante-huit de quête", function()
			local progress = StoryProgress.new(StoryChapters)
			local changes = playAll(progress)
			local chapters, quests = 0, 0
			for _, kind in kinds(changes) do
				if kind == "chapterDone" then
					chapters += 1
				elseif kind == "questDone" then
					quests += 1
				end
			end
			expect(chapters).to.equal(6)
			expect(quests).to.equal(#StoryChapters.quests)
		end)
	end)

	describe("validation : cas négatifs", function()
		local catalog = realCatalog()

		it("signale un identifiant de quête en double", function()
			local data = deepCopy(StoryChapters)
			data.quests[2].id = "ch1_q1"
			expect(#StoryProgress.validate(data) > 0).to.be.ok()
		end)

		it("signale un précédent qui ne suit pas la chaîne", function()
			local data = deepCopy(StoryChapters)
			data.quests[3].prev = "ch1_q1"
			expect(#StoryProgress.validate(data) > 0).to.be.ok()
		end)

		it("signale un niveau qui ne croît pas", function()
			local data = deepCopy(StoryChapters)
			data.quests[4].level = data.quests[3].level
			local errors = StoryProgress.validate(data)
			expect(#errors > 0).to.be.ok()
		end)

		it("signale un écart de niveau de plus de 8", function()
			local data = deepCopy(StoryChapters)
			data.quests[2].level = data.quests[1].level + 9
			local errors = StoryProgress.validate(data)
			expect(#errors > 0).to.be.ok()
		end)

		it("signale une réplique de plus de 160 caractères", function()
			local data = deepCopy(StoryChapters)
			data.quests[1].dialogue = { string.rep("é", 161) }
			expect(#StoryProgress.validate(data, catalog) > 0).to.be.ok()
		end)

		it(
			"signale un PNJ inconnu hors placeholder, et accepte le même PNJ en placeholder",
			function()
				local data = deepCopy(StoryChapters)
				data.quests[1].giver = "pnj_inexistant"
				expect(#StoryProgress.validate(data, catalog) > 0).to.be.ok()
				data.quests[1].placeholder = true
				local errors = StoryProgress.validate(data, catalog)
				expect(#errors).to.equal(0)
			end
		)

		it("signale une zone de farm inconnue pour un objectif kill", function()
			local data = deepCopy(StoryChapters)
			data.quests[3].objectives[1].target = "zone_fantome"
			expect(#StoryProgress.validate(data, catalog) > 0).to.be.ok()
		end)

		it("signale un boss final qui n'est pas dans la zone du chapitre", function()
			local data = deepCopy(StoryChapters)
			data.chapters[1].boss = "meunier_fendu"
			expect(#StoryProgress.validate(data, catalog) > 0).to.be.ok()
		end)

		it("signale un chapitre trop court", function()
			local data = deepCopy(StoryChapters)
			local kept = {}
			for _, quest in data.quests do
				if quest.chapter ~= "ch6" or quest.id == "ch6_q8" then
					table.insert(kept, quest)
				end
			end
			data.quests = kept
			expect(#StoryProgress.validate(data, catalog) > 0).to.be.ok()
		end)

		it("signale un objet de remise absent du jeu", function()
			local data = deepCopy(StoryChapters)
			data.quests[questIndex("ch1_q2")].objectives[2].item = "objet_fantome"
			expect(#StoryProgress.validate(data, catalog) > 0).to.be.ok()
		end)

		it("signale un titre de récompense inconnu", function()
			local data = deepCopy(StoryChapters)
			data.chapters[2].reward.title = "titre_inexistant"
			expect(#StoryProgress.validate(data, catalog) > 0).to.be.ok()
		end)
	end)

	describe("advance", function()
		it("ignore les événements inconnus ou mal formés", function()
			local progress =
				StoryProgress.new(miniData({ { type = "talk", target = "a", label = "x" } }))
			expect(#progress:advance({ type = "inconnu" })).to.equal(0)
			expect(#progress:advance(nil)).to.equal(0)
			expect(#progress:advance("texte")).to.equal(0)
		end)

		it("relève le niveau une seule fois et ignore un niveau plus bas", function()
			local progress =
				StoryProgress.new(miniData({ { type = "talk", target = "a", label = "x" } }))
			local first = progress:advance({ type = "level", level = 12 })
			expect(first[1].kind).to.equal("levelUp")
			expect(#progress:advance({ type = "level", level = 5 })).to.equal(0)
			expect(#progress:advance({ type = "level", level = 0 / 0 })).to.equal(0)
		end)

		it("bloque une quête tant que le niveau n'est pas atteint", function()
			local data = miniData({ { type = "talk", target = "a", label = "x" } })
			data.quests[1].level = 5
			local progress = StoryProgress.new(data)
			local changes = progress:advance({ type = "talk", target = "a" })
			expect(changes[1].kind).to.equal("locked")
			expect(progress:currentObjective().count).to.equal(0)
		end)

		it("cumule la progression et plafonne au nombre requis", function()
			local data =
				miniData({ { type = "kill", target = "zone_brume_noire", count = 3, label = "x" } })
			local progress = StoryProgress.new(data)
			progress:advance({ type = "level", level = 9 })
			progress:advance({ type = "kill", target = "zone_brume_noire", amount = 2 })
			expect(progress:currentObjective().count).to.equal(2)
			local changes =
				progress:advance({ type = "kill", target = "zone_brume_noire", amount = 9 })
			expect(hasKind(changes, "objectiveDone")).to.equal(true)
			expect(hasKind(changes, "questDone")).to.equal(true)
		end)

		it("refuse une quantité nulle, négative ou non entière", function()
			local progress =
				StoryProgress.new(miniData({ { type = "talk", target = "a", label = "x" } }))
			progress:advance({ type = "level", level = 9 })
			expect(#progress:advance({ type = "talk", target = "a", amount = 0 })).to.equal(0)
			expect(#progress:advance({ type = "talk", target = "a", amount = -2 })).to.equal(0)
			expect(#progress:advance({ type = "talk", target = "a", amount = 1.5 })).to.equal(0)
		end)

		it("ignore une cible qui ne correspond pas à l'objectif", function()
			local progress =
				StoryProgress.new(miniData({ { type = "talk", target = "a", label = "x" } }))
			progress:advance({ type = "level", level = 9 })
			expect(#progress:advance({ type = "talk", target = "autre" })).to.equal(0)
			expect(#progress:advance({ type = "reach", target = "a" })).to.equal(0)
		end)

		it("exige le bon objet pour une remise", function()
			local data = miniData({
				{ type = "deliver", target = "a", item = "fer_brut", count = 2, label = "x" },
			})
			local progress = StoryProgress.new(data)
			progress:advance({ type = "level", level = 9 })
			expect(#progress:advance({
				type = "deliver",
				target = "a",
				item = "bois_cendre",
				amount = 2,
			})).to.equal(0)
			expect(hasKind(
				progress:advance({
					type = "deliver",
					target = "a",
					item = "fer_brut",
					amount = 2,
				}),
				"questDone"
			)).to.equal(true)
		end)

		it("émet questDone avec sa récompense, puis questStarted", function()
			local data = miniData({ { type = "talk", target = "a", label = "x" } })
			table.insert(data.quests, {
				id = "ch1_q2",
				chapter = "ch1",
				title = "Suite",
				level = 2,
				prev = "ch1_q1",
				giver = "a",
				dialogue = { "Suite." },
				objectives = { { type = "talk", target = "b", label = "y" } },
				reward = { xp = 1, ecus = 1 },
			})
			local progress = StoryProgress.new(data)
			progress:advance({ type = "level", level = 9 })
			local changes = progress:advance({ type = "talk", target = "a" })
			expect(table.concat(kinds(changes), ",")).to.equal(
				"progress,objectiveDone,questDone,questStarted"
			)
			expect(changes[3].reward.xp).to.equal(10)
			expect(changes[4].questId).to.equal("ch1_q2")
		end)

		it("émet chapterDone en fin de chapitre, puis storyDone avec l'épilogue", function()
			local progress =
				StoryProgress.new(miniData({ { type = "talk", target = "a", label = "x" } }))
			progress:advance({ type = "level", level = 9 })
			local changes = progress:advance({ type = "talk", target = "a" })
			expect(kinds(changes)[#changes]).to.equal("storyDone")
			expect(changes[#changes].text).to.equal("e")
			expect(hasKind(changes, "chapterDone")).to.equal(true)
		end)

		it("n'a plus d'effet une fois l'intrigue terminée", function()
			local progress =
				StoryProgress.new(miniData({ { type = "talk", target = "a", label = "x" } }))
			progress:advance({ type = "level", level = 9 })
			progress:advance({ type = "talk", target = "a" })
			expect(progress:isFinished()).to.equal(true)
			expect(#progress:advance({ type = "talk", target = "a" })).to.equal(0)
		end)

		it("ne modifie pas l'état avec un événement sans effet", function()
			local progress = StoryProgress.new(StoryChapters)
			local before = progress:serialize()
			progress:advance({ type = "talk", target = "personne_de_tel" })
			expect(progress:serialize()).to.equal(before)
		end)
	end)

	describe("état, sauvegarde et chapitres", function()
		it("démarre au premier objectif de la première quête", function()
			local current = StoryProgress.new(StoryChapters):currentObjective()
			expect(current.questId).to.equal("ch1_q1")
			expect(current.index).to.equal(1)
			expect(current.objective.type).to.equal("reach")
			expect(current.objective.target).to.equal("croquevase")
		end)

		it("ne déclare le premier chapitre actif qu'au départ", function()
			local status = StoryProgress.new(StoryChapters):chapterStatus()
			expect(status[1].status).to.equal("active")
			expect(status[2].status).to.equal("locked")
			expect(status[1].done).to.equal(0)
			expect(status[1].total).to.equal(8)
		end)

		it("marque un chapitre terminé une fois sa dernière quête accomplie", function()
			local progress = StoryProgress.new(StoryChapters)
			progress:advance({ type = "level", level = 200 })
			for index = 1, 8 do
				for _, objective in StoryChapters.quests[index].objectives do
					progress:advance(eventsFor(objective))
				end
			end
			local status = progress:chapterStatus()
			expect(status[1].status).to.equal("done")
			expect(status[2].status).to.equal("active")
			expect(status[1].done).to.equal(8)
		end)

		it("reprend exactement où elle s'était arrêtée après sérialisation", function()
			local progress = StoryProgress.new(StoryChapters)
			progress:advance({ type = "level", level = 200 })
			progress:advance({ type = "reach", target = "croquevase" })
			local saved = progress:serialize()
			local restored = StoryProgress.new(StoryChapters, saved)
			expect(restored:serialize()).to.equal(saved)
			expect(restored:currentObjective().questId).to.equal("ch1_q1")
			expect(restored:currentObjective().index).to.equal(2)
		end)

		it("tient en moins de 1 Ko, intrigue terminée et niveau maximal compris", function()
			local progress = StoryProgress.new(StoryChapters)
			playAll(progress)
			expect(#progress:serialize() < 1024).to.be.ok()
		end)

		it("repart du début sur une sauvegarde invalide, sans erreur", function()
			local bad = {
				"",
				"n'importe quoi",
				"v2|1|1|0|1",
				"v1|999|1|0|1",
				"v1|1|99|0|1",
				"v1|1|1|99|1",
				"v1|1|1|0|0",
				"v1|49|2|0|1",
				"v1|1|1|0",
			}
			for _, saved in bad do
				local current = StoryProgress.new(StoryChapters, saved):currentObjective()
				expect(current.questId).to.equal("ch1_q1")
			end
		end)

		it("reconnaît une intrigue terminée à la relecture", function()
			local progress = StoryProgress.new(StoryChapters)
			playAll(progress)
			local restored = StoryProgress.new(StoryChapters, progress:serialize())
			expect(restored:isFinished()).to.equal(true)
		end)
	end)
end
