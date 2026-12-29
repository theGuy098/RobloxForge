--!nocheck
-- Le vrai GuildeService sous Lune, avec profil, expérience et remotes factices. Parcours d'un contrat et abus.
local HORS_ROBLOX = game == nil

local function charger()
	local fs = require("@lune/fs")
	local luau = require("@lune/luau")
	local monde = { wall = 20816 * 86400 + 3600, data = {}, remotes = {}, pousses = {}, gains = {} }
	local doublures = {
		["src/server/services/AuditLog"] = { record = function() end },
		["src/server/services/NpcService"] = {
			watchPlaces = function(liste)
				monde.reperes = liste
			end,
		},
		["src/server/services/ProgressionService"] = {
			grant = function(joueur, xp, ecus)
				table.insert(monde.gains, { joueur = joueur.UserId, xp = xp, ecus = ecus })
			end,
		},
		["src/server/persistence/DataService"] = {
			get = function(joueur)
				return monde.data[joueur.UserId]
			end,
		},
		["src/server/remotes/RemoteService"] = {
			on = function(nom, f)
				monde.remotes[nom] = f
			end,
			push = function(_, nom, charge)
				table.insert(monde.pousses, { nom = nom, charge = charge })
			end,
		},
	}
	local function noeud(chemin)
		return setmetatable({ chemin = chemin }, {
			__index = function(_, cle)
				if cle == "Parent" then
					return noeud((string.gsub(chemin, "/[^/]+$", "")))
				elseif cle == "WaitForChild" then
					return function(_, nom)
						return noeud(chemin .. "/" .. nom)
					end
				end
				return noeud(chemin .. "/" .. cle)
			end,
		})
	end
	local services = {
		ReplicatedStorage = {
			WaitForChild = function()
				return noeud("src/shared")
			end,
		},
		Lighting = { ClockTime = 12 },
		Players = {
			PlayerAdded = { Connect = function() end },
			GetPlayers = function()
				return {}
			end,
		},
	}
	monde.service = luau.load(fs.readFile("src/server/services/GuildeService.lua"), {
		debugName = "GuildeService",
		injectGlobals = true,
		environment = {
			game = {
				GetService = function(_, nom)
					return services[nom]
				end,
			},
			script = noeud("src/server/services/GuildeService"),
			require = function(cible)
				return doublures[cible.chemin] or require("../" .. cible.chemin)
			end,
			os = {
				time = function()
					return monde.wall
				end,
			},
		},
	})()
	monde.service.start()
	function monde.arrive(id, niveau)
		monde.data[id] = { level = niveau or 3, storyFlags = {} }
		return { UserId = id }
	end
	function monde.appel(nom, joueur, ...)
		return monde.remotes[nom](joueur, ...)
	end
	return monde
end

-- Fait avancer le contrat en cours jusqu'au bout avec le fait serveur qui lui répond.
local function finir(monde, joueur, ligne)
	local Contrats = require("../src/shared/logic/Contrats")
	local contrat = Contrats.trouver(ligne.id)
	if contrat.vie == "chasse" then
		for _ = 1, contrat.quantite do
			monde.service.receive(
				joueur,
				"kill",
				{ target = contrat.cible, species = contrat.cible }
			)
		end
	elseif contrat.vie == "exploration" then
		for _, lieu in contrat.lieux do
			monde.service.receive(joueur, "reach", { target = lieu })
		end
	else
		local nom = if contrat.vie == "recolte" then "gather" else "craft"
		monde.service.receive(joueur, nom, { target = next(contrat.accepte), amount = 100 })
	end
end

local function premier(vue, vie)
	for _, ligne in vue.tableau do
		if ligne.vie == vie and ligne.heures == nil and not ligne.verrou then
			return ligne
		end
	end
end

return function()
	if not HORS_ROBLOX then
		return
	end

	describe("parcours d'un contrat", function()
		it("inscription, prise, avancée, remise, une seule prime", function()
			local monde = charger()
			local joueur = monde.arrive(1)
			expect(monde.appel("GuildeEtat", joueur).vue.rang).to.equal(0)
			expect(monde.appel("GuildeInscrire", joueur).vue.rang).to.equal(1)
			local ligne = premier(monde.appel("GuildeEtat", joueur).vue, "recolte")
			expect(monde.appel("GuildePrendre", joueur, ligne.id).ok).to.equal(true)
			expect(monde.appel("GuildeRendre", joueur, ligne.id).reason).to.equal("pas_fini")
			monde.wall += 900
			finir(monde, joueur, ligne)
			expect(monde.pousses[#monde.pousses].charge.vue.enCours[1].pret).to.equal(true)
			local remise = monde.appel("GuildeRendre", joueur, ligne.id)
			expect(remise.ok).to.equal(true)
			expect(remise.paie.xp > 0).to.equal(true)
			expect(remise.vue.merites).to.equal(ligne.minutes // 5)
			expect(#monde.gains).to.equal(1)
			expect(monde.gains[1].xp).to.equal(remise.paie.xp)
			-- Double remise et reprise : rien de plus.
			expect(monde.appel("GuildeRendre", joueur, ligne.id).reason).to.equal("pas_pris")
			expect(monde.appel("GuildePrendre", joueur, ligne.id).reason).to.equal("deja_rendu")
			expect(#monde.gains).to.equal(1)
		end)

		it("garde le carnet d'une connexion à l'autre et monte en Fer", function()
			local monde = charger()
			local joueur = monde.arrive(1, 8)
			monde.appel("GuildeInscrire", joueur)
			expect(monde.appel("GuildeMonter", joueur).reason).to.equal("merites")
			local rendus = 0
			while monde.appel("GuildeEtat", joueur).vue.peutMonter == false do
				local ligne = premier(monde.appel("GuildeEtat", joueur).vue, "recolte")
				if ligne == nil then
					monde.wall += 86400
				else
					monde.appel("GuildePrendre", joueur, ligne.id)
					monde.wall += 900
					finir(monde, joueur, ligne)
					expect(monde.appel("GuildeRendre", joueur, ligne.id).ok).to.equal(true)
					rendus += 1
				end
				assert(rendus < 40, "le rang Fer n'arrive jamais")
			end
			local relu = { UserId = 1 }
			expect(monde.appel("GuildeMonter", relu).vue.rang).to.equal(2)
			expect(monde.service.etageOuvert(relu, 2)).to.equal(true)
			expect(monde.service.etageOuvert(relu, 12)).to.equal(false)
		end)
	end)

	describe("abus", function()
		it("contrat inconnu, rang insuffisant, non inscrit", function()
			local monde = charger()
			local joueur = monde.arrive(1, 20)
			local Contrats = require("../src/shared/logic/Contrats")
			local haut = Contrats.tableau(20816, 3)[1].id
			expect(monde.appel("GuildePrendre", joueur, haut).reason).to.equal("pas_inscrit")
			monde.appel("GuildeInscrire", joueur)
			expect(monde.appel("GuildePrendre", joueur, haut).reason).to.equal("rang")
			expect(monde.appel("GuildePrendre", joueur, "1.111").reason).to.equal("inconnu")
			expect(monde.appel("GuildeRendre", joueur, haut).reason).to.equal("pas_pris")
			expect(#monde.gains).to.equal(0)
		end)

		it("joueur parti : ni action, ni prime, ni erreur", function()
			local monde = charger()
			local joueur = monde.arrive(1)
			monde.appel("GuildeInscrire", joueur)
			local ligne = premier(monde.appel("GuildeEtat", joueur).vue, "recolte")
			monde.appel("GuildePrendre", joueur, ligne.id)
			monde.wall += 900
			finir(monde, joueur, ligne)
			local profil = monde.data[1]
			monde.data[1] = nil
			local pousses = #monde.pousses
			finir(monde, joueur, ligne)
			expect(monde.appel("GuildeRendre", joueur, ligne.id).reason).to.equal("pas_charge")
			expect(#monde.pousses).to.equal(pousses)
			expect(#monde.gains).to.equal(0)
			monde.data[1] = profil
			expect(monde.appel("GuildeRendre", joueur, ligne.id).ok).to.equal(true)
		end)

		it("profil sans place : refuse au lieu de payer", function()
			local monde = charger()
			local joueur = monde.arrive(1)
			for i = 1, 100 do
				monde.data[1].storyFlags["f" .. i] = "1"
			end
			expect(monde.appel("GuildeInscrire", joueur).reason).to.equal("carnet_plein")
		end)
	end)
end
