--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local HazardData = Loader.load("data", "HazardData")
local RiftData = Loader.load("data", "RiftData")
local RegionMap = Loader.load("data", "RegionMap")
local MaterialData = Loader.load("data", "MaterialData")
local ContinentData = Loader.load("data", "ContinentData")
local Bestiary = Loader.load("data", "Bestiary")
local ModelIds = Loader.load("data", "MonsterModelIds")
local Hazard = Loader.load("logic", "Hazard")
local Rift = Loader.load("logic", "Rift")
local Region = Loader.load("logic", "Region")
local Spawning = Loader.load("logic", "Spawning")
local HudLayout = Loader.load("logic", "HudLayout")
local Tides = Loader.load("logic", "Tides")
local Wind = Loader.load("logic", "Wind")
local Texts = (require :: any)(
	if game ~= nil
		then game:GetService("ReplicatedStorage").Shared.data.textes.DangersFelure
		else "../src/shared/data/textes/DangersFelure"
)

-- Un instant et des circonstances qui remplissent la jauge, puis le relevé qui représente la parade.
local function find(predicate)
	for now = 1, 2000000, 97 do
		if predicate(now) then
			return now
		end
	end
	error("aucun instant trouvé")
end

local function pocket()
	for cx = -40, 40 do
		local x, z = Hazard.fractureOfCell(cx, 3)
		if x then
			return x, z
		end
	end
	error("aucune poche")
end

local function probe(extra)
	local p = { x = 0, z = 0, height = 50, ground = "Grass" }
	for key, value in extra do
		p[key] = value
	end
	return p
end

local function context(region, now, p, extra)
	local ctx = Hazard.zoneFlags(region, p)
	ctx.now = now
	for key, value in extra or {} do
		ctx[key] = value
	end
	return ctx
end

-- Entrée : la jauge monte et prévient avant le plein ; parade : elle ne monte plus ; sortie : elle redescend à 0.
local function cycle(region, bad, safe)
	local state, warned = Hazard.newState(), false
	for _ = 1, 700 do
		local result = Hazard.step(state, region, bad, {}, 1)
		state = result.state
		if result.message and string.find(result.message, "_alerte") then
			warned = state.gauge < 100
		end
	end
	assert(state.gauge >= HazardData.WARN_AT and warned, `{region} : pas d'entrée`)
	assert(Hazard.fillRate(region, safe, {}) == 0, `{region} : la parade ne protège pas`)
	for _ = 1, 200 do
		state = Hazard.step(state, region, safe, {}, 1).state
	end
	assert(state.gauge == 0 and state.stage == "calme", `{region} : pas de sortie`)
end

return function()
	describe("Dangers des régions : entrée, parade, sortie", function()
		it("brume : le chemin", function()
			local p = probe({})
			cycle(
				"marches_sylvestres",
				context("marches_sylvestres", 10, p),
				context("marches_sylvestres", 10, probe({ onRoad = true }))
			)
		end)

		it("marée : monter", function()
			local now = find(Tides.isCovering)
			cycle(
				"cote_des_brisants",
				context("cote_des_brisants", now, probe({ height = 1 })),
				context("cote_des_brisants", now, probe({ height = 30 }))
			)
		end)

		it("vase : un ponton ou la chaussée", function()
			cycle(
				"basses_fanges",
				context("basses_fanges", 10, probe({ ground = "Mud" })),
				context("basses_fanges", 10, probe({ ground = "WoodPlanks" }))
			)
		end)

		it("vent : se mettre à couvert", function()
			local now = find(function(t)
				local _, force = Wind.at(t)
				return force > 0.8
			end)
			local angle = Wind.at(now)
			local face = { moveX = -math.cos(angle) * 20, moveZ = -math.sin(angle) * 20 }
			cycle(
				"steppes_d_ocre",
				context("steppes_d_ocre", now, probe({}), face),
				context("steppes_d_ocre", now, probe({ covered = true }), face)
			)
		end)

		it("chaleur : l'ombre ou l'eau", function()
			cycle(
				"mer_de_sable",
				context("mer_de_sable", 10, probe({})),
				context("mer_de_sable", 10, probe({ covered = true }))
			)
			expect(Hazard.zoneFlags("mer_de_sable", probe({ inWater = true })).shelter).to.equal(
				true
			)
		end)

		it("froid : un feu ou un refuge", function()
			cycle(
				"couronne_blanche",
				context("couronne_blanche", 10, probe({})),
				context("couronne_blanche", 10, probe({ fire = true }))
			)
		end)

		it("pluie : à couvert", function()
			local rain = { weather = "pluie" }
			cycle(
				"verte_demesure",
				context("verte_demesure", 10, probe({}), rain),
				context("verte_demesure", 10, probe({ covered = true }), rain)
			)
		end)

		it("air brûlant : sous la pierre, loin de la lave", function()
			cycle(
				"terres_de_braise",
				context("terres_de_braise", 10, probe({ lava = true })),
				context("terres_de_braise", 10, probe({ covered = true }))
			)
			local near =
				Hazard.zoneFlags("terres_de_braise", probe({ covered = true, lava = true }))
			expect(near.shelter).to.equal(nil)
		end)

		it("fractures : sortir de la poche", function()
			local x, z = pocket()
			cycle(
				"confins_brises",
				context("confins_brises", 10, probe({ x = x, z = z })),
				context(
					"confins_brises",
					10,
					probe({ x = x + HazardData.fracture.radius + 5, z = z })
				)
			)
		end)

		it("rien au Val d'Aube", function()
			expect(next(Hazard.zoneFlags("val_d_aube", probe({ lava = true })))).to.equal(nil)
			expect(Hazard.step(nil, "val_d_aube", { now = 0, nearLava = true }, {}, 5).state.gauge).to.equal(
				0
			)
		end)
	end)

	describe("Fêlure : un cycle complet", function()
		local spawning = Spawning.new(Bestiary, ContinentData)
		local ready = Rift.readySpecies(ModelIds)

		it("annonce, ouvre, pose les éclats dans la région, puis referme", function()
			for week = 3000, 3030 do
				for _, opening in Rift.ofWeek(week) do
					expect(Rift.phase(opening, opening.start - 100)).to.equal("signes")
					expect(Rift.phase(opening, opening.start + 1)).to.equal("ouverte")
					expect(Rift.phase(opening, opening.start + RiftData.DURATION)).to.equal("calme")
					local monsters = 0
					for shard = 1, RiftData.SHARDS do
						local x, z = Rift.shardSpot(opening, shard)
						assert(x and z, opening.region)
						assert(Region.townAt(x, z) == nil, "éclat en ville")
						assert(Region.regionAt(x, z) ~= "val_d_aube", "éclat au Val d'Aube")
						local zone = spawning.zoneAt(x, z)
						local spawn = zone and Rift.readyRoll(spawning, zone.id, ready, shard)
						if spawn then
							assert(ready[spawn.species.id] and not spawn.boss, spawn.species.id)
							monsters += 1
						end
					end
					assert(monsters > 0, `{opening.region} : aucun monstre prêt`)
				end
			end
			assert(
				RiftData.MONSTERS <= RiftData.MAX_MONSTERS and RiftData.MAX_MONSTERS <= 24,
				"trop de monstres"
			)
		end)

		it("ne donne chaque éclat qu'une fois, et le garde au sol si le sac est plein", function()
			local opening = Rift.ofWeek(3000)[1]
			local field = Rift.newField(opening.id)
			local now = opening.start + 5
			local function yes()
				return true
			end
			local function no()
				return false
			end
			local _, full = Rift.harvest(field, opening, 1, "a", now, no, yes, {})
			expect(full).to.equal("bag")
			expect(field.taken[1]).to.equal(nil)
			local _, refused = Rift.harvest(field, opening, 1, "a", now, yes, no, {})
			expect(refused).to.equal("bag")
			expect(field.taken[1]).to.equal(nil)
			expect((Rift.harvest(field, opening, 1, "a", now, yes, yes, {}))).to.equal(true)
			local _, taken = Rift.harvest(field, opening, 1, "b", now, yes, yes, {})
			expect(taken).to.equal("taken")
			local _, closed =
				Rift.harvest(field, opening, 2, "b", now + RiftData.DURATION, yes, yes, {})
			expect(closed).to.equal("closed")
		end)

		it("a une matière et des textes dans les deux langues", function()
			assert(MaterialData.byId[RiftData.MATERIAL], "matière absente")
			for key in Texts.fr do
				assert(Texts.en[key], key)
			end
			for _, region in RegionMap.regions do
				if not RiftData.CALM_REGIONS[region.id] then
					assert(Texts.fr[`felure_region_{region.id}`], region.id)
				end
			end
		end)
	end)

	describe("Affichage à 640 x 360", function()
		it("ne chevauche ni les éléments permanents ni les commandes", function()
			local screen = {
				name = "640x360",
				width = 640,
				height = 360,
				insets = { top = 58, bottom = 0, left = 0, right = 0 },
			}
			local area = HudLayout.areaOf(screen, "core")
			for name, box in Hazard.layout do
				local mine = {
					x0 = area.x0 + box.x,
					y0 = area.y0 + box.y,
					x1 = area.x0 + box.x + box.w,
					y1 = area.y0 + box.y + box.h,
				}
				assert(mine.x1 <= 640 and mine.y1 <= 360, name)
				for _, element in HudLayout.elements do
					-- Le guide s'efface sous un bandeau (ligne du pilote dans BANNER_ATTRIBUTES).
					if
						element.group ~= "transient"
						and not (name == "message" and element.id == "guide")
					then
						assert(
							not HudLayout.overlaps(mine, HudLayout.rect(screen, element)),
							`{name} sur {element.id}`
						)
					end
				end
			end
		end)
	end)
end
