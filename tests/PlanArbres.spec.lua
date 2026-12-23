--!nocheck
-- Vérifie le plan de plantation (src/shared/logic/PlanArbres.lua).
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Plan = Loader.load("logic", "PlanArbres")
local Coloration = Loader.load("logic", "ColorationArbres")

local ESSENCES = {}
for _, e in
	{
		"erable_fourchu",
		"erable_elance",
		"chene",
		"orme",
		"frene",
		"chataignier",
		"noyer",
		"saule",
		"cerisier",
		"bouleau",
		"peuplier",
		"pommier",
		"hetre",
		"acacia",
		"arbre_mort",
		"cypres",
		"pin_sylvestre",
		"cedre",
		"sapin",
		"epicea",
	}
do
	ESSENCES[e] = true
end

local function valide(modele)
	local essence, age = string.match(modele, "^([%l_]+)_(%d%d)$")
	return ESSENCES[essence] == true and tonumber(age) >= 1 and tonumber(age) <= 4
end

return function()
	describe("PlanArbres", function()
		it("place chaque région autour de ses lieux", function()
			expect(Plan.lieu(0, 250, 12).biome).to.equal("rives")
			expect(Plan.lieu(430, -720, 34).biome).to.equal("champs_de_sel")
			expect(Plan.lieu(-420, -330, 20).biome).to.equal("sylve_grise")
			expect(Plan.lieu(-420, -330, 90).biome).to.equal("col_noir")
		end)

		it("fond deux régions voisines sans dépasser la moitié", function()
			local vus = 0
			for x = -900, 900, 30 do
				for z = -900, 700, 30 do
					local l = Plan.lieu(x, z, 20)
					if l.voisin ~= nil then
						vus += 1
						expect(l.voisin ~= l.biome).to.equal(true)
						expect(l.melange >= 0 and l.melange <= 0.5).to.equal(true)
					end
				end
			end
			expect(vus > 100).to.equal(true)
		end)

		it("choisit toujours un modèle et une palette qui existent", function()
			for g = 1, 400 do
				for _, biome in { "rives", "champs_de_sel", "sylve_grise", "col_noir" } do
					local c = Plan.choisir(if g % 3 == 0 then nil else "erable_lobes_01", biome, g)
					expect(valide(c.modele)).to.equal(true)
					expect(Coloration.palette(c.biome)).to.be.ok()
				end
			end
		end)

		it("rend le même choix pour la même graine, et de la variété", function()
			local vues, n = {}, 0
			for g = 1, 200 do
				local a, b =
					Plan.choisir("orme_01", "rives", g), Plan.choisir("orme_01", "rives", g)
				expect(a.modele).to.equal(b.modele)
				if not vues[a.modele] then
					vues[a.modele] = true
					n += 1
				end
			end
			expect(n >= 12).to.equal(true)
		end)

		it("plante un sous-bois dense par région quand la place existe", function()
			local bois = Plan.sousBois(function(_x, _z)
				return 10
			end)
			expect(#bois).to.equal(4)
			for _, b in bois do
				expect(#b.plants >= Plan.MINIMUM).to.equal(true)
				for i, p in b.plants do
					expect(valide(p.modele)).to.equal(true)
					for j = i + 1, #b.plants do
						local q = b.plants[j]
						expect((p.x - q.x) ^ 2 + (p.z - q.z) ^ 2 > 6 ^ 2).to.equal(true)
					end
				end
			end
		end)

		it("n'invente pas de sous-bois sans place libre", function()
			expect(#Plan.sousBois(function()
				return nil
			end)).to.equal(0)
		end)
	end)
end
