--!nocheck
-- Le vrai ReputationService, joué sous Lune avec un profil factice : villes, factions, amitié, prix, et le secret
-- de ce qui ne regarde que certains joueurs. Ne tourne pas dans Studio (le service y a ses vraies dépendances).
local HORS_ROBLOX = game == nil

local DOSSIER = "src/server/services/ReputationService"
local JOUR = 86400

local function charger(allume)
	local fs = require("@lune/fs")
	local luau = require("@lune/luau")
	local monde = { now = 20000 * JOUR, pousses = {}, remotes = {}, data = {}, pres = true }
	local doublures = {
		["src/server/services/AuditLog"] = { record = function() end },
		["src/server/persistence/DataService"] = {
			get = function(joueur)
				return monde.data[joueur.UserId]
			end,
		},
		["src/server/remotes/RemoteService"] = {
			on = function(nom, f)
				monde.remotes[nom] = f
			end,
			push = function(joueur, nom, charge)
				table.insert(monde.pousses, { joueur = joueur.UserId, nom = nom, charge = charge })
			end,
		},
		["src/shared/data/ServerConfig"] = { features = { reputation = allume } },
	}
	local noeud
	noeud = function(chemin)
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
	local service = luau.load(fs.readFile(DOSSIER .. ".lua"), {
		debugName = "ReputationService",
		injectGlobals = true,
		environment = {
			game = {
				GetService = function()
					return {
						PlayerRemoving = { Connect = function() end },
						-- Workspace : pas de `World`, on est sur la nouvelle carte.
						FindFirstChild = function()
							return monde.ancienMonde
						end,
						WaitForChild = function()
							return noeud("src/shared")
						end,
					}
				end,
			},
			script = noeud(DOSSIER),
			require = function(cible)
				return doublures[cible.chemin] or require("../" .. cible.chemin)
			end,
		},
	})()
	service.start({
		now = function()
			return monde.now
		end,
		near = function()
			return monde.pres
		end,
	})
	monde.service = service
	function monde.joueur(id, profil)
		local data = {
			level = 10,
			ecus = 100000,
			materials = {},
			reputation = {},
			friendship = {},
			factions = { public = "", hidden = "", ranks = {}, suspicion = 0 },
			mainQuest = { done = {} },
		}
		for cle, valeur in profil or {} do
			data[cle] = valeur
		end
		monde.data[id] = data
		return { UserId = id }, data
	end
	return monde
end

-- Tout le texte d'une charge : clés et valeurs, à toute profondeur.
local function aplatir(valeur, morceaux)
	morceaux = morceaux or {}
	if type(valeur) == "table" then
		for cle, v in valeur do
			table.insert(morceaux, tostring(cle))
			aplatir(v, morceaux)
		end
	else
		table.insert(morceaux, tostring(valeur))
	end
	return table.concat(morceaux, "\n")
end

local function contient(texte, morceau)
	return string.find(texte, morceau, 1, true) ~= nil
end

return function()
	if not HORS_ROBLOX then
		return
	end

	local Ombre = require("../src/server/factions/FactionsOmbre")
	local AmitieData = require("../src/server/amitie/AmitieData")
	local Textes = require("../src/shared/data/textes/Reputation")
	local ReputationData = require("../src/shared/data/ReputationData")
	local FactionsData = require("../src/shared/data/FactionsData")
	local MaterialData = require("../src/shared/data/MaterialData")

	-- Ce qui désigne une faction réservée : identifiant, nom, devise, offre, accueil, services.
	local function marques(id)
		local f = Ombre.byId[id]
		local out = { id }
		for _, champ in { "name", "creed", "offer", "welcome" } do
			table.insert(out, f[champ].fr)
			table.insert(out, f[champ].en)
		end
		return out
	end

	local function toutesLesMarques()
		local out = { "suspicion", "shade", "hidden", Ombre.trial.fr, Ombre.trial.en }
		for _, id in Ombre.order do
			for _, m in marques(id) do
				table.insert(out, m)
			end
			for tache in Ombre.byId[id].tasks do
				table.insert(out, tache)
			end
		end
		for _, double in Ombre.doubles do
			for _, ligne in { double.day, double.night } do
				table.insert(out, ligne.fr)
				table.insert(out, ligne.en)
			end
		end
		for _, ton in Ombre.tones do
			for _, ligne in ton.lines do
				table.insert(out, ligne.fr)
			end
		end
		return out
	end

	describe("réputation et prix", function()
		it("ne change rien tant que le drapeau est éteint", function()
			local monde = charger(false)
			local joueur = monde.joueur(1)
			expect(next(monde.remotes)).to.equal(nil)
			expect(monde.service.price(joueur, "aureval", "boutique", 100)).to.equal(100)
			expect(monde.service.access(joueur, "aureval", "conseil")).to.equal(true)
			expect(monde.service.signal(joueur, "quest", "aureval").counted).to.equal(false)
		end)

		it("compte un acte, plafonne le jour, et baisse le prix avec le rang", function()
			local monde = charger(true)
			local joueur, data = monde.joueur(1)
			for _ = 1, 20 do
				monde.service.signal(joueur, "quest", "aureval")
			end
			expect(data.reputation.aureval.points).to.equal(150)
			expect(monde.service.price(joueur, "aureval", "boutique", 100)).to.equal(98)
			expect(monde.service.access(joueur, "aureval", "rumeurs")).to.equal(true)
			expect(monde.service.access(joueur, "aureval", "conseil")).to.equal(false)
			monde.now += JOUR
			monde.service.signal(joueur, "quest", "aureval")
			expect(data.reputation.aureval.points).to.equal(175)
		end)

		it("fait payer plus cher et ferme des portes au voleur, jamais l'auberge", function()
			local monde = charger(true)
			local joueur = monde.joueur(1)
			for _ = 1, 4 do
				monde.service.signal(joueur, "theft", "aureval")
			end
			expect(monde.service.price(joueur, "aureval", "boutique", 100) > 100).to.equal(true)
			expect(monde.service.access(joueur, "aureval", "commandes")).to.equal(false)
			expect(monde.service.access(joueur, "aureval", "auberge")).to.equal(true)
		end)

		it("traduit un fait de jeu en acte dans la dernière ville visitée", function()
			local monde = charger(true)
			local joueur, data = monde.joueur(1, { lastPlace = "brechemoulin" })
			monde.service.receive(joueur, "questCompleted", {})
			expect(data.reputation.brechemoulin.points > 0).to.equal(true)
			monde.service.receive(joueur, "placeReached", { target = "aureval", first = true })
			expect(data.reputation.aureval ~= nil).to.equal(true)
		end)
	end)

	describe("faction au grand jour", function()
		it("s'ouvre après le chapitre 1, auprès du bon personnage", function()
			local monde = charger(true)
			local joueur, data = monde.joueur(1)
			local entrer = monde.remotes.LiensFaction
			expect(entrer(joueur, "entrer", "enclumes").reason).to.equal("too_early")
			data.mainQuest.done[FactionsData.opensAfter] = true
			monde.pres = false
			expect(entrer(joueur, "entrer", "enclumes").reason).to.equal("far")
			monde.pres = true
			expect(entrer(joueur, "entrer", "enclumes").ok).to.equal(true)
			expect(data.factions.public).to.equal("enclumes")
			expect(monde.service.price(joueur, "aureval", "forge", 100)).to.equal(97)
			expect(entrer(joueur, "quitter", "enclumes").ok).to.equal(true)
			expect(entrer(joueur, "entrer", "lames").reason).to.equal("wait")
		end)
	end)

	describe("amitié", function()
		it("avance une fois par jour et prend le cadeau juste une seule fois", function()
			local monde = charger(true)
			local joueur, data = monde.joueur(1, { materials = { cereale_ble = 2 } })
			local npc = "brechemoulin_habitant"
			expect(monde.service.talk(joueur, npc, "fr").scene).to.equal(
				AmitieData.people[npc].scenes[1].fr
			)
			monde.service.talk(joueur, npc, "fr")
			expect(data.reputation.brechemoulin.people[npc].talks).to.equal(1)
			monde.pres = false
			expect(monde.remotes.LiensCadeau(joueur, npc, "cereale_ble").reason).to.equal("far")
			monde.pres = true
			expect(monde.remotes.LiensCadeau(joueur, npc, "cereale_ble").reaction).to.equal("aime")
			expect(data.materials.cereale_ble).to.equal(1)
			expect(monde.remotes.LiensCadeau(joueur, npc, "cereale_ble").reason).to.equal("today")
			expect(data.materials.cereale_ble).to.equal(1)
			local vue = monde.service.view(joueur, "fr")
			expect(#vue.friends).to.equal(1)
			expect(#vue.friends[1].told).to.equal(1)
			expect(contient(aplatir(vue), AmitieData.people[npc].scenes[2].fr)).to.equal(false)
		end)

		it("avance quand le jeu signale une conversation", function()
			local monde = charger(true)
			local joueur, data = monde.joueur(1)
			monde.service.receive(joueur, "npcConversation", { target = "brechemoulin_passeur" })
			expect(data.friendship.brechemoulin_passeur).to.equal(1)
		end)

		it(
			"n'écrit que des personnes, des objets, des villes et des actes qui existent",
			function()
				local objets, villes = {}, {}
				for _, m in MaterialData.materials do
					objets[m.id] = true
				end
				for _, v in ReputationData.cities do
					villes[v] = true
				end
				for _, personne in AmitieData.people do
					expect(villes[personne.city]).to.equal(true)
					expect(ReputationData.acts[personne.moment] ~= nil).to.equal(true)
					expect(#personne.scenes).to.equal(4)
					for _, objet in personne.loves do
						expect(objets[objet]).to.equal(true)
					end
				end
			end
		)
	end)

	-- Un personnage factice debout au milieu d'une ville, ou en (x, z).
	local RegionMap = require("../src/shared/data/RegionMap")
	local function placer(joueur, x, z)
		local racine = { Position = { X = x, Y = 0, Z = z } }
		joueur.Character = {
			FindFirstChild = function(_, nom)
				return if nom == "HumanoidRootPart" then racine else nil
			end,
		}
	end
	local function auMilieu(joueur, ville)
		for _, town in RegionMap.towns do
			if town.id == ville then
				placer(joueur, town.x + 10, town.z - 10)
				return
			end
		end
		error("ville inconnue : " .. ville)
	end

	describe("la ville d'un fait", function()
		it("vient de la position réelle, Val d'Aube compris", function()
			local monde = charger(true)
			local joueur, data = monde.joueur(1, { lastPlace = "aureval" })
			auMilieu(joueur, "val_daube")
			monde.service.receive(joueur, "monsterKilled", { species = "loup" })
			expect(data.reputation.val_daube.acts.monster).to.equal(1)
			expect(data.reputation.aureval).to.equal(nil)
		end)

		it("retombe sur la dernière ville hors de toute ville et dans l'ancien monde", function()
			local monde = charger(true)
			local joueur, data = monde.joueur(1, { lastPlace = "brechemoulin" })
			placer(joueur, 9000, 9000)
			monde.service.receive(joueur, "monsterKilled", {})
			expect(data.reputation.brechemoulin.acts.monster).to.equal(1)
			monde.ancienMonde = {}
			auMilieu(joueur, "val_daube")
			monde.service.receive(joueur, "monsterKilled", {})
			expect(data.reputation.val_daube).to.equal(nil)
		end)
	end)

	describe("aide", function()
		it("se souvient d'une remise ou d'une quête rendue à un habitant nommé", function()
			local monde = charger(true)
			local joueur, data = monde.joueur(1)
			monde.service.receive(
				joueur,
				"deliveryDone",
				{ target = "brechemoulin_habitant", item = "cereale_ble", amount = 1 }
			)
			local gens = data.reputation.brechemoulin.people
			expect(gens.brechemoulin_habitant.aide).to.equal(true)
			monde.service.receive(
				joueur,
				"questCompleted",
				{ kind = "side", npc = "brechemoulin_donneur" }
			)
			gens = data.reputation.brechemoulin.people
			expect(gens.brechemoulin_donneur.aide).to.equal(true)
		end)
	end)

	describe("actes portés par les faits du jeu", function()
		it("compte la forge, le repas à la table du village et l'achat", function()
			local monde = charger(true)
			local joueur, data = monde.joueur(1)
			auMilieu(joueur, "val_daube")
			local function acte(id)
				local ville = data.reputation.val_daube
				return if ville and ville.acts then ville.acts[id] else nil
			end
			monde.service.receive(joueur, "weaponForged", { rarity = "commun" })
			expect(acte("fine_work")).to.equal(nil)
			monde.service.receive(joueur, "weaponForged", { rarity = "rare" })
			monde.service.receive(joueur, "weaponForged", nil)
			expect(acte("fine_work")).to.equal(2)
			monde.service.receive(joueur, "objectUsed", { target = "enclume" })
			expect(acte("shared_fire")).to.equal(nil)
			monde.service.receive(joueur, "objectUsed", { target = "table_du_village" })
			expect(acte("shared_fire")).to.equal(1)
			monde.service.receive(joueur, "shopPurchase", nil)
			expect(acte("trade")).to.equal(1)
		end)
	end)

	describe("jusqu'au dernier palier, par de vrais faits de jeu", function()
		-- Quatorze jours : on parle, on fait le fait de jeu, on offre (refusé avant le palier 1, sans conséquence).
		local function frequenter(npc, ville, fait, charge)
			local monde = charger(true)
			local joueur, data = monde.joueur(1)
			auMilieu(joueur, ville)
			local cadeaux = AmitieData.people[npc].loves
			for jour = 1, 14 do
				monde.now += JOUR
				local objet = cadeaux[jour % #cadeaux + 1]
				data.materials[objet] = 1
				monde.service.receive(joueur, "npcConversation", { target = npc })
				monde.service.receive(joueur, fait, charge)
				monde.remotes.LiensCadeau(joueur, npc, objet)
			end
			return data.friendship[npc]
		end

		it("un ami du Val d'Aube, à la table du village", function()
			local charge = { target = "table_du_village" }
			expect(frequenter("val_daube_nils", "val_daube", "objectUsed", charge)).to.equal(4)
		end)

		it("un ami de Brèchemoulin, en chassant sur la route", function()
			for _, npc in
				{ "brechemoulin_habitant", "brechemoulin_donneur", "brechemoulin_passeur" }
			do
				expect(frequenter(npc, "brechemoulin", "monsterKilled", {})).to.equal(4)
			end
		end)
	end)

	describe("secret", function()
		local function tout(monde, joueur)
			local morceaux = {}
			for _, langue in { "fr", "en" } do
				table.insert(morceaux, aplatir(monde.remotes.LiensEtat(joueur, langue)))
			end
			table.insert(morceaux, aplatir(monde.pousses))
			return table.concat(morceaux, "\n")
		end

		it("n'envoie rien de réservé à un joueur qui n'y a pas droit", function()
			local monde = charger(true)
			local joueur, data = monde.joueur(1, { lastPlace = "croquevase" })
			data.factions = { public = "lames", hidden = "", ranks = { lames = 2 }, suspicion = 90 }
			-- Avant le chapitre 3 : parler au recruteur ne montre rien.
			for _, id in Ombre.order do
				expect(monde.service.talk(joueur, Ombre.byId[id].npc, "fr").offer).to.equal(nil)
			end
			monde.service.signal(joueur, "quest", "croquevase")
			expect(monde.service.shadowTask(joueur, "listen_grave")).to.equal(false)
			local repondre = monde.remotes.LiensRepondre
			local refus = {}
			for _, carte in { "offre", "double", "proces" } do
				for _, choix in { "accepter", "ombre", "avouer" } do
					local r = repondre(joueur, carte, choix, "fr")
					expect(r.ok).to.equal(false)
					table.insert(refus, r)
				end
			end
			-- Après le chapitre 3 mais sans avoir parlé au recruteur : toujours rien.
			data.mainQuest.done[Ombre.opensAfter] = true
			local envoye = tout(monde, joueur) .. aplatir(refus)
			for _, marque in toutesLesMarques() do
				expect(contient(envoye, marque)).to.equal(false)
			end
		end)

		it(
			"ne donne à un membre que sa propre faction, et jamais le soupçon en chiffre",
			function()
				local monde = charger(true)
				local joueur, data = monde.joueur(1)
				data.mainQuest.done[Ombre.opensAfter] = true
				local npc = Ombre.byId.murmurants.npc
				expect(monde.service.talk(joueur, npc, "fr").offer).to.equal(true)
				local vue = monde.service.view(joueur, "fr")
				expect(vue.cards[1].text).to.equal(Ombre.byId.murmurants.offer.fr)
				expect(vue.circle).to.equal(nil)
				local r = monde.remotes.LiensRepondre(joueur, "offre", "accepter", "fr")
				expect(r.text).to.equal(Ombre.byId.murmurants.welcome.fr)
				expect(data.factions.hidden).to.equal("murmurants")
				data.factions.public = "lames"
				data.factions.ranks.lames = 1
				expect(monde.service.shadowTask(joueur, "listen_grave")).to.equal(true)
				vue = monde.service.view(joueur, "fr")
				expect(vue.circle.creed).to.equal(Ombre.byId.murmurants.creed.fr)
				local envoye = tout(monde, joueur)
				for _, autre in { "sans_sceau", "passeurs" } do
					for _, marque in marques(autre) do
						expect(contient(envoye, marque)).to.equal(false)
					end
				end
				expect(contient(envoye, "suspicion")).to.equal(false)
				expect(contient(envoye, "shade")).to.equal(false)
			end
		)

		it("ne montre le procès qu'au démasqué, et le mérite retombe avec le rang", function()
			local monde = charger(true)
			local joueur, data = monde.joueur(1)
			data.factions = {
				public = "lames",
				hidden = "passeurs",
				ranks = { lames = 3, passeurs = 1 },
				suspicion = 99,
			}
			monde.service.shadowTask(joueur, "night_crossing")
			expect(data.factions.trial).to.equal(true)
			expect(data.factions.ranks.lames).to.equal(2)
			expect(data.factions.merit.lames).to.equal(FactionsData.thresholds[2])
			local vue = monde.service.view(joueur, "fr")
			expect(vue.cards[1].id).to.equal("proces")
			expect(monde.remotes.LiensRepondre(joueur, "proces", "avouer", "fr").ok).to.equal(true)
			expect(data.factions.hidden).to.equal("")
			expect(monde.service.view(joueur, "fr").circle).to.equal(nil)
		end)

		it("n'écrit aucun nom ni devise réservés dans ce que le client télécharge", function()
			local fs = require("@lune/fs")
			local interdits = {}
			for _, id in Ombre.order do
				local f = Ombre.byId[id]
				for _, champ in { "name", "creed", "offer", "welcome" } do
					table.insert(interdits, f[champ].fr)
					table.insert(interdits, f[champ].en)
				end
			end
			table.insert(interdits, "sans_sceau")
			table.insert(interdits, "murmurants")
			table.insert(interdits, "FactionsOmbre.")
			-- Ancien récit et carte, antérieurs à ce service, qui nomment déjà une de ces factions : à traiter par leur
			-- propriétaire. Aucune autre exception.
			local connus = {
				["src/shared/data/StoryChapters.lua"] = true,
				["src/shared/data/RegionMap.lua"] = true,
			}
			local function parcourir(dossier)
				for _, nom in fs.readDir(dossier) do
					local chemin = dossier .. "/" .. nom
					if fs.isDir(chemin) then
						parcourir(chemin)
					elseif not connus[chemin] then
						local source = fs.readFile(chemin)
						for _, mot in interdits do
							if contient(source, mot) then
								error(chemin .. " contient « " .. mot .. " »")
							end
						end
					end
				end
			end
			parcourir("src/shared")
			parcourir("src/client")
		end)
	end)

	describe("textes", function()
		it("existent dans les deux langues pour tout ce que la page nomme", function()
			for cle in Textes.fr do
				expect(Textes.en[cle] ~= nil).to.equal(true)
			end
			local function exige(cle)
				if Textes.fr[cle] == nil then
					error("texte manquant : " .. cle)
				end
			end
			for _, ville in ReputationData.cities do
				exige("rep_ville_" .. ville)
				local lieu = if string.sub(ville, 1, 7) == "relais_" then "relais" else ville
				for _, humeur in { "froid", "neutre", "chaud" } do
					exige("rep_salut_" .. humeur .. "_" .. lieu)
				end
			end
			for acte in ReputationData.acts do
				exige("rep_memoire_" .. acte)
			end
			for _, rang in ReputationData.ranks do
				exige("rep_rang_" .. rang.id)
			end
			for _, rang in ReputationData.lowRanks do
				exige("rep_rang_" .. rang.id)
			end
			for _, id in FactionsData.order do
				exige("fac_" .. id)
				exige("fac_" .. id .. "_don")
				exige("fac_" .. id .. "_maitre")
				for _, mission in FactionsData.byId[id].missions do
					exige("liens_acte_" .. mission.act)
				end
			end
		end)
	end)
end
