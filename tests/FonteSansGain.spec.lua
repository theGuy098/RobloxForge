--!nocheck
-- Aucune boucle acheter / forger / fondre / vendre ne gagne d'écus : la fonte ne rend jamais plus, au prix de vente
-- de l'étal, que les matières (ou les écus) que l'objet a coûtés. Le vrai ForgeService sur le faux serveur.
return function()
	if game ~= nil then
		return
	end
	local Loader = (require :: any)("./support/Loader")
	local FauxServeur = (require :: any)("./support/FauxServeur")
	local ServerConfig = (require :: any)("../src/shared/data/ServerConfig")
	local Melt = Loader.load("logic", "Melt")
	local Shop = Loader.load("logic", "Shop")
	local Smithing = Loader.load("logic", "Smithing")
	local ForgeGestes = Loader.load("logic", "ForgeGestes")
	local Forge = Loader.load("logic", "Forge")
	local GestesData = Loader.load("data", "ForgeGestesData")
	local AtelierData = Loader.load("data", "AtelierData")
	local ArmorData = Loader.load("data", "ArmorData")
	local MaterialData = Loader.load("data", "MaterialData")
	local WeaponCatalog = Loader.load("data", "WeaponCatalog")
	local RecipeData = Loader.load("data", "RecipeData")
	local ShopData = Loader.load("data", "ShopData")
	local NpcData = Loader.load("data", "NpcData")
	local ConsumableData = Loader.load("data", "ConsumableData")
	local EquipmentData = Loader.load("data", "EquipmentData")
	local CraftingData = Loader.load("data", "CraftingData")

	local KINDS = { "arme", "plaque", "cuir", "tissu" }
	local RARITIES = { "commun", "rare", "epique", "legendaire" }

	-- Le plus que la fonte puisse rendre pour cet objet, en écus à l'étal, sur les quatre matières d'objet.
	local function best(item)
		local most = 0
		for _, kind in KINDS do
			for _, forgeLevel in { 0, 200 } do
				local total = 0
				for _, entry in Melt.quote(item, kind, forgeLevel) do
					total += entry.max * Melt.price(entry.material)
				end
				most = math.max(most, total)
			end
		end
		return most
	end

	describe("La fonte ne crée pas d'écus", function()
		it("forge libre : armures et armes, matières les moins chères comprises", function()
			-- La matière la moins chère de chaque prix de vente, plus les matières ordinaires et une rare.
			local keys = { "lingot_fer", "cuir_tanne", "tissu_lin", "fer_brut", "lingot_fer~rare" }
			for _, material in MaterialData.materials do
				if Melt.price(material.id) == 1 then
					table.insert(keys, material.id)
					break
				end
			end
			expect(#keys).to.equal(6)
			local features = ServerConfig.features
			local before = { atelier = features.atelier, gestes = features.forgeGestes }
			features.atelier, features.forgeGestes = true, false
			local monde = FauxServeur.monde({ doubles = { ForgeService = false } })
			local ok, err = pcall(function()
				local forge = monde.service("ForgeService")
				forge.start()
				local data = FauxServeur.profil(200)
				local joueur = monde.joueur(1, data)
				joueur.DisplayName = "Un nom d'artisan vraiment très long"
				monde.piece("Enclume", "Forge", 0, 0, 0)
				local forged, tried = 0, 0
				for _, level in { 1, 25, 60, 120, 200 } do
					data.forgeLevel, data.level = level, level
					for _, category in
						{ "epees", "armure_casque", "armure_plastron", "armure_bottes" }
					do
						for _, key in keys do
							for _, extra in { 0, 1, 4 } do
								tried += 1
								local count = Melt.units({ itemLevel = level, rarity = "commun" })
									* (1 + extra)
								data.materials = { [key] = count }
								data.items = {}
								local reply = monde.appelle(
									joueur,
									"ForgeFree",
									category,
									key .. ":" .. count,
									level
								)
								if reply.ok then
									forged += 1
									local item = data.items[reply.itemId]
									local paid = Melt.price(key) * count
									for _, rarity in RARITIES do
										local worse = table.clone(item)
										worse.rarity = rarity
										assert(
											best(worse) <= paid,
											`{category} {key} {level} {rarity} : {best(worse)} > {paid}`
										)
									end
								end
							end
						end
					end
				end
				expect(forged > tried / 4).to.equal(true)
			end)
			features.atelier, features.forgeGestes = before.atelier, before.gestes
			assert(ok, err)
		end)

		it("une matière chère payée reste rendue comme avant", function()
			local item =
				{ itemLevel = 1, rarity = "commun", smithName = "K", history = { "forge|1|K||" } }
			local plain = Melt.quote({ itemLevel = 1, rarity = "commun" }, "plaque", 0)
			Melt.stampCost(item, Melt.price("lingot_fer") * 6)
			expect(Melt.quote(item, "plaque", 0)[1].max).to.equal(plain[1].max)
		end)

		it("le coût tient sur la ligne de forge, même avec le nom le plus long", function()
			local item = { history = { "forge|99999|" .. string.rep("é", 22) .. "|" } }
			Melt.stampCost(item, 123456)
			expect(#item.history[1] <= 64).to.equal(true)
			expect(string.sub(item.history[1], -9)).to.equal("|||123456")
			expect(utf8.len(item.history[1]) ~= nil).to.equal(true)
		end)

		it(
			"pièce forgée ancienne, sans coût noté : le prix de la forge la moins chère",
			function()
				for _, level in { 1, 30, 100, 200 } do
					for _, rarity in RARITIES do
						local item = {
							itemLevel = level,
							rarity = rarity,
							smithName = "K",
							history = { "forge|1|K|" },
						}
						expect(best(item) <= Melt.units({ itemLevel = level, rarity = "commun" })).to.equal(
							true
						)
					end
				end
			end
		)

		it("recettes : réussies ou ratées, jamais plus que leurs matières", function()
			for _, recipe in RecipeData.recipes do
				local paid = 0
				for _, input in recipe.inputs do
					paid += Melt.price(input.material) * input.count
				end
				for _, level in { 1, 100, 200 } do
					for _, rarity in RARITIES do
						local item =
							{ itemLevel = level, rarity = rarity, history = { "forge|1|K|" } }
						Melt.stampCost(item, paid)
						assert(best(item) <= paid, recipe.id)
					end
				end
			end
		end)

		it(
			"cinq gestes : le coût noté par la forge borne la fonte, l'ancienne lame aussi",
			function()
				local cheapest = {}
				for name, place in GestesData.matieres do
					local price = math.huge
					for _, material in MaterialData.materials do
						if place.familles[material.family] and Melt.price(material.id) < price then
							cheapest[name], price = material.id, Melt.price(material.id)
						end
					end
				end
				local paid = 0
				for name, id in cheapest do
					paid += Melt.price(id) * GestesData.matieres[name].quantite
				end
				local signature = "forge|1|K||signature"
				for _, level in { 1, 100, 200 } do
					for _, rarity in RARITIES do
						local item = {
							itemLevel = level,
							rarity = rarity,
							smithName = "K",
							history = { signature },
						}
						expect(best(item) <= 6).to.equal(true)
						Melt.stampCost(item, paid)
						assert(best(item) <= paid, `{level} {rarity} : {best(item)} > {paid}`)
					end
				end

				-- La vraie forge en cinq gestes note ce coût.
				local data = FauxServeur.profil(10)
				local lame = {
					arme = "epees",
					metal = "fer_brut",
					coeur = "bois_cendre",
					manche = "bois_cendre",
				}
				local gestes = {
					chauffe = "vif",
					frappe = "etirer",
					feu = "eau",
					plongee = "fil",
					finition = "polir",
				}
				for name, choix in gestes do
					lame[name] = choix
				end
				data.materials = { fer_brut = 3, bois_cendre = 3 }
				local result = ForgeGestes.new(nil).forger(data, lame, {
					forge = Forge.new(EquipmentData),
					effective = 1,
					weapons = WeaponCatalog.weapons,
					rng = function()
						return 0.5
					end,
					uid = function()
						return "lame"
					end,
					artisan = "Essai",
					jour = 1,
					lieu = "val_daube",
				})
				expect(result.ok).to.equal(true)
				local six = Melt.price("fer_brut") * 3 + Melt.price("bois_cendre") * 3
				expect(string.match(data.items.lame.history[1], "|(%d+)$")).to.equal(tostring(six))
				expect(ForgeGestes.new(nil).fiche(data.items.lame) ~= nil).to.equal(true)
			end
		)

		it(
			"objets achetés : la fonte rend moins que leur prix, chez tous les marchands",
			function()
				for _, offer in Smithing.shopOffers(WeaponCatalog.weapons, WeaponCatalog.categories) do
					expect(best({ itemLevel = 1, rarity = "commun" }) < offer.price).to.equal(true)
				end
				local materials = {}
				for _, material in MaterialData.materials do
					table.insert(materials, {
						id = material.id,
						level = material.level,
						family = material.family,
						comptoir = material.comptoir,
					})
				end
				local ctx = {
					data = ShopData,
					consumables = ConsumableData.consumables,
					materials = materials,
					weapons = WeaponCatalog.weapons,
					categories = WeaponCatalog.categories,
					armor = ArmorData.pieces,
					priceMultiplier = EquipmentData.priceMultiplier,
					materialValue = function(id)
						return MaterialData.byId[id].value
							or CraftingData.materialBaseValue * MaterialData.byId[id].level
					end,
				}
				local seen = 0
				for npcId, npc in NpcData.byId do
					if npc.role == "marchand" then
						for day = 20000, 20060 do
							for _, level in { 1, 40, 200 } do
								for _, offer in Shop.offers(ctx, npcId, npc.name, level, day, level) do
									if offer.kind == "armor" or offer.kind == "weapon" then
										seen += 1
										local item =
											{ itemLevel = offer.itemLevel, rarity = offer.rarity }
										assert(
											best(item) < offer.price,
											`{offer.id} {offer.price} < {best(item)}`
										)
									end
								end
							end
						end
					end
				end
				expect(seen > 0).to.equal(true)
			end
		)
	end)
end
