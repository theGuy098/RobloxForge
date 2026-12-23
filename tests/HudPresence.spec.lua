--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local HudPresence = Loader.load("logic", "HudPresence")

local function input(now, extra)
	local out = {
		now = now,
		inCombat = false,
		armed = true,
		help = false,
		covered = false,
		life = 1,
		energy = 1,
	}
	for key, value in extra or {} do
		out[key] = value
	end
	return out
end

return function()
	describe("écran de jeu", function()
		it("ne montre que la marque et l'attaque en exploration", function()
			local memory = HudPresence.memory()
			for now = 0, 60 do
				local view = HudPresence.step(memory, input(now, { purse = "1", objective = nil }))
				expect(view.vitals or view.purse or view.skills or view.objective or view.minimap).to.equal(
					false
				)
				expect(view.mark and view.attack).to.equal(true)
			end
		end)

		it("montre la vie quand elle change, puis l'efface une fois pleine", function()
			local memory = HudPresence.memory()
			HudPresence.step(memory, input(0))
			expect(HudPresence.step(memory, input(1, { life = 0.8 })).vitals).to.equal(true)
			-- Vie entamée : elle reste, même sans changement.
			expect(HudPresence.step(memory, input(30, { life = 0.8 })).vitals).to.equal(true)
			expect(HudPresence.step(memory, input(31, { life = 1 })).vitals).to.equal(true)
			expect(HudPresence.step(memory, input(36, { life = 1 })).vitals).to.equal(false)
			-- L'énergie seule compte aussi.
			expect(HudPresence.step(memory, input(37, { energy = 0.5 })).vitals).to.equal(true)
		end)

		it("ne montre les compétences qu'en combat", function()
			local memory = HudPresence.memory()
			expect(HudPresence.step(memory, input(0)).skills).to.equal(false)
			local fight = HudPresence.step(memory, input(1, { inCombat = true, objective = "a" }))
			expect(fight.skills and fight.vitals).to.equal(true)
			expect(fight.objective).to.equal(false)
			expect(HudPresence.step(memory, input(2)).skills).to.equal(false)
		end)

		it("montre l'objectif quand il change, puis seulement avec l'aide", function()
			local memory = HudPresence.memory()
			expect(HudPresence.step(memory, input(0, { objective = "a" })).objective).to.equal(true)
			expect(HudPresence.step(memory, input(8, { objective = "a" })).objective).to.equal(
				false
			)
			local helped = HudPresence.step(memory, input(9, { objective = "a", help = true }))
			expect(helped.objective and helped.minimap).to.equal(true)
			expect(HudPresence.step(memory, input(10, { objective = "b" })).objective).to.equal(
				true
			)
		end)

		it("montre un gain, pas la première valeur, et cache tout sous une page", function()
			local memory = HudPresence.memory()
			expect(HudPresence.step(memory, input(0, { purse = "10" })).purse).to.equal(false)
			expect(HudPresence.step(memory, input(1, { purse = "12" })).purse).to.equal(true)
			expect(HudPresence.step(memory, input(9, { purse = "12" })).purse).to.equal(false)
			local view = HudPresence.step(
				memory,
				input(10, { covered = true, inCombat = true, help = true, objective = "z" })
			)
			for _, shown in view do
				expect(shown).to.equal(false)
			end
		end)

		it("supporte des valeurs absentes", function()
			local view = HudPresence.step(HudPresence.memory(), {
				now = 0,
				inCombat = false,
				armed = false,
				help = false,
				covered = false,
			})
			expect(view.vitals or view.attack).to.equal(false)
		end)
	end)
end
