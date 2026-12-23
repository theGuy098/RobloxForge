--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Weather = Loader.load("logic", "Weather")
local WeatherData = Loader.load("data", "WeatherData")
local ContinentData = Loader.load("data", "ContinentData")

local SLOT = WeatherData.SLOT_SECONDS
local TRANSITION = WeatherData.TRANSITION_SECONDS
local SEED = "serveur-test"

-- Heure au milieu d'une tranche, une fois le fondu terminé : l'état est alors l'état définitif de la tranche.
local function steady(slot: number): number
	return slot * SLOT + TRANSITION * 2
end

-- Liste des états possibles d'une région, extraite des données.
local function statesOf(regionId: string): { [string]: boolean }
	local set = {}
	for _, entry in WeatherData.weights[regionId] do
		set[entry[1]] = true
	end
	return set
end

-- Nombre d'occurrences de chaque état sur les `count` premières tranches stables d'une région.
local function tally(regionId: string, count: number): { [string]: number }
	local counts = {}
	for slot = 0, count - 1 do
		local state = Weather.at(regionId, steady(slot), SEED).state
		counts[state] = (counts[state] or 0) + 1
	end
	return counts
end

return function()
	describe("Weather.at : cohérence par région", function()
		it("renvoie un ciel clair sans erreur pour une région inconnue", function()
			local weather = Weather.at("region_inconnue", 1234, SEED)
			expect(weather.state).to.equal("clair")
			expect(weather.intensity).to.equal(0)
		end)

		it("ne tire que des états prévus pour la région", function()
			for _, regionId in Weather.regions() do
				local allowed = statesOf(regionId)
				for slot = 0, 120 do
					local state = Weather.at(regionId, steady(slot), SEED).state
					expect(allowed[state]).to.be.ok()
				end
			end
		end)

		it("donne la neige au col noir et sur la couronne blanche, jamais de cendres", function()
			local snowy = tally("col_noir", 300)
			expect(snowy.neige).to.be.ok()
			expect(snowy.cendres).to.never.be.ok()
			local polar = tally("couronne_blanche", 300)
			expect(polar.neige).to.be.ok()
		end)

		it("donne des cendres près du volcan et jamais de neige aux Cendres Vives", function()
			local ashy = tally("cendres_vives", 300)
			expect(ashy.cendres).to.be.ok()
			expect(ashy.neige).to.never.be.ok()
		end)

		it("donne des tempêtes de sable dans le désert", function()
			local desert = tally("sablerune", 300)
			expect(desert.tempete_sable).to.be.ok()
		end)

		it("fait dominer la brume dans la Brume-Noire, plus que le ciel clair", function()
			local marsh = tally("brume_noire", 300)
			expect((marsh.brouillard or 0) > (marsh.clair or 0)).to.be.ok()
		end)

		it("montre de la variété : au moins trois états différents par région", function()
			for _, regionId in Weather.regions() do
				local seen = 0
				for _ in pairs(tally(regionId, 300)) do
					seen += 1
				end
				expect(seen >= 3).to.be.ok()
			end
		end)
	end)

	describe("Weather.at : déterminisme et graine", function()
		it("est déterministe : mêmes entrées, même résultat", function()
			local first = Weather.at("rives", 98765, SEED)
			for _ = 1, 10 do
				local again = Weather.at("rives", 98765, SEED)
				expect(again.state).to.equal(first.state)
				expect(again.intensity).to.equal(first.intensity)
			end
		end)

		it("donne des séquences différentes pour deux graines de serveur différentes", function()
			local differs = false
			for slot = 0, 60 do
				local a = Weather.at("sylve_grise", steady(slot), "serveur-a").state
				local b = Weather.at("sylve_grise", steady(slot), "serveur-b").state
				if a ~= b then
					differs = true
					break
				end
			end
			expect(differs).to.be.ok()
		end)

		it(
			"donne le même temps à tous les joueurs d'un même serveur (même heure serveur)",
			function()
				local t = steady(42)
				local a = Weather.at("col_noir", t, SEED)
				local b = Weather.at("col_noir", t, SEED)
				expect(a.state).to.equal(b.state)
				expect(a.intensity).to.equal(b.intensity)
			end
		)

		it("traite une heure serveur négative comme zéro sans erreur", function()
			local weather = Weather.at("rives", -500, SEED)
			expect(weather.intensity >= 0 and weather.intensity <= 1).to.be.ok()
		end)

		it("traite une heure serveur NaN comme zéro sans erreur", function()
			local weather = Weather.at("rives", 0 / 0, SEED)
			expect(weather.intensity >= 0 and weather.intensity <= 1).to.be.ok()
		end)
	end)

	describe("Weather.at : intensité et transitions", function()
		it("garde l'intensité dans [0, 1] sur une longue durée", function()
			for _, regionId in Weather.regions() do
				for t = 0, 40000, 97 do
					local intensity = Weather.at(regionId, t, SEED).intensity
					expect(intensity >= 0 and intensity <= 1).to.be.ok()
				end
			end
		end)

		it("donne une intensité d'au moins MIN_INTENSITY à un état non clair établi", function()
			for slot = 0, 120 do
				local weather = Weather.at("col_noir", steady(slot), SEED)
				if weather.state ~= "clair" then
					expect(weather.intensity >= WeatherData.MIN_INTENSITY).to.be.ok()
				end
			end
		end)

		it("donne un ciel clair sans intensité une fois établi", function()
			for slot = 0, 200 do
				local weather = Weather.at("champs_de_sel", steady(slot), SEED)
				if weather.state == "clair" then
					expect(weather.intensity).to.equal(0)
				end
			end
		end)

		it("ne laisse jamais deux états extrêmes se suivre (tranches établies)", function()
			for _, regionId in Weather.regions() do
				local previousExtreme = false
				for slot = 0, 300 do
					local state = Weather.at(regionId, steady(slot), SEED).state
					local extreme = WeatherData.states[state].extreme
					expect(extreme and previousExtreme).to.never.be.ok()
					previousExtreme = extreme
				end
			end
		end)

		it("ne saute pas à la frontière de tranche (état et intensité continus)", function()
			for slot = 1, 60 do
				local before = Weather.at("sablerune", slot * SLOT - 0.001, SEED)
				local after = Weather.at("sablerune", slot * SLOT, SEED)
				expect(before.state).to.equal(after.state)
				expect(math.abs(before.intensity - after.intensity) < 0.01).to.be.ok()
			end
		end)

		it("rejoint l'état définitif de la tranche à la fin du fondu de 60 s", function()
			for slot = 1, 30 do
				local atEnd = Weather.at("cendres_vives", slot * SLOT + TRANSITION, SEED)
				local later = Weather.at("cendres_vives", slot * SLOT + 300, SEED)
				expect(atEnd.state).to.equal(later.state)
				expect(math.abs(atEnd.intensity - later.intensity) < 0.000001).to.be.ok()
			end
		end)

		it("passe par une intensité nulle à mi-fondu quand l'état change", function()
			local checked = false
			for slot = 1, 300 do
				local previous = Weather.at("rives", slot * SLOT - 1, SEED).state
				local target = Weather.at("rives", slot * SLOT + TRANSITION, SEED).state
				if previous ~= target then
					local middle = Weather.at("rives", slot * SLOT + TRANSITION / 2, SEED)
					expect(math.abs(middle.intensity) < 0.000001).to.be.ok()
					checked = true
					break
				end
			end
			expect(checked).to.be.ok()
		end)

		it("reste dans [0, 1] pendant toute la durée d'un fondu", function()
			for step = 0, TRANSITION * 4 do
				local intensity = Weather.at("sylve_grise", 3 * SLOT + step, SEED).intensity
				expect(intensity >= 0 and intensity <= 1).to.be.ok()
			end
		end)
	end)

	describe("Weather.effects", function()
		it("ne modifie rien par ciel clair", function()
			local effects = Weather.effects("clair", 0)
			expect(effects.visibility).to.equal(1)
			expect(effects.moveSpeed).to.equal(1)
			expect(effects.particle).to.equal(nil)
		end)

		it("réduit la visibilité du brouillard à pleine intensité", function()
			local effects = Weather.effects("brouillard", 1)
			expect(effects.visibility).to.be.near(0.6, 0.000001)
			expect(effects.moveSpeed).to.be.near(0.95, 0.000001)
		end)

		it("module les effets par l'intensité : moitié d'intensité, moitié d'effet", function()
			local effects = Weather.effects("brouillard", 0.5)
			expect(effects.visibility).to.be.near(0.8, 0.000001)
		end)

		it("borne l'intensité entre 0 et 1", function()
			expect(Weather.effects("brouillard", 5).visibility).to.be.near(0.6, 0.000001)
			expect(Weather.effects("brouillard", -3).visibility).to.equal(1)
		end)

		it("traite une intensité NaN comme nulle", function()
			expect(Weather.effects("neige", 0 / 0).visibility).to.equal(1)
		end)

		it("n'affiche de particules qu'à partir d'une intensité de 0,25", function()
			expect(Weather.effects("pluie", 0.2).particle).to.equal(nil)
			expect(Weather.effects("pluie", 0.25).particle).to.equal("pluie")
		end)

		it("ne donne pas de particules à un état sans particule", function()
			expect(Weather.effects("brouillard", 1).particle).to.equal(nil)
		end)

		it("traite un état inconnu comme le ciel clair", function()
			local effects = Weather.effects("etat_inconnu", 1)
			expect(effects.visibility).to.equal(1)
			expect(effects.moveSpeed).to.equal(1)
		end)

		it(
			"garde visibilité et vitesse dans ]0, 1] pour tous les états à pleine intensité",
			function()
				for state in pairs(WeatherData.states) do
					local effects = Weather.effects(state, 1)
					expect(effects.visibility > 0 and effects.visibility <= 1).to.be.ok()
					expect(effects.moveSpeed > 0 and effects.moveSpeed <= 1).to.be.ok()
				end
			end
		)
	end)

	describe("WeatherData : cohérence des données", function()
		it("ne décrit que des régions réelles du continent", function()
			local known = {}
			for _, region in ContinentData.regions do
				known[region.id] = true
			end
			for regionId in pairs(WeatherData.weights) do
				expect(known[regionId]).to.be.ok()
			end
		end)

		it("couvre chaque région du continent", function()
			for _, region in ContinentData.regions do
				expect(WeatherData.weights[region.id]).to.be.ok()
			end
		end)

		it("n'utilise que des états définis, avec des poids positifs", function()
			for _, list in pairs(WeatherData.weights) do
				for _, entry in list do
					expect(WeatherData.states[entry[1]]).to.be.ok()
					expect(entry[2] > 0).to.be.ok()
				end
			end
		end)

		it("donne à chaque région une distribution de poids totalisant 100", function()
			for _, list in pairs(WeatherData.weights) do
				local total = 0
				for _, entry in list do
					total += entry[2]
				end
				expect(total).to.equal(100)
			end
		end)

		it("liste les régions dans l'ordre alphabétique", function()
			local list = Weather.regions()
			for i = 2, #list do
				expect(list[i - 1] < list[i]).to.be.ok()
			end
		end)
	end)

	describe("particules de météo", function()
		it(
			"reste sous la part du plafond pour chaque type et chaque plafond de qualité",
			function()
				for _, cap in { 100, 150, 280, 400 } do
					for kind in WeatherData.particles do
						local rate = Weather.particleRate(kind, 1, cap)
						local live = Weather.liveParticles(kind, rate)
						expect(live <= cap * WeatherData.PARTICLE_SHARE + 0.001).to.be.ok()
					end
				end
			end
		)

		it("ne dépasse jamais le réglage de base et suit l'intensité", function()
			for kind, def in WeatherData.particles do
				expect(Weather.particleRate(kind, 1, 400) <= def.rate).to.be.ok()
				expect(Weather.particleRate(kind, 0.5, 400) <= Weather.particleRate(kind, 1, 400)).to.be.ok()
			end
			expect(Weather.particleRate("pluie", 0, 400)).to.equal(0)
		end)

		it(
			"le sable ancien (220 par seconde, 2 s) dépassait le plafond bas : il est maintenant réduit",
			function()
				expect(Weather.particleRate("sable", 1, 150) < WeatherData.particles.sable.rate).to.be.ok()
			end
		)

		it("type inconnu, plafond nul ou valeurs absurdes : 0 sans erreur", function()
			expect(Weather.particleRate("inconnu", 1, 400)).to.equal(0)
			expect(Weather.particleRate("pluie", 1, 0)).to.equal(0)
			expect(Weather.particleRate("pluie", 0 / 0, 400)).to.equal(0)
			expect(Weather.liveParticles("inconnu", 100)).to.equal(0)
		end)
	end)
end
