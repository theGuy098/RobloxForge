--!nocheck
-- Plans de ville : déterminisme, contrôles d'urbanisme et budget d'affichage sur les trois lieux.
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local VilleGeo = Loader.load("logic", "VilleGeo")
local VillePlan = Loader.load("logic", "VillePlan")
local VilleControle = Loader.load("logic", "VilleControle")
local ReliefLocal = Loader.load("logic", "ReliefLocal")
local Data = Loader.load("data", "VillePlanData")
local Catalogue = Loader.load("data", "VilleCatalogue")

local BUDGET = 120000 -- triangles de bâtiments, la moitié des 240 000 autorisés sur téléphone
local PROCHE_MOBILE = 130 -- studs : distance des îlots complets en qualité basse
local CHAMP = math.rad(50)

local function plan(lieu)
	local sol = VilleGeo.solDe(lieu, ReliefLocal.hauteur)
	return VillePlan.generer(lieu, Catalogue, sol), sol
end

return function()
	describe("plans de ville", function()
		for _, lieu in Data.lieux do
			it(lieu.id .. " : aucun défaut d'urbanisme, taille attendue, budget tenu", function()
				local p, sol = plan(lieu)
				local defauts, mesures = VilleControle.controler(p, lieu, sol)
				expect(table.concat(defauts, " ; ")).to.equal("")
				expect(mesures.batiments >= lieu.batiments[1]).to.equal(true)
				expect(mesures.batiments <= lieu.batiments[2]).to.equal(true)
				expect(mesures.champs >= lieu.champs * 0.6).to.equal(true)
				-- Les parcs dessinés, plus au moins un square trouvé dans les vides.
				expect(mesures.parcs > #lieu.parcs).to.equal(true)
				-- Le reste : des cours fermées par des façades mitoyennes.
				expect(mesures.accessible > 0.98).to.equal(true)
				local tris =
					VilleControle.charge(p, lieu.place.x, lieu.place.z, PROCHE_MOBILE, 1000, CHAMP)
				expect(tris < BUDGET).to.equal(true)
			end)
		end

		it("rend le même plan avec la même graine", function()
			local lieu = Data.lieux[2]
			expect(VillePlan.empreinte((plan(lieu)))).to.equal(VillePlan.empreinte((plan(lieu))))
		end)

		it("trouve un chevauchement et une porte sans rue quand on les provoque", function()
			local lieu = Data.lieux[2]
			local p, sol = plan(lieu)
			local a, b = p.batiments[1], p.batiments[2]
			b.x, b.z = a.x + 3, a.z
			local loin = p.batiments[3]
			loin.x, loin.z = lieu.centre.x + 600, lieu.centre.z
			local texte = table.concat((VilleControle.controler(p, lieu, sol)), "\n")
			expect(string.find(texte, "chevauchement", 1, true) ~= nil).to.equal(true)
			expect(string.find(texte, "porte sans rue", 1, true) ~= nil).to.equal(true)
		end)

		it(
			"garde trois parvis de 120 studs plats et reliés dans la ville, hors des camps",
			function()
				local lieu = Data.lieux[1]
				local sol = VilleGeo.solDe(lieu, ReliefLocal.hauteur)
				expect(#lieu.parvis).to.equal(3)
				for _, p in lieu.parvis do
					local r = VilleGeo.rectParvis(p)
					expect(r.w).to.equal(120)
					for _, c in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do
						local x, z = VilleGeo.versMonde(r, c[1] * 59, c[2] * 59)
						expect(math.abs(sol(x, z) - sol(p.x, p.z)) < 0.01).to.equal(true)
					end
					for _, camp in lieu.camps do
						expect(VilleGeo.distance(r, camp.x, camp.z) > camp.r + 14).to.equal(true)
					end
				end
			end
		)
	end)
end
