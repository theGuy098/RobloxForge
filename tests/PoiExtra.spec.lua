--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local PoiExtra = Loader.load("logic", "PoiExtra")
local PoiExtraData = Loader.load("data", "PoiExtraData")
local PoiData = Loader.load("data", "PoiData")
local ContinentData = Loader.load("data", "ContinentData")
local MaterialData = Loader.load("data", "MaterialData")

local REGIONS = {}
for _, region in ContinentData.regions do
	REGIONS[region.id] = { x = region.x, z = region.z }
end

local ZONE = { minX = 0, maxX = 1000, minZ = 0, maxZ = 1000 }

local function distance(a, b)
	return math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2)
end

return function()
	describe("PoiExtraData (données)", function()
		it("propose au moins 20 points d'intérêt", function()
			expect(#PoiExtraData.list >= 20).to.equal(true)
		end)

		it("ne laisse aucun problème de cohérence avec PoiData et ContinentData", function()
			local found = PoiExtra.problems(PoiData.kinds, REGIONS)
			expect(#found).to.equal(0)
		end)

		it("utilise des matériaux réels pour les récompenses", function()
			local known = {}
			for _, material in MaterialData.materials do
				known[material.id] = true
			end
			for _, entry in PoiExtraData.list do
				expect(known[entry.reward.material] == true).to.equal(true)
				expect(entry.reward.count >= 1).to.equal(true)
			end
		end)

		it("couvre chaque type de point au moins une fois", function()
			local used = {}
			for _, entry in PoiExtraData.list do
				used[entry.kind] = true
			end
			for kind in PoiExtraData.kinds do
				expect(used[kind] == true).to.equal(true)
			end
		end)
	end)

	describe("PoiExtra.place", function()
		it("place le nombre de points demandé dans une zone vide", function()
			local points = PoiExtra.place(ZONE, "graine_a", 5)
			expect(#points).to.equal(5)
		end)

		it("place un seul point par défaut", function()
			expect(#PoiExtra.place(ZONE, "graine_b")).to.equal(1)
		end)

		it("garde chaque point à l'intérieur de la zone", function()
			for _, point in PoiExtra.place(ZONE, "bornes", 20) do
				expect(point.x >= ZONE.minX and point.x <= ZONE.maxX).to.equal(true)
				expect(point.z >= ZONE.minZ and point.z <= ZONE.maxZ).to.equal(true)
			end
		end)

		it("respecte l'espacement minimal entre deux points", function()
			local points = PoiExtra.place(ZONE, "espacement", 12)
			for i = 1, #points do
				for j = i + 1, #points do
					expect(distance(points[i], points[j]) >= PoiExtraData.spacing).to.equal(true)
				end
			end
		end)

		it("est déterministe : même zone et même graine, mêmes positions", function()
			local first = PoiExtra.place(ZONE, "meme_graine", 8)
			local second = PoiExtra.place(ZONE, "meme_graine", 8)
			expect(#first).to.equal(#second)
			for i = 1, #first do
				expect(first[i].x).to.equal(second[i].x)
				expect(first[i].z).to.equal(second[i].z)
			end
		end)

		it("donne d'autres positions pour une autre graine", function()
			local first = PoiExtra.place(ZONE, "graine_une", 3)
			local second = PoiExtra.place(ZONE, "graine_deux", 3)
			expect(first[1].x == second[1].x and first[1].z == second[1].z).to.equal(false)
		end)

		it("évite les cellules refusées par isBlocked", function()
			local blockedHalf = function(x, _z)
				return x < 500
			end
			for _, point in PoiExtra.place(ZONE, "bloque", 10, blockedHalf) do
				expect(point.x >= 500).to.equal(true)
			end
		end)

		it("renvoie moins de points si la zone est saturée, sans boucler indéfiniment", function()
			local everythingBlocked = function(_x, _z)
				return true
			end
			expect(#PoiExtra.place(ZONE, "sature", 5, everythingBlocked)).to.equal(0)
		end)

		it("renvoie une liste vide pour une zone inversée ou non finie", function()
			expect(#PoiExtra.place({ minX = 10, maxX = 0, minZ = 0, maxZ = 10 }, "x", 2)).to.equal(
				0
			)
			expect(#PoiExtra.place({ minX = 0 / 0, maxX = 10, minZ = 0, maxZ = 10 }, "x", 2)).to.equal(
				0
			)
		end)

		it("renvoie une liste vide pour un nombre de points invalide", function()
			expect(#PoiExtra.place(ZONE, "n", 0)).to.equal(0)
			expect(#PoiExtra.place(ZONE, "n", -3)).to.equal(0)
			expect(#PoiExtra.place(ZONE, "n", 2.5)).to.equal(0)
		end)

		it("plafonne le nombre de points demandés", function()
			local points = PoiExtra.place(ZONE, "trop", 10000)
			expect(#points <= PoiExtra.MAX_COUNT).to.equal(true)
		end)

		it("place des points dans une vraie zone de région sans erreur", function()
			local entry = PoiExtraData.list[1]
			local points = PoiExtra.place(entry.zone, entry.id, 3)
			expect(#points >= 1).to.equal(true)
			expect(points[1].x >= entry.zone.minX and points[1].x <= entry.zone.maxX).to.equal(true)
		end)
	end)

	describe("PoiExtra.problems (détection des incohérences)", function()
		it("signale un identifiant en collision avec PoiData", function()
			-- Faux PoiData qui reprend l'identifiant d'un point supplémentaire : la règle doit le voir.
			local fake = { camp_champs = true }
			local found = PoiExtra.problems(fake, REGIONS)
			expect(#found > 0).to.equal(true)
			expect(string.find(found[1], "collision", 1, true) ~= nil).to.equal(true)
		end)

		it("signale une région inconnue", function()
			local found = PoiExtra.problems(PoiData.kinds, {})
			expect(#found > 0).to.equal(true)
		end)
	end)
end
