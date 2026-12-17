--!nocheck
local Styles, Attaques, Reglages, Catalogue, Bestiary
if game ~= nil then
	local shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	Styles = require(shared.logic.monstres.Styles)
	Attaques = require(shared.logic.monstres.Attaques)
	Reglages = require(shared.data.monstres.equilibrage)
	Catalogue = require(shared.data.monstres.catalogue)
	Bestiary = require(shared.data.Bestiary)
else
	Styles = require("../src/shared/logic/monstres/Styles")
	Attaques = require("../src/shared/logic/monstres/Attaques")
	Reglages = require("../src/shared/data/monstres/equilibrage")
	Catalogue = require("../src/shared/data/monstres/catalogue")
	Bestiary = require("../src/shared/data/Bestiary")
end

return function()
	describe("styles individuels", function()
		it("couvre chaque espèce et chaque boss", function()
			for _, zone in Bestiary.zones do
				for _, e in zone.species do
					expect(Styles.pour(e.id) ~= nil).to.equal(true)
				end
				for _, b in zone.bosses or {} do
					local s = Styles.pour(b.id)
					expect(s ~= nil).to.equal(true)
					expect(s.cone ~= nil and s.charge ~= nil).to.equal(true)
				end
			end
		end)

		it("donne des gestes variés", function()
			local vus, n = {}, 0
			for _, zone in Bestiary.zones do
				for _, e in zone.species do
					local g = Styles.geste(Styles.pour(e.id), nil)
					if not vus[g] then
						vus[g] = true
						n += 1
					end
				end
			end
			expect(n >= 8).to.equal(true)
		end)

		it("transmet les variantes au profil d'attaque", function()
			local attaques = Attaques.new(Reglages)
			local def = Styles.appliquer(Catalogue.gelatin, {
				cone = {
					variante = "onde",
					angle = 360,
					portee = 10,
					degats = 1.5,
					effet = "repousse",
				},
				charge = { variante = "bond" },
			})
			local profil = attaques.profil(def, 4, 4)
			expect(profil.cone.variante).to.equal("onde")
			expect(profil.cone.angle).to.equal(360)
			expect(profil.cone.effet).to.equal("repousse")
			expect(profil.charge.variante).to.equal("bond")
			expect(Catalogue.gelatin.cone.variante).to.equal(nil)
		end)

		it("borne l'angle d'un cône ordinaire", function()
			local attaques = Attaques.new(Reglages)
			local def = Styles.appliquer(
				Catalogue.gelatin,
				{ cone = { variante = "souffle", angle = 300 } }
			)
			expect(attaques.profil(def, 4, 4).cone.angle <= Reglages.cone.angle.max).to.equal(true)
		end)
	end)
end
