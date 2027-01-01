--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Carte = Loader.load("data", "carte")
local CarteRelief = Loader.load("logic", "CarteRelief")
local GatherRegions = Loader.load("data", "GatherRegions")
local GatherSpots = Loader.load("logic", "GatherSpots")
local MaterialData = Loader.load("data", "MaterialData")
local Peche = Loader.load("logic", "Peche")
local PecheData = Loader.load("data", "PecheData")
local Region = Loader.load("logic", "Region")

-- Récolte et pêche des régions au-delà du Val d'Aube (src/shared/data/recolte et peche) : matières connues,
-- gisements au sec sur la vraie carte, assez nombreux, eau pêchable, revenus dans la fourchette du plan (§16.2).
local RECOLTE = {
	steppes_d_ocre = "SteppesOcre",
	mer_de_sable = "MerDeSable",
	couronne_blanche = "CouronneBlanche",
	verte_demesure = "VerteDemesure",
	terres_de_braise = "TerresDeBraise",
	confins_brises = "ConfinsBrises",
}
local PECHE = {
	marches_sylvestres = "MarchesSylvestres",
	cote_des_brisants = "CoteDesBrisants",
	basses_fanges = "BassesFanges",
}
for id, name in RECOLTE do
	PECHE[id] = name
end
local SOURCES = { coupe = true, mine = true, cueillette = true, champ = true }
local HABITATS = { "gue", "courant", "fosse", "calme", "profond" }

local function data(group, name)
	if game ~= nil then
		local shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
		return (require :: any)(shared.data[group][name])
	end
	return (require :: any)(`../src/shared/data/{group}/{name}`)
end

-- Revenu horaire cible du plan au niveau `level` (PLAN_DIRECTEUR §16.2), par interpolation.
local function target(level)
	local points =
		{ { 10, 450 }, { 30, 750 }, { 60, 1200 }, { 100, 1800 }, { 150, 2550 }, { 200, 3300 } }
	for i = 2, #points do
		local a, b = points[i - 1], points[i]
		if level <= b[1] then
			return a[2] + (b[2] - a[2]) * math.max(0, level - a[1]) / (b[1] - a[1])
		end
	end
	return points[#points][2]
end

return function()
	local reader = CarteRelief.new(Carte)
	local rules = GatherRegions.rules

	describe("récolte des régions", function()
		for id, name in RECOLTE do
			local region = data("recolte", name)
			local info = Region.get(id)

			-- Gisements de cases prises dans toute la région, près des villes comme au loin.
			local nodes
			local function sampled()
				if nodes then
					return nodes
				end
				nodes = {}
				local ctx =
					{ reader = reader, region = region, regionAt = Region.regionAt, seed = "monde" }
				for dx = -5000, 5000, 600 do
					for dz = -5000, 5000, 600 do
						local cx = math.floor((region.center[1] + dx) / region.cell)
						local cz = math.floor((region.center[2] + dz) / region.cell)
						for _, node in GatherSpots.cell(ctx, cx, cz) do
							table.insert(nodes, node)
						end
					end
				end
				return nodes
			end

			local function check(node)
				local cfg = region.kinds[node.kind]
				local h, water, _, slope, shore, axis, half = reader.sample(node.x, node.z)
				if
					water ~= nil
					or shore < region.waterMargin
					or axis - half < region.roadMargin
				then
					error(`{id} {node.id} : dans l'eau ou sur la route`)
				end
				if Region.regionAt(node.x, node.z) ~= id or math.abs(h - node.y) > 1e-6 then
					error(`{id} {node.id} : hors région ou hors sol`)
				end
				if
					not GatherSpots.fits(cfg, node.biome, slope, math.min(shore, GatherSpots.FAR))
				then
					error(`{id} {node.id} : biome {node.biome} ou pente {slope} refusés`)
				end
				for _, zone in region.keepOut do
					local dx, dz = node.x - zone[1], node.z - zone[2]
					if dx * dx + dz * dz < zone[3] * zone[3] then
						error(`{id} {node.id} : dans une ville`)
					end
				end
			end

			it(`{id} : matières connues, de la bonne source, derrière le drapeau`, function()
				expect(region.region).to.equal(id)
				expect(region.drapeau).to.equal("recolteRegions")
				expect(region.levels[1] >= info.minLevel and region.levels[2] <= info.maxLevel).to.equal(
					true
				)
				for _, kind in region.order do
					local cfg = region.kinds[kind]
					expect(#cfg.pool >= 2).to.equal(true)
					local base = false
					for _, item in cfg.pool do
						local material = MaterialData.byId[item.id]
						if material == nil or not SOURCES[material.source] then
							error(`{id} : matière inconnue ou non récoltable : {item.id}`)
						end
						expect((item.minLevel or 1) <= region.levels[2]).to.equal(true)
						base = base or (item.minLevel or 1) <= region.levels[1]
					end
					expect(base).to.equal(true)
				end
			end)

			it(`{id} : gisements au sec, hors villes et routes, assez nombreux`, function()
				local kinds = {}
				for _, node in sampled() do
					check(node)
					kinds[node.kind] = (kinds[node.kind] or 0) + 1
				end
				-- 289 cases : au moins un gisement pour quatre cases.
				if #sampled() < 72 then
					error(`{id} : {#sampled()} gisements seulement`)
				end
				for _, kind in region.order do
					if not kinds[kind] then
						error(`{id} : aucun gisement « {kind} »`)
					end
				end
				local fixed = GatherSpots.fixed({ reader = reader, region = region })
				expect(#fixed >= 4).to.equal(true)
				for _, node in fixed do
					check(node)
				end
			end)

			it(`{id} : revenu d'une heure entre 60 % et 110 % de la cible`, function()
				local level = (region.levels[1] + region.levels[2]) / 2
				local sum = 0
				for _, node in sampled() do
					local value = 0
					for hour = 0, 23 do
						local pool = GatherSpots.pool(
							region.kinds[node.kind],
							rules,
							hour,
							level,
							node.biome,
							false
						)
						local weight, v = 0, 0
						for _, item in pool do
							weight += item.weight
							v += item.weight * MaterialData.byId[item.id].value
						end
						value += v / weight
					end
					sum += value / 24
				end
				-- Même hypothèse qu'au Val : 63 gestes, 25 % brut, 50 % soigné, 25 % fin ; vente PNJ à 40 %.
				local units = 0.25 * rules.units[1] + 0.5 * rules.units[2] + 0.25 * rules.units[3]
				local income = 63 * units * (sum / #sampled()) * 0.4
				local ratio = income / target(level)
				if ratio < 0.6 or ratio > 1.1 then
					error(`{id} : revenu {income} pour {target(level)} ({ratio})`)
				end
			end)
		end
	end)

	describe("pêche des régions", function()
		-- Eau de rivière et de lac réellement présente : habitats comptés, et au moins une berge d'où lancer.
		local found
		local function water()
			if found then
				return found
			end
			found = {}
			for x = -33000, 33000, 160 do
				for z = -33000, 33000, 160 do
					local id = Region.regionAt(x, z)
					if id and PECHE[id] then
						local h, level, kind = reader.sample(x, z)
						if level and (kind == "riviere" or kind == "lac") then
							local at = found[id] or { habitats = {}, count = 0, bank = false }
							found[id] = at
							at.count += 1
							at.habitats[Peche.habitat(kind, level - h)] = true
							if not at.bank then
								for d = 8, 28, 4 do
									local _, dry = reader.sample(x - d, z)
									if dry == nil then
										local wx =
											Peche.findWater(reader, PecheData.rules, x - d, z, 1, 0)
										at.bank = wx ~= nil
										break
									end
								end
							end
						end
					end
				end
			end
			return found
		end

		for id, name in PECHE do
			local region = data("peche", name)
			local info = Region.get(id)

			it(`{id} : poissons du catalogue, eau sur la carte, chacun peut mordre`, function()
				expect(region.region).to.equal(id)
				expect(region.level >= info.minLevel and region.level <= info.maxLevel).to.equal(
					true
				)
				expect(#region.fish >= 6).to.equal(true)
				local at = water()[id]
				expect(at ~= nil and at.bank).to.equal(true)
				for _, fish in region.fish do
					local material = MaterialData.byId[fish.id]
					expect(material ~= nil and material.source == "peche").to.equal(true)
					expect(fish.strength > 0 and fish.strength <= 1 and fish.fatigue > 0).to.equal(
						true
					)
					local bites = false
					for habitat in at.habitats do
						bites = bites or (fish.habitats[habitat] or 0) > 0
					end
					if not bites then
						error(`{id} : {fish.id} ne vit dans aucune eau de la région`)
					end
				end
				-- Quelle que soit l'eau et l'heure, quelque chose mord.
				for habitat in at.habitats do
					for hour = 0, 23 do
						if #Peche.weights(region, hour, "clair", habitat) == 0 then
							error(`{id} : rien ne mord ({habitat}, {hour} h)`)
						end
					end
				end
			end)

			it(`{id} : revenu d'une heure entre 60 % et 110 % de la cible`, function()
				local at = water()[id]
				local _, perHour = Peche.pace(PecheData.rules, region, 0.6)
				local value, total = 0, 0
				for hour = 0, 23 do
					for _, habitat in HABITATS do
						if at.habitats[habitat] then
							for _, item in Peche.weights(region, hour, "clair", habitat) do
								value += item.weight * MaterialData.byId[item.fish.id].value
								total += item.weight
							end
						end
					end
				end
				local income = perHour * (1 + 1 / 3) * (value / total) * 0.4
				local ratio = income / target(region.level)
				if ratio < 0.6 or ratio > 1.1 then
					error(
						`{id} : revenu {income} pour {target(region.level)} ({ratio}, {value / total} écus)`
					)
				end
			end)
		end
	end)
end
