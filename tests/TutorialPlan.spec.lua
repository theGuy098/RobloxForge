--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local TutorialPlan = Loader.load("logic", "TutorialPlan")
local TutorialData = Loader.load("data", "TutorialData")
local MaterialData = Loader.load("data", "MaterialData")
local ConsumableData = Loader.load("data", "ConsumableData")

-- Données minimales pour les cas précis : on n'y teste pas le contenu, seulement la mécanique.
local function miniData(steps, overrides)
	local data = {
		steps = steps,
		fixedTriggers = { "moved", "attacked", "dodged", "npcTalked", "mapOpened", "crafted" },
		hintAfterSeconds = 90,
		skipAfterSeconds = 180,
	}
	for key, value in overrides or {} do
		data[key] = value
	end
	return data
end

local function step(id, trigger, extra)
	local s = {
		id = id,
		title = "Titre " .. id,
		pc = "Consigne PC " .. id,
		touch = "Consigne tactile " .. id,
		trigger = trigger,
		hint = "Indice " .. id,
		reward = { xp = 10, ecus = 5 },
	}
	for key, value in extra or {} do
		s[key] = value
	end
	return s
end

-- Horloge réglable : chaque test avance le temps explicitement.
local function makeClock()
	local clock = { now = 0 }
	function clock.read(): number
		return clock.now
	end
	return clock
end

return function()
	describe("données du tutoriel réelles", function()
		it("ne contient aucune erreur de validation", function()
			local errors = TutorialPlan.validate(TutorialData)
			expect(#errors).to.equal(0)
		end)

		it("compte entre 12 et 16 étapes", function()
			local count = #TutorialData.steps
			expect(count >= 12).to.be.ok()
			expect(count <= 16).to.be.ok()
		end)

		it("n'utilise que des événements connus du jeu", function()
			for _, s in TutorialData.steps do
				local known = table.find(TutorialData.fixedTriggers, s.trigger) ~= nil
					or string.sub(s.trigger, 1, 12) == "zoneEntered:"
				expect(known).to.be.ok()
			end
		end)

		it("cite uniquement des matériaux et consommables existants", function()
			local materials, consumables = {}, {}
			for _, m in MaterialData.materials do
				materials[m.id] = true
			end
			for _, c in ConsumableData.consumables do
				consumables[c.id] = true
			end
			for _, s in TutorialData.steps do
				for id in s.reward.materials or {} do
					expect(materials[id]).to.equal(true)
				end
				for id in s.reward.consumables or {} do
					expect(consumables[id]).to.equal(true)
				end
			end
		end)
	end)

	describe("validation des données", function()
		it("signale un événement inconnu", function()
			local data = miniData({ step("a", "explosion") })
			local errors = TutorialPlan.validate(data)
			expect(#errors).to.equal(1)
		end)

		it("signale un identifiant en double", function()
			local data = miniData({ step("a", "moved"), step("a", "attacked") })
			expect(#TutorialPlan.validate(data)).to.equal(1)
		end)

		it("signale une consigne de plus de 120 caractères", function()
			local long = string.rep("é", 121)
			local data = miniData({ step("a", "moved", { pc = long }) })
			expect(#TutorialPlan.validate(data)).to.equal(1)
		end)

		it("refuse un identifiant de zone vide", function()
			local data = miniData({ step("a", "zoneEntered:") })
			expect(#TutorialPlan.validate(data) > 0).to.be.ok()
		end)
	end)

	describe("progression", function()
		it("valide l'étape en cours sur l'événement attendu", function()
			local clock = makeClock()
			local plan = TutorialPlan.new(
				miniData({ step("a", "moved"), step("b", "attacked") }),
				nil,
				clock.read
			)
			local result = plan:onEvent("moved")
			expect(result.completedStep.id).to.equal("a")
			expect(result.nextStep.id).to.equal("b")
		end)

		it("ignore un événement inconnu sans rien changer", function()
			local clock = makeClock()
			local plan = TutorialPlan.new(miniData({ step("a", "moved") }), nil, clock.read)
			local result = plan:onEvent("explosion")
			expect(result.completedStep).to.equal(nil)
			expect(result.nextStep.id).to.equal("a")
		end)

		it("ignore un événement connu qui ne correspond à aucune étape", function()
			local clock = makeClock()
			local plan = TutorialPlan.new(miniData({ step("a", "moved") }), nil, clock.read)
			local result = plan:onEvent("attacked")
			expect(#result.completedSteps).to.equal(0)
			expect(result.nextStep.id).to.equal("a")
		end)

		it("valide une étape en avance quand le joueur accomplit une étape future", function()
			local clock = makeClock()
			local plan = TutorialPlan.new(
				miniData({ step("a", "moved"), step("b", "attacked"), step("c", "dodged") }),
				nil,
				clock.read
			)
			local early = plan:onEvent("dodged")
			expect(early.completedStep.id).to.equal("c")
			expect(early.nextStep.id).to.equal("a")
			-- L'étape anticipée ne doit pas se valider une seconde fois.
			local again = plan:onEvent("dodged")
			expect(#again.completedSteps).to.equal(0)
		end)

		it("valide toutes les étapes qui partagent le même événement", function()
			local clock = makeClock()
			local plan = TutorialPlan.new(
				miniData({
					step("a", "crafted", { reward = { xp = 10, ecus = 1 } }),
					step("b", "crafted", { reward = { xp = 25, ecus = 4 } }),
				}),
				nil,
				clock.read
			)
			local result = plan:onEvent("crafted")
			expect(#result.completedSteps).to.equal(2)
			expect(result.reward.xp).to.equal(35)
			expect(result.reward.ecus).to.equal(5)
		end)

		it("additionne les récompenses et fusionne matériaux et consommables", function()
			local clock = makeClock()
			local plan = TutorialPlan.new(
				miniData({
					step(
						"a",
						"moved",
						{ reward = { xp = 5, ecus = 2, materials = { fer_brut = 2 } } }
					),
					step("b", "moved", {
						reward = {
							xp = 7,
							ecus = 3,
							materials = { fer_brut = 1 },
							consumables = { pain_cuit = 2 },
						},
					}),
				}),
				nil,
				clock.read
			)
			local result = plan:onEvent("moved")
			expect(result.reward.xp).to.equal(12)
			expect(result.reward.ecus).to.equal(5)
			expect(result.reward.materials.fer_brut).to.equal(3)
			expect(result.reward.consumables.pain_cuit).to.equal(2)
		end)

		it("ne donne aucune récompense quand rien n'est validé", function()
			local clock = makeClock()
			local plan = TutorialPlan.new(miniData({ step("a", "moved") }), nil, clock.read)
			expect(plan:onEvent("attacked").reward).to.equal(nil)
		end)

		it("respecte la cible d'une étape (PNJ précis)", function()
			local clock = makeClock()
			local plan = TutorialPlan.new(
				miniData({ step("pnj", "npcTalked", { target = "forgeron" }) }),
				nil,
				clock.read
			)
			expect(plan:onEvent("npcTalked", { target = "autre" }).completedStep).to.equal(nil)
			expect(plan:onEvent("npcTalked", nil).completedStep).to.equal(nil)
			expect(plan:onEvent("npcTalked", { target = "forgeron" }).completedStep.id).to.equal(
				"pnj"
			)
		end)

		it("valide l'étape « zoneEntered » pour le bon lieu seulement", function()
			local clock = makeClock()
			local plan = TutorialPlan.new(
				miniData({ step("ville", "zoneEntered:brechemoulin") }),
				nil,
				clock.read
			)
			expect(plan:onEvent("zoneEntered:hautepine").completedStep).to.equal(nil)
			expect(plan:onEvent("zoneEntered:brechemoulin").completedStep.id).to.equal("ville")
		end)

		it(
			"sur les vraies données, termine le tutoriel après les étapes obligatoires",
			function()
				local clock = makeClock()
				local plan = TutorialPlan.new(TutorialData, nil, clock.read)
				for _, s in TutorialData.steps do
					if s.optional ~= true then
						plan:onEvent(s.trigger, { target = s.target })
					end
				end
				expect(plan:isFinished()).to.equal(true)
				expect(plan:current()).to.equal(nil)
			end
		)

		it("continue de valider les étapes optionnelles après la fin", function()
			local clock = makeClock()
			local plan = TutorialPlan.new(
				miniData({ step("a", "moved"), step("b", "attacked", { optional = true }) }),
				nil,
				clock.read
			)
			plan:onEvent("moved")
			expect(plan:isFinished()).to.equal(true)
			local late = plan:onEvent("attacked")
			expect(late.completedStep.id).to.equal("b")
			expect(late.reward.xp).to.equal(10)
		end)
	end)

	describe("saut et reprise", function()
		it("le saut permanent fait ignorer tous les événements", function()
			local clock = makeClock()
			local plan = TutorialPlan.new(miniData({ step("a", "moved") }), nil, clock.read)
			plan:skip()
			local result = plan:onEvent("moved")
			expect(result.completedStep).to.equal(nil)
			expect(plan:isSkipped()).to.equal(true)
			expect(plan:isFinished()).to.equal(true)
		end)

		it("reprend à la même étape après une sérialisation", function()
			local clock = makeClock()
			local plan = TutorialPlan.new(
				miniData({ step("a", "moved"), step("b", "attacked") }),
				nil,
				clock.read
			)
			plan:onEvent("moved")
			local saved = plan:serialize()
			local resumed = TutorialPlan.new(
				miniData({ step("a", "moved"), step("b", "attacked") }),
				saved,
				clock.read
			)
			expect(resumed:current().id).to.equal("b")
			expect(resumed:serialize().index).to.equal(2)
		end)

		it("ignore les identifiants inconnus et les valeurs qui ne valent pas true", function()
			local clock = makeClock()
			local saved = { done = { a = true, fantome = true, b = false }, skipped = false }
			local plan = TutorialPlan.new(
				miniData({ step("a", "moved"), step("b", "attacked") }),
				saved,
				clock.read
			)
			expect(plan:current().id).to.equal("b")
		end)

		it("repart de zéro avec une sauvegarde abîmée", function()
			local clock = makeClock()
			local plan = TutorialPlan.new(
				miniData({ step("a", "moved") }),
				"n'importe quoi" :: any,
				clock.read
			)
			expect(plan:current().id).to.equal("a")
			expect(plan:isSkipped()).to.equal(false)
		end)

		it("restaure un tutoriel passé comme terminé", function()
			local clock = makeClock()
			local plan =
				TutorialPlan.new(miniData({ step("a", "moved") }), { skipped = true }, clock.read)
			expect(plan:isFinished()).to.equal(true)
			expect(plan:current()).to.equal(nil)
		end)

		it("produit la même sauvegarde pour les mêmes événements (déterminisme)", function()
			local function run()
				local clock = makeClock()
				local plan = TutorialPlan.new(TutorialData, nil, clock.read)
				plan:onEvent("moved")
				plan:onEvent("dodged")
				return plan:serialize()
			end
			local first, second = run(), run()
			expect(first.index).to.equal(second.index)
			expect(first.done.esquive).to.equal(true)
		end)
	end)

	describe("délais et indices (jamais bloquant)", function()
		it("ne propose rien dans les premières 90 secondes", function()
			local clock = makeClock()
			local plan = TutorialPlan.new(miniData({ step("a", "moved") }), nil, clock.read)
			clock.now = 89.9
			local status = plan:status()
			expect(status.stage).to.equal(0)
			expect(status.hint).to.equal(nil)
		end)

		it("propose l'indice de l'étape à 90 secondes", function()
			local clock = makeClock()
			local plan = TutorialPlan.new(miniData({ step("a", "moved") }), nil, clock.read)
			clock.now = 90
			local status = plan:status()
			expect(status.stage).to.equal(1)
			expect(status.hint).to.equal("Indice a")
			expect(status.canSkipStep).to.equal(false)
		end)

		it("propose le bouton « passer » à 180 secondes", function()
			local clock = makeClock()
			local plan = TutorialPlan.new(miniData({ step("a", "moved") }), nil, clock.read)
			clock.now = 180
			local status = plan:status()
			expect(status.stage).to.equal(2)
			expect(status.canSkipStep).to.equal(true)
		end)

		it("refuse de passer une étape avant que le bouton soit proposé", function()
			local clock = makeClock()
			local plan = TutorialPlan.new(miniData({ step("a", "moved") }), nil, clock.read)
			clock.now = 120
			local ok, reason = plan:skipStep()
			expect(ok).to.equal(false)
			expect(reason).to.equal("not_yet")
		end)

		it("passe l'étape sans récompense une fois le bouton proposé", function()
			local clock = makeClock()
			local plan = TutorialPlan.new(
				miniData({ step("a", "moved"), step("b", "attacked") }),
				nil,
				clock.read
			)
			clock.now = 200
			local ok = plan:skipStep()
			expect(ok).to.equal(true)
			expect(plan:current().id).to.equal("b")
		end)

		it("remet le délai à zéro après une étape validée", function()
			local clock = makeClock()
			local plan = TutorialPlan.new(
				miniData({ step("a", "moved"), step("b", "attacked") }),
				nil,
				clock.read
			)
			clock.now = 100
			plan:onEvent("moved")
			clock.now = 150
			expect(plan:status().stage).to.equal(0)
		end)

		it("refuse de passer une étape quand le tutoriel est déjà fini", function()
			local clock = makeClock()
			local plan = TutorialPlan.new(miniData({ step("a", "moved") }), nil, clock.read)
			plan:onEvent("moved")
			clock.now = 999
			local ok, reason = plan:skipStep()
			expect(ok).to.equal(false)
			expect(reason).to.equal("nothing_to_skip")
		end)
	end)
end
