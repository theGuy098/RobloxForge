--!nocheck
-- Cohérence des zones du continent : lit les vraies données (ContinentData, PlateauData, PoiExtraData,
-- MusicData) et vérifie que chaque règle de tools/lune/check_map_zones.luau détecte bien sa faute.
-- Ne tourne que sous Lune (accès aux fichiers et à @lune/process). Sous Studio, le test ne fait rien.
return function()
	if game ~= nil then
		return
	end
	local Zones = (require :: any)("../tools/lune/check_map_zones")
	local ContinentData = require("../src/shared/data/ContinentData")
	local PlateauData = require("../src/shared/data/PlateauData")
	local PoiExtraData = require("../src/shared/data/PoiExtraData")
	local MusicData = require("../src/shared/data/MusicData")
	local WeatherData = require("../src/shared/data/WeatherData")

	-- Copie profonde : chaque faute injectée modifie une copie, jamais les vraies données.
	local function deepCopy(value: any): any
		if type(value) ~= "table" then
			return value
		end
		local out = {}
		for key, child in value do
			out[key] = deepCopy(child)
		end
		return out
	end

	local function freshSources(): { [string]: any }
		return {
			continent = deepCopy(ContinentData),
			plateau = deepCopy(PlateauData),
			poiExtra = deepCopy(PoiExtraData),
			music = deepCopy(MusicData),
			weather = deepCopy(WeatherData),
		}
	end

	-- Vrai si une anomalie de la règle donnée est signalée.
	local function hasRule(report, rule: string): boolean
		for _, problem in report.problems do
			if problem.rule == rule then
				return true
			end
		end
		return false
	end

	local function messagesOf(report): string
		local lines = {}
		for _, problem in report.problems do
			table.insert(lines, problem.rule .. " : " .. problem.message)
		end
		return table.concat(lines, " | ")
	end

	describe("zones réelles du continent", function()
		local report = Zones.audit()

		it("ne contient aucune anomalie de cohérence", function()
			expect(messagesOf(report)).to.equal("")
		end)

		it("compte les 9 régions de ContinentData", function()
			expect(report.counts.regions).to.equal(9)
		end)

		it("compte les 12 villes et relais", function()
			expect(report.counts.cities).to.equal(12)
		end)

		it("compte les 7 villages du plateau", function()
			expect(report.counts.villages).to.equal(7)
		end)

		it("compte les 5 tracés (4 routes et le fleuve)", function()
			expect(report.counts.roads).to.equal(5)
		end)

		it("compte les 22 points d'intérêt supplémentaires", function()
			expect(report.counts.pois).to.equal(22)
		end)

		it("a une piste d'exploration pour chaque région", function()
			for _, region in ContinentData.regions do
				expect(MusicData.exploration[region.id] ~= nil).to.equal(true)
			end
		end)

		it("place la capitale exactement sur PlateauData.capital", function()
			local capital = nil
			for _, city in ContinentData.cities do
				if city.kind == "capitale" then
					capital = city
				end
			end
			expect(capital ~= nil).to.equal(true)
			expect(capital.x).to.equal(PlateauData.capital.x)
			expect(capital.z).to.equal(PlateauData.capital.z)
		end)

		it("tient chaque zone de point d'intérêt dans le continent", function()
			for _, poi in PoiExtraData.list do
				local z = poi.zone
				for _, corner in
					{
						{ z.minX, z.minZ },
						{ z.minX, z.maxZ },
						{ z.maxX, z.minZ },
						{ z.maxX, z.maxZ },
					}
				do
					expect(
						math.sqrt(corner[1] * corner[1] + corner[2] * corner[2])
							<= ContinentData.radius
					).to.equal(true)
				end
			end
		end)
	end)

	describe("détection des fautes injectées", function()
		it("signale un identifiant de région en double (a)", function()
			local s = freshSources()
			s.continent.regions[2].id = s.continent.regions[1].id
			expect(hasRule(Zones.audit(s), "a")).to.equal(true)
		end)

		it("signale un identifiant de région qui n'est pas en minuscules (a)", function()
			local s = freshSources()
			s.continent.regions[1].id = "Rives"
			expect(hasRule(Zones.audit(s), "a")).to.equal(true)
		end)

		it("signale une région sans identifiant (a)", function()
			local s = freshSources()
			s.continent.regions[1].id = ""
			expect(hasRule(Zones.audit(s), "a")).to.equal(true)
		end)

		it("signale une région dont le centre est hors du continent (a)", function()
			local s = freshSources()
			s.continent.regions[1].z = 90000
			expect(hasRule(Zones.audit(s), "a")).to.equal(true)
		end)

		it("signale deux régions trop proches (b)", function()
			local s = freshSources()
			s.continent.regions[2].x = s.continent.regions[1].x + 100
			s.continent.regions[2].z = s.continent.regions[1].z + 100
			expect(hasRule(Zones.audit(s), "b")).to.equal(true)
		end)

		it("signale une ville hors du continent (c)", function()
			local s = freshSources()
			s.continent.cities[1].x = 70000
			expect(hasRule(Zones.audit(s), "c")).to.equal(true)
		end)

		it("signale deux villes qui se chevauchent (c)", function()
			local s = freshSources()
			s.continent.cities[2].x = s.continent.cities[1].x
			s.continent.cities[2].z = s.continent.cities[1].z
			expect(hasRule(Zones.audit(s), "c")).to.equal(true)
		end)

		it("signale un genre de ville inconnu (c)", function()
			local s = freshSources()
			s.continent.cities[1].kind = "bourg"
			expect(hasRule(Zones.audit(s), "c")).to.equal(true)
		end)

		it("signale une capitale qui ne correspond pas au plateau (d)", function()
			local s = freshSources()
			for _, city in s.continent.cities do
				if city.kind == "capitale" then
					city.x = city.x + 500
				end
			end
			expect(hasRule(Zones.audit(s), "d")).to.equal(true)
		end)

		it("signale un village du plateau sans nom (d)", function()
			local s = freshSources()
			s.plateau.villages[1].name = ""
			expect(hasRule(Zones.audit(s), "d")).to.equal(true)
		end)

		it("signale un village qui déborde du plateau (d)", function()
			local s = freshSources()
			s.plateau.villages[1].x = 9000
			s.plateau.villages[1].z = 0
			expect(hasRule(Zones.audit(s), "d")).to.equal(true)
		end)

		it("signale un point de fleuve hors du continent (e)", function()
			local s = freshSources()
			s.continent.river[1] = { 90000, 0 }
			expect(hasRule(Zones.audit(s), "e")).to.equal(true)
		end)

		it("signale une zone de point d'intérêt décalée de sa région (f)", function()
			local s = freshSources()
			local zone = s.poiExtra.list[1].zone
			zone.minZ = zone.minZ - 5000
			zone.maxZ = zone.maxZ - 5000
			expect(hasRule(Zones.audit(s), "f")).to.equal(true)
		end)

		it("signale une zone de point d'intérêt mal formée (f)", function()
			local s = freshSources()
			local zone = s.poiExtra.list[1].zone
			zone.minX, zone.maxX = zone.maxX, zone.minX
			expect(hasRule(Zones.audit(s), "f")).to.equal(true)
		end)

		it("signale un point d'intérêt qui cite une région inconnue (g)", function()
			local s = freshSources()
			s.poiExtra.list[1].region = "region_inventee"
			expect(hasRule(Zones.audit(s), "g")).to.equal(true)
		end)

		it("signale une région sans piste de musique (g)", function()
			local s = freshSources()
			s.music.exploration.rives = nil
			expect(hasRule(Zones.audit(s), "g")).to.equal(true)
		end)

		it("signale une région sans poids météo (g)", function()
			local s = freshSources()
			s.weather.weights.rives = nil
			expect(hasRule(Zones.audit(s), "g")).to.equal(true)
		end)

		it("donne le détail de l'anomalie avec la règle et le nom fautif", function()
			local s = freshSources()
			s.music.exploration.rives = nil
			expect(messagesOf(Zones.audit(s)):find("rives", 1, true) ~= nil).to.equal(true)
		end)
	end)
end
