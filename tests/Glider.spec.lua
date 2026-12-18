--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Glider = Loader.load("logic", "Glider")

local CONFIG = Glider.CONFIG
local DT = 0.1

-- Joueur sur une falaise de `height` studs, le sol en bas à y = 0, regard vers -Z.
local function onCliff(height: number)
	local state = Glider.new(0, height, 0, 0, -1)
	state.groundY = 0
	return state
end

-- Avance `seconds` de simulation par pas de DT avec la même entrée ; s'arrête à l'atterrissage.
local function run(state, input, seconds: number)
	local current = state
	local elapsed = 0
	while elapsed < seconds and not current.landed do
		current = Glider.step(current, input, DT)
		elapsed += DT
	end
	return current
end

local DEPLOY = { tilt = 0, deploy = true }
local NO_DEPLOY = { tilt = 0, deploy = false }

-- Un état en vol déjà planant, prêt à mesurer la vitesse.
local function gliding(tilt: number)
	-- Haute falaise : assez de hauteur pour tenir plusieurs secondes de vol sans toucher le sol.
	local state = onCliff(300)
	state.airborne = 1
	return Glider.step(state, { tilt = tilt, deploy = true }, DT)
end

return function()
	describe("conditions de déploiement", function()
		it("démarre au sol, non planant, endurance pleine", function()
			local state = Glider.new(0, 10, 0, 0, -1)
			expect(state.gliding).to.equal(false)
			expect(state.endurance).to.equal(CONFIG.enduranceMax)
		end)

		it("normalise la direction de vol", function()
			local state = Glider.new(0, 10, 0, 0, -5)
			expect(state.hx).to.be.near(0, 1e-9)
			expect(state.hz).to.be.near(-1, 1e-9)
		end)

		it("prend -Z comme direction de secours pour un vecteur nul", function()
			local state = Glider.new(0, 10, 0, 0, 0)
			expect(state.hx).to.equal(0)
			expect(state.hz).to.equal(-1)
		end)

		it("refuse le déploiement avant 0,4 s dans les airs", function()
			local state = onCliff(100)
			state.airborne = 0.3
			local ok, reason = Glider.canDeploy(state)
			expect(ok).to.equal(false)
			expect(reason).to.equal("too_soon")
		end)

		it("refuse le déploiement à moins de 12 studs du sol", function()
			local state = onCliff(11)
			state.airborne = 1
			local ok, reason = Glider.canDeploy(state)
			expect(ok).to.equal(false)
			expect(reason).to.equal("too_low")
		end)

		it("refuse le déploiement sans endurance", function()
			local state = onCliff(100)
			state.airborne = 1
			state.endurance = 0
			local ok, reason = Glider.canDeploy(state)
			expect(ok).to.equal(false)
			expect(reason).to.equal("no_endurance")
		end)

		it("refuse de redéployer un planeur déjà ouvert", function()
			local state = gliding(0)
			local ok, reason = Glider.canDeploy(state)
			expect(ok).to.equal(false)
			expect(reason).to.equal("already_gliding")
		end)

		it("accepte le déploiement après 0,4 s et à 12 studs ou plus", function()
			local state = onCliff(12)
			state.airborne = 0.4
			local ok, reason = Glider.canDeploy(state)
			expect(ok).to.equal(true)
			expect(reason).to.equal(nil)
		end)

		it("ouvre le planeur et mémorise l'altitude de déploiement", function()
			local state = onCliff(100)
			state.airborne = 1
			local after = Glider.step(state, DEPLOY, DT)
			expect(after.gliding).to.equal(true)
			-- Le déploiement intervient pendant le pas : l'altitude de départ est entre l'arrivée et le début.
			expect(after.launchY <= state.y).to.equal(true)
			expect(after.launchY >= after.y).to.equal(true)
		end)

		it("ne déploie pas sans demande explicite", function()
			local state = onCliff(100)
			state.airborne = 1
			expect(Glider.step(state, NO_DEPLOY, DT).gliding).to.equal(false)
		end)
	end)

	describe("chute et vitesse en vol", function()
		it("ne freine pas une chute sans planeur (gravité libre)", function()
			local state = onCliff(120)
			local after = run(state, NO_DEPLOY, 0.5)
			expect(after.vy < -CONFIG.maxFallSpeed).to.equal(true)
		end)

		it("ne dépasse jamais -18 studs/s en vol plané", function()
			local state = onCliff(300)
			state.airborne = 1
			local current = Glider.step(state, DEPLOY, DT)
			for _ = 1, 60 do
				current = Glider.step(current, { tilt = 1, deploy = true }, DT)
				expect(current.vy >= -CONFIG.maxFallSpeed - 1e-9).to.equal(true)
			end
		end)

		it("freine davantage à plat qu'en piqué (plafond de -9 studs/s à plat)", function()
			local flat = gliding(0)
			local flatFall = flat
			for _ = 1, 60 do
				flatFall = Glider.step(flatFall, { tilt = 0, deploy = false }, DT)
			end
			expect(flatFall.vy).to.be.near(-CONFIG.maxFallSpeed * 0.5, 1e-9)
		end)

		it("avance à 24 studs/s à l'horizontale", function()
			local start = gliding(0)
			local after = Glider.step(start, { tilt = 0, deploy = false }, 0.5)
			local speed = math.sqrt((after.x - start.x) ^ 2 + (after.z - start.z) ^ 2) / 0.5
			expect(speed).to.be.near(CONFIG.forwardMin, 1e-6)
		end)

		it("avance à 40 studs/s en piqué", function()
			local start = gliding(1)
			local after = Glider.step(start, { tilt = 1, deploy = false }, 0.5)
			local speed = math.sqrt((after.x - start.x) ^ 2 + (after.z - start.z) ^ 2) / 0.5
			expect(speed).to.be.near(CONFIG.forwardMax, 1e-6)
		end)

		it("ne se déplace pas horizontalement en chute libre", function()
			local state = onCliff(50)
			local after = run(state, NO_DEPLOY, 0.3)
			expect(after.x).to.equal(state.x)
			expect(after.z).to.equal(state.z)
		end)

		it("consomme plus d'endurance en piqué qu'à plat", function()
			local start = gliding(0)
			local flat = Glider.step(start, { tilt = 0, deploy = false }, 1)
			local dive = Glider.step(start, { tilt = 1, deploy = false }, 1)
			local flatUse = start.endurance - flat.endurance
			local diveUse = start.endurance - dive.endurance
			expect(flatUse).to.be.near(CONFIG.drainBase, 1e-6)
			expect(diveUse).to.be.near(CONFIG.drainBase + CONFIG.drainTilt, 1e-6)
		end)

		it("décroche quand l'endurance est épuisée", function()
			local state = onCliff(100)
			state.airborne = 1
			state.endurance = 0.5
			local started = Glider.step(state, DEPLOY, DT)
			-- Une seconde de vol suffit à épuiser le reste.
			local stalled = Glider.step(started, { tilt = 1, deploy = true }, 1)
			expect(stalled.gliding).to.equal(false)
			expect(stalled.endurance).to.equal(0)
		end)

		it("gère une inclinaison invalide comme l'horizontale", function()
			local start = gliding(0)
			local nan = Glider.step(start, { tilt = 0 / 0, deploy = false }, 0.5)
			local flat = Glider.step(start, { tilt = 0, deploy = false }, 0.5)
			expect(nan.x).to.be.near(flat.x, 1e-9)
			expect(nan.z).to.be.near(flat.z, 1e-9)
		end)
	end)

	describe("plafond d'altitude", function()
		it("ne monte pas au-delà de 30 studs au-dessus du déploiement", function()
			local start = gliding(0)
			local current = start
			for _ = 1, 100 do
				current = Glider.step(current, { tilt = 0, deploy = true, updraft = 200 }, DT)
			end
			expect(current.y <= start.launchY + CONFIG.ceilingRise + 1e-9).to.equal(true)
		end)

		it("ignore le courant ascendant quand le planeur est fermé", function()
			local state = onCliff(50)
			local after = Glider.step(state, { tilt = 0, deploy = false, updraft = 200 }, DT)
			expect(after.y < state.y).to.equal(true)
		end)
	end)

	describe("atterrissage", function()
		it("atterrit en douceur sous le planeur", function()
			local state = onCliff(60)
			state.airborne = 1
			local landed = run(Glider.step(state, DEPLOY, DT), { tilt = 0, deploy = true }, 30)
			expect(landed.landed).to.equal(true)
			expect(landed.gliding).to.equal(false)
			expect(landed.y).to.equal(0)
			local kind, fraction = Glider.landing(landed.impactSpeed)
			expect(kind).to.equal("soft")
			expect(fraction).to.equal(0)
		end)

		it("remet l'altitude de chute à zéro au sol", function()
			local landed = run(onCliff(20), NO_DEPLOY, 10)
			expect(landed.landed).to.equal(true)
			expect(landed.airborne).to.equal(0)
			expect(landed.vy).to.equal(0)
		end)

		it("signale un atterrissage en chute libre comme dur", function()
			local landed = run(onCliff(120), NO_DEPLOY, 10)
			expect(landed.landed).to.equal(true)
			local kind = Glider.landing(landed.impactSpeed)
			expect(kind).to.equal("hard")
		end)

		it("ne déclenche pas d'atterrissage tant qu'on est en l'air", function()
			local after = Glider.step(onCliff(100), NO_DEPLOY, DT)
			expect(after.landed).to.equal(false)
		end)

		it("classe les impacts selon la vitesse", function()
			expect(select(1, Glider.landing(0))).to.equal("soft")
			expect(select(1, Glider.landing(18))).to.equal("soft")
			expect(select(1, Glider.landing(19))).to.equal("hard")
			local _, low = Glider.landing(19)
			expect(low > 0 and low < 0.02).to.equal(true)
			local kind, full = Glider.landing(180)
			expect(kind).to.equal("hard")
			expect(full).to.equal(1)
			local _, capped = Glider.landing(999)
			expect(capped).to.equal(1)
		end)

		it("traite une vitesse d'impact invalide comme un atterrissage doux", function()
			local kind, fraction = Glider.landing(0 / 0)
			expect(kind).to.equal("soft")
			expect(fraction).to.equal(0)
		end)
	end)

	describe("robustesse et déterminisme", function()
		it("produit le même résultat pour les mêmes entrées", function()
			local a = gliding(0.5)
			local b = gliding(0.5)
			for _ = 1, 20 do
				a = Glider.step(a, { tilt = 0.5, deploy = true }, DT)
				b = Glider.step(b, { tilt = 0.5, deploy = true }, DT)
			end
			expect(a.x).to.equal(b.x)
			expect(a.y).to.equal(b.y)
			expect(a.endurance).to.equal(b.endurance)
		end)

		it("ne modifie jamais l'état reçu", function()
			local state = onCliff(100)
			state.airborne = 1
			local y, airborne = state.y, state.airborne
			Glider.step(state, DEPLOY, DT)
			expect(state.y).to.equal(y)
			expect(state.airborne).to.equal(airborne)
			expect(state.gliding).to.equal(false)
		end)

		it("ignore un pas de temps nul, négatif ou invalide", function()
			local state = onCliff(100)
			expect(Glider.step(state, DEPLOY, 0)).to.equal(state)
			expect(Glider.step(state, DEPLOY, -1)).to.equal(state)
			expect(Glider.step(state, DEPLOY, 0 / 0)).to.equal(state)
		end)

		it("s'arrête au sol même avec un pas de temps très long", function()
			local after = Glider.step(onCliff(5), NO_DEPLOY, 100)
			expect(after.landed).to.equal(true)
			expect(after.y).to.equal(0)
		end)

		it(
			"utilise une configuration personnalisée à la place des valeurs par défaut",
			function()
				local custom = table.clone(CONFIG)
				custom.maxFallSpeed = 5
				local state = onCliff(100)
				state.airborne = 1
				local current = Glider.step(state, DEPLOY, DT, custom)
				for _ = 1, 40 do
					current = Glider.step(current, { tilt = 1, deploy = true }, DT, custom)
				end
				expect(current.vy >= -5 - 1e-9).to.equal(true)
			end
		)

		it("fixe des plafonds cohérents avec le reste du jeu", function()
			expect(CONFIG.maxFallSpeed).to.equal(18)
			expect(CONFIG.maxSpeedStudsPerSecond >= CONFIG.forwardMax).to.equal(true)
			expect(CONFIG.minHeight).to.equal(12)
			expect(CONFIG.minAirSeconds).to.equal(0.4)
		end)
	end)
end
