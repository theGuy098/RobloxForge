--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local HazardData = Loader.load("data", "HazardData")
local RegionMap = Loader.load("data", "RegionMap")
local Hazard = Loader.load("logic", "Hazard")
local Tides = Loader.load("logic", "Tides")
local Wind = Loader.load("logic", "Wind")
local Seeded = Loader.load("logic", "Seeded")
local Texts = (require :: any)(
	if game ~= nil
		then game:GetService("ReplicatedStorage").Shared.data.textes.Monde
		else "../src/shared/data/textes/Monde"
)

local NAN = 0 / 0

-- Pire contexte possible pour chaque règle (tout ce qui remplit la jauge en même temps).
local function harsh(now: number)
	local angle = Wind.at(now)
	return {
		now = now,
		isNight = true,
		weather = "pluie",
		altitude = 900,
		moveX = -math.cos(angle) * 26,
		moveZ = -math.sin(angle) * 26,
		aloft = true,
		nearLava = true,
		inFracture = true,
		inTidalZone = true,
	}
end

local function walk(regionId, items, seed, haltEvery, haltSeconds)
	local random = Seeded.new(seed)
	local state = Hazard.newState()
	local moment = math.floor(random() * 1e6)
	local travelled, peak, ticks, walking, warnings = 0, 0, 0, 0, 0
	local moveX, moveZ = 1, 0
	local zone = {}
	-- 22 000 studs : la traversée d'une région.
	while travelled < 22000 and ticks < 6000 do
		ticks += 1
		moment += 1
		if ticks % 90 == 1 then
			local angle = random() * 2 * math.pi
			moveX, moveZ = math.cos(angle) * 26, math.sin(angle) * 26
			-- Les zones (sentier, estran, fracture...) durent un tronçon entier, pas une seconde.
			zone = {
				weather = if random() < 0.3 then "pluie" else "clair",
				altitude = random() * 900,
				onPath = random() < 0.3,
				onPontoon = random() < 0.3,
				inTidalZone = random() < 0.6,
				aloft = random() < 0.5,
				nearLava = random() < 0.2,
				inFracture = random() < 0.4,
			}
		end
		local resting = walking >= haltEvery and walking < haltEvery + haltSeconds
		if walking >= haltEvery + haltSeconds then
			walking = 0
		end
		walking += 1
		local ctx = {
			now = moment,
			isNight = (moment % 2400) > 1600,
			weather = zone.weather,
			altitude = zone.altitude,
			moveX = if resting then 0 else moveX,
			moveZ = if resting then 0 else moveZ,
			shelter = resting,
			onPath = zone.onPath,
			onPontoon = zone.onPontoon,
			inTidalZone = zone.inTidalZone,
			aloft = zone.aloft,
			nearLava = zone.nearLava,
			inFracture = zone.inFracture,
		}
		local result = Hazard.step(state, regionId, ctx, items, 1)
		state = result.state
		assert(state.gauge >= 0 and state.gauge <= 100, "state.gauge >= 0 and state.gauge <= 100")
		assert(result.moveSpeed >= 0.4 and result.moveSpeed <= 1.1, "result.moveSpeed >= 0.4 and result.moveSpeed <= 1.1")
		if result.message ~= nil then
			warnings += 1
			assert(Texts.fr[result.message] and Texts.en[result.message], result.message)
		end
		peak = math.max(peak, state.gauge)
		if not resting then
			travelled += 26 * result.moveSpeed
		end
	end
	return { arrived = travelled >= 22000, peak = peak, warnings = warnings }
end

return function()
	describe("Tides", function()
		it("fait un cycle de 40 minutes identique partout", function()
			expect(Tides.PERIOD).to.equal(2400)
			expect(Tides.level(0)).to.equal(0)
			expect(Tides.level(1200)).to.equal(1)
			expect(math.abs(Tides.level(500) - Tides.level(500 + 2400 * 1000)) < 1e-9).to.equal(
				true
			)
		end)

		it("sonne la cloche avant de fermer les passages", function()
			local random = Seeded.new("marees")
			for _ = 1, 500 do
				local now = math.floor(random() * 1e7)
				local left = Tides.secondsUntilClose(now)
				if left ~= nil then
					assert(Tides.isOpen(now + left - 1))
					assert(not Tides.isOpen(now + left + 1), "not Tides.isOpen(now + left + 1)")
					expect(Tides.secondsUntilOpen(now)).to.equal(0)
				else
					local wait = Tides.secondsUntilOpen(now)
					assert(not Tides.isOpen(now + wait - 1) and Tides.isOpen(now + wait + 1), "not Tides.isOpen(now + wait - 1) and Tides.isOpen(now + wait + 1)")
				end
				assert(not (Tides.isOpen(now) and Tides.isCovering(now)), "not (Tides.isOpen(now) and Tides.isCovering(now))")
			end
			expect(Tides.bellRings(0)).to.equal(false)
		end)

		it("supporte une heure abîmée", function()
			expect(Tides.level(NAN)).to.equal(0)
		end)
	end)

	describe("Wind", function()
		it("change toutes les 10 minutes, sans saut, pareil sur tous les serveurs", function()
			for slot = 100, 140 do
				local before = Wind.at(slot * 600 - 0.01)
				local after = Wind.at(slot * 600 + 0.01)
				local gap = math.abs((after - before + math.pi) % (2 * math.pi) - math.pi)
				assert(gap < 0.01, "gap < 0.01")
				local a, force = Wind.at(slot * 600 + 300)
				expect((Wind.at(slot * 600 + 500))).to.equal(a)
				assert(force >= 0.5 and force <= 1, "force >= 0.5 and force <= 1")
			end
		end)

		it("porte ou freine de 10 %", function()
			expect(Wind.speedFactor(0, 10, 0)).to.equal(1.1)
			expect(Wind.speedFactor(0, -10, 0)).to.equal(0.9)
			expect(Wind.speedFactor(0, 0, 0)).to.equal(1)
			expect(Wind.carriesScent(0, 5, 0)).to.equal(true)
		end)

		it("dévie les flèches, moins avec un empennage", function()
			local x = Wind.arrowDrift(0, 1, 2, 0)
			local resisted = Wind.arrowDrift(0, 1, 2, 0.5)
			expect(x).to.equal(16)
			expect(resisted).to.equal(8)
			expect((Wind.arrowDrift(0, 1, NAN, 0))).to.equal(0)
		end)

		it("annonce des tempêtes parfois, et fait tourner les coulées", function()
			local storms = 0
			for slot = 0, 999 do
				if Wind.storm(slot * Wind.STORM_SLOT) then
					storms += 1
					expect(Wind.storm(slot * Wind.STORM_SLOT + Wind.STORM_SECONDS)).to.equal(false)
				end
			end
			expect(storms > 150 and storms < 350).to.equal(true)
			expect(Wind.lavaLayout(0) ~= Wind.lavaLayout(Wind.ERUPTION_PERIOD)).to.equal(true)
		end)
	end)

	describe("Hazard", function()
		it("a une règle par région sauf le Val d'Aube, avec des objets qui suffisent", function()
			for _, region in RegionMap.regions do
				local rule = HazardData.rules[region.id]
				if region.id == "val_d_aube" then
					expect(rule).to.equal(nil)
				else
					local all = {}
					for _, entry in rule.items do
						table.insert(all, entry.id)
					end
					assert(#all >= 2 and Hazard.reduction(region.id, all) >= 0.6, region.id)
					assert(Hazard.reduction(region.id, all) <= HazardData.MAX_REDUCTION, "Hazard.reduction(region.id, all) <= HazardData.MAX_REDUCTION")
					for _, suffix in { "nom", "alerte", "plein" } do
						local key = `monde_{rule.kind}_{suffix}`
						assert(Texts.fr[key] and Texts.en[key], key)
					end
				end
			end
		end)

		it("au pire : au moins 200 s avant le plein, 100 s après l'alerte", function()
			for id in HazardData.rules do
				for slot = 0, 40 do
					local ctx = harsh(slot * 600 + 100)
					assert(Hazard.fillRate(id, ctx, {}) <= HazardData.MAX_FILL, id)
				end
			end
			expect(100 / HazardData.MAX_FILL).to.equal(200)
			expect((100 - HazardData.WARN_AT) / HazardData.MAX_FILL).to.equal(100)
		end)

		it("prévient une fois, puis une fois au plein", function()
			local state, messages = Hazard.newState(), {}
			for i = 1, 500 do
				local r = Hazard.step(state, "marches_sylvestres", { now = i }, {}, 1)
				state = r.state
				if r.message then
					table.insert(messages, r.message)
				end
			end
			expect(#messages).to.equal(2)
			expect(messages[1]).to.equal("monde_brume_alerte")
			expect(messages[2]).to.equal("monde_brume_plein")
		end)

		it("se vide à l'abri, et plus vite autour d'un feu partagé", function()
			local full = { gauge = 100, stage = "epuise" }
			local alone = Hazard.step(full, "couronne_blanche", { now = 0, nearFire = true }, {}, 5)
			local shared = Hazard.step(
				full,
				"couronne_blanche",
				{ now = 0, nearFire = true, othersAtFire = 2 },
				{},
				5
			)
			expect(alone.state.gauge).to.equal(90)
			expect(shared.state.gauge).to.equal(85)
			expect(Hazard.step(full, "val_d_aube", { now = 0 }, {}, 5).state.gauge).to.equal(97)
			expect(Hazard.step(full, nil, { now = 0, shelter = true }, {}, 5).state.gauge).to.equal(
				90
			)
		end)

		it("ralentit de 40 % dans la vase, moins avec des raquettes", function()
			local bare = Hazard.step(nil, "basses_fanges", { now = 0 }, {}, 1)
			local shoes = Hazard.step(nil, "basses_fanges", { now = 0 }, { "raquettes_de_vase" }, 1)
			expect(bare.moveSpeed).to.equal(0.6)
			expect(shoes.moveSpeed).to.equal(0.85)
			expect(
				Hazard.step(nil, "basses_fanges", { now = 0, onPontoon = true }, {}, 1).moveSpeed
			).to.equal(1)
		end)

		it("n'accepte pas les valeurs abîmées ni les grands sauts de temps", function()
			local r = Hazard.step(
				{ gauge = NAN, stage = "x" },
				"confins_brises",
				{ now = NAN, inFracture = true },
				"triche",
				NAN
			)
			expect(r.state.gauge).to.equal(0)
			local jump =
				Hazard.step(nil, "confins_brises", { now = 0, inFracture = true }, nil, 1e9)
			expect(jump.state.gauge <= 2.5).to.equal(true)
			expect(Hazard.reduction("confins_brises", { "faux", 4 })).to.equal(0)
		end)

		it("simulation : préparé, on traverse ; sinon on est affaibli mais prévenu", function()
			for id, rule in HazardData.rules do
				local gear = {}
				for _, entry in rule.items do
					table.insert(gear, entry.id)
				end
				local weakened = 0
				for run = 1, 20 do
					-- Une halte sûre tous les 3 500 studs environ (135 s de course), 30 s d'arrêt.
					local ready = walk(id, gear, `{id}-{run}`, 135, 30)
					assert(ready.arrived, id)
					assert(ready.peak < 100, `{id} préparé épuisé ({ready.peak})`)
					local bare = walk(id, {}, `{id}-{run}`, 135, 30)
					assert(bare.arrived, id)
					assert(bare.peak >= ready.peak, id)
					if bare.peak >= 50 then
						weakened += 1
						assert(bare.warnings >= 1, id)
					end
					-- Sans aucune halte : la traversée reste possible, rien ne tue.
					assert(walk(id, {}, `{id}-{run}`, math.huge, 0).arrived, id)
				end
				if rule.kind ~= "vent" and rule.kind ~= "marees" and rule.kind ~= "hauteur" then
					local tired = walk(id, {}, id, math.huge, 0)
					assert(tired.peak >= 50, `{id} : un voyageur sans rien n'est jamais gêné`)
				end
			end
		end)
	end)
end
