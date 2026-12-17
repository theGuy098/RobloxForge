--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local MainQuest = Loader.load("logic", "MainQuest")
local MainQuestData = Loader.load("data", "MainQuestData")
local NpcData = Loader.load("data", "NpcData")
local ContinentData = Loader.load("data", "ContinentData")
local Bestiary = Loader.load("data", "Bestiary")
local MaterialData = Loader.load("data", "MaterialData")

-- Catalogue réel : chaque identifiant du prologue doit exister dans les données du jeu.
local function realCatalog()
	local npcs, places, zones, materials = {}, {}, {}, {}
	for id in NpcData.byId do
		npcs[id] = true
	end
	for _, city in ContinentData.cities do
		places[city.id] = true
	end
	for _, zone in Bestiary.zones do
		zones[zone.id] = true
	end
	for _, material in MaterialData.materials do
		materials[material.id] = true
	end
	return { npcs = npcs, places = places, zones = zones, materials = materials }
end

-- Événements qui réalisent un objectif tel quel : sert à jouer le prologue de bout en bout.
local function eventsFor(objective)
	return {
		type = objective.type,
		target = objective.target,
		item = objective.item,
		amount = objective.count,
	}
end

local function quest(id, prev, level, objectives, extra)
	local q = {
		id = id,
		title = "Titre " .. id,
		level = level,
		prev = prev,
		giver = "anse_aux_mouettes_maitre_guilde",
		dialogue = { "Une réplique." },
		objectives = objectives,
		reward = { xp = 10, ecus = 5 },
	}
	for key, value in extra or {} do
		q[key] = value
	end
	return q
end

local function miniData(quests)
	return { quests = quests, firstId = quests[1].id }
end

local function hasKind(changes, kind)
	for _, change in changes do
		if change.kind == kind then
			return change
		end
	end
	return nil
end

return function()
	describe("données du prologue réelles", function()
		it("ne contient aucune erreur, catalogue du jeu compris", function()
			local errors = MainQuest.validate(MainQuestData, realCatalog())
			expect(#errors).to.equal(0)
		end)

		it("ne contient aucune erreur sans catalogue (cohérence interne)", function()
			expect(#MainQuest.validate(MainQuestData)).to.equal(0)
		end)

		it("compte huit quêtes, du port jusqu'à Auréval", function()
			expect(#MainQuestData.quests).to.equal(8)
			expect(MainQuestData.firstId).to.equal("prologue_port")
			expect(MainQuestData.quests[#MainQuestData.quests].id).to.equal("prologue_aureval")
		end)

		it("a des niveaux strictement croissants", function()
			local quests = MainQuestData.quests
			for i = 2, #quests do
				expect(quests[i].level > quests[i - 1].level).to.be.ok()
			end
		end)

		it("ne contient aucun identifiant inventé (aucun placeholder)", function()
			for _, q in MainQuestData.quests do
				expect(q.placeholder == true).to.equal(false)
			end
		end)

		it("ne donne au plus que trois répliques par quête", function()
			for _, q in MainQuestData.quests do
				expect(#q.dialogue >= 1 and #q.dialogue <= 3).to.be.ok()
			end
		end)
	end)

	describe("progression", function()
		it("démarre à la première quête, premier objectif, niveau 1", function()
			local state = MainQuest.newState()
			expect(state.current).to.equal("prologue_port")
			expect(state.index).to.equal(1)
			expect(state.level).to.equal(1)
			expect(state.count).to.equal(0)
		end)

		it("valide un objectif de parole au bon PNJ", function()
			local state = MainQuest.newState()
			local nextState, changes = MainQuest.advance(
				state,
				eventsFor({
					type = "talk",
					target = "anse_aux_mouettes_maitre_guilde",
				})
			)
			expect(hasKind(changes, "objectiveDone")).to.be.ok()
			expect(nextState.index).to.equal(2)
		end)

		it("ignore un événement qui vise un autre PNJ", function()
			local state = MainQuest.newState()
			local _, changes =
				MainQuest.advance(state, { type = "talk", target = "brechemoulin_donneur" })
			expect(#changes).to.equal(0)
		end)

		it("ignore une remise d'un autre objet que celui demandé", function()
			local data = miniData({
				quest("q1", nil, 1, {
					{
						type = "deliver",
						target = "brechemoulin_donneur",
						item = "fer_brut",
						count = 2,
						label = "Remettre",
					},
				}),
			})
			local state = MainQuest.newState(data)
			local _, changes = MainQuest.advance(
				state,
				{ type = "deliver", target = "brechemoulin_donneur", item = "bois_cendre" },
				data
			)
			expect(#changes).to.equal(0)
		end)

		it("cumule une quantité sur plusieurs événements", function()
			local data = miniData({
				quest(
					"q1",
					nil,
					1,
					{ { type = "gather", target = "fer_brut", count = 6, label = "Récolter" } }
				),
			})
			local s1, c1 = MainQuest.advance(
				MainQuest.newState(data),
				{ type = "gather", target = "fer_brut", amount = 4 },
				data
			)
			expect(c1[1].count).to.equal(4)
			expect(c1[1].required).to.equal(6)
			local s2, c2 =
				MainQuest.advance(s1, { type = "gather", target = "fer_brut", amount = 2 }, data)
			expect(hasKind(c2, "objectiveDone")).to.be.ok()
			expect(hasKind(c2, "questDone")).to.be.ok()
			expect(s2.done.q1).to.equal(true)
		end)

		it("borne la progression à la quantité requise", function()
			local data = miniData({
				quest(
					"q1",
					nil,
					1,
					{ { type = "kill", target = "zone_rives", count = 3, label = "Abattre" } }
				),
			})
			local _, changes = MainQuest.advance(
				MainQuest.newState(data),
				{ type = "kill", target = "zone_rives", amount = 10 },
				data
			)
			expect(changes[1].count).to.equal(3)
		end)

		it("démarre la quête suivante quand une quête est terminée", function()
			local state = MainQuest.newState()
			local s1 = MainQuest.advance(
				state,
				{ type = "talk", target = "anse_aux_mouettes_maitre_guilde" }
			)
			local s2, changes =
				MainQuest.advance(s1, { type = "talk", target = "anse_aux_mouettes_forgeron" })
			local done = hasKind(changes, "questDone")
			expect(done.questId).to.equal("prologue_port")
			expect(done.reward.materials.fil_lin).to.equal(2)
			expect(hasKind(changes, "questStarted").questId).to.equal("prologue_route")
			expect(s2.current).to.equal("prologue_route")
			expect(s2.done.prologue_port).to.equal(true)
		end)

		it("bloque un objectif tant que le niveau du joueur est insuffisant", function()
			local state = MainQuest.newState()
			-- Terminer le port amène sur la route de Brèchemoulin, de niveau 2.
			state = MainQuest.advance(
				state,
				{ type = "talk", target = "anse_aux_mouettes_maitre_guilde" }
			)
			state =
				MainQuest.advance(state, { type = "talk", target = "anse_aux_mouettes_forgeron" })
			local locked, changes =
				MainQuest.advance(state, { type = "reach", target = "brechemoulin" })
			expect(hasKind(changes, "locked").level).to.equal(2)
			expect(locked.count).to.equal(0)
			expect(locked.current).to.equal("prologue_route")
		end)

		it("débloque la progression après un événement de niveau", function()
			local state = MainQuest.newState()
			state = MainQuest.advance(
				state,
				{ type = "talk", target = "anse_aux_mouettes_maitre_guilde" }
			)
			state =
				MainQuest.advance(state, { type = "talk", target = "anse_aux_mouettes_forgeron" })
			local leveled, levelChanges = MainQuest.advance(state, { type = "level", level = 2 })
			expect(hasKind(levelChanges, "levelUp").level).to.equal(2)
			local after, changes =
				MainQuest.advance(leveled, { type = "reach", target = "brechemoulin" })
			expect(hasKind(changes, "questDone")).to.be.ok()
			expect(after.current).to.equal("prologue_fer")
		end)

		it("ignore un niveau qui ne fait pas monter le joueur", function()
			local state = MainQuest.newState()
			state = MainQuest.advance(state, { type = "level", level = 5 })
			local same, changes = MainQuest.advance(state, { type = "level", level = 3 })
			expect(#changes).to.equal(0)
			expect(same.level).to.equal(5)
		end)

		it("joue le prologue entier de bout en bout et termine la chaîne", function()
			local state = MainQuest.newState()
			state = MainQuest.advance(state, { type = "level", level = 30 })
			local sawChapterDone = 0
			local questDoneCount = 0
			for _, q in MainQuestData.quests do
				for _, objective in q.objectives do
					local nextState, changes = MainQuest.advance(state, eventsFor(objective))
					for _, change in changes do
						if change.kind == "chapterDone" then
							sawChapterDone += 1
						elseif change.kind == "questDone" then
							questDoneCount += 1
						end
					end
					state = nextState
				end
			end
			expect(questDoneCount).to.equal(8)
			expect(sawChapterDone).to.equal(1)
			expect(state.current).to.equal(nil)
			expect(MainQuest.current(state)).to.equal(nil)
			for _, q in MainQuestData.quests do
				expect(MainQuest.isDone(state, q.id)).to.equal(true)
			end
		end)

		it("ne modifie jamais l'état reçu", function()
			local state = MainQuest.newState()
			local before = state.index
			MainQuest.advance(state, { type = "talk", target = "anse_aux_mouettes_maitre_guilde" })
			expect(state.index).to.equal(before)
			expect(state.count).to.equal(0)
		end)

		it("ignore les événements inconnus, absents ou mal formés", function()
			local state = MainQuest.newState()
			local _, c1 = MainQuest.advance(
				state,
				{ type = "dance", target = "anse_aux_mouettes_maitre_guilde" }
			)
			local _, c2 = MainQuest.advance(state, nil :: any)
			expect(#c1).to.equal(0)
			expect(#c2).to.equal(0)
		end)

		it("ignore une quantité nulle, négative, fractionnaire ou non numérique", function()
			local state = MainQuest.newState()
			local event = { type = "talk", target = "anse_aux_mouettes_maitre_guilde" }
			for _, amount in { 0, -1, 1.5, "2" } do
				local _, changes = MainQuest.advance(
					state,
					{ type = event.type, target = event.target, amount = amount :: any }
				)
				expect(#changes).to.equal(0)
			end
		end)
	end)

	describe("état courant", function()
		it("décrit l'objectif en cours et sa progression", function()
			local data = miniData({
				quest(
					"q1",
					nil,
					1,
					{ { type = "gather", target = "fer_brut", count = 6, label = "Récolter" } }
				),
			})
			local state = MainQuest.advance(
				MainQuest.newState(data),
				{ type = "gather", target = "fer_brut", amount = 2 },
				data
			)
			local current = MainQuest.current(state, data)
			expect(current.questId).to.equal("q1")
			expect(current.count).to.equal(2)
			expect(current.required).to.equal(6)
			expect(current.objective.label).to.equal("Récolter")
		end)

		it("utilise un objectif sans quantité comme objectif unique", function()
			local objective = { type = "talk", target = "x", label = "Parler" }
			expect(MainQuest.required(objective)).to.equal(1)
		end)

		it("renvoie la quête par identifiant, nil si elle est absente", function()
			expect(MainQuest.find("prologue_lac").title).to.equal("Le lac et la route du plateau")
			expect(MainQuest.find("inconnue")).to.equal(nil)
		end)
	end)

	describe("validation des données", function()
		it("signale un chaînage avec cycle", function()
			local data = {
				firstId = "a",
				quests = {
					quest("a", nil, 1, {
						{
							type = "talk",
							target = "anse_aux_mouettes_maitre_guilde",
							label = "L",
						},
					}),
					quest("b", "c", 2, {
						{
							type = "talk",
							target = "anse_aux_mouettes_maitre_guilde",
							label = "L",
						},
					}),
					quest("c", "b", 3, {
						{
							type = "talk",
							target = "anse_aux_mouettes_maitre_guilde",
							label = "L",
						},
					}),
				},
			}
			expect(#MainQuest.validate(data) > 0).to.be.ok()
		end)

		it("signale un niveau qui ne croît pas", function()
			local data = miniData({
				quest(
					"a",
					nil,
					5,
					{ { type = "talk", target = "anse_aux_mouettes_maitre_guilde", label = "L" } }
				),
				quest(
					"b",
					"a",
					5,
					{ { type = "talk", target = "anse_aux_mouettes_maitre_guilde", label = "L" } }
				),
			})
			local errors = MainQuest.validate(data)
			expect(#errors > 0).to.be.ok()
		end)

		it("signale un précédent inconnu", function()
			local data = miniData({
				quest(
					"a",
					nil,
					1,
					{ { type = "talk", target = "anse_aux_mouettes_maitre_guilde", label = "L" } }
				),
				quest(
					"b",
					"fantome",
					2,
					{ { type = "talk", target = "anse_aux_mouettes_maitre_guilde", label = "L" } }
				),
			})
			expect(#MainQuest.validate(data) > 0).to.be.ok()
		end)

		it("signale un embranchement (deux suites à la même quête)", function()
			local objective =
				{ { type = "talk", target = "anse_aux_mouettes_maitre_guilde", label = "L" } }
			local data = miniData({
				quest("a", nil, 1, objective),
				quest("b", "a", 2, objective),
				quest("c", "a", 3, objective),
			})
			local errors = MainQuest.validate(data)
			local found = false
			for _, message in errors do
				if string.find(message, "embranchement", 1, true) then
					found = true
				end
			end
			expect(found).to.equal(true)
		end)

		it("signale un premier identifiant qui ne correspond pas à la chaîne", function()
			local data = miniData({
				quest(
					"a",
					nil,
					1,
					{ { type = "talk", target = "anse_aux_mouettes_maitre_guilde", label = "L" } }
				),
			})
			data.firstId = "autre"
			expect(#MainQuest.validate(data) > 0).to.be.ok()
		end)

		it("signale une cible qui n'existe pas dans le catalogue du jeu", function()
			local data = miniData({
				quest("a", nil, 1, { { type = "talk", target = "pnj_imaginaire", label = "L" } }),
			})
			expect(#MainQuest.validate(data, realCatalog()) > 0).to.be.ok()
		end)

		it("signale un objectif de type inconnu", function()
			local data = miniData({
				quest(
					"a",
					nil,
					1,
					{ { type = "danser", target = "anse_aux_mouettes_maitre_guilde", label = "L" } }
				),
			})
			expect(#MainQuest.validate(data) > 0).to.be.ok()
		end)

		it("exige un objet pour une remise, et refuse un objet ailleurs", function()
			local sansObjet = miniData({
				quest(
					"a",
					nil,
					1,
					{ { type = "deliver", target = "brechemoulin_donneur", label = "Remettre" } }
				),
			})
			local avecObjet = miniData({
				quest("a", nil, 1, {
					{
						type = "talk",
						target = "anse_aux_mouettes_maitre_guilde",
						item = "fer_brut",
						label = "L",
					},
				}),
			})
			expect(#MainQuest.validate(sansObjet) > 0).to.be.ok()
			expect(#MainQuest.validate(avecObjet) > 0).to.be.ok()
		end)

		it("exige entre une et trois répliques", function()
			local quatre = miniData({
				quest(
					"a",
					nil,
					1,
					{ { type = "talk", target = "anse_aux_mouettes_maitre_guilde", label = "L" } },
					{
						dialogue = { "un", "deux", "trois", "quatre" },
					}
				),
			})
			expect(#MainQuest.validate(quatre) > 0).to.be.ok()
		end)
	end)
end
