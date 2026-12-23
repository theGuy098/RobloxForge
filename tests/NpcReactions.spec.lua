--!nocheck
-- Réactions des habitants au joueur : salut, pas de côté, regard vers un combat (logique pure).
local Reactions = if game ~= nil
	then require(game:GetService("ReplicatedStorage").Shared.logic.npc.Reactions)
	else require("../src/shared/logic/npc/Reactions")
local Gestures = if game ~= nil
	then require(game:GetService("ReplicatedStorage").Shared.logic.npc.Gestures)
	else require("../src/shared/logic/npc/Gestures")
local NpcMarcheData = if game ~= nil
	then require(game:GetService("ReplicatedStorage").Shared.data.NpcMarcheData)
	else require("../src/shared/data/NpcMarcheData")

local options = NpcMarcheData.reactions

return function()
	describe("réactions des habitants", function()
		it("salue le joueur qui s'approche, une seule fois", function()
			local state = Reactions.newGreeting()
			-- Loin : rien.
			expect(Reactions.greet(state, 30, 0, options)).to.equal(0)
			-- Il arrive à 5 studs : le salut monte puis se maintient.
			expect(Reactions.greet(state, options.greetRange - 1, 1, options) >= 0).to.equal(true)
			local mid = Reactions.greet(state, options.greetRange - 1, 1.5, options)
			expect(mid > 0.9).to.equal(true)
			-- Fin du salut, joueur toujours là : pas de nouveau salut.
			expect(Reactions.greet(state, 2, 1 + options.greetSeconds + 1, options)).to.equal(0)
			expect(Reactions.greet(state, 2, 1 + options.greetSeconds + 100, options)).to.equal(0)
		end)

		it("resalue seulement après un éloignement et le délai de repos", function()
			local state = Reactions.newGreeting()
			Reactions.greet(state, 3, 0, options)
			-- Il s'éloigne, puis revient trop tôt : le délai n'est pas écoulé.
			Reactions.greet(state, options.greetRearm + 5, 5, options)
			expect(Reactions.greet(state, 3, 10, options)).to.equal(0)
			-- Après le délai, il est salué de nouveau.
			local later = options.greetSeconds + options.greetCooldown + 1
			Reactions.greet(state, options.greetRearm + 5, later - 1, options)
			Reactions.greet(state, 3, later + 0.5, options)
			expect(Reactions.greet(state, 3, later + 0.8, options) > 0).to.equal(true)
		end)

		it("la force du salut reste entre 0 et 1 et retombe à 0", function()
			local state = Reactions.newGreeting()
			Reactions.greet(state, 3, 0, options)
			for step = 0, 30 do
				local strength = Reactions.greet(state, 3, step * 0.1, options)
				expect(strength >= 0 and strength <= 1).to.equal(true)
			end
			expect(Reactions.greet(state, 3, options.greetSeconds, options)).to.equal(0)
		end)

		it("le geste de salut lève le bras seulement quand il y a de la force", function()
			local still, waving = { shoulderR = 0 }, { shoulderR = 0 }
			Reactions.applyGreeting(still, 0, 1)
			Reactions.applyGreeting(waving, 1, 1)
			expect(still.shoulderR).to.equal(0)
			expect(waving.shoulderR > 60).to.equal(true)
		end)

		it("s'écarte du joueur qui le bouscule, sans dépasser le pas maximal", function()
			-- Joueur à droite (dx > 0) : le PNJ part à gauche.
			local x, z = Reactions.sidestep(1, 0, options)
			expect(x < 0).to.equal(true)
			expect(math.abs(z) < 1e-9).to.equal(true)
			expect(math.sqrt(x * x + z * z) <= options.sidestepMax).to.equal(true)
			-- Joueur au même point : pas maximal, jamais plus.
			local ox, oz = Reactions.sidestep(0, 0, options)
			expect(math.sqrt(ox * ox + oz * oz) <= options.sidestepMax).to.equal(true)
			-- Joueur plus loin que bumpRange : le PNJ ne bouge pas.
			local fx, fz = Reactions.sidestep(options.bumpRange, 0, options)
			expect(fx).to.equal(0)
			expect(fz).to.equal(0)
			-- Plus il est près, plus le recul est grand.
			local near = Reactions.sidestep(0.3, 0, options)
			local far = Reactions.sidestep(1.5, 0, options)
			expect(math.abs(near) > math.abs(far)).to.equal(true)
		end)

		it("le pas de côté se lisse et revient à zéro", function()
			local value = 0
			for _ = 1, 20 do
				value = Reactions.approach(value, 0.9, options.sidestepSpeed * 0.1)
			end
			expect(math.abs(value - 0.9) < 1e-9).to.equal(true)
			for _ = 1, 20 do
				value = Reactions.approach(value, 0, options.sidestepSpeed * 0.1)
			end
			expect(math.abs(value) < 1e-9).to.equal(true)
		end)

		it("regarde un combat proche, pendant sa fenêtre seulement", function()
			expect(Reactions.watchesFight(10, 11, 20, options)).to.equal(true)
			expect(Reactions.watchesFight(10, 11, options.combatRange + 1, options)).to.equal(false)
			expect(Reactions.watchesFight(10, 10 + options.combatWindow + 1, 5, options)).to.equal(
				false
			)
			expect(Reactions.watchesFight(-math.huge, 0, 5, options)).to.equal(false)
		end)

		it("le regard de combat porte plus loin que le regard ordinaire", function()
			local far = Gestures.gaze.range + 10
			-- Joueur droit devant (le corps regarde vers -z, cap 0 : le joueur est à dz < 0).
			expect(Gestures.gazeTarget(0, -far, 0)).to.equal(nil)
			expect(Gestures.gazeTarget(0, -far, 0, options.combatRange) ~= nil).to.equal(true)
		end)
	end)
end
