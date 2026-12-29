--!nocheck
-- Ce que valent les cinq qualités en points, et les restes de la forge : les VRAIS services (combat, progression,
-- forge, butin) sur le faux serveur. Lune seulement.
local Faux = game == nil and (require :: any)("./support/FauxServeur") or nil
local function shared(path)
	return (require :: any)("../src/shared/" .. path)
end

return function()
	if game ~= nil then
		return
	end
	local ServerConfig = shared("data/ServerConfig")
	local ForgeGestes = shared("logic/ForgeGestes")
	local ForgeGestesData = shared("data/ForgeGestesData")
	local ForgeSeance = shared("logic/ForgeSeance")
	local Forge = shared("logic/Forge")
	local EquipmentData = shared("data/EquipmentData")
	local WeaponCatalog = shared("data/WeaponCatalog")
	local ItemStats = shared("logic/ItemStats")
	local DeathFlow = shared("logic/DeathFlow")
	local Balance = shared("data/combat/Balance")
	local PlayerDefaults = shared("data/PlayerDefaults")
	local forge = Forge.new(EquipmentData)
	local regles = ForgeGestes.new(nil)

	local BASE = {
		arme = "epees",
		metal = "fer_brut",
		coeur = "bois_cendre",
		manche = "bois_cendre",
		chauffe = "sombre",
		frappe = "torsader",
		feu = "eau",
		plongee = "coup",
		finition = "graver",
	}

	-- Deux lames de même niveau et de même modèle, sans note de qualité : seuls les points les séparent.
	local function lame(changes)
		local decisions = table.clone(BASE)
		for key, value in changes or {} do
			decisions[key] = value
		end
		local data = Faux.profil(1, { materials = { fer_brut = 8, bois_cendre = 8 } })
		local resultat = regles.forger(data, decisions, {
			forge = forge,
			effective = 1,
			weapons = WeaponCatalog.weapons,
			rng = function()
				return 0.1
			end,
			uid = function()
				return "lame"
			end,
			artisan = "Kaïn",
			jour = 20448,
			lieu = "val_daube",
		})
		assert(resultat.ok, tostring(resultat.raison))
		resultat.item.quality = nil
		return resultat.item
	end
	local DURE = { frappe = "plier", finition = "polir" }
	local TRANCHANTE = { frappe = "etirer", chauffe = "vif", finition = "polir" }

	local avant
	local function drapeau(actif)
		avant = ServerConfig.features.forgeGestes
		ServerConfig.features.forgeGestes = actif
	end
	local function rendre()
		ServerConfig.features.forgeGestes = avant
	end

	-- Un coup ultime sur une bête immobile : dégâts, critique, recul et étourdissement réellement posés.
	local function frappe(item, hasard)
		local foe, coups = nil, {}
		local monde
		monde = Faux.monde({
			doubles = {
				ProgressionService = false, -- le vrai
				DestinyService = { action = function() end },
				CombatService = {
					foesNear = function()
						return { foe }
					end,
					setDefense = function() end,
					effectsOf = function()
						return {}
					end,
					healthPool = function()
						return 1000
					end,
					pulse = function() end,
					skills = {
						isStunned = function()
							return false
						end,
					},
				},
			},
		})
		monde.hasard = function()
			return hasard
		end
		monde.service("CombatActionService").start()
		local data = Faux.profil(10)
		data.items.lame = item
		data.equippedWeaponId = "lame"
		local joueur = monde.joueur(1, data)
		local part = monde.create("Part")
		part.Position = Faux.Vector3.new(0, 0, -3)
		part.Size = Faux.Vector3.new(4, 4, 4)
		part.Parent = monde.workspace
		foe = {
			key = "bete",
			part = part,
			effects = {},
			alive = function()
				return true
			end,
			damage = function(amount)
				table.insert(coups, amount)
			end,
		}
		monde.appelle(joueur, "CombatIntent", "ultimate", 0, 0, 0, -3, "front")
		monde.avance(15)
		assert(#coups > 0, "aucun coup porté")
		local dur = 0
		for _, effect in foe.effects do
			dur = math.max(dur, effect.expiresAt)
		end
		local total = 0
		for _, amount in coups do
			total += amount
		end
		return {
			total = total,
			premier = coups[1],
			recul = -3 - part.Position.Z,
			dernierEtourdi = dur,
		}
	end

	describe("Forge : les points de la lame comptent au combat", function()
		it("deux lames différentes ne frappent pas pareil", function()
			drapeau(true)
			local dure, tranchante = lame(DURE), lame(TRANCHANTE)
			local a, b = regles.effetsDe(dure), regles.effetsDe(tranchante)
			assert(
				a.degats > b.degats and a.critique < b.critique,
				"les lames d'essai se ressemblent"
			)
			local x, y = frappe(dure, 0.99), frappe(tranchante, 0.99)
			expect(x.total / y.total).to.be.near(a.degats / b.degats, 1e-6)
			expect(x.recul / y.recul).to.be.near(a.recul / b.recul, 1e-6)
			-- Un tirage entre les deux chances : seule la lame tranchante fait un critique.
			local seuil = Balance.critical.chance + (a.critique + b.critique) / 2
			local m, n = frappe(dure, seuil), frappe(tranchante, seuil)
			expect(m.premier / x.premier).to.be.near(1, 1e-6)
			expect(n.premier / y.premier).to.be.near(Balance.critical.multiplier, 1e-6)
			rendre()
		end)

		it("drapeau éteint : les deux lames frappent pareil", function()
			drapeau(true)
			local dure, tranchante = lame(DURE), lame(TRANCHANTE)
			ServerConfig.features.forgeGestes = false
			local x, y = frappe(dure, 0.99), frappe(tranchante, 0.99)
			expect(x.total).to.be.near(y.total, 1e-6)
			expect(x.recul).to.be.near(y.recul, 1e-6)
			rendre()
		end)

		it("une lame polie éblouit plus longtemps au coup final", function()
			drapeau(true)
			local mate, claire = lame(DURE), lame({ finition = "graver" })
			assert(regles.effetsDe(claire).eblouir > regles.effetsDe(mate).eblouir, "même éclat")
			assert(
				frappe(claire, 0.99).dernierEtourdi > frappe(mate, 0.99).dernierEtourdi,
				"l'éclat ne change rien"
			)
			rendre()
		end)

		it("une lame souple s'use moins quand son porteur tombe", function()
			local souple = { id = "s", usure = 0.5 }
			local data = Faux.profil(10)
			data.items.s = lame()
			data.items.r = lame()
			local report = DeathFlow.apply(data, {
				cause = "monster",
				killerLevel = 10,
				previousKills = 0,
				rng = function()
					return 0.99
				end,
			}, {
				xpRequired = function()
					return 100
				end,
				stats = PlayerDefaults,
				usure = function(item)
					return if item == data.items.s then souple.usure else 1
				end,
			})
			assert(report, "mort refusée")
			expect(100 - data.items.s.durability).to.equal((100 - data.items.r.durability) / 2)
		end)
	end)

	describe("Forge : matières promises dans un échange", function()
		local function recette()
			local catalog = shared("logic/Catalog").new(
				WeaponCatalog,
				shared("data/MaterialData"),
				shared("data/RecipeData")
			)
			return catalog.recipes()[1]
		end
		local function essais(promis)
			local nothing = function() end
			local monde = Faux.monde({
				doubles = {
					ForgeService = false,
					DestinyService = { action = nothing },
					LoadoutService = { clearArsenal = nothing, refresh = nothing },
					TradeGel = {
						frozenQuantity = function(_, key)
							return promis[key] or 0
						end,
						frozenEcus = function()
							return 0
						end,
					},
				},
			})
			monde.piece("Enclume", "Forge", 0, 0, 0)
			monde.service("ForgeService").start()
			local materials = { fer_brut = 10 }
			for _, input in recette().inputs do
				materials[input.material] = 10
				if promis.tout then
					promis["material:" .. input.material] = 10
				end
			end
			local data = Faux.profil(1, { materials = materials })
			local joueur = monde.joueur(7, data, 0, 0, 2)
			return monde, joueur, data
		end

		it("ForgeFree et Craft refusent sans rien prendre", function()
			drapeau(false)
			local monde, joueur, data = essais({ ["material:fer_brut"] = 8, tout = true })
			local libre = monde.appelle(joueur, "ForgeFree", "epees", "fer_brut:3", 10)
			expect(libre.reason).to.equal("in_trade")
			local fabrique = monde.appelle(joueur, "Craft", recette().id, "salvage")
			expect(fabrique.reason).to.equal("in_trade")
			expect(data.materials.fer_brut).to.equal(10)
			expect(next(data.items)).to.equal(nil)
			local monde2, joueur2 = essais({})
			local passe = monde2.appelle(joueur2, "ForgeFree", "epees", "fer_brut:3", 10)
			expect(passe.reason ~= "in_trade").to.equal(true)
			rendre()
		end)
	end)

	describe("Forge : recommencer avant le dernier geste", function()
		it("rien n'est pris et tout se rechoisit", function()
			local data = Faux.profil(1, { materials = { fer_brut = 8, bois_cendre = 4 } })
			local t = 0
			local seance = ForgeSeance.new({
				regles = regles,
				forge = forge,
				data = function()
					return data
				end,
				lieu = function()
					return "val_daube"
				end,
				effective = function()
					return 1
				end,
				maintenant = function()
					return t
				end,
			})
			local vue = seance.ouvrir("j").vue
			for _, rubrique in vue.rubriques do
				seance.choisir("j", rubrique.id, BASE[rubrique.id])
			end
			t += 60
			expect(seance.valider("j", "choisir").ok).to.equal(true)
			seance.abandonner("j")
			local neuve = seance.ouvrir("j")
			expect(neuve.reprise).to.equal(false)
			expect(neuve.vue.index).to.equal(1)
			expect(data.materials.fer_brut).to.equal(8)
			expect(neuve.vue.ticket ~= vue.ticket).to.equal(true)
		end)
	end)

	describe("Forge : une arme trouvée ne dépasse pas la forgée par son seul modèle", function()
		local variante = {}
		for _, weapon in WeaponCatalog.weapons do
			variante[weapon.id] = weapon
		end
		local METAL = 8

		local function trouve(defId, itemLevel, actif)
			drapeau(actif)
			local nothing = function() end
			local recu
			local monde = Faux.monde({
				doubles = {
					ForgeService = {
						forge = forge,
						grantDrop = function(_, drop)
							recu = drop
							return true
						end,
						pushInitial = nothing,
						addMaterial = nothing,
					},
				},
			})
			local joueur = monde.joueur(1, (Faux.profil(10)))
			monde.service("LootService").apply(joueur, "coffre", {
				ecus = 0,
				materials = {},
				equipment = {
					{
						defId = defId,
						itemLevel = itemLevel,
						rarity = "commun",
						variant = variante[defId].itemLevel,
					},
				},
			})
			rendre()
			return recu
		end

		it(
			"le plus haut modèle est ramené à celui d'un forgeron, à tous les niveaux",
			function()
				for _, category in WeaponCatalog.categories do
					local haut
					for _, weapon in WeaponCatalog.weapons do
						if
							weapon.category == category
							and (haut == nil or weapon.itemLevel > haut.itemLevel)
						then
							haut = weapon
						end
					end
					for itemLevel = 10, 60, 10 do
						local drop = trouve(haut.id, itemLevel, true)
						local weapon = variante[drop.defId]
						expect(weapon.category).to.equal(category)
						expect(drop.variant).to.equal(weapon.itemLevel)
						local cap = forge.itemLevel(METAL, itemLevel)
						assert(
							weapon.itemLevel <= math.max(cap, 1),
							`{category} {itemLevel} : {weapon.itemLevel} > {cap}`
						)
						local trouvee = ItemStats.variantBonus(weapon.itemLevel)
							* ItemStats.qualityFactor(60)
						local forgee = ItemStats.variantBonus(math.min(cap, haut.itemLevel))
							* ItemStats.CRAFTED_BONUS
							* ItemStats.qualityFactor(ForgeGestesData.qualite.base)
						assert(forgee >= trouvee, `{category} {itemLevel} : {trouvee} > {forgee}`)
					end
				end
			end
		)

		it("drapeau éteint : le butin ne change pas", function()
			local drop = trouve("epees_001", 10, false)
			expect(drop.defId).to.equal("epees_001")
		end)
	end)
end
