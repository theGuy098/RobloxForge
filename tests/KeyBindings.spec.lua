--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local KeyBindings = Loader.load("logic", "KeyBindings")
local KeyBindingData = Loader.load("data", "KeyBindingData")

return function()
	-- Vrai si les deux états ont les mêmes touches pour toutes les actions remappables.
	local function expectSame(actual, expected)
		for _, id in KeyBindings.actions() do
			expect(actual[id]).to.equal(expected[id])
		end
	end

	describe("KeyBindings : catalogue", function()
		it("liste les 25 actions remappables dans l'ordre d'affichage", function()
			local ids = KeyBindings.actions()
			expect(#ids).to.equal(25)
			expect(ids[1]).to.equal("inventory")
			expect(ids[#ids]).to.equal("mountGlider")
		end)

		it("donne à chaque action la touche par défaut de KeyBindingData", function()
			local defaults = KeyBindings.defaults()
			for _, action in KeyBindingData.actions do
				expect(defaults[action.id]).to.equal(action.defaultKey)
			end
		end)

		it("ne partage aucune touche par défaut entre deux actions d'un même contexte", function()
			local defaults = KeyBindings.defaults()
			for _, id in KeyBindings.actions() do
				expect(KeyBindings.conflictOf(defaults, id, defaults[id])).to.equal(nil)
			end
		end)

		it("renvoie une copie de la spécification, sans permettre de la modifier", function()
			local spec = KeyBindings.spec("inventory")
			expect(spec.defaultKey).to.equal("I")
			spec.defaultKey = "Z"
			expect(KeyBindings.spec("inventory").defaultKey).to.equal("I")
		end)

		it("renvoie nil pour une action inconnue ou absente", function()
			expect(KeyBindings.spec("inconnue")).to.equal(nil)
			expect(KeyBindings.spec(nil)).to.equal(nil)
			expect(KeyBindings.spec(42)).to.equal(nil)
		end)

		it("reconnaît les actions figées et refuse de les remapper", function()
			expect(KeyBindings.isFixed("attack")).to.equal(true)
			expect(KeyBindings.isFixed("inventory")).to.equal(false)
			expect(KeyBindings.isFixed(nil)).to.equal(false)
		end)

		it("valide les noms de touches : lettres et chiffres, longueur raisonnable", function()
			expect(KeyBindings.isValidKey("I")).to.equal(true)
			expect(KeyBindings.isValidKey("One")).to.equal(true)
			expect(KeyBindings.isValidKey("LeftControl")).to.equal(true)
			expect(KeyBindings.isValidKey("")).to.equal(false)
			expect(KeyBindings.isValidKey("H J")).to.equal(false)
			expect(KeyBindings.isValidKey("F-1")).to.equal(false)
			expect(KeyBindings.isValidKey(string.rep("A", 40))).to.equal(false)
			expect(KeyBindings.isValidKey(12)).to.equal(false)
			expect(KeyBindings.isValidKey(nil)).to.equal(false)
		end)

		it("signale les touches réservées et laisse les autres libres", function()
			expect(KeyBindings.forbiddenReason("Escape")).to.be.ok()
			expect(KeyBindings.forbiddenReason("Tab")).to.be.ok()
			expect(KeyBindings.forbiddenReason("R")).to.equal(nil)
			expect(KeyBindings.forbiddenReason(nil)).to.equal(nil)
		end)
	end)

	describe("KeyBindings : affectation", function()
		it("affecte une touche libre sans modifier l'état d'origine", function()
			local defaults = KeyBindings.defaults()
			local plan = KeyBindings.assign(defaults, "inventory", "H")
			expect(plan.status).to.equal("applied")
			expect(plan.bindings.inventory).to.equal("H")
			expect(defaults.inventory).to.equal("I")
		end)

		it("ne change rien quand l'action a déjà cette touche", function()
			local plan = KeyBindings.assign(KeyBindings.defaults(), "inventory", "I")
			expect(plan.status).to.equal("unchanged")
		end)

		it("refuse une action inconnue", function()
			local plan = KeyBindings.assign(KeyBindings.defaults(), "inconnue", "H")
			expect(plan.status).to.equal("refused")
			expect(plan.reason).to.equal("unknown_action")
		end)

		it("refuse une action figée, par exemple le clic de souris", function()
			local plan = KeyBindings.assign(KeyBindings.defaults(), "attack", "H")
			expect(plan.status).to.equal("refused")
			expect(plan.reason).to.equal("not_remappable")
		end)

		it("refuse une touche invalide sans toucher à l'état", function()
			local defaults = KeyBindings.defaults()
			local plan = KeyBindings.assign(defaults, "inventory", "H J")
			expect(plan.status).to.equal("refused")
			expect(plan.reason).to.equal("invalid_key")
			expectSame(plan.bindings, defaults)
		end)

		it("refuse une touche réservée comme Échap", function()
			local plan = KeyBindings.assign(KeyBindings.defaults(), "inventory", "Escape")
			expect(plan.status).to.equal("refused")
			expect(plan.reason).to.equal("forbidden_key")
		end)

		it("signale un conflit dans le même contexte sans rien changer", function()
			local defaults = KeyBindings.defaults()
			local plan = KeyBindings.assign(defaults, "combatSkill1", "F")
			expect(plan.status).to.equal("conflict")
			expect(plan.other).to.equal("combatSkill2")
			expect(plan.bindings.combatSkill1).to.equal("R")
		end)

		it("échange les deux touches quand le remappage est confirmé", function()
			local plan = KeyBindings.assign(KeyBindings.defaults(), "combatSkill1", "F", true)
			expect(plan.status).to.equal("swapped")
			expect(plan.other).to.equal("combatSkill2")
			expect(plan.bindings.combatSkill1).to.equal("F")
			expect(plan.bindings.combatSkill2).to.equal("R")
		end)

		it("accepte une touche déjà utilisée dans un autre contexte", function()
			-- « I » ouvre l'inventaire (menus) ; le contexte « mount » ne la contient pas.
			local plan = KeyBindings.assign(KeyBindings.defaults(), "mountSummon", "I")
			expect(plan.status).to.equal("applied")
			expect(plan.bindings.inventory).to.equal("I")
		end)

		it("garde l'état d'origine intact après un échange", function()
			local defaults = KeyBindings.defaults()
			KeyBindings.assign(defaults, "combatSkill1", "F", true)
			expect(defaults.combatSkill1).to.equal("R")
			expect(defaults.combatSkill2).to.equal("F")
		end)

		it("remet une action à sa touche par défaut", function()
			local changed = KeyBindings.assign(KeyBindings.defaults(), "combatSkill1", "H").bindings
			local plan = KeyBindings.reset(changed, "combatSkill1")
			expect(plan.status).to.equal("applied")
			expect(plan.bindings.combatSkill1).to.equal("R")
		end)

		it(
			"échange avec l'action qui occupe la touche par défaut lors d'une réinitialisation",
			function()
				local swapped =
					KeyBindings.assign(KeyBindings.defaults(), "combatSkill1", "F", true).bindings
				local plan = KeyBindings.reset(swapped, "combatSkill2")
				expect(plan.status).to.equal("swapped")
				expectSame(plan.bindings, KeyBindings.defaults())
			end
		)

		it("remet toutes les actions à leurs touches par défaut sans argument", function()
			local changed = KeyBindings.assign(KeyBindings.defaults(), "inventory", "H").bindings
			local plan = KeyBindings.reset(changed)
			expect(plan.status).to.equal("applied")
			expectSame(plan.bindings, KeyBindings.defaults())
		end)

		it("refuse la réinitialisation d'une action inconnue", function()
			local plan = KeyBindings.reset(KeyBindings.defaults(), "inconnue")
			expect(plan.status).to.equal("refused")
		end)

		it("donne la touche courante, ou la touche par défaut si l'état est incomplet", function()
			local state = { inventory = "H" }
			expect(KeyBindings.keyOf(state, "inventory")).to.equal("H")
			expect(KeyBindings.keyOf(state, "character")).to.equal("C")
			expect(KeyBindings.keyOf(state, "inconnue")).to.equal(nil)
		end)
	end)

	describe("KeyBindings : validation des données brutes", function()
		it("renvoie les touches par défaut pour une entrée absente ou non tabulaire", function()
			expectSame(KeyBindings.sanitize(nil), KeyBindings.defaults())
			expectSame(KeyBindings.sanitize("I"), KeyBindings.defaults())
		end)

		it("ignore les actions inconnues et figées", function()
			expectSame(KeyBindings.sanitize({ attack = "H", bogus = "K" }), KeyBindings.defaults())
		end)

		it("ignore les valeurs qui ne sont pas des chaînes", function()
			expectSame(
				KeyBindings.sanitize({ inventory = 12, character = true }),
				KeyBindings.defaults()
			)
		end)

		it("refuse les touches invalides ou réservées et garde les défauts", function()
			expectSame(
				KeyBindings.sanitize({ inventory = "Escape", character = "C!" }),
				KeyBindings.defaults()
			)
		end)

		it("garde un remappage valide", function()
			expect(KeyBindings.sanitize({ inventory = "H" }).inventory).to.equal("H")
		end)

		it("retrouve un échange enregistré entre deux actions du même contexte", function()
			local state = KeyBindings.sanitize({ combatSkill1 = "F", combatSkill2 = "R" })
			expect(state.combatSkill1).to.equal("F")
			expect(state.combatSkill2).to.equal("R")
		end)

		it("refuse une touche par défaut d'une autre action qui la garde", function()
			-- « G » est l'ultime : elle reste réservée tant que l'ultime n'a pas été remappée.
			local state = KeyBindings.sanitize({ combatSkill2 = "G" })
			expect(state.combatSkill2).to.equal("F")
			expect(state.combatUltimate).to.equal("G")
		end)

		it(
			"produit toujours un état sans conflit, même pour des demandes contradictoires",
			function()
				local inputs = {
					{ combatSkill1 = "F", combatSkill2 = "F", combatUltimate = "F" },
					{ combatSkill2 = "G", combatUltimate = "G" },
					{ combatSkill1 = "G", combatUltimate = "R", combatSkill2 = "R" },
					{ inventory = "C", character = "I", classes = "C" },
				}
				for _, raw in inputs do
					local state = KeyBindings.sanitize(raw)
					for _, id in KeyBindings.actions() do
						expect(KeyBindings.conflictOf(state, id, state[id])).to.equal(nil)
					end
				end
			end
		)
	end)

	describe("KeyBindings : format compact", function()
		it("ne sérialise rien quand toutes les touches sont par défaut", function()
			expect(KeyBindings.serialize(KeyBindings.defaults())).to.equal("")
		end)

		it("sérialise seulement les touches modifiées", function()
			local state = KeyBindings.assign(KeyBindings.defaults(), "inventory", "H").bindings
			expect(KeyBindings.serialize(state)).to.equal("inventory=H")
		end)

		it("relit exactement ce qui a été sérialisé, échanges compris", function()
			local swapped =
				KeyBindings.assign(KeyBindings.defaults(), "combatSkill1", "F", true).bindings
			local text = KeyBindings.serialize(swapped)
			expectSame(KeyBindings.deserialize(text), swapped)
		end)

		it("ignore les morceaux mal formés sans perdre les autres", function()
			local state = KeyBindings.deserialize("inventory=H;;bruit;character=;=K;classes=W")
			expect(state.inventory).to.equal("H")
			expect(state.classes).to.equal("W")
			expect(state.character).to.equal("C")
		end)

		it("renvoie les défauts pour une entrée qui n'est pas du texte", function()
			expectSame(KeyBindings.deserialize(nil), KeyBindings.defaults())
			expectSame(KeyBindings.deserialize(42), KeyBindings.defaults())
		end)

		it("applique les règles de validation à la relecture", function()
			-- Une touche réservée dans le texte ne passe pas, même bien formée.
			local state = KeyBindings.deserialize("inventory=Escape")
			expect(state.inventory).to.equal("I")
		end)

		it("produit la même chaîne quel que soit l'ordre de construction de l'état", function()
			local first = KeyBindings.assign(KeyBindings.defaults(), "inventory", "H").bindings
			first = KeyBindings.assign(first, "character", "J").bindings
			local second = KeyBindings.assign(KeyBindings.defaults(), "character", "J").bindings
			second = KeyBindings.assign(second, "inventory", "H").bindings
			expect(KeyBindings.serialize(first)).to.equal(KeyBindings.serialize(second))
		end)
	end)
end
