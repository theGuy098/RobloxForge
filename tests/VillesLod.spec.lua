--!nocheck
-- Versions lointaines des villes : choix du niveau, repli, noms et travail borné (src/shared/logic/VillesLod.lua).
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Lod = Loader.load("logic", "VillesLod")

local function fiche(x, dispo1, dispo2)
	return {
		x = x,
		z = 0,
		rayon = 0,
		niveau = 0,
		dispo1 = dispo1 ~= false,
		dispo2 = dispo2 ~= false,
	}
end

-- Fait tourner les passages jusqu'à ce que plus rien ne change ; rend le nombre de passages utiles.
local function stabiliser(fiches, x, echelle)
	local curseur, utiles, calmes = 0, 0, 0
	local tours = math.ceil(#fiches / Lod.EXAMENS) + 1
	while calmes < tours do
		local changements
		changements, curseur = Lod.passage(fiches, curseur, x, 0, echelle or 1)
		if #changements > Lod.ECHANGES then
			error("trop d'échanges en un passage")
		end
		for _, c in changements do
			fiches[c.indice].niveau = c.niveau
		end
		if #changements == 0 then
			calmes += 1
		else
			calmes, utiles = 0, utiles + 1
		end
		if utiles > 10000 then
			error("ne se stabilise pas")
		end
	end
	return utiles
end

return function()
	describe("VillesLod", function()
		it("choisit le niveau d'après la distance", function()
			expect(Lod.niveau(50, 0, 1)).to.equal(0)
			expect(Lod.niveau(250, 0, 1)).to.equal(1)
			expect(Lod.niveau(600, 0, 1)).to.equal(2)
		end)

		it("part et revient à deux distances différentes", function()
			local limite = Lod.SEUIL1 + Lod.MARGE / 2
			expect(Lod.niveau(limite, 0, 1)).to.equal(0)
			expect(Lod.niveau(limite, 1, 1)).to.equal(1)
			expect(Lod.niveau(Lod.SEUIL1 - 1, 1, 1)).to.equal(0)
			limite = Lod.SEUIL2 + Lod.MARGE / 2
			expect(Lod.niveau(limite, 1, 1)).to.equal(1)
			expect(Lod.niveau(limite, 2, 1)).to.equal(2)
		end)

		it("se rapproche en qualité basse, sans passer sous le plancher", function()
			expect(Lod.niveau(140, 0, 0.5)).to.equal(1)
			expect(Lod.niveau(Lod.PLANCHER, 0, 0.1)).to.equal(0)
		end)

		it("mesure depuis le bord du modèle, avec un rayon borné", function()
			expect(Lod.distance({ x = 200, z = 0, rayon = 30 }, 0, 0)).to.equal(170)
			expect(Lod.distance({ x = 200, z = 0, rayon = 500 }, 0, 0)).to.equal(
				200 - Lod.RAYON_MAX
			)
			expect(Lod.distance({ x = 10, z = 0, rayon = 30 }, 0, 0)).to.equal(0)
		end)

		it("garde le proche quand la version lointaine manque", function()
			expect(Lod.disponible(1, false, false)).to.equal(0)
			expect(Lod.disponible(2, false, false)).to.equal(0)
			expect(Lod.disponible(2, true, false)).to.equal(1)
			expect(Lod.disponible(1, false, true)).to.equal(0)
			expect(Lod.disponible(2, false, true)).to.equal(2)
			local fiches = { fiche(1000, false, false) }
			expect(stabiliser(fiches, 0)).to.equal(0)
		end)

		it("borne le travail par passage et finit par tout échanger", function()
			local fiches = {}
			for i = 1, 400 do
				fiches[i] = fiche(1000 + i)
			end
			local changements, curseur = Lod.passage(fiches, 0, 0, 0, 1)
			expect(#changements).to.equal(Lod.ECHANGES)
			expect(curseur).to.equal(Lod.ECHANGES)
			stabiliser(fiches, 0)
			for _, f in fiches do
				expect(f.niveau).to.equal(2)
			end
			stabiliser(fiches, 1200)
			expect(fiches[200].niveau).to.equal(0)
		end)

		it("ne regarde qu'un paquet quand rien ne change", function()
			local fiches = {}
			for i = 1, 400 do
				fiches[i] = fiche(10)
			end
			local _, curseur = Lod.passage(fiches, 390, 0, 0, 1)
			expect(curseur).to.equal((390 + Lod.EXAMENS - 1) % 400 + 1)
		end)

		it("retrouve le nom du modèle d'une pose", function()
			expect(Lod.nomModele("mareval_criee_-27706_1040", nil)).to.equal("mareval_criee")
			expect(Lod.nomModele("mareval_maison_7_passage_-27908_1328", nil)).to.equal(
				"mareval_maison_7_passage"
			)
			expect(Lod.nomModele("lot_12", "selvent_halle")).to.equal("selvent_halle")
			expect(Lod.nomModele("quai_escalier", nil)).to.equal("quai_escalier")
		end)
	end)
end
