--!nocheck
-- Forge en cinq gestes, les VRAIS services (ForgeGestesService, ForgeService) sur le faux serveur : la première arme de
-- bout en bout (forger, nommer, équiper), puis les coupures à chaque étape (départ, mort, double envoi) et la fermeture
-- des anciens chemins pour les six armes d'enclume quand le drapeau `forgeGestes` est allumé (le butin et les arcs
-- restent). Lune seulement.
local Faux = game == nil and (require :: any)("./support/FauxServeur") or nil
local ServerConfig = game == nil and (require :: any)("../src/shared/data/ServerConfig") or nil

local SAC = { fer_brut = 8, bois_cendre = 4 }
local CHOIX = {
	choisir = {
		arme = "epees",
		metal = "fer_brut",
		coeur = "bois_cendre",
		manche = "bois_cendre",
	},
	chauffer = { chauffe = "vif" },
	frapper = { frappe = "etirer" },
	tremper = { plongee = "fil" },
	finir = { finition = "polir" },
}
local ETAPES = { "choisir", "chauffer", "frapper", "tremper", "finir" }

local function copie(value)
	if type(value) ~= "table" then
		return value
	end
	local result = {}
	for key, item in value do
		result[key] = copie(item)
	end
	return result
end

local function compte(map)
	local n = 0
	for _ in map do
		n += 1
	end
	return n
end

-- Un serveur avec les deux services de forge, une enclume à l'origine et des doubles pour le reste.
local function serveur()
	local vu = { equipes = 0, filtre = nil }
	local nothing = function() end
	local monde
	monde = Faux.monde({
		doubles = {
			ForgeService = false, -- le vrai
			DestinyService = { action = nothing },
			GestureService = { show = nothing },
			LoadoutService = {
				clearArsenal = nothing,
				refresh = function()
					vu.equipes += 1
				end,
				canUseDebug = function()
					return false
				end,
			},
		},
		services = {
			TextService = {
				FilterStringAsync = function(_, texte)
					if vu.filtre then
						vu.filtre()
					end
					return {
						GetNonChatStringForBroadcastAsync = function()
							return texte
						end,
					}
				end,
			},
		},
	})
	monde.piece("Enclume", "Forge", 0, 0, 0)
	monde.service("ForgeService").start()
	monde.service("ForgeGestesService").start()
	return monde, vu
end

local function arrive(monde, data)
	local joueur = monde.joueur(7, data, 0, 0, 2)
	joueur.LocaleId = "fr-fr"
	return joueur
end

local function profil()
	return (Faux.profil(1, { materials = table.clone(SAC) }))
end

-- Fait le geste de l'étape courante : choix, attente, validation. `envoi` double chaque message si demandé.
local function geste(monde, joueur, etape, double)
	local function envoie(name, ...)
		local reponse = monde.appelle(joueur, name, ...)
		if double then
			monde.appelle(joueur, name, ...)
		end
		return reponse
	end
	for rubrique, valeur in CHOIX[etape] do
		local reponse = envoie("Forge5Choisir", rubrique, valeur)
		assert(reponse.ok, `{etape} {rubrique} : {reponse.raison}`)
	end
	monde.avance(10)
	if etape ~= "finir" then
		local reponse = envoie("Forge5Valider", etape)
		assert(reponse.ok, `{etape} : {reponse.raison}`)
	end
end

local function finir(monde, joueur, ticket)
	monde.avance(10)
	return monde.appelle(joueur, "Forge5Finir", ticket, "libre", "Ma Première")
end

local function ouvrir(monde, joueur)
	local reponse = monde.appelle(joueur, "Forge5Ouvrir", "ouvrir")
	assert(reponse.ok, tostring(reponse.raison))
	return reponse.vue
end

-- Reprend de l'étape courante jusqu'à l'arme.
local function termine(monde, joueur, double)
	local vue = ouvrir(monde, joueur)
	for index = vue.index, #ETAPES do
		geste(monde, joueur, ETAPES[index], double)
	end
	local reponse = finir(monde, joueur, vue.ticket)
	assert(reponse.ok, tostring(reponse.raison))
	return reponse, vue.ticket
end

return function()
	if game ~= nil then
		return
	end

	local function uneSeuleArme(data)
		expect(compte(data.items)).to.equal(1)
		expect(data.materials.fer_brut).to.equal(5)
		expect(data.materials.bois_cendre).to.equal(1)
	end

	local function intact(data)
		expect(compte(data.items)).to.equal(0)
		expect(data.materials.fer_brut).to.equal(8)
		expect(data.materials.bois_cendre).to.equal(4)
	end

	local avant
	local function drapeau(actif)
		ServerConfig.features.forgeGestes = actif
	end

	describe("Forge en cinq gestes sur le serveur", function()
		it("la première arme : cinq gestes, un nom, en main", function()
			avant = ServerConfig.features.forgeGestes
			drapeau(true)
			local monde, vu = serveur()
			local data = profil()
			local joueur = arrive(monde, data)
			local reponse = termine(monde, joueur)
			expect(reponse.nom).to.equal("Ma Première")
			uneSeuleArme(data)
			local equipe = monde.appelle(joueur, "EquipWeapon", reponse.itemId)
			expect(equipe.ok).to.equal(true)
			expect(data.equippedWeaponId).to.equal(reponse.itemId)
			expect(vu.equipes).to.equal(1)
			drapeau(avant)
		end)

		it("départ après chaque geste : rien n'est pris, puis une seule arme", function()
			drapeau(true)
			for coupes = 0, 4 do
				local monde = serveur()
				local data = profil()
				local joueur = arrive(monde, data)
				ouvrir(monde, joueur)
				for index = 1, coupes do
					geste(monde, joueur, ETAPES[index])
				end
				intact(data)
				monde.quitte(joueur)
				-- Le profil relu de la sauvegarde.
				local relu = copie(data)
				local retour = arrive(monde, relu)
				expect(ouvrir(monde, retour).index).to.equal(coupes + 1)
				termine(monde, retour)
				uneSeuleArme(relu)
			end
			drapeau(avant)
		end)

		it("mort à chaque étape : refusé sans rien prendre, puis une seule arme", function()
			drapeau(true)
			for coupes = 0, 4 do
				local monde = serveur()
				local data = profil()
				local joueur = arrive(monde, data)
				local vue = ouvrir(monde, joueur)
				for index = 1, coupes do
					geste(monde, joueur, ETAPES[index])
				end
				joueur.Character:FindFirstChildOfClass("Humanoid").Health = 0
				monde.avance(10)
				local etape = ETAPES[coupes + 1]
				local mort = if etape == "finir"
					then monde.appelle(joueur, "Forge5Finir", vue.ticket, "sans", "")
					else monde.appelle(joueur, "Forge5Valider", etape)
				expect(mort.ok).to.equal(false)
				intact(data)
				joueur.Character:Destroy()
				monde.personnage(joueur, 0, 0, 2)
				termine(monde, joueur)
				uneSeuleArme(data)
			end
			drapeau(avant)
		end)

		it("chaque message envoyé deux fois : une seule arme", function()
			drapeau(true)
			local monde = serveur()
			local data = profil()
			local joueur = arrive(monde, data)
			local reponse, ticket = termine(monde, joueur, true)
			for _, sorte in { "libre", "sans" } do
				local encore = monde.appelle(joueur, "Forge5Finir", ticket, sorte, "Autre")
				expect(encore.itemId).to.equal(reponse.itemId)
			end
			-- Perdu en route : le joueur revient, l'ancien billet ne forge plus rien.
			monde.quitte(joueur)
			local retour = arrive(monde, data)
			expect(monde.appelle(retour, "Forge5Finir", ticket, "sans", "").ok).to.equal(false)
			uneSeuleArme(data)
			drapeau(avant)
		end)

		it("départ pendant le filtre du nom : rien n'est pris", function()
			drapeau(true)
			local monde, vu = serveur()
			local data = profil()
			local joueur = arrive(monde, data)
			local vue = ouvrir(monde, joueur)
			for _, etape in ETAPES do
				geste(monde, joueur, etape)
			end
			monde.avance(10)
			local reponse
			local fil = coroutine.create(function()
				reponse = monde.appelle(joueur, "Forge5Finir", vue.ticket, "libre", "Longue")
			end)
			vu.filtre = function()
				coroutine.yield()
			end
			assert(coroutine.resume(fil))
			-- Deuxième envoi pendant l'attente.
			expect(monde.appelle(joueur, "Forge5Finir", vue.ticket, "sans", "").raison).to.equal(
				"patience"
			)
			monde.quitte(joueur)
			assert(coroutine.resume(fil))
			expect(reponse.ok).to.equal(false)
			intact(data)
			vu.filtre = nil
			local retour = arrive(monde, data)
			termine(monde, retour)
			uneSeuleArme(data)
			drapeau(avant)
		end)

		it("un geste trop rapide est refusé", function()
			drapeau(true)
			local monde = serveur()
			local data = profil()
			local joueur = arrive(monde, data)
			ouvrir(monde, joueur)
			geste(monde, joueur, "choisir")
			monde.appelle(joueur, "Forge5Choisir", "chauffe", "vif")
			expect(monde.appelle(joueur, "Forge5Valider", "chauffer").raison).to.equal("trop_tot")
			intact(data)
			drapeau(avant)
		end)
	end)

	describe("Forge en cinq gestes : les anciens chemins qui créent une arme", function()
		local function essais(actif)
			drapeau(actif)
			local monde = serveur()
			local data = profil()
			data.ecus = 100000
			data.materials.lingot_fer = 40
			data.materials.planche_cendre = 40
			data.materials.fer_brut = 40
			local joueur = arrive(monde, data)
			local ForgeService = monde.service("ForgeService")
			local etat = monde.appelle(joueur, "GetForgeState")
			local resultats = {
				libre = monde.appelle(joueur, "ForgeFree", "epees", "fer_brut:10", 10),
				achat = monde.appelle(joueur, "BuyWeapon", "epees_001"),
				recette = monde.appelle(joueur, "Craft", "forge_epees_001", "salvage"),
				butin = ForgeService.grantDrop(joueur, {
					defId = "epe_02",
					itemLevel = 10,
					rarity = "commun",
					variant = 2,
				}),
				armure = monde.appelle(joueur, "ForgeFree", "armure_plastron", "fer_brut:3", 10),
				arc = monde.appelle(joueur, "ForgeFree", "arcs", "bois_cendre:4", 10),
				achatArc = monde.appelle(joueur, "BuyWeapon", "arcs_001"),
			}
			drapeau(avant)
			return resultats, data, etat
		end

		it("drapeau allumé : les six armes d'enclume refusent, le reste passe", function()
			local r, data, etat = essais(true)
			expect(r.libre.reason).to.equal("forge_gestes")
			expect(r.recette.ok).to.equal(false)
			expect(r.achat.reason).to.equal("forge_gestes")
			-- Butin accepté, avec une qualité d'objet trouvé.
			expect(r.butin).to.equal(true)
			assert(#etat.shop > 0, "le forgeron ne vend plus rien")
			for _, offer in etat.shop do
				local categorie = offer.category
				assert(
					categorie == "arcs"
						or categorie == "arbaletes"
						or string.find(categorie, "^batons_"),
					categorie
				)
			end
			expect(r.achatArc.ok).to.equal(true)
			expect(r.arc.reason ~= "forge_gestes").to.equal(true)
			expect(r.armure.reason ~= "forge_gestes").to.equal(true)
			local trouves = 0
			for _, item in data.items do
				if item.defId == "epe_02" then
					assert(item.quality >= 20 and item.quality <= 60, tostring(item.quality))
					trouves += 1
				end
			end
			expect(trouves).to.equal(1)
		end)

		it("drapeau éteint : comme avant", function()
			local r, _, etat = essais(false)
			expect(r.achat.ok).to.equal(true)
			expect(r.butin).to.equal(true)
			expect(#etat.shop > 0).to.equal(true)
			expect(r.libre.reason ~= "forge_gestes").to.equal(true)
		end)
	end)
end
