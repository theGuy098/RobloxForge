--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Data = Loader.load("data", "AmbientParticlesData")
local Logic = Loader.load("logic", "AmbientParticles")
local DayNight = Loader.load("logic", "DayNight")
local LightingData = Loader.load("data", "LightingData")
local VfxRules = Loader.load("logic", "VfxRules")
local WorldPlaces = Loader.load("logic", "WorldPlaces")

local ENGINE_TEXTURES = {
	"rbxasset://textures/particles/smoke_main.dds",
	"rbxasset://textures/particles/sparkles_main.dds",
	"rbxasset://textures/particles/SquareParticle.png",
}
-- Bornes de sécurité d'un émetteur : durée de vie, débit et taille raisonnables pour un téléphone.
local MAX_LIFETIME = 12
-- (le jet de la fontaine est le plus dense : 40 par seconde)
local MAX_RATE = 40
local MAX_SIZE = 30
local STEP_HOURS = 0.25

local function kindOf(id)
	local kind = Logic.kind(id)
	assert(kind ~= nil, "type inconnu : " .. id)
	return kind
end

-- Active un type le temps d'un test (les données gardent leur réglage).
local function withEnabled(id, run)
	local kind = kindOf(id)
	local saved = kind.enabled
	kind.enabled = true
	local ok, err = pcall(run)
	kind.enabled = saved
	assert(ok, err)
end

local function context(overrides)
	local ctx = {
		x = 0,
		z = 0,
		groundY = 10,
		hour = 12,
		material = "Grass",
		speed = 0,
		reducedMotion = false,
		placeId = nil,
		tagged = {},
		rateScale = 1,
	}
	for key, value in overrides or {} do
		ctx[key] = value
	end
	return ctx
end

local function ids(list)
	local out = {}
	for _, item in list do
		table.insert(out, item.id)
	end
	table.sort(out)
	return out
end

local function kinds(list)
	local out = {}
	for _, item in list do
		out[item.kind] = (out[item.kind] or 0) + 1
	end
	return out
end

return function()
	describe("données", function()
		it(
			"n'utilise que des textures du moteur, ou l'orbe dessiné du jeu (bien formé)",
			function()
				expect(string.match(Data.ORB_TEXTURE, "^rbxassetid://%d+$") ~= nil).to.equal(true)
				for _, kind in Data.kinds do
					for _, emitter in kind.emitters do
						local known = table.find(ENGINE_TEXTURES, emitter.texture) ~= nil
						expect(known or emitter.texture == Data.ORB_TEXTURE).to.equal(true)
					end
				end
			end
		)

		it("borne durée de vie, débit et taille de chaque émetteur", function()
			for _, kind in Data.kinds do
				for _, emitter in kind.emitters do
					expect(emitter.lifetime[2] <= MAX_LIFETIME).to.equal(true)
					expect(emitter.lifetime[1] > 0 and emitter.lifetime[1] <= emitter.lifetime[2]).to.equal(
						true
					)
					expect(emitter.rate > 0 and emitter.rate <= MAX_RATE).to.equal(true)
					for _, point in emitter.size do
						expect(point[2] > 0 and point[2] <= MAX_SIZE).to.equal(true)
					end
				end
			end
		end)

		it("décrit des courbes de 0 à 1, croissantes, aux valeurs valides", function()
			for _, kind in Data.kinds do
				for _, emitter in kind.emitters do
					for _, curve in { emitter.size, emitter.transparency, emitter.color } do
						expect(curve[1][1]).to.equal(0)
						expect(curve[#curve][1]).to.equal(1)
						for i = 2, #curve do
							expect(curve[i][1] > curve[i - 1][1]).to.equal(true)
						end
					end
					for _, point in emitter.transparency do
						expect(point[2] >= 0 and point[2] <= 1).to.equal(true)
					end
					for _, point in emitter.color do
						for i = 2, 4 do
							expect(point[i] >= 0 and point[i] <= 255).to.equal(true)
						end
					end
				end
			end
		end)

		it("a des identifiants uniques et des ancrages connus", function()
			local seen = {}
			for _, kind in Data.kinds do
				expect(seen[kind.id]).to.equal(nil)
				seen[kind.id] = true
				expect(table.find({ "tag", "place", "feet", "ring" }, kind.anchor) ~= nil).to.equal(
					true
				)
				if kind.anchor == "tag" then
					expect(type(kind.tag)).to.equal("string")
				end
				if kind.anchor == "ring" then
					expect(kind.ringRadius).to.be.ok()
					expect(kind.ringRadius[2] <= Data.RANGE).to.equal(true)
				end
			end
		end)

		it(
			"place les ancres de ville dans la ville, à moins de 80 studs du centre de la zone",
			function()
				for id, place in Data.places do
					local city = WorldPlaces.byId(false, id)
					expect(city).to.be.ok()
					for _, anchor in place.anchors do
						expect(Logic.kind(anchor.kind)).to.be.ok()
						local distance =
							math.sqrt((anchor.x - city.x) ^ 2 + (anchor.z - city.z) ^ 2)
						expect(distance <= city.radius).to.equal(true)
					end
				end
			end
		)
	end)

	describe("plafond par qualité", function()
		it("laisse au moins 70 % du plafond de particules au combat", function()
			for _, preset in { "tres_bas", "bas", "moyen", "haut" } do
				local cap = VfxRules.particleCap(preset)
				local allowance = Logic.allowance(cap)
				expect(allowance <= cap * 0.3 + 1e-9).to.equal(true)
				expect(allowance > 0).to.equal(true)
			end
		end)

		it("loge au moins une source de chaque type dans la qualité la plus basse", function()
			local allowance = Logic.allowance(VfxRules.particleCap("tres_bas"))
			local tier = Logic.tier("tres_bas")
			for _, kind in Data.kinds do
				expect(Logic.steadyCount(kind) * tier.rateScale <= allowance).to.equal(true)
			end
		end)

		it("ne dépasse jamais slots ni allowance, même avec cent candidats", function()
			local candidates = {}
			for i = 1, 100 do
				local kind = Data.kinds[i % #Data.kinds + 1]
				table.insert(candidates, {
					id = kind.id .. ":" .. i,
					kind = kind.id,
					x = i,
					z = 0,
					distance = i * 0.5,
					weight = 1,
					demand = Logic.steadyCount(kind),
					priority = kind.priority,
					tagged = false,
				})
			end
			for _, preset in { "tres_bas", "bas", "moyen", "haut" } do
				local tier = Logic.tier(preset)
				local allowance = Logic.allowance(VfxRules.particleCap(preset))
				local chosen =
					Logic.select(candidates, { slots = tier.slots, allowance = allowance })
				expect(#chosen <= tier.slots).to.equal(true)
				local used = 0
				for _, choice in chosen do
					used += choice.candidate.demand * choice.grant
					expect(choice.grant >= Data.MIN_GRANT).to.equal(true)
				end
				expect(used <= allowance + 1e-6).to.equal(true)
				for kindId, count in kinds(chosen) do
					expect(count <= kindOf(kindId).maxSlots).to.equal(true)
				end
			end
		end)
	end)

	describe("plafond partagé avec le combat (qualité basse)", function()
		local cap = VfxRules.particleCap("bas")
		local allowance = Logic.allowance(cap)

		it("garde l'ambiance au plus à 30 % du plafond et laisse 70 % au combat", function()
			expect(cap).to.equal(150)
			expect(allowance).to.equal(45)
			-- Ambiance pleine : le joueur garde au moins 105 particules de combat.
			expect(VfxRules.admitParticles(allowance, 400, cap, true)).to.equal(cap - allowance)
		end)

		it(
			"cède la place quand le combat sature : l'ambiance ne reçoit plus rien au-delà de 80 %",
			function()
				-- Combat des autres joueurs ou monstres à 100 : il reste 20 particules à l'ambiance, pas plus.
				expect(VfxRules.admitParticles(100, 45, cap, false)).to.equal(20)
				expect(VfxRules.admitParticles(120, 45, cap, false)).to.equal(0)
				-- Combat du joueur local à 150 : plus rien pour l'ambiance, et inversement le total ne dépasse pas 150.
				expect(VfxRules.admitParticles(cap, 45, cap, false)).to.equal(0)
				local live = allowance
				live += VfxRules.admitParticles(live, 500, cap, true)
				expect(live).to.equal(cap)
			end
		)

		it(
			"ne demande jamais plus que l'allocation, même avec toutes les sources à portée",
			function()
				local tier = Logic.tier("bas")
				local candidates = {}
				for i, kind in Data.kinds do
					table.insert(candidates, {
						id = kind.id .. ":" .. i,
						kind = kind.id,
						x = 0,
						z = 0,
						distance = 10,
						weight = 1,
						demand = Logic.steadyCount(kind) * tier.rateScale,
						priority = kind.priority,
						tagged = false,
					})
				end
				local used = 0
				for _, choice in
					Logic.select(candidates, { slots = tier.slots, allowance = allowance })
				do
					used += choice.candidate.demand * choice.grant
				end
				expect(used <= allowance + 1e-6).to.equal(true)
			end
		)
	end)

	describe("heure (accord avec le cycle jour/nuit)", function()
		it("applique un fondu et passe minuit", function()
			local window = { from = 20, to = 5, fade = 0.5 }
			expect(Logic.dayWeight(window, 19.9)).to.equal(0)
			expect(Logic.dayWeight(window, 20)).to.equal(0)
			expect(math.abs(Logic.dayWeight(window, 20.25) - 0.5) < 1e-9).to.equal(true)
			expect(Logic.dayWeight(window, 23)).to.equal(1)
			expect(Logic.dayWeight(window, 2)).to.equal(1)
			expect(Logic.dayWeight(window, 5.5)).to.equal(0)
			expect(Logic.dayWeight(window, 12)).to.equal(0)
			expect(Logic.dayWeight(nil, 3)).to.equal(1)
		end)

		it("ne montre les lucioles que dans la phase « nuit » de DayNight", function()
			local window = kindOf("fireflies").hours
			local full = 0
			local hour = 0
			while hour < 24 do
				local weight = Logic.dayWeight(window, hour)
				if weight > 0 then
					expect(DayNight.phase(hour)).to.equal("nuit")
				end
				if DayNight.phase(hour) == "jour" or DayNight.phase(hour) == "crepuscule" then
					expect(weight).to.equal(0)
				end
				if weight == 1 then
					full += 1
				end
				hour += STEP_HOURS
			end
			expect(full > 0).to.equal(true)
		end)

		it(
			"pose la brume à l'aube, au maximum à l'heure la plus brumeuse de l'aube de LightingData",
			function()
				local window = kindOf("mist").hours
				local hazeHour, haze = nil, -1
				for _, frame in LightingData.keyframes do
					if DayNight.phase(frame.hour) == "aube" and frame.atmosphereHaze > haze then
						hazeHour, haze = frame.hour, frame.atmosphereHaze
					end
				end
				expect(hazeHour).to.be.ok()
				expect(Logic.dayWeight(window, hazeHour)).to.equal(1)
				local hour = 0
				while hour < 24 do
					local phase = DayNight.phase(hour)
					if phase == "jour" or phase == "crepuscule" then
						expect(Logic.dayWeight(window, hour)).to.equal(0)
					end
					hour += STEP_HOURS
				end
			end
		)

		it("ne montre le pollen que de jour", function()
			local window = kindOf("pollen").hours
			expect(Logic.dayWeight(window, 12)).to.equal(1)
			expect(Logic.dayWeight(window, 23)).to.equal(0)
			expect(Logic.dayWeight(window, 3)).to.equal(0)
		end)
	end)

	describe("grille des objets étiquetés", function()
		it(
			"ne rend que les objets à portée et suit les ajouts, déplacements et retraits",
			function()
				local grid = Logic.newGrid(32)
				Logic.gridAdd(grid, { key = "a", x = 10, y = 5, z = 10, top = 8 })
				Logic.gridAdd(grid, { key = "b", x = 70, y = 5, z = 0, top = 8 })
				Logic.gridAdd(grid, { key = "c", x = 200, y = 5, z = 0, top = 8 })
				expect(#Logic.gridNear(grid, 0, 0, 80)).to.equal(2)
				expect(#Logic.gridNear(grid, 0, 0, 20)).to.equal(1)
				Logic.gridAdd(grid, { key = "c", x = 5, y = 5, z = 5, top = 8 })
				expect(#Logic.gridNear(grid, 0, 0, 80)).to.equal(3)
				Logic.gridRemove(grid, "a")
				Logic.gridRemove(grid, "inconnu")
				expect(#Logic.gridNear(grid, 0, 0, 80)).to.equal(2)
				Logic.gridRemove(grid, "b")
				Logic.gridRemove(grid, "c")
				expect(next(grid.cells)).to.equal(nil)
			end
		)

		it("gère les coordonnées négatives", function()
			local grid = Logic.newGrid(32)
			Logic.gridAdd(grid, { key = "n", x = -40, y = 0, z = -70, top = 0 })
			expect(#Logic.gridNear(grid, -30, -60, 20)).to.equal(1)
			expect(#Logic.gridNear(grid, 30, 60, 20)).to.equal(0)
		end)
	end)

	describe("ville du joueur", function()
		it("trouve la ville qui contient la position, sinon rien", function()
			local cities = WorldPlaces.cities(false)
			local anse = WorldPlaces.byId(false, "anse_aux_mouettes")
			expect(Logic.placeAt(cities, anse.x, anse.z)).to.equal("anse_aux_mouettes")
			expect(Logic.placeAt(cities, 5000, 5000)).to.equal(nil)
		end)
	end)

	describe("anneau de sources", function()
		it(
			"reste dans l'anneau, est déterministe et garde ses identifiants quand le joueur bouge un peu",
			function()
				local kind = kindOf("mist")
				local first = Logic.ringPoints(kind, 100, 100)
				local again = Logic.ringPoints(kind, 100, 100)
				expect(#first).to.equal(#again)
				expect(#first > 0).to.equal(true)
				for _, point in first do
					local distance = math.sqrt((point.x - 100) ^ 2 + (point.z - 100) ^ 2)
					expect(distance >= kind.ringRadius[1] and distance <= kind.ringRadius[2]).to.equal(
						true
					)
				end
				local moved = {}
				for _, point in Logic.ringPoints(kind, 104, 98) do
					moved[point.id] = point
				end
				local shared = 0
				for _, point in first do
					local other = moved[point.id]
					if other ~= nil then
						shared += 1
						expect(other.x).to.equal(point.x)
						expect(other.z).to.equal(point.z)
					end
				end
				expect(shared >= #first / 2).to.equal(true)
			end
		)
	end)

	describe("choix des sources", function()
		it("ne propose rien au-delà de 80 studs", function()
			withEnabled("chimney", function()
				local ctx = context({
					tagged = {
						OrreChimney = {
							{ key = "near", x = 30, y = 10, z = 0, top = 14 },
							{ key = "far", x = 95, y = 10, z = 0, top = 14 },
						},
					},
				})
				local list = {}
				for _, candidate in Logic.candidates(ctx) do
					expect(candidate.distance <= Data.RANGE).to.equal(true)
					if candidate.kind == "chimney" then
						table.insert(list, candidate)
					end
				end
				expect(#list).to.equal(1)
				expect(list[1].id).to.equal("chimney:near")
				expect(list[1].y).to.equal(14)
			end)
		end)

		it("pose les lueurs du soir dans les arbres étiquetés, le soir seulement", function()
			local tagged = { OrreLueurs = { { key = "t1", x = 20, y = 10, z = 0, top = 30 } } }
			local function eveil(hour)
				local count = 0
				for _, candidate in Logic.candidates(context({ hour = hour, tagged = tagged })) do
					if candidate.kind == "eveil" then
						count += 1
						expect(candidate.y).to.equal(30)
					end
				end
				return count
			end
			expect(kindOf("eveil").enabled).to.equal(true)
			expect(eveil(19)).to.equal(1)
			expect(eveil(12)).to.equal(0)
			expect(eveil(2)).to.equal(0)
		end)

		it(
			"ignore les types désactivés dans les données (lucioles : déjà des pièces Neon dans MapAnimController)",
			function()
				local seen = kinds(Logic.candidates(context({ hour = 23 })))
				expect(seen.fireflies).to.equal(nil)
			end
		)

		it("reprend la fumée des cheminées et la fontaine de MapAnimController", function()
			expect(kindOf("chimney").enabled).to.equal(true)
			expect(kindOf("fountain").enabled).to.equal(true)
			expect(kindOf("chimney").tag).to.equal("OrreChimney")
			expect(kindOf("fountain").tag).to.equal("OrreFountain")
		end)

		it(
			"pose forge, fontaine et cheminées sur les ancres de la ville, quel que soit le type",
			function()
				local places = {
					anse = {
						anchors = {
							{ kind = "forge", x = -22, y = 14, z = 268 },
							{ kind = "fountain", x = 2, y = 14, z = 286 },
							{ kind = "chimney", x = 30, y = 20, z = 260 },
						},
					},
				}
				local seen =
					kinds(Logic.candidates(context({ x = 0, z = 270, placeId = "anse" }), places))
				expect(seen.forge).to.equal(1)
				expect(seen.fountain).to.equal(1)
				expect(seen.chimney).to.equal(1)
				local outside = kinds(Logic.candidates(context({ x = 0, z = 270 }), places))
				expect(outside.forge).to.equal(nil)
			end
		)

		it("fusionne un objet étiqueté et une ancre de ville au même endroit", function()
			local places = { anse = { anchors = { { kind = "forge", x = -22, y = 14, z = 268 } } } }
			local ctx = context({
				x = 0,
				z = 270,
				placeId = "anse",
				tagged = { Forge = { { key = "anvil", x = -21, y = 13, z = 268.5, top = 14.5 } } },
			})
			local list = Logic.candidates(ctx, places)
			expect(kinds(list).forge).to.equal(2)
			local kept = 0
			for _, choice in Logic.select(list, { slots = 8, allowance = 1000 }) do
				if choice.kind == "forge" then
					kept += 1
				end
			end
			expect(kept).to.equal(1)
		end)

		it("fait briller les lucioles la nuit sur l'herbe, pas de jour ni sur la roche", function()
			withEnabled("fireflies", function()
				expect((kinds(Logic.candidates(context({ hour = 23 }))).fireflies or 0) > 0).to.equal(
					true
				)
				expect(kinds(Logic.candidates(context({ hour = 12 }))).fireflies).to.equal(nil)
				expect(kinds(Logic.candidates(context({ hour = 23, material = "Rock" }))).fireflies).to.equal(
					nil
				)
			end)
		end)

		it(
			"soulève la poussière sur les sols secs, plus fort en marchant, jamais sur l'herbe",
			function()
				local still = Logic.candidates(context({ material = "Ground", speed = 0 }))
				local walking =
					Logic.candidates(context({ material = "Ground", speed = Data.WALK_SPEED }))
				local grass =
					Logic.candidates(context({ material = "Grass", speed = Data.WALK_SPEED }))
				local function dust(list)
					for _, candidate in list do
						if candidate.kind == "dust" then
							return candidate
						end
					end
					return nil
				end
				expect(dust(still)).to.be.ok()
				expect(dust(walking).weight > dust(still).weight).to.equal(true)
				expect(dust(grass)).to.equal(nil)
			end
		)

		it("pose les embruns sur les ancres de la ville du joueur seulement", function()
			local places = {
				port = {
					anchors = {
						{ kind = "spray", x = 20, y = 1, z = 0 },
						{ kind = "spray", x = 400, y = 1, z = 0 },
					},
				},
			}
			local inPort = Logic.candidates(context({ placeId = "port" }), places)
			local spray = {}
			for _, candidate in inPort do
				if candidate.kind == "spray" then
					table.insert(spray, candidate)
				end
			end
			expect(#spray).to.equal(1)
			expect(spray[1].y).to.equal(1)
			local outside = Logic.candidates(context({ placeId = nil }), places)
			for _, candidate in outside do
				expect(candidate.kind ~= "spray").to.equal(true)
			end
		end)

		it("coupe ou adoucit les sources sous mouvement réduit", function()
			local normal = Logic.candidates(
				context({ material = "Ground", speed = Data.WALK_SPEED, hour = 6 })
			)
			local calm = Logic.candidates(context({
				material = "Ground",
				speed = Data.WALK_SPEED,
				hour = 6,
				reducedMotion = true,
			}))
			expect(kinds(normal).dust).to.be.ok()
			expect(kinds(calm).dust).to.equal(nil)
			local mistNormal, mistCalm = 0, 0
			for _, candidate in normal do
				if candidate.kind == "mist" then
					mistNormal = math.max(mistNormal, candidate.weight)
				end
			end
			for _, candidate in calm do
				if candidate.kind == "mist" then
					mistCalm = math.max(mistCalm, candidate.weight)
				end
			end
			expect(mistNormal > 0).to.equal(true)
			expect(math.abs(mistCalm - mistNormal * kindOf("mist").calmScale) < 1e-9).to.equal(true)
		end)

		it("donne des demandes proportionnelles au débit de la qualité", function()
			local full = Logic.candidates(
				context({ material = "Ground", speed = Data.WALK_SPEED, rateScale = 1 })
			)
			local half = Logic.candidates(
				context({ material = "Ground", speed = Data.WALK_SPEED, rateScale = 0.5 })
			)
			expect(math.abs(half[1].demand * 2 - full[1].demand) < 1e-9).to.equal(true)
		end)

		it("garde une source active quand une autre vaut presque autant (pas de saut)", function()
			local function candidate(id, distance)
				return {
					id = id,
					kind = "mist",
					x = 0,
					z = 0,
					distance = distance,
					weight = 1,
					demand = 5,
					priority = 6,
					tagged = false,
				}
			end
			local a, b = candidate("mist:a", 40), candidate("mist:b", 38)
			local limits = { slots = 1, allowance = 100, previous = { ["mist:a"] = true } }
			expect(Logic.select({ a, b }, limits)[1].id).to.equal("mist:a")
			limits.previous = {}
			expect(Logic.select({ a, b }, limits)[1].id).to.equal("mist:b")
		end)

		it(
			"réduit la part accordée quand il reste peu de plafond, et laisse de côté sous le minimum",
			function()
				local function candidate(id, demand)
					return {
						id = id,
						kind = "forge",
						x = 0,
						z = 0,
						distance = 10,
						weight = 1,
						demand = demand,
						priority = 1,
						tagged = true,
					}
				end
				local chosen = Logic.select(
					{ candidate("forge:a", 10) },
					{ slots = 4, allowance = 6 }
				)
				expect(#chosen).to.equal(1)
				expect(math.abs(chosen[1].grant - 0.6) < 1e-9).to.equal(true)
				expect(#Logic.select({ candidate("forge:a", 10) }, { slots = 4, allowance = 2 })).to.equal(
					0
				)
			end
		)

		it("est déterministe : mêmes entrées, mêmes choix", function()
			local ctx = context({ material = "Ground", speed = 8, hour = 6 })
			local first = ids(Logic.select(Logic.candidates(ctx), { slots = 6, allowance = 40 }))
			local second = ids(Logic.select(Logic.candidates(ctx), { slots = 6, allowance = 40 }))
			expect(table.concat(first, ",")).to.equal(table.concat(second, ","))
		end)
	end)
end
