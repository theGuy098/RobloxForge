--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local TutorialHintModel = Loader.load("logic", "TutorialHintModel")

local DEFAULTS = TutorialHintModel.DEFAULT_CONFIG

-- Entrée d'un instant où une étape attend un indice déjà disponible, sans écran ouvert.
local function input(overrides)
	local value = {
		stepId = "deplacement",
		hint = "Le joystick fait avancer ton personnage.",
		stage = 1,
		finished = false,
		skipped = false,
		canSkipStep = false,
		uiBusy = false,
		now = 100,
	}
	for key, override in overrides or {} do
		value[key] = override
	end
	return value
end

local function model(config, saved)
	return TutorialHintModel.new(config or DEFAULTS, saved)
end

return function()
	describe("configuration", function()
		it("la configuration par défaut est valide", function()
			expect(#TutorialHintModel.validateConfig(DEFAULTS)).to.equal(0)
		end)

		it("refuse une configuration absente", function()
			expect(#TutorialHintModel.validateConfig(nil)).to.never.equal(0)
		end)

		it("refuse un plafond négatif ou non entier", function()
			local bad = { maxShowsPerStep = -1, maxShowsTotal = 2.5, minIntervalSeconds = 0 }
			expect(#TutorialHintModel.validateConfig(bad)).to.equal(2)
		end)

		it("refuse un délai minimal négatif ou non fini", function()
			local negative = { maxShowsPerStep = 1, maxShowsTotal = 1, minIntervalSeconds = -5 }
			local infinite =
				{ maxShowsPerStep = 1, maxShowsTotal = 1, minIntervalSeconds = math.huge }
			expect(#TutorialHintModel.validateConfig(negative)).to.equal(1)
			expect(#TutorialHintModel.validateConfig(infinite)).to.equal(1)
		end)

		it(
			"new refuse une configuration invalide au lieu de tourner avec des valeurs absurdes",
			function()
				local ok = pcall(TutorialHintModel.new, { maxShowsPerStep = -1 }, nil)
				expect(ok).to.equal(false)
			end
		)
	end)

	describe("absence d'indice", function()
		it("rien à montrer sans étape en cours", function()
			local decision = model():decide(input({ stepId = false }))
			expect(decision.visible).to.equal(false)
			expect(decision.reason).to.equal("no_step")
		end)

		it("une étape d'identifiant vide n'affiche rien", function()
			expect(model():decide(input({ stepId = "" })).visible).to.equal(false)
		end)

		it("tutoriel terminé : aucun indice, même si le texte reste dans la vue", function()
			local decision = model():decide(input({ finished = true }))
			expect(decision.visible).to.equal(false)
			expect(decision.reason).to.equal("tutorial_over")
		end)

		it("tutoriel passé : aucun indice", function()
			local decision = model():decide(input({ skipped = true }))
			expect(decision.visible).to.equal(false)
			expect(decision.reason).to.equal("tutorial_over")
		end)

		it("palier 0 : le délai de TutorialPlan n'est pas écoulé, rien ne s'affiche", function()
			local decision = model():decide(input({ stage = 0 }))
			expect(decision.visible).to.equal(false)
			expect(decision.reason).to.equal("no_hint_yet")
		end)

		it("palier 1 sans texte d'indice : rien ne s'affiche", function()
			expect(model():decide(input({ hint = false })).visible).to.equal(false)
			expect(model():decide(input({ hint = "" })).visible).to.equal(false)
		end)
	end)

	describe("apparition", function()
		it("le premier indice d'une étape s'affiche", function()
			local decision = model():decide(input())
			expect(decision.visible).to.equal(true)
			expect(decision.reason).to.equal("appeared")
			expect(decision.stepId).to.equal("deplacement")
		end)

		it("le bouton « passer » suit le palier de TutorialPlan", function()
			expect(model():decide(input({ canSkipStep = true })).canSkipStep).to.equal(true)
			expect(model():decide(input({ canSkipStep = false })).canSkipStep).to.equal(false)
		end)

		it(
			"un bandeau déjà affiché reste affiché sans compter une nouvelle apparition",
			function()
				local m = model()
				m:decide(input({ now = 100 }))
				local later = m:decide(input({ now = 400 }))
				expect(later.visible).to.equal(true)
				expect(later.reason).to.equal("showing")
				expect(m:serialize().totalShown).to.equal(1)
			end
		)
	end)

	describe("fermeture et priorités", function()
		it("fermer une étape la masque pour cette étape", function()
			local m = model()
			m:decide(input())
			expect(m:dismiss("deplacement")).to.equal(true)
			local decision = m:decide(input({ now = 500 }))
			expect(decision.visible).to.equal(false)
			expect(decision.reason).to.equal("dismissed")
		end)

		it("fermer une étape n'empêche pas l'indice de l'étape suivante", function()
			local m = model(DEFAULTS)
			m:decide(input())
			m:dismiss("deplacement")
			local next = m:decide(input({ stepId = "camera", now = 500 }))
			expect(next.visible).to.equal(true)
		end)

		it("un identifiant vide ne peut pas être fermé", function()
			expect(model():dismiss("")).to.equal(false)
		end)

		it("un écran ouvert cède la place sans rien compter", function()
			local m = model()
			local decision = m:decide(input({ uiBusy = true }))
			expect(decision.visible).to.equal(false)
			expect(decision.reason).to.equal("ui_busy")
			expect(m:serialize().totalShown).to.equal(0)
		end)

		it("après un écran ouvert, le bandeau revient sans nouvelle apparition", function()
			local m = model()
			m:decide(input({ now = 100 }))
			m:decide(input({ now = 110, uiBusy = true }))
			local back = m:decide(input({ now = 115 }))
			expect(back.visible).to.equal(true)
			expect(back.reason).to.equal("showing")
			expect(m:serialize().totalShown).to.equal(1)
		end)

		it("priorité : une étape fermée reste masquée même si un écran est ouvert", function()
			local m = model()
			m:dismiss("deplacement")
			expect(m:decide(input({ uiBusy = true })).reason).to.equal("dismissed")
		end)

		it("priorité : la fin du tutoriel l'emporte sur tout le reste", function()
			local m = model()
			expect(m:decide(input({ finished = true, uiBusy = true, stage = 2 })).reason).to.equal(
				"tutorial_over"
			)
		end)
	end)

	describe("anti-spam et plafonds", function()
		it(
			"deux étapes enchaînées trop vite : le second bandeau attend le délai minimal",
			function()
				local m = model()
				m:decide(input({ now = 0 }))
				local early = m:decide(input({ stepId = "camera", now = 10 }))
				expect(early.visible).to.equal(false)
				expect(early.reason).to.equal("cooldown")
			end
		)

		it("le second bandeau apparaît une fois le délai minimal écoulé", function()
			local m = model()
			m:decide(input({ now = 0 }))
			local late = m:decide(input({ stepId = "camera", now = DEFAULTS.minIntervalSeconds }))
			expect(late.visible).to.equal(true)
			expect(late.reason).to.equal("appeared")
		end)

		it(
			"une apparition bloquée par le délai ne consomme rien : elle se fait plus tard",
			function()
				local m = model()
				m:decide(input({ now = 0 }))
				m:decide(input({ stepId = "camera", now = 5 }))
				expect(m:serialize().totalShown).to.equal(1)
			end
		)

		it("plafond par étape : une étape ne revient pas au-delà de son quota", function()
			local config = { maxShowsPerStep = 1, maxShowsTotal = 10, minIntervalSeconds = 0 }
			local m = model(config)
			expect(m:decide(input({ now = 0 })).visible).to.equal(true)
			m:decide(input({ stepId = "camera", now = 1 }))
			local again = m:decide(input({ now = 2 }))
			expect(again.visible).to.equal(false)
			expect(again.reason).to.equal("step_cap")
		end)

		it("plafond total : au-delà du total, plus aucun bandeau", function()
			local config = { maxShowsPerStep = 2, maxShowsTotal = 2, minIntervalSeconds = 0 }
			local m = model(config)
			m:decide(input({ stepId = "a", now = 0 }))
			m:decide(input({ stepId = "b", now = 1 }))
			local third = m:decide(input({ stepId = "c", now = 2 }))
			expect(third.visible).to.equal(false)
			expect(third.reason).to.equal("total_cap")
		end)

		it("une horloge qui recule (remise à zéro) ne bloque pas indéfiniment", function()
			local m = model()
			m:decide(input({ now = 5000 }))
			local reset = m:decide(input({ stepId = "camera", now = 3 }))
			expect(reset.visible).to.equal(true)
		end)

		it("une horloge non finie n'affiche rien", function()
			local decision = model():decide(input({ now = 0 / 0 }))
			expect(decision.visible).to.equal(false)
			expect(decision.reason).to.equal("bad_clock")
		end)
	end)

	describe("sauvegarde", function()
		it(
			"le total sauvegardé est repris : le plafond reste atteint après une reprise",
			function()
				local config = { maxShowsPerStep = 2, maxShowsTotal = 2, minIntervalSeconds = 0 }
				local first = model(config)
				first:decide(input({ stepId = "a", now = 0 }))
				first:decide(input({ stepId = "b", now = 1 }))
				local resumed = model(config, first:serialize())
				expect(resumed:decide(input({ stepId = "c", now = 0 })).reason).to.equal(
					"total_cap"
				)
			end
		)

		it("une étape fermée reste fermée après une reprise", function()
			local first = model()
			first:dismiss("deplacement")
			local resumed = model(DEFAULTS, first:serialize())
			expect(resumed:decide(input()).reason).to.equal("dismissed")
		end)

		it("une sauvegarde abîmée est ignorée champ par champ", function()
			local saved = {
				shownPerStep = { deplacement = -1, camera = 1.5, attaque = 1, [""] = 2 },
				totalShown = "beaucoup",
				dismissed = { deplacement = "oui", camera = true },
			}
			local m = model(DEFAULTS, saved)
			local state = m:serialize()
			expect(state.totalShown).to.equal(0)
			expect(state.dismissed.deplacement).to.never.be.ok()
			expect(state.dismissed.camera).to.equal(true)
			expect(state.shownPerStep.deplacement).to.never.be.ok()
			expect(state.shownPerStep.attaque).to.equal(1)
		end)

		it("une sauvegarde absente repart de zéro", function()
			expect(model(DEFAULTS, nil):serialize().totalShown).to.equal(0)
		end)

		it("serialize renvoie une copie : la modifier n'altère pas le modèle", function()
			local m = model()
			m:dismiss("deplacement")
			local state = m:serialize()
			state.dismissed.deplacement = nil
			expect(m:decide(input()).reason).to.equal("dismissed")
		end)
	end)

	describe("déterminisme", function()
		it("la même suite d'événements donne les mêmes décisions", function()
			local steps = {
				{ id = "a", now = 0 },
				{ id = "a", now = 40 },
				{ id = "b", now = 50 },
				{ id = "b", now = 200, uiBusy = true },
				{ id = "c", now = 300 },
			}
			local first, second = model(), model()
			for _, event in steps do
				local one = first:decide(
					input({ stepId = event.id, now = event.now, uiBusy = event.uiBusy })
				)
				local two = second:decide(
					input({ stepId = event.id, now = event.now, uiBusy = event.uiBusy })
				)
				expect(one.reason).to.equal(two.reason)
				expect(one.visible).to.equal(two.visible)
			end
		end)
	end)
end
