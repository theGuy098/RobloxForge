--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Carte = Loader.load("data", "carte")
local CarteRelief = Loader.load("logic", "CarteRelief")
local FauneAmbiance = Loader.load("logic", "FauneAmbiance")
local FauneModelIds = Loader.load("data", "FauneModelIds")
local FauneRegionData = Loader.load("data", "FauneRegionData")
local GatherRegions = Loader.load("data", "GatherRegions")
local Region = Loader.load("logic", "Region")

-- Faune d'ambiance du Val d'Aube : espèces déjà refaites, positions valides sur 500 graines, fuite, envol, bruit,
-- nuit, très peu d'animaux animés, aucun effet sur le jeu.
return function()
	local reader = CarteRelief.new(Carte)
	local region = FauneRegionData.get("val_d_aube")
	local cfg = FauneRegionData.config
	local keepOut = GatherRegions.get("val_d_aube").keepOut

	local function context(seed)
		return {
			reader = reader,
			region = region,
			regionAt = Region.regionAt,
			keepOut = keepOut,
			config = cfg,
			seed = seed,
		}
	end

	local function cat(name)
		for _, sp in region.species do
			if sp.id == name then
				return sp
			end
		end
		error("espèce absente " .. name)
	end

	describe("faune d'ambiance du Val d'Aube", function()
		it(
			"n'emploie que des espèces au modèle déjà refait (sauf les poissons du décor)",
			function()
				expect(#region.species >= 6).to.equal(true)
				for _, sp in region.species do
					if sp.kind ~= "poisson" then
						expect(FauneModelIds.species[sp.id] ~= nil).to.equal(true)
					end
					expect(sp.flee < sp.alert).to.equal(true)
				end
				for _, name in
					{
						"faune_cerf",
						"faune_lapin",
						"faune_renard",
						"faune_mouton",
						"faune_heron",
						"faune_perdrix",
					}
				do
					expect(cat(name) ~= nil).to.equal(true)
				end
			end
		)

		it("place ses animaux sur un sol valide, sur 500 graines", function()
			local total, fish = 0, 0
			for n = 1, 500 do
				local ctx = context(`faune{n}`)
				local pick = (n * 7919) % 6000 - 3000
				local cx = math.floor((-250 + pick) / cfg.cell)
				local cz = math.floor((7150 + (pick * 3) % 5000 - 2500) / cfg.cell)
				local hour = (n * 5) % 24
				for dx = 0, 2 do
					for dz = 0, 2 do
						for _, spawn in FauneAmbiance.cell(ctx, cx + dx, cz + dz, hour) do
							total += 1
							local h, water, _, slope, shore, roadAxis, roadHalf =
								reader.sample(spawn.x, spawn.z)
							expect(water).to.equal(nil)
							expect(slope <= cfg.slopeMax).to.equal(true)
							expect(shore >= 3 and roadAxis - roadHalf >= 6).to.equal(true)
							expect(math.abs(h - spawn.y) < 1e-6).to.equal(true)
							expect(Region.regionAt(spawn.x, spawn.z)).to.equal("val_d_aube")
							expect(
								spawn.count >= spawn.species.group[1]
									and spawn.count <= spawn.species.group[2]
							).to.equal(true)
							expect(spawn.species.kind ~= "poisson").to.equal(true)
							for _, zone in keepOut do
								expect(
									(spawn.x - zone[1]) ^ 2 + (spawn.z - zone[2]) ^ 2 >= zone[3] ^ 2
								).to.equal(true)
							end
						end
						for _, school in FauneAmbiance.fish(ctx, cx + dx, cz + dz) do
							fish += 1
							local h, level, kind = reader.sample(school.x, school.z)
							expect(level ~= nil and (kind == "riviere" or kind == "lac")).to.equal(
								true
							)
							expect(level - h >= cfg.fishDepth).to.equal(true)
							expect(school.y < level and school.y > h).to.equal(true)
						end
					end
				end
			end
			expect(total > 300).to.equal(true)
			expect(fish > 0).to.equal(true)
		end)

		it("est déterministe pour une graine et change d'espèce avec l'heure", function()
			local ctx = context("fixe")
			local a, b = FauneAmbiance.cell(ctx, 1, 60, 12), FauneAmbiance.cell(ctx, 1, 60, 12)
			expect(#a).to.equal(#b)
			local night = {}
			local day = {}
			for cz = 40, 80 do
				for _, s in FauneAmbiance.cell(ctx, 1, cz, 2) do
					night[s.species.id] = (night[s.species.id] or 0) + 1
				end
				for _, s in FauneAmbiance.cell(ctx, 1, cz, 12) do
					day[s.species.id] = (day[s.species.id] or 0) + 1
				end
			end
			expect((day.faune_lapin or 0) > (night.faune_lapin or 0)).to.equal(true)
			expect((night.faune_renard or 0) >= (day.faune_renard or 0) * 0.9).to.equal(true)
		end)
	end)

	describe("réactions", function()
		it("fuit ou s'envole quand le joueur approche", function()
			local lapin, perdrix, heron =
				cat("faune_lapin"), cat("faune_perdrix"), cat("faune_heron")
			expect(FauneAmbiance.mode(cfg, lapin, 60, 0, 12)).to.equal("brouter")
			expect(FauneAmbiance.mode(cfg, lapin, 20, 0, 12)).to.equal("alerte")
			expect(FauneAmbiance.mode(cfg, lapin, 8, 0, 12)).to.equal("fuite")
			expect(FauneAmbiance.mode(cfg, perdrix, 8, 0, 12)).to.equal("envol")
			expect(FauneAmbiance.mode(cfg, heron, 10, 0, 12)).to.equal("envol")
		end)

		it("réagit au bruit : la course les effraie de plus loin que la marche", function()
			local cerf = cat("faune_cerf")
			local walk = FauneAmbiance.noiseRadius(cfg, 8, false, false)
			local run = FauneAmbiance.noiseRadius(cfg, 22, false, false)
			local combat = FauneAmbiance.noiseRadius(cfg, 0, false, true)
			expect(walk < run and run < combat).to.equal(true)
			expect(FauneAmbiance.noiseRadius(cfg, 0, false, false)).to.equal(0)
			expect(FauneAmbiance.mode(cfg, cerf, 40, walk, 12)).to.equal("alerte")
			expect(FauneAmbiance.mode(cfg, cerf, 40, run, 12)).to.equal("fuite")
			expect(FauneAmbiance.mode(cfg, cerf, 40, 0, 12)).to.equal("alerte")
			expect(FauneAmbiance.mode(cfg, cerf, 70, 0, 12)).to.equal("brouter")
		end)

		it("dort la nuit quand il est diurne, et se réveille au bruit", function()
			local lapin, renard = cat("faune_lapin"), cat("faune_renard")
			expect(FauneAmbiance.mode(cfg, lapin, 60, 0, 2)).to.equal("dort")
			-- Au repos, il laisse approcher plus près avant d'alerter (rayon réduit).
			expect(FauneAmbiance.mode(cfg, lapin, 20, 0, 2)).to.equal("dort")
			expect(FauneAmbiance.mode(cfg, lapin, 20, 30, 2) ~= "dort").to.equal(true)
			-- Le renard, crépusculaire, est éveillé la nuit.
			expect(FauneAmbiance.mode(cfg, renard, 80, 0, 22)).to.equal("brouter")
		end)

		it("anime très peu d'animaux à la fois, les plus proches, pas les endormis", function()
			local list = {}
			for i = 1, 20 do
				table.insert(
					list,
					{ key = `a{i}`, x = i * 3, z = 0, mode = if i == 1 then "dort" else "brouter" }
				)
			end
			table.insert(list, { key = "loin", x = 500, z = 0, mode = "brouter" })
			local set = FauneAmbiance.animated(list, 0, 0, cfg)
			local count = 0
			for key in set do
				count += 1
				expect(key ~= "a1" and key ~= "loin").to.equal(true)
			end
			expect(count).to.equal(cfg.maxAnimated)
			expect(set.a2 and set.a3 and set.a4).to.equal(true)
			expect(cfg.maxAnimated <= 3 and cfg.maxAlive <= 12 and cfg.maxFish <= 6).to.equal(true)
		end)

		it("choisit le biome de faune d'après la carte et la rive", function()
			expect(FauneAmbiance.faunaBiome("prairie_vallonnee", 100, cfg.shoreMax)).to.equal(
				"prairie"
			)
			expect(FauneAmbiance.faunaBiome("vallee_fluviale", 8, cfg.shoreMax)).to.equal("rivage")
			expect(FauneAmbiance.faunaBiome("foret_feuillus", 100, cfg.shoreMax)).to.equal(
				"lisiere"
			)
			expect(FauneAmbiance.faunaBiome("hauts_pics_enneiges", 100, cfg.shoreMax)).to.equal(nil)
			expect(FauneAmbiance.faunaBiome(nil, 0, cfg.shoreMax)).to.equal(nil)
		end)
	end)
end
