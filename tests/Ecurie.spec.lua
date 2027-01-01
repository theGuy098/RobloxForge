--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Ecurie = Loader.load("logic", "Ecurie")
local DataSchema = Loader.load("logic", "DataSchema")
local DataHealth = Loader.load("logic", "DataHealth")
local PlayerDefaults = Loader.load("data", "PlayerDefaults")
local MountData = Loader.load("data", "MountData")
local Textes = Loader.load("data/textes", "Montures")

local schema = DataSchema.new(PlayerDefaults)
local NOW = 1830000000

local function profil(ecus)
	local data = schema.default(NOW)
	data.ecus = ecus or 5000
	return data
end

return function()
	describe("obtention", function()
		it("un profil neuf n'a ni monture ni champ", function()
			local data = profil()
			expect(data.mounts).to.equal(nil)
			expect(#Ecurie.possedees(data)).to.equal(0)
			expect(Ecurie.choisie(data)).to.equal(nil)
		end)

		it("les quêtes finies donnent la mule et l'étalon, une seule fois", function()
			local data = profil()
			data.mainQuest.done = { c0_10 = true, c4_03 = true }
			expect(#Ecurie.recompenses(data)).to.equal(2)
			expect(#Ecurie.recompenses(data)).to.equal(0)
			expect(Ecurie.possede(data, "mule_de_bat")).to.equal(true)
			expect(Ecurie.possede(data, "etalon_de_mareval")).to.equal(true)
		end)

		it("l'achat débite une fois, près du dresseur seulement", function()
			local data = profil(1500)
			local _, loin = Ecurie.acheter(data, "jument_des_plaines", false)
			expect(loin).to.equal("too_far")
			expect(data.ecus).to.equal(1500)
			expect(Ecurie.acheter(data, "jument_des_plaines", true)).to.equal(true)
			expect(data.ecus).to.equal(300)
			local ok, reason = Ecurie.acheter(data, "jument_des_plaines", true)
			expect(ok).to.equal(false)
			expect(reason).to.equal("already_owned")
			expect(data.ecus).to.equal(300)
		end)

		it("refuse sans les écus, et ce qui n'est pas à vendre", function()
			local data = profil(100)
			local _, pauvre = Ecurie.acheter(data, "jument_des_plaines", true)
			expect(pauvre).to.equal("not_enough")
			local _, quete = Ecurie.acheter(data, "mule_de_bat", true)
			expect(quete).to.equal("not_for_sale")
			expect(data.ecus).to.equal(100)
		end)

		it("choisit parmi ses montures", function()
			local data = profil()
			Ecurie.donner(data, "mule_de_bat")
			Ecurie.donner(data, "cerf_des_sylves")
			local ok, reason = Ecurie.choisir(data, "jument_des_plaines")
			expect(ok).to.equal(false)
			expect(reason).to.equal("not_owned")
			expect(Ecurie.choisir(data, "cerf_des_sylves")).to.equal(true)
			expect(Ecurie.choisie(data)).to.equal("cerf_des_sylves")
		end)

		it("reconnaît le voisinage de Baïrek", function()
			expect(Ecurie.presDuDresseur(Ecurie.DRESSEUR.x + 5, Ecurie.DRESSEUR.z)).to.equal(true)
			expect(Ecurie.presDuDresseur(0, 0)).to.equal(false)
		end)
	end)

	describe("profil", function()
		it("passe la validation avec et sans le champ, sans réparation", function()
			local data = profil()
			expect(schema.validate(data)).to.equal(true)
			Ecurie.donner(data, "mule_de_bat")
			Ecurie.choisir(data, "mule_de_bat")
			local migrated = schema.migrate(data, NOW)
			local repaired, repairs = DataHealth.repair(migrated, PlayerDefaults)
			expect(#repairs).to.equal(0)
			expect(schema.validate(repaired)).to.equal(true)
			expect(repaired.mounts.owned.mule_de_bat).to.equal(true)
			expect(repaired.mounts.chosen).to.equal("mule_de_bat")
		end)

		it("répare une forme abîmée sans perdre une monture payée", function()
			local data = profil()
			data.mounts = { owned = { jument_des_plaines = true, [3] = true }, chosen = 7 }
			expect(schema.validate(data)).to.equal(false)
			local repaired, repairs = DataHealth.repair(data, PlayerDefaults)
			expect(#repairs).to.equal(1)
			expect(repaired.mounts.owned.jument_des_plaines).to.equal(true)
			expect(schema.validate(repaired)).to.equal(true)
		end)
	end)

	describe("bouton et textes", function()
		it("se cache sans monture ou quand on ne peut pas monter", function()
			expect(Ecurie.bouton(false, false, 0, nil)).to.equal(nil)
			expect(Ecurie.bouton(false, false, 1, "in_combat")).to.equal(nil)
			expect(Ecurie.bouton(false, false, 1, nil)).to.equal("monter")
			expect(Ecurie.bouton(true, false, 1, "indoors")).to.equal("pied")
			expect(Ecurie.bouton(false, true, 1, nil)).to.equal("pied")
		end)

		it("nomme chaque monture dans les deux langues", function()
			for _, mount in MountData.list do
				expect(Textes.fr["ecurie_nom_" .. mount.id]).to.be.ok()
				expect(Textes.en["ecurie_nom_" .. mount.id]).to.be.ok()
			end
			for key in Textes.fr do
				expect(Textes.en[key]).to.be.ok()
			end
		end)
	end)
end
