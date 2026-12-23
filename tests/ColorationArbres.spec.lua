--!nocheck
-- Vérifie les palettes d'arbres et leur logique (src/shared/logic/ColorationArbres.lua).
local function charger(dossier, nom)
	return (require :: any)(
		if game ~= nil
			then game:GetService("ReplicatedStorage")
				:WaitForChild("Shared")
				:WaitForChild(dossier)
				:WaitForChild(nom)
			else `../src/shared/{dossier}/{nom}`
	)
end
local Coloration = charger("logic", "ColorationArbres")
local Donnees = charger("data", "PalettesArbres")

local BIOMES = {
	"rives",
	"champs_de_sel",
	"sylve_grise",
	"brume_noire",
	"col_noir",
	"sablerune",
	"couronne_blanche",
	"cendres_vives",
	"antique_couronne",
	"printemps",
	"ete",
	"automne",
	"cerisier",
	"hiver",
}

local function clarte(c)
	return 0.3 * c[1] + 0.59 * c[2] + 0.11 * c[3]
end

local function pareil(a, b)
	for _, role in Coloration.ROLES do
		for i = 1, 3 do
			if a[role][i] ~= b[role][i] then
				return false
			end
		end
	end
	return true
end

return function()
	describe("ColorationArbres", function()
		it("donne une palette complète à chaque biome et à chaque saison", function()
			for _, id in BIOMES do
				local p = Coloration.palette(id)
				expect(p).to.be.ok()
				for _, role in Coloration.ROLES do
					for i = 1, 3 do
						expect(p[role][i] >= 0 and p[role][i] <= 255).to.equal(true)
					end
				end
			end
			expect(Coloration.palette("biome_inconnu")).to.equal(nil)
		end)

		it("accepte les identifiants de zone", function()
			expect(Coloration.palette("zone_col_noir")).to.equal(Donnees.palettes.col_noir)
		end)

		it("garde un dégradé franc de l'ombre à la lumière, même après variation", function()
			for id in Donnees.palettes do
				for graine = 0, Coloration.NUANCES - 1 do
					local p = Coloration.pour(id, graine)
					local o, m, l =
						clarte(p.Feuilles_ombre),
						clarte(p.Feuilles_milieu),
						clarte(p.Feuilles_lumiere)
					expect(m - o > 15).to.equal(true)
					expect(l - m > 15).to.equal(true)
				end
			end
		end)

		it("rend toujours la même couleur pour la même place", function()
			local g = Coloration.graine(120.4, -88.2)
			expect(g).to.equal(Coloration.graine(120.4, -88.2))
			expect(pareil(Coloration.pour("rives", g), Coloration.pour("rives", g))).to.equal(true)
			expect(Coloration.graine(-500, -731) >= 0).to.equal(true)
		end)

		it("utilise plusieurs nuances, en nombre limité", function()
			local vues, n = {}, 0
			for x = 0, 400, 7 do
				local p = Coloration.pour("ete", Coloration.graine(x, x * 3 % 211))
				local cle = table.concat(p.Feuilles_milieu, ",")
				if not vues[cle] then
					vues[cle] = true
					n += 1
				end
			end
			expect(n >= 4 and n <= Coloration.NUANCES).to.equal(true)
		end)

		it("passe en douceur d'un biome à l'autre", function()
			local a, b = Coloration.palette("rives"), Coloration.palette("automne")
			expect(pareil(Coloration.melanger(a, b, 0), a)).to.equal(true)
			expect(pareil(Coloration.melanger(a, b, 1), b)).to.equal(true)
			expect(pareil(Coloration.melanger(a, b, 7), b)).to.equal(true)
			local m = Coloration.melanger(a, b, 0.5).Feuilles_milieu
			expect(m[1] > a.Feuilles_milieu[1] and m[1] < b.Feuilles_milieu[1]).to.equal(true)
			expect(
				pareil(Coloration.pour("rives", 3, "automne", 0.02), Coloration.pour("rives", 3))
			).to.equal(true)
		end)

		it("ne modifie jamais les données d'origine", function()
			local avant = table.concat(Donnees.palettes.ete.Feuilles_ombre, ",")
			for g = 0, 20 do
				Coloration.pour("ete", g, "hiver", 0.5)
			end
			expect(table.concat(Donnees.palettes.ete.Feuilles_ombre, ",")).to.equal(avant)
		end)

		it("reconnaît les pièces par leur nom", function()
			local p = Coloration.palette("automne")
			expect(Coloration.couleur(p, "Tige")).to.equal(p.Tronc)
			expect(Coloration.couleur(p, "Feuilles_lumiere")).to.equal(p.Feuilles_lumiere)
			expect(clarte(Coloration.couleur(p, "Tronc_clair")) > clarte(p.Tronc)).to.equal(true)
			expect(Coloration.couleur(p, "Fruits")).to.be.ok()
			expect(Coloration.couleur(p, "Pierre")).to.equal(nil)
		end)
	end)
end
