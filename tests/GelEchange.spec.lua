--!nocheck
-- Un objet ou des écus proposés dans un échange ne sortent pas par une autre porte : marché, boutique, coffre,
-- atelier, maison. Les VRAIS services, avec deux faux joueurs. Ne tourne que sous Lune.
return function()
	if game ~= nil then
		return
	end
	local Faux = (require :: any)("./support/FauxServeur")
	local CoffresData = (require :: any)("../src/shared/data/CoffresData")
	local MarketVilles = (require :: any)("../src/shared/logic/MarketVilles")
	local NpcData = (require :: any)("../src/shared/data/NpcData")
	local ServerConfig = (require :: any)("../src/shared/data/ServerConfig")

	local IRON, SWORD = "material:fer_brut", "item:epee"

	local function epee()
		return {
			defId = "epees_001",
			itemLevel = 30,
			rarity = "commun",
			power = 30,
			damaged = false,
			durability = 50,
		}
	end

	local function sac()
		local data = Faux.profil(40, { ecus = 1000, forgeLevel = 40 })
		data.items = { epee = epee() }
		data.materials = { fer_brut = 10, lingot_fer = 1000, planche_cendre = 1000 }
		return data
	end

	-- Deux joueurs côte à côte et les vrais services. `offre` ouvre l'échange d'Alice vers Bob.
	local function scene()
		local town = CoffresData.towns[1]
		local profile = (ServerConfig.profiles :: any)[ServerConfig.profile]
		local oldWorld = profile ~= nil and profile.oldWorld == true
		local city = MarketVilles.villes(oldWorld, false)[1]
		local monde = Faux.monde({
			doubles = {
				ForgeService = {
					pushInitial = function() end,
					nearestForge = function()
						return {}
					end,
					addMaterial = function()
						return true
					end,
					grantDrop = function()
						return true
					end,
				},
				ClassService = { pushInitial = function() end },
				NpcService = {
					isNearNpc = function()
						return true
					end,
				},
				ServicesVilleService = {
					poser = function()
						return {}
					end,
				},
			},
			services = {
				TextService = {
					FilterStringAsync = function(_, text)
						return {
							GetNonChatStringForBroadcastAsync = function()
								return text
							end,
						}
					end,
				},
			},
		})
		local w = { monde = monde, town = town, city = city }
		w.Trade = monde.service("TradeService")
		w.Trade.start()
		monde.service("MarketService").start()
		monde.service("ShopService").start()
		monde.service("CoffresService").start()
		monde.service("RepairService").start()
		monde.service("HouseService").start()
		w.dataA, w.dataB = sac(), sac()
		w.dataB.items, w.dataB.materials = {}, { fer_brut = 1 }
		w.a = monde.joueur(1, w.dataA, town.x, 0, town.z)
		w.b = monde.joueur(2, w.dataB, town.x, 0, town.z)

		function w.va(x, z)
			monde.personnage(w.a, x, 0, z)
			monde.personnage(w.b, x, 0, z)
		end
		function w.appelle(...)
			return monde.appelle(w.a, ...)
		end
		function w.offre(items, ecus)
			local asked = monde.appelle(w.a, "TradeRequest", 2)
			assert(asked.ok, asked.reason)
			assert(monde.appelle(w.b, "TradeRespond", asked.requestId, true).ok, "refus")
			local offered = monde.appelle(w.a, "TradeOffer", items, ecus or 0)
			assert(offered.ok, offered.reason)
		end
		-- Verrou puis confirmation des deux côtés : le résultat de la dernière confirmation.
		function w.conclut()
			local result
			for _, step in { "lock", "confirm" } do
				for _, player in { w.a, w.b } do
					result = monde.appelle(player, "TradeConfirm", step)
					if not result.ok then
						return result
					end
				end
			end
			return result
		end
		return w
	end

	local function ligne(key, quantity)
		return { key = key, quantity = quantity or 1 }
	end

	describe("quantités gelées", function()
		it("sont nulles hors échange, puis suivent l'offre, puis retombent", function()
			local w = scene()
			expect(w.Trade.frozenQuantity(w.a, SWORD)).to.equal(0)
			expect(w.Trade.frozenEcus(w.a)).to.equal(0)
			w.offre({ ligne(SWORD), ligne(IRON, 4) }, 300)
			expect(w.Trade.frozenQuantity(w.a, SWORD)).to.equal(1)
			expect(w.Trade.frozenQuantity(w.a, IRON)).to.equal(4)
			expect(w.Trade.frozenEcus(w.a)).to.equal(300)
			expect(w.Trade.frozenEcus(w.b)).to.equal(0)
			w.appelle("TradeCancel")
			expect(w.Trade.frozenQuantity(w.a, SWORD)).to.equal(0)
			expect(w.Trade.frozenEcus(w.a)).to.equal(0)
		end)
	end)

	describe("marché", function()
		it("refuse de vendre un objet proposé, puis l'accepte après l'annulation", function()
			local w = scene()
			w.va(w.city.x, w.city.z)
			w.offre({ ligne(SWORD) })
			local refused = w.appelle("MarketTrade", "sell", SWORD, 1, 100)
			expect(refused.ok).to.equal(false)
			expect(w.dataA.items.epee).to.be.ok()
			expect(w.dataA.ecus).to.equal(1000)
			w.appelle("TradeCancel")
			local sold = w.appelle("MarketTrade", "sell", SWORD, 1, 100)
			expect(sold.ok).to.equal(true)
			expect(w.dataA.items.epee).to.equal(nil)
		end)

		it("ne laisse vendre que le surplus d'une pile", function()
			local w = scene()
			w.va(w.city.x, w.city.z)
			w.offre({ ligne(IRON, 7) })
			local refused = w.appelle("MarketTrade", "sell", IRON, 4, 10)
			expect(refused.ok).to.equal(false)
			expect(w.dataA.materials.fer_brut).to.equal(10)
			local sold = w.appelle("MarketTrade", "sell", IRON, 3, 10)
			expect(sold.ok).to.equal(true)
			expect(w.dataA.materials.fer_brut).to.equal(7)
		end)

		it("ne dépense pas les écus proposés", function()
			local w = scene()
			w.va(w.city.x, w.city.z)
			w.offre({}, 990)
			local refused = w.appelle("MarketTrade", "buyOrder", IRON, 5, 10)
			expect(refused.ok).to.equal(false)
			expect(refused.reason).to.equal("not_enough_ecus")
			expect(w.dataA.ecus).to.equal(1000)
		end)
	end)

	describe("coffre", function()
		it(
			"refuse de déposer un objet proposé, et garde le surplus d'une pile disponible",
			function()
				local w = scene()
				local id = w.town.id
				w.offre({ ligne(SWORD), ligne(IRON, 7) })
				expect(w.appelle("CoffreDeposer", id, SWORD, 1).reason).to.equal("in_trade")
				expect(w.appelle("CoffreDeposer", id, IRON, 4).reason).to.equal("in_trade")
				expect(w.dataA.items.epee).to.be.ok()
				expect(w.dataA.materials.fer_brut).to.equal(10)
				expect(w.appelle("CoffreDeposer", id, IRON, 3).ok).to.equal(true)
				expect(w.dataA.materials.fer_brut).to.equal(7)
			end
		)
	end)

	describe("boutique", function()
		it("ne dépense pas les écus proposés", function()
			local w = scene()
			local npcId
			for id, npc in NpcData.byId do
				if npc.role == "marchand" then
					npcId = id
					break
				end
			end
			local shop = w.appelle("ShopOpen", npcId).shop
			local offer = shop.offers[1]
			w.dataA.ecus = offer.price + 10
			w.offre({}, 11)
			local refused = w.appelle("ShopBuy", npcId, offer.id, 1)
			expect(refused.ok).to.equal(false)
			expect(refused.reason).to.equal("in_trade")
			expect(w.dataA.ecus).to.equal(offer.price + 10)
			w.appelle("TradeCancel")
			expect(w.appelle("ShopBuy", npcId, offer.id, 1).ok).to.equal(true)
			expect(w.dataA.ecus).to.equal(10)
		end)
	end)

	describe("atelier", function()
		it("ne fond, ne répare, n'améliore et ne renomme pas un objet proposé", function()
			local w = scene()
			w.offre({ ligne(SWORD) })
			expect(w.appelle("AtelierMelt", "epee").reason).to.equal("in_trade")
			expect(w.appelle("AtelierRepair", "epee", "npc").reason).to.equal("in_trade")
			expect(w.appelle("AtelierUpgrade", "epee", 1).reason).to.equal("in_trade")
			expect(w.appelle("AtelierName", "epee", "Brise").reason).to.equal("in_trade")
			expect(w.appelle("AtelierAsk", 2, "epee").reason).to.equal("in_trade")
			expect(w.dataA.items.epee.durability).to.equal(50)
			expect(w.dataA.items.epee.givenName).to.equal(nil)
			expect(w.dataA.ecus).to.equal(1000)
		end)

		it("ne paie pas une réparation avec les écus proposés", function()
			local w = scene()
			w.offre({}, 1000)
			expect(w.appelle("AtelierRepair", "epee", "npc").reason).to.equal("in_trade")
			expect(w.dataA.ecus).to.equal(1000)
			expect(w.dataA.items.epee.durability).to.equal(50)
		end)

		it("n'améliore pas avec des matériaux proposés", function()
			local w = scene()
			w.dataA.ecus = 1000000
			w.offre({ ligne("material:lingot_fer", 1000), ligne("material:planche_cendre", 1000) })
			expect(w.appelle("AtelierUpgrade", "epee", 1).reason).to.equal("in_trade")
			expect(w.dataA.materials.lingot_fer).to.equal(1000)
			expect(w.dataA.materials.planche_cendre).to.equal(1000)
		end)

		it("l'artisan ne répare pas un objet mis en échange après la demande", function()
			local w = scene()
			expect(w.appelle("AtelierAsk", 2, "epee").ok).to.equal(true)
			w.offre({ ligne(SWORD) })
			expect(w.monde.appelle(w.b, "AtelierAccept", 1).reason).to.equal("in_trade")
			expect(w.dataA.items.epee.durability).to.equal(50)
			expect(w.dataA.ecus).to.equal(1000)
			expect(w.dataB.ecus).to.equal(1000)
		end)
	end)

	describe("maison", function()
		it("ne paie pas un meuble ni ne range avec ce qui est proposé", function()
			local w = scene()
			w.offre({ ligne("material:planche_cendre", 1000), ligne(IRON, 10) }, 1000)
			-- L'établi coûte 180 écus, 6 fers et 4 planches.
			w.appelle("HousePlace", "forge_etabli", 2, 8, 0)
			w.appelle("StorageDeposit", "fer_brut", 1)
			expect(w.dataA.house).to.equal("1")
			expect(w.dataA.ecus).to.equal(1000)
			expect(w.dataA.materials.fer_brut).to.equal(10)
			expect(w.dataA.storage.fer_brut).to.equal(nil)
		end)
	end)

	describe("filet : la conclusion revérifie tout", function()
		it(
			"un objet parti par une porte non gardée fait échouer l'échange sans rien donner",
			function()
				local w = scene()
				w.offre({ ligne(SWORD), ligne(IRON, 7) })
				w.dataA.materials.fer_brut = 2
				expect(w.conclut().ok).to.equal(false)
				expect(w.dataA.items.epee).to.be.ok()
				expect(w.dataB.items.epee).to.equal(nil)
				expect(w.dataB.materials.fer_brut).to.equal(1)
			end
		)

		it("un échange conclu ne se rejoue pas", function()
			local w = scene()
			w.offre({ ligne(SWORD) })
			expect(w.conclut().ok).to.equal(true)
			expect(w.dataB.items.epee).to.be.ok()
			expect(w.monde.appelle(w.b, "TradeConfirm", "confirm").ok).to.equal(false)
			expect(w.dataA.items.epee).to.equal(nil)
			expect(w.Trade.frozenQuantity(w.a, SWORD)).to.equal(0)
		end)
	end)
end
