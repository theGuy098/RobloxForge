--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local FootstepPlan = Loader.load("logic", "FootstepPlan")

-- Fait avancer l'état de `ticks` pas de `dt` secondes, à vitesse et posture constantes ; renvoie
-- les numéros des pas joués, dans l'ordre.
local function run(
	ticks: number,
	dt: number,
	speed: number,
	running: boolean,
	grounded: boolean
): { number }
	local state = FootstepPlan.initial()
	local played = {}
	for _ = 1, ticks do
		local played_step
		state, played_step = FootstepPlan.advance(state, dt, speed, running, grounded)
		if played_step ~= nil then
			table.insert(played, played_step)
		end
	end
	return played
end

return function()
	describe("premier pas et cadence", function()
		it("joue un pas dès le premier mouvement", function()
			local _, played = FootstepPlan.advance(FootstepPlan.initial(), 0.1, 2.4, false, true)
			expect(played).to.equal(0)
		end)

		it("ne joue rien à l'arrêt", function()
			local _, played = FootstepPlan.advance(FootstepPlan.initial(), 0.1, 0, false, true)
			expect(played).to.never.be.ok()
		end)

		it("attend l'intervalle de marche entre deux pas", function()
			-- Marche à 2,4 studs/s : un pas toutes les 1,0 s. Le premier pas est au tick 1, le suivant
			-- après quatre ticks de 0,25 s, soit au tick 5.
			local played = run(5, 0.25, 2.4, false, true)
			expect(#played).to.equal(2)
			expect(played[1]).to.equal(0)
			expect(played[2]).to.equal(1)
		end)

		it("numérote les pas dans l'ordre", function()
			local played = run(16, 0.25, 2.4, false, true)
			expect(played[1]).to.equal(0)
			expect(played[2]).to.equal(1)
			expect(played[3]).to.equal(2)
			expect(played[4]).to.equal(3)
		end)

		it("marque plus de pas en vitesse qu'en marche lente", function()
			local slow = run(40, 0.25, 2.4, false, true)
			local fast = run(40, 0.25, 6, false, true)
			expect(#fast > #slow).to.be.ok()
		end)

		it("utilise un pas plus long en course qu'en marche", function()
			-- Même vitesse : la course a un pas plus long, donc moins de pas.
			local walking = run(40, 0.25, 4, false, true)
			local running = run(40, 0.25, 4, true, true)
			expect(#running < #walking).to.be.ok()
		end)
	end)

	describe("garde-fous", function()
		it("ne joue aucun pas en l'air, même à vitesse de marche", function()
			local played = run(40, 0.25, 2.4, false, false)
			expect(#played).to.equal(0)
		end)

		it("rejoue un pas immédiatement après un retour au sol", function()
			local state = FootstepPlan.initial()
			state = FootstepPlan.advance(state, 0.1, 2.4, false, true)
			state = FootstepPlan.advance(state, 0.1, 2.4, false, false)
			local _, landed = FootstepPlan.advance(state, 0.1, 2.4, false, true)
			expect(landed).to.be.ok()
		end)

		it("garde le numéro de pas après un saut", function()
			local state = FootstepPlan.initial()
			state, _ = FootstepPlan.advance(state, 0.1, 2.4, false, true)
			state, _ = FootstepPlan.advance(state, 0.1, 2.4, false, false)
			local _, landed = FootstepPlan.advance(state, 0.1, 2.4, false, true)
			expect(landed).to.equal(1)
		end)

		it("ne produit pas de rafale après une longue pause", function()
			local _, played = FootstepPlan.advance({ elapsed = 0, step = 0 }, 100, 2.4, false, true)
			expect(played).to.never.be.ok()
		end)

		it("ignore un pas de temps invalide sans faire avancer le temps", function()
			local state = { elapsed = 0.5, step = 2 }
			for _, dt in { 0 / 0, -1, math.huge } do
				local next_state, played = FootstepPlan.advance(state, dt, 2.4, false, true)
				expect(played).to.never.be.ok()
				expect(next_state.elapsed).to.equal(0.5)
			end
		end)

		it("ne joue rien si la vitesse est invalide", function()
			for _, speed in { 0 / 0, math.huge, nil, "vite" } do
				local _, played =
					FootstepPlan.advance(FootstepPlan.initial(), 0.25, speed, false, true)
				expect(played).to.never.be.ok()
			end
		end)

		it("ne joue rien si la posture au sol est inconnue", function()
			local _, played = FootstepPlan.advance(FootstepPlan.initial(), 0.25, 2.4, false, nil)
			expect(played).to.never.be.ok()
		end)
	end)

	describe("déterminisme", function()
		it("donne la même suite de pas pour les mêmes entrées", function()
			local first = run(60, 0.1, 5, true, true)
			local second = run(60, 0.1, 5, true, true)
			expect(#first).to.equal(#second)
			for index = 1, #first do
				expect(first[index]).to.equal(second[index])
			end
		end)

		it("ne modifie pas l'état précédent", function()
			local state = { elapsed = 0.5, step = 3 }
			FootstepPlan.advance(state, 0.25, 2.4, false, true)
			expect(state.elapsed).to.equal(0.5)
			expect(state.step).to.equal(3)
		end)
	end)
end
