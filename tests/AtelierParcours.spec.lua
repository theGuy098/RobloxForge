--!nocheck
-- L'atelier de bout en bout sous FauxServeur : les vrais DeathService, RepairService et TradeGel. Mourir, voir
-- l'usure, réparer, améliorer, fondre ; puis les coups tordus (échange, sac plein, départ, bourse vide).
return function()
	if game ~= nil then
		return
	end
	local Faux = (require :: any)("./support/FauxServeur")
	local AtelierData = (require :: any)("../src/shared/data/AtelierData")
	local ForgeGestesData = (require :: any)("../src/shared/data/ForgeGestesData")
	local DataSchema = (require :: any)("../src/shared/logic/DataSchema")
	local ItemHistory = (require :: any)("../src/shared/logic/ItemHistory")
	local Repair = (require :: any)("../src/shared/logic/Repair")
	local Textes = (require :: any)("../src/shared/data/textes/Atelier")

	-- Une lame sortie des cinq gestes : qualité, signature et nom de l'artisan.
	local function lame(extra)
		local it = {
			defId = "epees_001",
			itemLevel = 10,
			rarity = "commun",
			power = 10,
			damaged = false,
			quality = 72,
		}
		ItemHistory.sign(it, "J1", 20000)
		-- La signature des gestes, troisième argument de la ligne de forge : la fonte la reconnaît.
		it.history = { "forge|20000|J1||fer" }
		for key, value in extra or {} do
			it[key] = value
		end
		return it
	end

	local function monde(extra)
		local m
		local pres = { true }
		local filtre = {}
		m = Faux.monde({
			services = {
				TextService = {
					FilterStringAsync = function(_, texte)
						if filtre.pendant then
							filtre.pendant()
						end
						return {
							GetNonChatStringForBroadcastAsync = function()
								return texte
							end,
						}
					end,
				},
			},
			doubles = {
				ForgeService = {
					pushInitial = function() end,
					nearestForge = function()
						return if pres[1] then {} else nil
					end,
				},
			},
		})
		m.service("DeathService").start()
		m.service("RepairService").start()
		local values = {
			items = { arme = lame(), vieille = lame() },
			equippedWeaponId = "arme",
			ecus = 1000,
			forgeLevel = 12,
			materials = { lingot_fer = 5, planche_cendre = 5 },
		}
		for key, value in extra or {} do
			values[key] = value
		end
		local data, schema = Faux.profil(20, values)
		local joueur = m.joueur(1, data)
		return m, joueur, data, schema, pres, filtre
	end

	local function meurt(m, joueur)
		joueur.Character:FindFirstChildOfClass("Humanoid").Health = 0
		m.avance(6)
		m.personnage(joueur, 0, 0, 0)
	end

	describe("AtelierParcours", function()
		it("mourir use, puis on répare, on améliore et on fond sans rien doubler", function()
			local m, joueur, data, schema = monde()
			meurt(m, joueur)
			expect(data.items.arme.durability).to.equal(90)
			expect(data.items.vieille.durability).to.equal(90)

			local devis = m.appelle(joueur, "AtelierQuote", "arme")
			expect(devis.ok).to.equal(true)
			expect(devis.meltReason).to.equal("equipped")
			local repare = m.appelle(joueur, "AtelierRepair", "arme", "artisan")
			expect(repare.ok).to.equal(true)
			expect(data.items.arme.durability).to.equal(100)
			expect(data.items.arme.quality).to.equal(72)
			expect(data.ecus).to.equal(1000 - repare.price)
			expect(m.appelle(joueur, "AtelierRepair", "arme", "artisan").reason).to.equal(
				"nothing_to_repair"
			)

			expect(m.appelle(joueur, "AtelierUpgrade", "arme", 1).ok).to.equal(true)
			expect(data.items.arme.upgrade).to.equal(1)
			expect(m.appelle(joueur, "AtelierUpgrade", "arme", 1).reason).to.equal("changed")
			expect(data.materials.lingot_fer).to.equal(3)

			local fondu = m.appelle(joueur, "AtelierMelt", "vieille")
			expect(fondu.ok).to.equal(true)
			expect(data.items.vieille).to.equal(nil)
			expect(data.materials.lingot_fer).to.equal(3 + fondu.materials.lingot_fer)
			expect(m.appelle(joueur, "AtelierMelt", "vieille").reason).to.equal("unknown_item")
			expect(schema.validate(data)).to.equal(true)
		end)

		it("fondre une lame des cinq gestes ne rend jamais plus qu'elle n'a coûté", function()
			local m, joueur = monde()
			local spent = 0
			for _, place in ForgeGestesData.matieres do
				spent += place.quantite
			end
			local rendu = 0
			for _, count in m.appelle(joueur, "AtelierMelt", "vieille").materials do
				rendu += count
			end
			expect(rendu > 0 and rendu < spent).to.equal(true)
		end)

		it("un objet ou des écus promis dans un échange ne bougent pas", function()
			local m, joueur, data = monde()
			data.items.vieille.durability = 50
			local gel = { items = { ["item:vieille"] = 1 }, ecus = 0 }
			m.service("TradeGel").brancher({
				frozenQuantity = function(_, key)
					return gel.items[key] or 0
				end,
				frozenEcus = function()
					return gel.ecus
				end,
			})
			for _, essai in
				{
					{ "AtelierRepair", "vieille", "npc" },
					{ "AtelierMelt", "vieille" },
					{ "AtelierUpgrade", "vieille", 1 },
					{ "AtelierName", "vieille", "Lueur" },
				}
			do
				expect(m.appelle(joueur, essai[1], essai[2], essai[3]).reason).to.equal("in_trade")
			end
			gel.items, gel.ecus = {}, data.ecus
			expect(m.appelle(joueur, "AtelierRepair", "vieille", "npc").reason).to.equal("in_trade")
			expect(data.items.vieille.durability).to.equal(50)
			expect(data.ecus).to.equal(1000)
		end)

		it("sac plein : fondre libère une place", function()
			local items = {}
			for i = 1, DataSchema.MAX_ITEMS do
				items["o" .. i] = lame()
			end
			local m, joueur, data = monde({ items = items, equippedWeaponId = "o1" })
			expect(m.appelle(joueur, "AtelierMelt", "o2").ok).to.equal(true)
			expect(DataSchema.bagCount(data)).to.equal(DataSchema.MAX_ITEMS - 1)
		end)

		it("sans écus ni matières, rien ne change et la raison revient", function()
			local m, joueur, data, _, pres = monde({ ecus = 0, materials = {} })
			data.items.arme.durability = 40
			expect(m.appelle(joueur, "AtelierRepair", "arme", "npc").reason).to.equal(
				"not_enough_ecus"
			)
			data.ecus = 1000
			expect(m.appelle(joueur, "AtelierUpgrade", "arme", 1).reason).to.equal(
				"not_enough_materials"
			)
			pres[1] = false
			expect(m.appelle(joueur, "AtelierRepair", "arme", "npc").reason).to.equal("too_far")
			expect(data.items.arme.durability).to.equal(40)
			expect(data.ecus).to.equal(1000)
		end)

		it("quitter pendant que le nom est vérifié ne change rien", function()
			local m, joueur, data, _, _, filtre = monde()
			filtre.pendant = function()
				m.quitte(joueur)
			end
			expect(m.appelle(joueur, "AtelierName", "arme", "Lueur").reason).to.equal("no_profile")
			expect(data.items.arme.givenName).to.equal(nil)
		end)

		it("aux niveaux 1 à 20, une réparation coûte moins de dix minutes de chasse", function()
			for level = 1, 20 do
				-- Les monstres donnent 55 % du revenu visé (ProgressionData.economy.monsterGoldFactor).
				local dixMinutes = Repair.hourlyIncome(level) * 0.55 / 6
				for rarity in AtelierData.repair.rarity do
					local brise = lame({ itemLevel = level, rarity = rarity, durability = 0 })
					brise.damaged = true
					for _, smith in { { kind = "npc" }, { kind = "artisan", forgeLevel = 200 } } do
						expect(Repair.quote(brise, smith).price <= dixMinutes).to.equal(true)
					end
				end
			end
		end)

		it("la page et son contrôleur ne demandent que des modules qui existent", function()
			local fs = (require :: any)("@lune/fs")
			for _, fichier in { "ui/pages/AtelierPage", "controllers/AtelierController" } do
				local source = fs.readFile("src/client/" .. fichier .. ".lua")
				for chemin in string.gmatch(source, "require%(Shared%.([%w_%.]+)%)") do
					local path = "src/shared/" .. string.gsub(chemin, "%.", "/")
					expect(fs.isFile(path .. ".lua") or fs.isDir(path)).to.equal(true)
				end
			end
		end)

		it("chaque refus et chaque matière ont leur texte dans les deux langues", function()
			for _, matieres in AtelierData.materials do
				for _, material in matieres do
					expect(Textes.fr["atelier_moyen_" .. material]).to.be.ok()
					expect(Textes.en["atelier_moyen_" .. material]).to.be.ok()
				end
			end
			for key in Textes.fr do
				expect(Textes.en[key]).to.be.ok()
			end
		end)
	end)
end
