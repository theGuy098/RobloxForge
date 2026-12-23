--!nocheck
-- Choix du gabarit d'un monstre : variante d'une autre espèce, ou modèle refait (ModeleV2) pris tel quel.
local ChoixGabarit
if game ~= nil then
	ChoixGabarit = require(
		game:GetService("ReplicatedStorage"):WaitForChild("Shared").logic.monstres.ChoixGabarit
	)
else
	ChoixGabarit = require("../src/shared/logic/monstres/ChoixGabarit")
end

local function entree(espece, variante, echelle, v2, existe)
	return {
		espece = espece,
		variante = variante,
		echelle = echelle,
		existe = function(_id)
			return existe ~= false
		end,
		modeleV2 = function(id)
			return v2[id] == true
		end,
	}
end

return function()
	describe("ChoixGabarit", function()
		it("espèce normale : son propre gabarit, sans échelle", function()
			local c = ChoixGabarit.choisir(entree("crabe_de_roche", nil, nil, {}))
			expect(c.source).to.equal("crabe_de_roche")
			expect(c.variante).to.equal(false)
			expect(c.echelle).to.equal(nil)
			expect(c.boss).to.equal(false)
		end)

		it("boss sans modèle V2 : corps de l'espèce de base, échelle bornée", function()
			local c = ChoixGabarit.choisir(entree("vieux_crabe_roi", "crabe_de_roche", 5, {}))
			expect(c.source).to.equal("crabe_de_roche")
			expect(c.variante).to.equal(true)
			expect(c.echelle).to.equal(3)
			expect(c.boss).to.equal(true)
			local petit = ChoixGabarit.choisir(entree("vieux_crabe_roi", "crabe_de_roche", 1, {}))
			expect(petit.echelle).to.equal(1.2)
		end)

		it("boss avec modèle V2 : son propre gabarit, ni échelle ni restyle", function()
			local c = ChoixGabarit.choisir(
				entree("vieux_crabe_roi", "crabe_de_roche", 2, { vieux_crabe_roi = true })
			)
			expect(c.source).to.equal("vieux_crabe_roi")
			expect(c.v2).to.equal(true)
			expect(c.variante).to.equal(false)
			expect(c.echelle).to.equal(nil)
			expect(c.boss).to.equal(true)
		end)

		it("le V2 de l'espèce de base ne remplace pas le boss qui n'en a pas", function()
			local c = ChoixGabarit.choisir(
				entree("meunier_fendu", "mulot_meunier", 1.8, { mulot_meunier = true })
			)
			expect(c.source).to.equal("mulot_meunier")
			expect(c.v2).to.equal(false)
			expect(c.variante).to.equal(true)
		end)

		it("variante inconnue : retombe sur l'espèce", function()
			local c = ChoixGabarit.choisir(entree("loup", "fantome", 2, {}, false))
			expect(c.source).to.equal("loup")
			expect(c.echelle).to.equal(nil)
		end)
	end)
end
