--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local QuestFlow = Loader.load("logic", "QuestFlow")
local TutorialPlan = Loader.load("logic", "TutorialPlan")
local TutorialData = Loader.load("data", "TutorialData")

-- Horloge injectée : `clock.now` règle le temps présent des machines de tutoriel.
local function newProgress(saved: any?, level: number?)
	local clock = { now = 0 }
	local plan = TutorialPlan.new(TutorialData, saved, function()
		return clock.now
	end)
	return {
		plan = plan,
		mainQuest = QuestFlow.mainFromSaved(nil, level or 1),
	}, clock
end

-- Intrigue placée à un endroit précis du prologue, pour tester un objectif sans rejouer tout le chemin.
local function mainAt(current: string?, index: number, count: number, level: number): any
	return { current = current, index = index, count = count, done = {}, level = level }
end

local function withMain(progress: any, main: any): any
	return { plan = progress.plan, mainQuest = main }
end

local function containsMessage(messages: { string }, fragment: string): boolean
	for _, message in messages do
		if string.find(message, fragment, 1, true) ~= nil then
			return true
		end
	end
	return false
end

return function()
	describe("tutoriel relayé par QuestFlow", function()
		it("valide l'étape de déplacement et accorde sa récompense", function()
			local progress = newProgress()
			local outcome = QuestFlow.apply(progress, "moved", nil)
			expect(outcome.accepted).to.equal(true)
			expect(outcome.reward.xp).to.equal(20)
			expect(outcome.reward.ecus).to.equal(10)
			expect(containsMessage(outcome.messages, "Se déplacer")).to.equal(true)
		end)

		it("accepte un événement arrivé en avance sur l'ordre affiché", function()
			local progress = newProgress()
			local outcome = QuestFlow.apply(progress, "attacked", nil)
			expect(outcome.accepted).to.equal(true)
			expect(outcome.reward.xp).to.equal(30)
			expect(outcome.progress.plan:current().id).to.equal("deplacement")
		end)

		it("ne double jamais une récompense déjà accordée", function()
			local progress = newProgress()
			QuestFlow.apply(progress, "moved", nil)
			local again = QuestFlow.apply(progress, "moved", nil)
			expect(again.accepted).to.equal(true)
			expect(again.reward.xp).to.equal(0)
			expect(#again.messages).to.equal(0)
		end)

		it("exige la bonne cible pour parler au forgeron", function()
			local progress = newProgress()
			local wrong = QuestFlow.apply(progress, "npcTalked", { target = "autre_pnj" })
			expect(wrong.reward.xp).to.equal(0)
			local right = QuestFlow.apply(progress, "npcTalked", {
				target = "anse_aux_mouettes_forgeron",
			})
			expect(right.reward.xp).to.equal(50)
			expect(right.reward.consumables.potion_soin).to.equal(2)
		end)

		it("valide l'entrée dans Brèchemoulin par son événement de zone", function()
			local progress = newProgress()
			local outcome = QuestFlow.apply(progress, "zoneEntered:brechemoulin", nil)
			expect(outcome.reward.xp).to.equal(100)
			expect(outcome.reward.materials.fer_brut).to.equal(4)
		end)

		it("refuse un nom d'événement inconnu sans rien modifier", function()
			local progress = newProgress()
			local outcome = QuestFlow.apply(progress, "volDeDragon", nil)
			expect(outcome.accepted).to.equal(false)
			expect(outcome.reason).to.equal("unknown_event")
			expect(progress.plan:current().id).to.equal("deplacement")
		end)

		it("refuse une zone sans identifiant", function()
			local outcome = QuestFlow.apply(newProgress(), "zoneEntered:", nil)
			expect(outcome.accepted).to.equal(false)
			expect(outcome.reason).to.equal("unknown_event")
		end)

		it("refuse une charge utile mal formée", function()
			local progress = newProgress()
			expect(QuestFlow.apply(progress, "moved", "texte").reason).to.equal("invalid_payload")
			expect(QuestFlow.apply(progress, "npcTalked", { target = 42 }).reason).to.equal(
				"invalid_payload"
			)
			expect(QuestFlow.apply(progress, "moved", { target = "" }).reason).to.equal(
				"invalid_payload"
			)
		end)

		it("refuse le nom d'événement vide ou non textuel", function()
			local progress = newProgress()
			expect(QuestFlow.apply(progress, "", nil).reason).to.equal("unknown_event")
			expect(QuestFlow.apply(progress, 12, nil).reason).to.equal("unknown_event")
		end)

		it("un tutoriel passé n'accorde plus rien", function()
			local progress = newProgress()
			local skipped, _, message = QuestFlow.skip(progress.plan, "tutorial")
			expect(skipped).to.equal(true)
			expect(message).to.never.equal(nil)
			local outcome = QuestFlow.apply(progress, "moved", nil)
			expect(outcome.reward.xp).to.equal(0)
			expect(progress.plan:isSkipped()).to.equal(true)
		end)

		it("passer une étape est refusé tant que le délai n'est pas écoulé", function()
			local progress, clock = newProgress()
			clock.now = 10
			local ok, reason = QuestFlow.skip(progress.plan, "step")
			expect(ok).to.equal(false)
			expect(reason).to.equal("not_yet")
			expect(progress.plan:current().id).to.equal("deplacement")
		end)

		it("passer une étape après le délai la valide sans récompense", function()
			local progress, clock = newProgress()
			clock.now = 200
			local ok, reason, message = QuestFlow.skip(progress.plan, "step")
			expect(ok).to.equal(true)
			expect(reason).to.equal(nil)
			expect(message).to.never.equal(nil)
			expect(progress.plan:current().id).to.equal("camera")
		end)

		it("refuse un choix de passage inconnu", function()
			local ok, reason = QuestFlow.skip(newProgress().plan, "tout")
			expect(ok).to.equal(false)
			expect(reason).to.equal("invalid_choice")
		end)
	end)

	describe("intrigue du prologue relayée par QuestFlow", function()
		it("accomplit un objectif avec le bon PNJ et annonce l'objectif", function()
			local progress = newProgress()
			local outcome = QuestFlow.apply(
				withMain(progress, mainAt("prologue_port", 1, 0, 1)),
				"talk",
				{ target = "anse_aux_mouettes_maitre_guilde" }
			)
			expect(outcome.accepted).to.equal(true)
			expect(outcome.progress.mainQuest.index).to.equal(2)
			expect(containsMessage(outcome.messages, "Parler à Maître Halvard")).to.equal(true)
		end)

		it("termine la quête, donne sa récompense et lance la suivante", function()
			local progress = newProgress()
			local outcome = QuestFlow.apply(
				withMain(progress, mainAt("prologue_port", 2, 0, 1)),
				"talk",
				{ target = "anse_aux_mouettes_forgeron" }
			)
			local main = outcome.progress.mainQuest
			expect(outcome.reward.xp).to.equal(100)
			expect(outcome.reward.ecus).to.equal(50)
			expect(outcome.reward.materials.fil_lin).to.equal(2)
			expect(main.done.prologue_port).to.equal(true)
			expect(main.current).to.equal("prologue_route")
			expect(containsMessage(outcome.messages, "Nouvelle quête : La route de Brèchemoulin")).to.equal(
				true
			)
		end)

		it(
			"respecte l'ordre des objectifs : un objectif suivant ne progresse pas en avance",
			function()
				local progress = newProgress()
				local outcome = QuestFlow.apply(
					withMain(progress, mainAt("prologue_port", 1, 0, 1)),
					"talk",
					{ target = "anse_aux_mouettes_forgeron" }
				)
				expect(outcome.accepted).to.equal(true)
				expect(outcome.progress.mainQuest.index).to.equal(1)
				expect(outcome.progress.mainQuest.count).to.equal(0)
				expect(#outcome.messages).to.equal(0)
			end
		)

		it("bloque un objectif quand le niveau du joueur est trop bas", function()
			local progress = newProgress()
			local outcome = QuestFlow.apply(
				withMain(progress, mainAt("prologue_lingots", 2, 0, 3)),
				"kill",
				{ target = "zone_rives" }
			)
			expect(outcome.progress.mainQuest.count).to.equal(0)
			expect(#outcome.messages).to.equal(0)
		end)

		it("accumule les quantités partielles jusqu'à l'objectif", function()
			local progress = newProgress()
			local first = QuestFlow.apply(
				withMain(progress, mainAt("prologue_fer", 2, 0, 4)),
				"gather",
				{ target = "fer_brut", amount = 4 }
			)
			expect(first.progress.mainQuest.count).to.equal(4)
			expect(first.progress.mainQuest.index).to.equal(2)
			local second = QuestFlow.apply(first.progress, "gather", {
				target = "fer_brut",
				amount = 2,
			})
			expect(second.progress.mainQuest.index).to.equal(3)
			expect(second.progress.mainQuest.count).to.equal(0)
			expect(containsMessage(second.messages, "Objectif accompli")).to.equal(true)
		end)

		it("une remise exige le matériau attendu", function()
			local progress = newProgress()
			local wrong = QuestFlow.apply(
				withMain(progress, mainAt("prologue_fer", 3, 0, 4)),
				"deliver",
				{ target = "brechemoulin_depart_garde", item = "fil_lin", amount = 6 }
			)
			expect(wrong.progress.mainQuest.index).to.equal(3)
			expect(wrong.progress.mainQuest.count).to.equal(0)
		end)

		it("une remise complète termine la quête avec sa récompense", function()
			local progress = newProgress()
			local outcome = QuestFlow.apply(
				withMain(progress, mainAt("prologue_fer", 3, 0, 4)),
				"deliver",
				{ target = "brechemoulin_depart_garde", item = "fer_brut", amount = 6 }
			)
			expect(outcome.reward.xp).to.equal(260)
			expect(outcome.reward.ecus).to.equal(90)
			expect(outcome.progress.mainQuest.current).to.equal("prologue_lingots")
		end)

		it("refuse une quantité nulle, fractionnaire ou aberrante", function()
			local progress = newProgress()
			expect(QuestFlow.apply(progress, "gather", { target = "fer_brut", amount = 0 }).reason).to.equal(
				"invalid_payload"
			)
			expect(
				QuestFlow.apply(progress, "gather", { target = "fer_brut", amount = 2.5 }).reason
			).to.equal("invalid_payload")
			expect(
				QuestFlow.apply(progress, "gather", { target = "fer_brut", amount = 5000 }).reason
			).to.equal("invalid_payload")
		end)

		it("le niveau mémorisé ne baisse jamais", function()
			local progress = newProgress(nil, 3)
			local up = QuestFlow.apply(progress, "level", { level = 12 })
			expect(up.progress.mainQuest.level).to.equal(12)
			expect(containsMessage(up.messages, "Niveau")).to.equal(false)
			local down = QuestFlow.apply(up.progress, "level", { level = 5 })
			expect(down.progress.mainQuest.level).to.equal(12)
		end)

		it("le dernier objectif du prologue termine la chaîne et annonce la fin", function()
			local progress = newProgress()
			local outcome = QuestFlow.apply(
				withMain(progress, mainAt("prologue_aureval", 2, 0, 24)),
				"talk",
				{ target = "aureval_donneur" }
			)
			expect(outcome.progress.mainQuest.current).to.equal(nil)
			expect(outcome.reward.xp).to.equal(2400)
			expect(outcome.reward.materials.lingot_fer).to.equal(4)
			expect(containsMessage(outcome.messages, "Le prologue est terminé")).to.equal(true)
		end)

		it("ne modifie jamais l'état d'intrigue reçu", function()
			local progress = newProgress()
			local before = mainAt("prologue_port", 1, 0, 1)
			local outcome = QuestFlow.apply(
				withMain(progress, before),
				"talk",
				{ target = "anse_aux_mouettes_maitre_guilde" }
			)
			expect(before.index).to.equal(1)
			expect(outcome.progress.mainQuest.index).to.equal(2)
		end)

		it("un événement d'intrigue ne touche pas au tutoriel", function()
			local progress = newProgress()
			QuestFlow.apply(withMain(progress, mainAt("prologue_port", 1, 0, 1)), "talk", {
				target = "anse_aux_mouettes_maitre_guilde",
			})
			expect(progress.plan:current().id).to.equal("deplacement")
		end)
	end)

	describe("sauvegarde, journal et vue", function()
		it("un profil neuf démarre au premier objectif du prologue", function()
			local state = QuestFlow.mainFromSaved({ index = 0, count = 0, done = {} }, 1)
			expect(state.current).to.equal("prologue_port")
			expect(state.index).to.equal(1)
		end)

		it("l'aller-retour de sauvegarde conserve l'avancement", function()
			local state = mainAt("prologue_fer", 2, 3, 6)
			state.done = { prologue_port = true, prologue_route = true }
			local restored = QuestFlow.mainFromSaved(QuestFlow.mainToSaved(state), 6)
			expect(restored.current).to.equal("prologue_fer")
			expect(restored.index).to.equal(2)
			expect(restored.count).to.equal(3)
			expect(restored.done.prologue_route).to.equal(true)
			expect(restored.level).to.equal(6)
		end)

		it("une sauvegarde abîmée est réparée champ par champ", function()
			local state = QuestFlow.mainFromSaved({
				current = "prologue_route",
				index = 1,
				count = -4,
				done = { prologue_port = true, espion = "oui" },
			}, 0)
			expect(state.count).to.equal(0)
			expect(state.level).to.equal(1)
			expect(state.done.prologue_port).to.equal(true)
			expect(state.done.espion).to.equal(nil)
		end)

		it("le journal rend la quête active suivable et verrouille la suite", function()
			local main = mainAt("prologue_route", 1, 0, 2)
			main.done.prologue_port = true
			local entries = QuestFlow.journalEntries(main)
			local byId = {}
			for _, entry in entries do
				byId[entry.id] = entry
			end
			expect(byId.prologue_port.status).to.equal("done")
			expect(byId.prologue_route.status).to.equal("active")
			expect(byId.prologue_route.label).to.equal("Gagner Brèchemoulin, la cité de forge")
			expect(byId.prologue_fer.status).to.equal("locked")
		end)

		it("la vue donne l'étape du tutoriel et l'objectif de quête", function()
			local progress = newProgress()
			local view = QuestFlow.view(
				withMain(progress, mainAt("prologue_port", 1, 0, 1)),
				"Le port : Parler à Maître Halvard"
			)
			expect(view.tutorial.step.id).to.equal("deplacement")
			expect(view.tutorial.finished).to.equal(false)
			expect(view.quest.questId).to.equal("prologue_port")
			expect(view.quest.required).to.equal(1)
			expect(view.tracked).to.equal("Le port : Parler à Maître Halvard")
		end)

		it("la vue d'un tutoriel passé indique la fin et ne donne plus d'étape", function()
			local progress = newProgress()
			QuestFlow.skip(progress.plan, "tutorial")
			local view = QuestFlow.view(progress, nil)
			expect(view.tutorial.skipped).to.equal(true)
			expect(view.tutorial.finished).to.equal(true)
			expect(view.tutorial.step).to.equal(nil)
		end)
	end)

	describe("journal complet et progression des succès envoyés au client", function()
		-- Enregistrement de journal tel que QuestJournal:entries() le renvoie (champs internes compris).
		local function entry(id: string, overrides: { [string]: any }?): any
			local record: { [string]: any } = {
				id = id,
				source = "main",
				title = "Quête " .. id,
				level = 1,
				status = "available",
				lastReset = 123,
			}
			for key, value in overrides or {} do
				record[key] = value
			end
			return record
		end

		local function row(id: string, overrides: { [string]: any }?): any
			local record: { [string]: any } = {
				id = id,
				current = 2,
				target = 5,
				obtained = false,
			}
			for key, value in overrides or {} do
				record[key] = value
			end
			return record
		end

		it("le journal compact ne garde que les champs utiles, sans champs internes", function()
			local result = QuestFlow.compactJournal({
				entry("prologue_port", { label = "Parler à Halvard", count = 0, required = 1 }),
			}, nil)
			local compact = result.journal[1]
			expect(compact.id).to.equal("prologue_port")
			expect(compact.label).to.equal("Parler à Halvard")
			expect(compact.count).to.equal(0)
			expect(compact.required).to.equal(1)
			expect(compact.lastReset).to.equal(nil)
		end)

		it("une quête sans identifiant, sans titre ou au statut inconnu est écartée", function()
			local result = QuestFlow.compactJournal({
				entry("", {}),
				entry("sans_titre", { title = "" }),
				entry("statut_bizarre", { status = "gagnee" }),
				entry("source_bizarre", { source = "mystere" }),
				entry("valide"),
			}, nil)
			expect(#result.journal).to.equal(1)
			expect(result.journal[1].id).to.equal("valide")
		end)

		it("le journal est borné à 50 quêtes, dans l'ordre reçu", function()
			local entries = {}
			for i = 1, 80 do
				table.insert(entries, entry("quete_" .. i))
			end
			local result = QuestFlow.compactJournal(entries, nil)
			expect(#result.journal).to.equal(50)
			expect(result.journal[50].id).to.equal("quete_50")
		end)

		it("un titre trop long est tronqué à 80 caractères sans couper un accent", function()
			local title = string.rep("é", 100)
			local result = QuestFlow.compactJournal({ entry("longue", { title = title }) }, nil)
			expect(utf8.len(result.journal[1].title)).to.equal(80)
			expect(result.journal[1].title).to.equal(string.rep("é", 80))
		end)

		it(
			"une chaîne UTF-8 invalide fait écarter la quête au lieu d'être transmise",
			function()
				local result = QuestFlow.compactJournal({
					entry("titre_casse", { title = "\255\254" }),
				}, nil)
				expect(#result.journal).to.equal(0)
			end
		)

		it(
			"un niveau, un compteur ou une période aberrants sont omis ou remis à zéro",
			function()
				local result = QuestFlow.compactJournal({
					entry(
						"bizarre",
						{ level = -3, count = 1.5, required = 0, period = "mensuelle" }
					),
				}, nil)
				local compact = result.journal[1]
				expect(compact.level).to.equal(0)
				expect(compact.count).to.equal(nil)
				expect(compact.required).to.equal(nil)
				expect(compact.period).to.equal(nil)
			end
		)

		it("la quête suivie est renvoyée si elle figure dans le journal envoyé", function()
			local result = QuestFlow.compactJournal({ entry("a"), entry("b") }, "b")
			expect(result.trackedId).to.equal("b")
		end)

		it("la quête suivie n'est pas renvoyée si elle est absente ou hors borne", function()
			local entries = {}
			for i = 1, 60 do
				table.insert(entries, entry("quete_" .. i))
			end
			expect(QuestFlow.compactJournal(entries, "quete_55").trackedId).to.equal(nil)
			expect(QuestFlow.compactJournal(entries, "inconnue").trackedId).to.equal(nil)
		end)

		it(
			"sans journal reçu, la liste est vide (compatibilité avec l'ancien serveur)",
			function()
				local result = QuestFlow.compactJournal(nil, nil)
				expect(#result.journal).to.equal(0)
				expect(result.trackedId).to.equal(nil)
			end
		)

		it("la progression des succès garde id, progression, seuil et obtention", function()
			local list =
				QuestFlow.compactAchievements({ row("monstres_tues", { obtained = true }) })
			expect(list[1].id).to.equal("monstres_tues")
			expect(list[1].current).to.equal(2)
			expect(list[1].target).to.equal(5)
			expect(list[1].obtained).to.equal(true)
		end)

		it("les lignes de progression mal formées sont écartées", function()
			local list = QuestFlow.compactAchievements({
				row("", {}),
				row("negatif", { current = -1 }),
				row("seuil_nul", { target = 0 }),
				row("obtenu_texte", { obtained = "oui" }),
				row("fraction", { current = 1.5 }),
				row("valide"),
			})
			expect(#list).to.equal(1)
			expect(list[1].id).to.equal("valide")
		end)

		it("la progression des succès est bornée à 300 entrées", function()
			local rows = {}
			for i = 1, 350 do
				table.insert(rows, row("succes_" .. i))
			end
			expect(#QuestFlow.compactAchievements(rows)).to.equal(300)
		end)

		it("sans liste de progression, aucune entrée (compatibilité)", function()
			expect(#QuestFlow.compactAchievements(nil)).to.equal(0)
			expect(#QuestFlow.compactAchievements("pas une liste")).to.equal(0)
		end)

		it("un premier envoi est toujours permis", function()
			expect(QuestFlow.mayPush(nil, 100, 2)).to.equal(true)
			expect(QuestFlow.pushDelay(nil, 100, 2)).to.equal(0)
		end)

		it("un envoi trop récent est refusé, avec le délai restant", function()
			expect(QuestFlow.mayPush(10, 11.5, 2)).to.equal(false)
			expect(QuestFlow.pushDelay(10, 11.5, 2)).to.equal(0.5)
		end)

		it("un envoi est permis exactement à l'échéance de l'intervalle", function()
			expect(QuestFlow.mayPush(10, 12, 2)).to.equal(true)
			expect(QuestFlow.pushDelay(10, 12, 2)).to.equal(0)
		end)

		it("une horloge qui recule ne bloque pas l'envoi", function()
			expect(QuestFlow.mayPush(50, 10, 2)).to.equal(true)
		end)

		it("l'intervalle de cadence des succès vaut 2 secondes", function()
			expect(QuestFlow.ACHIEVEMENT_PUSH_INTERVAL).to.equal(2)
		end)
	end)
	-- Correctif W15 (M2) : une erreur sur un joueur n'interrompt pas le traitement des autres.
	describe("isolation des erreurs par élément", function()
		it("poursuit le traitement après une erreur sur un élément", function()
			local visited = {}
			local failed = {}
			local errors = QuestFlow.forEachIsolated({ 1, 2, 3 }, function(item)
				if item == 2 then
					error("panne")
				end
				table.insert(visited, item)
			end, function(item)
				table.insert(failed, item)
			end)
			expect(#visited).to.equal(2)
			expect(visited[2]).to.equal(3)
			expect(#failed).to.equal(1)
			expect(failed[1]).to.equal(2)
			expect(errors).to.equal(1)
		end)

		it("transmet le message d'erreur à onError", function()
			local message = nil
			QuestFlow.forEachIsolated({ "a" }, function()
				error("panne tutoriel")
			end, function(_, text)
				message = text
			end)
			expect(message ~= nil and string.find(message, "panne tutoriel", 1, true) ~= nil).to.equal(
				true
			)
		end)

		it("ne compte aucune erreur sans échec, et accepte une liste vide", function()
			local calls = 0
			expect(QuestFlow.forEachIsolated({ 1, 2 }, function()
				calls += 1
			end)).to.equal(0)
			expect(calls).to.equal(2)
			expect(QuestFlow.forEachIsolated({}, function() end)).to.equal(0)
		end)

		it("ne lève pas d'erreur sans onError", function()
			expect(QuestFlow.forEachIsolated({ 1 }, function()
				error("panne")
			end)).to.equal(1)
		end)
	end)
end
