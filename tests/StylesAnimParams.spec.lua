--!nocheck
-- Styles.animParams : style et allure arrivent bien jusqu'aux poses, y compris pour les créatures rares.
local Styles, Catalogue, CreaturesRares, RigsFiches
if game ~= nil then
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	Styles = require(Shared.logic.monstres.Styles)
	Catalogue = require(Shared.data.monstres.catalogue)
	CreaturesRares = require(Shared.data.monstres.creatures_rares)
	RigsFiches = require(Shared.data.monstres.rigs_fiches)
else
	Styles = require("../src/shared/logic/monstres/Styles")
	Catalogue = require("../src/shared/data/monstres/catalogue")
	CreaturesRares = require("../src/shared/data/monstres/creatures_rares")
	RigsFiches = require("../src/shared/data/monstres/rigs_fiches")
end

local function contient(liste: { string }, valeur: string): boolean
	return table.find(liste, valeur) ~= nil
end

return function()
	describe("Styles.animParams", function()
		it("une créature rare garde le style et l'allure de sa fiche", function()
			for _, creature in CreaturesRares.list do
				local def = Catalogue[creature.id]
				local rig = RigsFiches[creature.id]
				local params = Styles.animParams(def, Styles.pour(creature.id, creature.id))
				expect(params.style).to.equal(rig.style)
				expect(params.allure).to.equal(rig.allure)
				expect(contient(Styles.GESTES, params.style)).to.equal(true)
				expect(contient(Styles.ALLURES, params.allure)).to.equal(true)
			end
		end)

		it("le style de zone l'emporte sur la fiche", function()
			local def = {
				animParams = {
					vitesse = 1,
					amplitude = 1,
					posture = 0,
					style = "bec",
					allure = "lourd",
				},
				m1 = { membre = "Morsure" },
			}
			local params = Styles.animParams(def, { m1 = "lame", allure = "furtif" })
			expect(params.style).to.equal("lame")
			expect(params.allure).to.equal("furtif")
			expect(def.animParams.style).to.equal("bec") -- le catalogue reste intact
		end)

		it("sans style ni fiche, le geste vient du membre d'attaque", function()
			local def = {
				animParams = { vitesse = 1, amplitude = 1, posture = 0 },
				m1 = { membre = "Queue" },
			}
			local params = Styles.animParams(def, nil)
			expect(params.style).to.equal("coup_queue")
			expect(params.allure).to.equal(nil)
		end)

		it("sans définition, rien", function()
			expect(Styles.animParams(nil, nil)).to.equal(nil)
		end)
	end)
end
