--!nocheck
-- Relecture « argent et objets » : contrats entre joueurs, quêtes rares, chantiers (la Fêlure : rien trouvé).
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)

return function()
	local Contrat = Loader.load("logic", "ContratJoueur")

	describe("relecture 2 : contrats", function()
		it("un objet lié ou payé ne se livre pas", function()
			for _, mark in { "bound", "paid" } do
				local item = { defId = "epe_01", itemLevel = 10, rarity = "rare", [mark] = true }
				expect(Contrat.matches({ kind = "item", id = "epees" }, item)).to.equal(false)
			end
		end)
	end)

	if game ~= nil then
		return
	end

	local Faux = (require :: any)("./support/FauxServeur")
	local QueteRare = Loader.load("logic", "QueteRare")
	local Quetes = (require :: any)("../src/server/histoire/QuetesRares")
	local ChantierData = Loader.load("data", "ChantierData")

	local MONDAY = QueteRare.weekStart(3000)

	-- Le vrai service des quêtes rares ; `horloge` et `magasin` sont choisis par le test.
	local function quetes(store, horloge)
		local m = Faux.monde({
			doubles = {
				QuestService = { reward = function() end },
				ClassService = {
					grantBook = function()
						return true
					end,
				},
				ForgeService = { pushInitial = function() end },
			},
		})
		local service = m.service("QueteRareService")
		service.start({
			getData = function(player)
				return m.profils[player]
			end,
			store = store,
			now = horloge,
			roll = function()
				return 0.99
			end,
			places = function()
				return {}
			end,
			hour = function()
				return 12
			end,
		})
		return m, service
	end

	local function profil()
		local data = Faux.profil(8)
		data.quetesRares = QueteRare.blank()
		local today = QueteRare.day(MONDAY + 3600)
		data.quetesRares.jours = { today - 2, today - 1, today }
		return data
	end

	describe("relecture 2 : quêtes rares", function()
		it("expiration au moment de la remise : jamais le matériau pris pour rien", function()
			local quest = Quetes.byId.maree_d_en_dessous
			local data = profil()
			local fin = MONDAY + quest.duree
			-- L'heure passe l'échéance juste après le retrait des matériaux.
			local m, service = quetes({}, function()
				return if (data.materials.bois_cendre or 0) == 10
						or data.materials.bois_cendre == nil
					then fin - 1
					else fin
			end)
			local player = m.joueur(5, data)
			QueteRare.start(data.quetesRares, quest, MONDAY)
			service.receive(player, "talk", { target = quest.objectifs[1].target })
			data.materials.bois_cendre = 10
			service.receive(player, "gather", { target = "bois_cendre", amount = 8 })
			service.receive(player, "talk", { target = quest.objectifs[3].target })
			expect(data.materials.bois_cendre).to.equal(2)
			expect(data.quetesRares.active).to.be.ok()
			expect(data.quetesRares.active.index).to.equal(4)
		end)

		for _, panne in { "départ", "réponse perdue" } do
			it("inscription de la semaine, " .. panne .. " : un actif compté une fois", function()
				local keys, m, player = {}, nil, nil
				local casse = true
				local store = {
					get = function(key)
						return true, keys[key]
					end,
					update = function(key, transform)
						keys[key] = transform(keys[key]) or keys[key]
						if casse then
							casse = false
							if panne == "départ" then
								m.quitte(player)
							else
								return false, "réponse perdue"
							end
						end
						return true, keys[key]
					end,
				}
				local service
				m, service = quetes(store, function()
					return MONDAY + 3600
				end)
				local data = profil()
				player = m.joueur(5, data)
				service.check(player)
				if panne == "départ" then
					player = m.joueur(5, data)
				end
				service.check(player)
				expect(keys.semaine_3000.actifs).to.equal(1)
			end)
		end
	end)

	describe("relecture 2 : chantiers", function()
		it("un matériau proposé à un échange ne se donne pas", function()
			local chantier = ChantierData.list[1]
			local m = Faux.monde({})
			local Gel = m.service("TradeGel")
			Gel.brancher({
				frozenQuantity = function()
					return 8
				end,
				frozenEcus = function()
					return 0
				end,
			})
			local service = m.service("ChantierService")
			local bag, counted = { pierre_grise = 10 }, 0
			service.start({
				world = {
					loaded = function()
						return true
					end,
					total = function()
						return 0
					end,
					add = function()
						counted += 1
					end,
					flush = function() end,
				},
				bag = function()
					return bag
				end,
				take = function(_, _, ops)
					bag.pierre_grise -= ops[1].amount
					return true
				end,
				positionOf = function()
					return Faux.Vector3.new(chantier.x, 0, chantier.z)
				end,
			})
			local player = m.joueur(5, (Faux.profil(3)))
			local refused = service.give(player, chantier.id, "pierre", "pierre_grise", 3)
			expect(refused.reason).to.equal("in_trade")
			expect(bag.pierre_grise).to.equal(10)
			expect(counted).to.equal(0)
			expect(service.give(player, chantier.id, "pierre", "pierre_grise", 2).ok).to.equal(true)
			expect(bag.pierre_grise).to.equal(8)
		end)
	end)
end
