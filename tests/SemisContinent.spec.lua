--!nocheck
-- Semis du continent (src/shared/logic/SemisContinent.lua) : déterminisme, interdits, niveaux et budget.
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Semis = Loader.load("logic", "SemisContinent")
local Data = Loader.load("data", "VegetationContinentData")

-- Pays d'essai : forêt partout, eau pour x < 0, route le long de z = 512, paroi pour x > 1024.
local lecteur = {
	biome = function()
		return "foret_coniferes"
	end,
	sample = function(x, z)
		local paroi = x > 1024
		local h = if paroi then 20 + (x - 1024) * 2 else 20
		local niveau = if x < 0 then 25 else nil
		return h, niveau, nil, if paroi then 2 else 0, math.max(x, 0), math.abs(z - 512), 10, nil
	end,
}
local exclusions = {
	rects = { { x0 = 256, x1 = 512, z0 = -256, z1 = 0 } },
	couloirs = "4,2,3",
}

return function()
	local semis = Semis.new(Data, lecteur, exclusions)
	local function zone(densite)
		local liste = {}
		for i = -4, 11 do
			for k = -4, 8 do
				for _, p in semis.morceau(i, k, densite) do
					table.insert(liste, p)
				end
			end
		end
		return liste
	end
	local liste = zone()

	describe("SemisContinent", function()
		it("donne la même liste à chaque appel", function()
			local a, b = semis.morceau(1, 1), Semis.new(Data, lecteur, exclusions).morceau(1, 1)
			expect(#a > 0).to.equal(true)
			expect(#a).to.equal(#b)
			for index, p in a do
				expect(p.x).to.equal(b[index].x)
				expect(p.z).to.equal(b[index].z)
				expect(p.modele).to.equal(b[index].modele)
			end
		end)
		it("ne sème ni dans l'eau, ni sur la route, ni sur la paroi", function()
			expect(#liste > 500).to.equal(true)
			for _, p in liste do
				expect(p.x >= 0 and p.x <= 1024).to.equal(true)
				expect(math.abs(p.z - 512) - 10 >= Data.regles[p.famille].route).to.equal(true)
			end
		end)
		it("laisse libres les villes, les zones sculptées et les couloirs", function()
			local m = Data.marge
			for _, p in liste do
				local ville = p.x > 256 - m and p.x < 512 + m and p.z > -256 - m and p.z < m
				local couloir = p.x >= 512 and p.x < 640 and p.z >= 256 and p.z < 512
				expect(ville).to.equal(false)
				expect(couloir).to.equal(false)
			end
		end)
		it("suit la densité demandée", function()
			expect(#zone(0)).to.equal(0)
			expect(#zone(0.5) < #liste).to.equal(true)
		end)
		it("ne connaît que des modèles dont le coût est donné, biome par biome", function()
			for _, biome in Data.biomes do
				for famille, couche in biome do
					expect(Data.regles[famille]).to.be.ok()
					for _, choix in couche.liste do
						local t = Data.triangles[choix.modele]
						expect(t).to.be.ok()
						expect(t[3] > 0).to.equal(true)
					end
				end
			end
		end)
		it("allège avec la distance et cache au-delà", function()
			local arbre = { famille = "arbre", modele = "epicea_grand", rang = 0.9 }
			expect(Semis.niveau(Data, arbre, 0)).to.equal(2) -- jamais la version proche
			expect(Semis.niveau(Data, arbre, 200)).to.equal(3)
			expect(Semis.niveau(Data, arbre, 600)).to.equal(nil) -- éclairci
			arbre.rang = 0.1
			expect(Semis.niveau(Data, arbre, 600)).to.equal(3)
			expect(Semis.niveau(Data, arbre, 800)).to.equal(nil)
			local herbe = { famille = "plante", modele = "herbe_haute", rang = 0 }
			expect(Semis.niveau(Data, herbe, 10)).to.equal(1)
			expect(Semis.niveau(Data, herbe, 150)).to.equal(nil)
		end)
		it("tient les plafonds même très dense, en servant le plus proche d'abord", function()
			local cache = {}
			local function plantes(i, k)
				local cle = i .. "," .. k
				cache[cle] = cache[cle] or semis.morceau(i, k, 2)
				return cache[cle]
			end
			local pauses = 0
			local choisies, triangles = Semis.choisir(
				Data,
				Semis.anneaux(Data.cote, Data.rayon),
				512,
				128,
				plantes,
				function()
					pauses += 1
				end
			)
			expect(#choisies > 0).to.equal(true)
			expect(#choisies <= Data.plafondObjets).to.equal(true)
			expect(triangles <= Data.plafondTriangles).to.equal(true)
			expect(pauses > 50).to.equal(true)
			expect(choisies[1].i).to.equal(4)
			expect(choisies[1].k).to.equal(1)
		end)
	end)
end
