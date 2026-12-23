--!nocheck
-- Vérifie le choix du niveau de détail des arbres (src/shared/logic/ArbresLod.lua).
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Lod = Loader.load("logic", "ArbresLod")

local function foret(n, pas)
	local out = {}
	for i = 1, n do
		table.insert(out, { x = i * pas, z = 0, niveau = "loin" })
	end
	return out
end

local function compter(arbres)
	local c = { proche = 0, moyen = 0, loin = 0 }
	for _, a in arbres do
		c[a.niveau] += 1
	end
	return c
end

local function appliquer(arbres, x, echelle)
	local liste = Lod.changements(arbres, x, 0, echelle)
	for _, c in liste do
		arbres[c.indice].niveau = c.niveau
	end
	return liste
end

return function()
	describe("ArbresLod", function()
		it("choisit le niveau d'après la distance", function()
			expect(Lod.niveau(20, "loin", 1)).to.equal("proche")
			expect(Lod.niveau(150, "loin", 1)).to.equal("moyen")
			expect(Lod.niveau(400, "loin", 1)).to.equal("loin")
		end)

		it("ne clignote pas à la limite", function()
			local d = Lod.PROCHE + 5
			expect(Lod.niveau(d, "proche", 1)).to.equal("proche")
			expect(Lod.niveau(d, "moyen", 1)).to.equal("moyen")
			expect(Lod.niveau(Lod.MOYEN + 5, "moyen", 1)).to.equal("moyen")
			expect(Lod.niveau(Lod.MOYEN + 5, "loin", 1)).to.equal("loin")
		end)

		it("réduit la portée avec la qualité", function()
			expect(Lod.niveau(60, "loin", 0.5)).to.equal("moyen")
		end)

		it("respecte les plafonds en forêt dense, les plus proches d'abord", function()
			local arbres = foret(300, 1)
			appliquer(arbres, 0, 1)
			local c = compter(arbres)
			expect(c.proche).to.equal(Lod.MAX_PROCHE)
			expect(c.moyen).to.equal(Lod.MAX_MOYEN)
			expect(arbres[1].niveau).to.equal("proche")
			expect(arbres[300].niveau).to.equal("loin")
		end)

		it("ne demande plus rien quand tout est en place", function()
			local arbres = foret(300, 3)
			appliquer(arbres, 0, 1)
			expect(#Lod.changements(arbres, 0, 0, 1)).to.equal(0)
		end)

		it("remet la version lointaine quand le joueur s'éloigne", function()
			local arbres = foret(20, 3)
			appliquer(arbres, 0, 1)
			appliquer(arbres, 5000, 1)
			expect(compter(arbres).loin).to.equal(20)
		end)
	end)
end
