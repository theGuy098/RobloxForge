--!nocheck
-- L'écran vide : rien en exploration, l'essentiel au bon moment, jamais de clignotement.
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local HudVisibility = Loader.load("logic", "HudVisibility")

local function inputs(now, changes)
	local base = {
		now = now,
		health = 1,
		energy = 1,
		progress = 100,
		inCombat = false,
		menuOpen = false,
		armed = true,
	}
	for key, value in changes or {} do
		base[key] = value
	end
	return base
end

-- Joue `seconds` secondes à 60 images par seconde ; renvoie l'instant atteint.
local function play(state, from, seconds, changes)
	local frames = math.floor(seconds * 60)
	for i = 1, frames do
		HudVisibility.update(state, inputs(from + i / 60, changes))
	end
	return from + frames / 60
end

return function()
	describe("HudVisibility", function()
		it("ne montre rien en exploration, même à l'arrivée", function()
			local state = HudVisibility.new()
			play(state, 0, 10)
			for _, group in HudVisibility.GROUPS do
				expect(state.alpha[group]).to.equal(0)
			end
		end)

		it("montre la vie dès qu'elle change, puis la cache", function()
			local state = HudVisibility.new()
			local now = play(state, 0, 1)
			now = play(state, now, 0.3, { health = 0.8 })
			expect(state.alpha.health).to.equal(1)
			expect(state.alpha.energy).to.equal(0)
			expect(state.alpha.skills).to.equal(0)
			now = play(state, now, 3, { health = 0.8 })
			expect(state.alpha.health).to.equal(1)
			play(state, now, 2, { health = 0.8 })
			expect(state.alpha.health).to.equal(0)
		end)

		it("garde la vie affichée quand elle est basse", function()
			local state = HudVisibility.new()
			play(state, 0, 30, { health = 0.2 })
			expect(state.alpha.health).to.equal(1)
		end)

		it("montre les compétences en combat, seulement à qui en a", function()
			local state = HudVisibility.new()
			play(state, 0, 1, { inCombat = true })
			expect(state.alpha.skills).to.equal(1)
			expect(state.alpha.health).to.equal(1)
			expect(state.alpha.progress).to.equal(0)
			local novice = HudVisibility.new()
			play(novice, 0, 1, { inCombat = true, armed = false })
			expect(novice.alpha.skills).to.equal(0)
		end)

		it("lever la marque montre tout", function()
			local state = HudVisibility.new()
			play(state, 0, 1, { menuOpen = true })
			for _, group in HudVisibility.GROUPS do
				expect(state.alpha[group]).to.equal(1)
			end
		end)

		it("montre un gain d'argent d'un seul écu", function()
			local state = HudVisibility.new()
			local now = play(state, 0, 1)
			play(state, now, 0.3, { progress = 101 })
			expect(state.alpha.progress).to.equal(1)
		end)

		it("ignore les valeurs illisibles et les arrondis", function()
			local state = HudVisibility.new()
			local now = play(state, 0, 1)
			for _, bad in { 0 / 0, math.huge, "vie", false } do
				now = play(state, now, 0.5, { health = bad, energy = bad })
			end
			now = play(state, now, 0.5, { health = 0.9995 })
			expect(state.alpha.health).to.equal(0)
			expect(state.alpha.energy).to.equal(0)
		end)

		it("apparaît vite, disparaît doucement, sans sauter après un gel", function()
			local state = HudVisibility.new()
			HudVisibility.update(state, inputs(0, { inCombat = true }))
			HudVisibility.update(state, inputs(0.05, { inCombat = true }))
			expect(state.alpha.skills > 0 and state.alpha.skills < 1).to.equal(true)
			play(state, 0.05, 1, { inCombat = true })
			HudVisibility.update(state, inputs(500))
			expect(state.alpha.skills > 0.6).to.equal(true)
			-- Horloge qui recule : rien ne casse.
			HudVisibility.update(state, inputs(3))
			expect(state.alpha.skills <= 1 and state.alpha.skills >= 0).to.equal(true)
		end)

		it("dix minutes de jeu au hasard : bornes tenues, pas de clignotement", function()
			local seed = 4242
			local function random()
				seed = seed * 16807 % 2147483647
				return seed / 2147483647
			end
			local state = HudVisibility.new()
			local health, energy, combat = 1, 1, false
			local flips, direction, before = 0, 0, 0
			for frame = 1, 36000 do
				if random() < 0.004 then
					combat = not combat
				end
				if combat and random() < 0.02 then
					health = math.max(0.05, health - random() * 0.2)
					energy = math.max(0, energy - 0.2)
				end
				health = math.min(1, health + 0.0004)
				energy = math.min(1, energy + 0.003)
				HudVisibility.update(
					state,
					inputs(frame / 60, { health = health, energy = energy, inCombat = combat })
				)
				for _, group in HudVisibility.GROUPS do
					local alpha = state.alpha[group]
					expect(alpha >= 0 and alpha <= 1).to.equal(true)
				end
				if combat then
					expect(
						HudVisibility.wanted(state, inputs(frame / 60, { inCombat = true })).skills
					).to.equal(true)
				end
				local change = state.alpha.health - before
				local sign = if change > 0 then 1 elseif change < 0 then -1 else direction
				if sign ~= direction then
					flips += 1
				end
				direction, before = sign, state.alpha.health
			end
			-- Dix minutes : quelques apparitions, jamais une par seconde.
			expect(flips < 120).to.equal(true)
		end)

		it("l'adoucissement garde les extrêmes", function()
			expect(HudVisibility.eased(0)).to.equal(0)
			expect(HudVisibility.eased(1)).to.equal(1)
			expect(HudVisibility.eased(-3)).to.equal(0)
			expect(HudVisibility.eased(0.5)).to.equal(0.5)
		end)
	end)
end
