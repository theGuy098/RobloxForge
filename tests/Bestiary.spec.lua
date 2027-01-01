--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Spawning = Loader.load("logic", "Spawning")
local Progression = Loader.load("logic", "Progression")
local Bestiary = Loader.load("data", "Bestiary")
local ContinentData = Loader.load("data", "ContinentData")
local MaterialData = Loader.load("data", "MaterialData")
local ProgressionData = Loader.load("data", "ProgressionData")

local SILHOUETTES = {
	slime = true,
	bete = true,
	humanoide = true,
	carapace = true,
	volant = true,
	golem = true,
	serpent = true,
	spectre = true,
}

-- Plancher d'espèces normales par zone (une zone moins fournie est un trou dans le bestiaire).
local MIN_ESPECES_PAR_ZONE = 30

local function everyCreature(callback)
	for _, zone in Bestiary.zones do
		for _, species in zone.species do
			callback(species, zone, false)
		end
		for _, boss in zone.bosses do
			callback(boss, zone, true)
		end
	end
end

return function()
	-- Les données entières : la règle des monstres retirés a ses propres essais (MonstresRetires).
	local spawning = Spawning.new(Bestiary, ContinentData, function()
		return false
	end)

	describe("zones", function()
		it("chaque région du continent a exactement une zone", function()
			expect(#Bestiary.zones).to.equal(#ContinentData.regions)
			for _, region in ContinentData.regions do
				local count = 0
				for _, zone in Bestiary.zones do
					if zone.region == region.id then
						count += 1
					end
				end
				expect(count).to.equal(1)
			end
		end)

		it("chaque zone couvre 30 niveaux", function()
			for _, zone in Bestiary.zones do
				expect(zone.maxLevel - zone.minLevel + 1).to.equal(30)
			end
		end)

		it("les tranches couvrent les niveaux 1 à 199 sans trou", function()
			for level = 1, 199 do
				local covered = false
				for _, zone in Bestiary.zones do
					covered = covered or (level >= zone.minLevel and level <= zone.maxLevel)
				end
				expect(covered).to.equal(true)
			end
		end)

		it("chaque zone a au moins 30 espèces et au moins 4 silhouettes différentes", function()
			for _, zone in Bestiary.zones do
				-- Le bestiaire a grandi de 5 à 6 espèces par zone à une trentaine (blocs générés).
				expect(#zone.species >= MIN_ESPECES_PAR_ZONE).to.equal(true)
				local seen, count = {}, 0
				for _, species in zone.species do
					if not seen[species.silhouette] then
						seen[species.silhouette] = true
						count += 1
					end
				end
				expect(count >= 4).to.equal(true)
			end
		end)

		it("chaque zone a 1 ou 2 boss, 20 niveaux au-dessus du maximum", function()
			for _, zone in Bestiary.zones do
				local bosses = spawning.bosses(zone.id)
				expect(#bosses >= 1 and #bosses <= 2).to.equal(true)
				for _, boss in bosses do
					expect(boss.boss).to.equal(true)
					expect(boss.level).to.equal(zone.maxLevel + 20)
				end
			end
		end)
	end)

	describe("espèces", function()
		it("identifiants, noms et modèles uniques", function()
			local ids, names, models = {}, {}, {}
			everyCreature(function(species)
				expect(ids[species.id]).to.equal(nil)
				expect(names[species.name]).to.equal(nil)
				expect(models[species.model]).to.equal(nil)
				ids[species.id], names[species.name], models[species.model] = true, true, true
			end)
		end)

		it("silhouette connue, 3 couleurs et taille positive", function()
			everyCreature(function(species)
				expect(SILHOUETTES[species.silhouette]).to.equal(true)
				expect(#species.colors).to.equal(3)
				expect(species.size > 0).to.equal(true)
			end)
		end)

		it("chaque boss est plus grand que les espèces de sa zone", function()
			for _, zone in Bestiary.zones do
				for _, boss in zone.bosses do
					for _, species in zone.species do
						expect(boss.size > species.size).to.equal(true)
					end
				end
			end
		end)

		it("le butin ne cite que des matériaux existants", function()
			local materials = {}
			for _, material in MaterialData.materials do
				materials[material.id] = true
			end
			everyCreature(function(species)
				expect(type(species.loot)).to.equal("table")
				for _, drop in species.loot do
					expect(materials[drop.material]).to.equal(true)
					expect(drop.chance > 0 and drop.chance <= 1).to.equal(true)
					expect(drop.min >= 1 and drop.max >= drop.min).to.equal(true)
				end
			end)
		end)

		it("aucune espèce normale n'a de butin (décision : sans loot)", function()
			local count = 0
			everyCreature(function(species, _zone, boss)
				if not boss then
					count += 1
					expect(#species.loot).to.equal(0)
				end
			end)
			-- Total calculé depuis les données : somme des espèces de chaque zone, boss exclus.
			local attendu = 0
			for _, zone in Bestiary.zones do
				attendu += #zone.species
			end
			expect(count).to.equal(attendu)
			expect(count >= #Bestiary.zones * MIN_ESPECES_PAR_ZONE).to.equal(true)
		end)

		it("les 12 boss ont un butin", function()
			local count = 0
			everyCreature(function(species, _zone, boss)
				if boss then
					count += 1
					expect(#species.loot > 0).to.equal(true)
				end
			end)
			expect(count).to.equal(12)
		end)
	end)

	describe("tirage", function()
		it("est déterministe", function()
			for seed = 1, 50 do
				local a = spawning.roll("zone_rives", seed)
				local b = spawning.roll("zone_rives", seed)
				expect(a.species.id).to.equal(b.species.id)
				expect(a.level).to.equal(b.level)
			end
		end)

		it("reste dans la tranche et finit par tirer chaque espèce et chaque niveau", function()
			for _, zone in Bestiary.zones do
				local species, levels = {}, {}
				for seed = 1, 1500 do
					local spawn = spawning.roll(zone.id, seed)
					expect(spawn.level >= zone.minLevel and spawn.level <= zone.maxLevel).to.equal(
						true
					)
					expect(spawn.boss).to.equal(false)
					species[spawn.species.id] = true
					levels[spawn.level] = true
				end
				for _, entry in zone.species do
					expect(species[entry.id]).to.equal(true)
				end
				for level = zone.minLevel, zone.maxLevel do
					expect(levels[level]).to.equal(true)
				end
			end
		end)

		it("respecte à peu près les poids", function()
			local zone = spawning.zone("zone_rives")
			local count = 0
			for seed = 1, 4000 do
				if spawning.roll(zone.id, seed).species.id == "gelatin" then
					count += 1
				end
			end
			local total = 0
			for _, species in zone.species do
				total += species.weight
			end
			expect(count / 4000).to.be.near(zone.species[1].weight / total, 0.04)
		end)

		it("renvoie nil pour une zone inconnue", function()
			expect(spawning.roll("zone_inconnue", 1)).to.equal(nil)
			expect(#spawning.bosses("zone_inconnue")).to.equal(0)
		end)
	end)

	describe("stats", function()
		it("PV, dégâts et XP montent avec le niveau", function()
			everyCreature(function(species)
				local low = spawning.statsFor(species.id, 10)
				local high = spawning.statsFor(species.id, 100)
				expect(high.health > low.health).to.equal(true)
				expect(high.damage > low.damage).to.equal(true)
				expect(high.xp > low.xp).to.equal(true)
			end)
		end)

		it("un boss a 1,5 fois les PV d'une espèce normale de même niveau", function()
			local factor = Bestiary.bossHealthFactor
			expect(factor).to.equal(1.5)
			for _, zone in Bestiary.zones do
				for _, boss in spawning.bosses(zone.id) do
					-- Espèce de référence : facteur 1 au niveau du boss.
					local curve = Bestiary.curves.health
					local level = boss.level
					local reference = curve.base
						+ curve.linear * level
						+ curve.square * level * level
					-- Boss de référence : 1,5 ; second boss : 0,8, 0,9 ou 1,1 fois ce facteur.
					local ratio = boss.species.healthFactor / factor
					expect(ratio >= 0.8 - 1e-9 and ratio <= 1.1 + 1e-9).to.equal(true)
					expect(boss.health).to.be.near(reference * boss.species.healthFactor, 1)
				end
			end
		end)

		it("un boss reste plus costaud et plus rentable qu'un monstre de sa zone", function()
			for _, zone in Bestiary.zones do
				for _, boss in spawning.bosses(zone.id) do
					for _, species in zone.species do
						local normal = spawning.statsFor(species.id, zone.maxLevel)
						expect(boss.damage > normal.damage).to.equal(true)
						expect(boss.xp > normal.xp * 5).to.equal(true)
					end
				end
			end
		end)

		it("l'XP de base suit la courbe de progression", function()
			local progression = Progression.new(ProgressionData.xp)
			local curve = Bestiary.curves.xp
			for _, level in { 1, 50, 199 } do
				expect(curve.base + curve.linear * level).to.be.near(
					progression.xpPerMonster(level),
					0.001
				)
			end
		end)

		it("renvoie nil pour une espèce inconnue", function()
			expect(spawning.statsFor("inconnu", 5)).to.equal(nil)
		end)
	end)

	describe("position", function()
		it("le centre de chaque région donne sa zone", function()
			for _, region in ContinentData.regions do
				expect(spawning.zoneAt(region.x, region.z).region).to.equal(region.id)
			end
		end)

		it("la zone de départ est dans les Rives", function()
			local start = ContinentData.start
			expect(spawning.zoneAt(start.x, start.z).region).to.equal("rives")
		end)

		it("renvoie nil en mer", function()
			expect(spawning.zoneAt(0, 70000)).to.equal(nil)
			expect(spawning.zoneAt(90000, 0)).to.equal(nil)
		end)
	end)
end
