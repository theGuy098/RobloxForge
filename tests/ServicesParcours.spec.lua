--!nocheck
-- Les services des villes de bout en bout, avec les vrais services sous FauxServeur : coffre, passeur, guilde, marché.
local Faux = (require :: any)("./support/FauxServeur")

return function()
	if game ~= nil then
		return
	end
	local Loader = (require :: any)("./support/Loader")
	local Villes = Loader.load("data", "ServicesVilleData")
	local ServerConfig = Loader.load("data", "ServerConfig")
	local SafeGround = Loader.load("logic", "SafeGround")

	local COFFRE = Villes.villes.val_daube.coffre

	local function monde()
		local rayons = { SafeGround.CONFIG.castTop, SafeGround.CONFIG.castLength }
		local features = table.clone(ServerConfig.features)
		features.coffres, features.passeurs, features.guilde = true, true, true
		local config = table.clone(ServerConfig)
		config.features = features
		local m
		m = Faux.monde({
			services = { Lighting = { ClockTime = 12 } },
			partages = { ServerConfig = config },
			doubles = {
				GameEvents = false,
				ClassService = { pushInitial = function() end },
				TerrainContinent = {
					preparer = function()
						return true
					end,
					annuler = function() end,
				},
				NpcService = { watchPlaces = function() end },
				SafeTeleport = {
					find = function(x, z)
						return Faux.Vector3.new(x, 66, z)
					end,
					move = function(player, x, z)
						player.Character:PivotTo(Faux.CFrame.new(x, 70, z))
						return true
					end,
				},
			},
		})
		m.workspace.GetServerTimeNow = function()
			return m.clock
		end
		-- PasseursService relève le haut des rayons : rendu après le test.
		m.fin = function()
			SafeGround.CONFIG.castTop, SafeGround.CONFIG.castLength = rayons[1], rayons[2]
		end
		return m
	end

	local function joueur(m, id, extra)
		local data, schema = Faux.profil(3, extra)
		return m.joueur(id, data, COFFRE[1], COFFRE[2] + 3, COFFRE[3]), data, schema
	end

	local function etiquetees(m, tag)
		return m.collection:GetTagged(tag)
	end

	describe("Parcours des services en ville", function()
		it("pose le coffre, le passeur et le comptoir de la Guilde au Val d'Aube", function()
			local m = monde()
			m.service("ServicesVilleService").start()
			for _, tag in { "CoffreVille", "Passeur", "GuichetGuilde" } do
				local pres = 0
				for _, piece in etiquetees(m, tag) do
					local d = (piece.Position - Faux.Vector3.new(COFFRE[1], COFFRE[2], COFFRE[3]))
					if d.Magnitude < 200 then
						pres += 1
						if tag == "GuichetGuilde" then
							expect(piece:FindFirstChild("GuildeOuvrir")).to.be.ok()
						end
					end
				end
				expect(pres).to.equal(1)
			end
			m.fin()
		end)

		it("coffre : dépose, quitte, revient, reprend, sans double", function()
			local m = monde()
			m.service("CoffresService").start()
			local p, data, schema = joueur(m, 1, { materials = { fibre_lin_brut = 5 } })
			local etat = m.appelle(p, "CoffreEtat")
			expect(etat.town).to.equal("val_daube")
			local r = m.appelle(p, "CoffreDeposer", "val_daube", "material:fibre_lin_brut", 5)
			expect(r.ok).to.equal(true)
			expect(data.materials.fibre_lin_brut).to.equal(nil)
			expect(m.appelle(p, "CoffreDeposer", "val_daube", "material:fibre_lin_brut", 5).ok).to.equal(
				false
			)
			expect((schema.validate(data))).to.equal(true)
			m.quitte(p)
			local p2 = m.joueur(1, data, COFFRE[1], COFFRE[2] + 3, COFFRE[3])
			r = m.appelle(p2, "CoffreRetirer", "val_daube", "material:fibre_lin_brut", 5)
			expect(r.ok).to.equal(true)
			expect(data.materials.fibre_lin_brut).to.equal(5)
			expect(m.appelle(p2, "CoffreRetirer", "val_daube", "material:fibre_lin_brut", 1).ok).to.equal(
				false
			)
			m.fin()
		end)

		it("passeur : refuse en combat et sans écus, part, paie à l'arrivée", function()
			local m = monde()
			m.service("PasseursService").start()
			local p, data =
				joueur(m, 1, { ecus = 0, discovered = { val_daube = true, brechemoulin = true } })
			local function partir()
				return m.appelle(p, "PasseurPartir", "val_daube", "brechemoulin")
			end
			expect(partir().reason).to.equal("not_enough_ecus")
			data.ecus = 500
			p.Character:SetAttribute("Sheathed", false)
			expect(partir().reason).to.equal("combat")
			p.Character:SetAttribute("Sheathed", true)

			-- Attaqué en route : rien n'est payé, le joueur reste là.
			expect(partir().ok).to.equal(true)
			p.Character:SetAttribute("Sheathed", false)
			m.avance(61, 1)
			expect(m.dernier(p, "PasseurFin").reason).to.equal("combat")
			expect(data.ecus).to.equal(500)

			p.Character:SetAttribute("Sheathed", true)
			expect(partir().ok).to.equal(true)
			m.avance(61, 1)
			local fin = m.dernier(p, "PasseurFin")
			expect(fin.ok).to.equal(true)
			expect(data.ecus).to.equal(500 - fin.cost)
			expect(m.appelle(p, "PasseurEtat").town).to.equal("brechemoulin")

			-- Quitter en route ne coûte rien.
			expect(m.appelle(p, "PasseurPartir", "brechemoulin", "val_daube").ok).to.equal(true)
			local avant = data.ecus
			m.quitte(p)
			m.avance(61, 1)
			expect(data.ecus).to.equal(avant)
			m.fin()
		end)

		it("guilde : s'inscrit, prend, fait et rend un contrat du Val, une seule fois", function()
			local m = monde()
			local gains = {}
			local progression = m.service("ProgressionService")
			progression.grant = function(_, xp, ecus)
				table.insert(gains, { xp = xp, ecus = ecus })
			end
			local guilde = m.service("GuildeService")
			local faits = m.service("GameEvents")
			guilde.start()
			local p, data, schema = joueur(m, 1)
			expect(m.appelle(p, "GuildeInscrire").ok).to.equal(true)
			local vue = m.appelle(p, "GuildeEtat").vue
			local contrat
			for _, ligne in vue.tableau do
				if ligne.vie == "chasse" and ligne.heures == nil and not ligne.verrou then
					contrat = contrat or ligne
				end
			end
			expect(contrat).to.be.ok()
			expect(m.appelle(p, "GuildePrendre", contrat.id).ok).to.equal(true)
			expect(m.appelle(p, "GuildeRendre", contrat.id).reason).to.equal("pas_fini")
			m.avance(600, 60)
			for _ = 1, contrat.quantite do
				faits.emit(p, "monsterKilled", { target = contrat.cible, species = contrat.cible })
			end
			expect(m.dernier(p, "GuildeChanged").vue.enCours[1].pret).to.equal(true)
			local r = m.appelle(p, "GuildeRendre", contrat.id)
			expect(r.ok).to.equal(true)
			expect(r.paie.ecus > 0).to.equal(true)
			expect(m.appelle(p, "GuildeRendre", contrat.id).ok).to.equal(false)
			expect(#gains).to.equal(1)
			expect((schema.validate(data))).to.equal(true)
			m.fin()
		end)

		it("marché : vend, quitte sans perdre, achète", function()
			local m = monde()
			local marche = m.service("MarketService")
			marche.start()
			local vendeur, av, schema =
				joueur(m, 1, { materials = { fibre_lin_brut = 4 }, ecus = 100 })
			local acheteur, aa = joueur(m, 2, { ecus = 1000 })
			local etat = m.appelle(vendeur, "GetMarketState")
			expect(etat.cityId).to.equal("val_daube")
			local cle = etat.inventory[1].itemKey
			local r = m.appelle(vendeur, "MarketTrade", "sell", cle, 4, 10)
			expect(r.ok).to.equal(true)
			expect(av.materials.fibre_lin_brut).to.equal(nil)
			-- Le vendeur part : son annonce redevient un dépôt dans son profil ; il revient et la repose.
			marche.forget(vendeur)
			m.quitte(vendeur)
			expect(av.market.val_daube.goods[cle]).to.equal(4)
			vendeur = m.joueur(1, av, COFFRE[1], COFFRE[2] + 3, COFFRE[3])
			expect(m.appelle(vendeur, "MarketClaimGoods", cle, 4).ok).to.equal(true)
			expect(av.materials.fibre_lin_brut).to.equal(4)
			expect(m.appelle(vendeur, "MarketTrade", "sell", cle, 4, 10).ok).to.equal(true)

			local avant = av.ecus
			r = m.appelle(acheteur, "MarketTrade", "buyNow", cle, 4, 10)
			expect(r.ok).to.equal(true)
			expect(aa.ecus).to.equal(960)
			-- L'achat attend au dépôt de la ville : on le prend sur place.
			expect(m.appelle(acheteur, "MarketClaimGoods", cle, 4).ok).to.equal(true)
			expect(aa.materials.fibre_lin_brut).to.equal(4)
			local depot = m.appelle(vendeur, "GetMarketState").depositEcus
			expect(depot > 0).to.equal(true)
			expect(m.appelle(vendeur, "MarketClaimEcus").ok).to.equal(true)
			expect(av.ecus).to.equal(avant + depot)
			expect(m.appelle(vendeur, "MarketClaimEcus").ok).to.equal(false)
			expect((schema.validate(av))).to.equal(true)
			expect((schema.validate(aa))).to.equal(true)
			m.fin()
		end)
	end)
end
