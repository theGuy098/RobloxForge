--!nocheck
-- Tous les drapeaux allumés en même temps, hors Studio : les deux init démarrent, un joueur joue quelques faits, part,
-- revient, et son profil se relit. Tous éteints : rien de neuf n'est chargé. Limites : ni physique, ni carte réelle.
return function()
	if game ~= nil then
		return
	end
	local Essai = (require :: any)("../tools/demarrage/essai")
	local Config = (require :: any)("../src/shared/data/ServerConfig")
	local MenuEntries = (require :: any)("../src/shared/logic/MenuEntries")

	-- Drapeaux réservés à la balade ou à l'ancien monde.
	local HORS = { voyageLibre = true, cliffWalls = true, caveAmbience = true }
	-- Défauts connus, dans des fichiers réservés au pilote (docs/reprise/branchement/tout_ensemble.md). Retirer la
	-- ligne dès que le défaut est corrigé.
	local CONNUS = {
		"TutorialHint : déjà lancé", -- deux drapeaux (premiersPas, tutorialHints), un seul démarrage : voulu
	}

	local function tousLesDrapeaux()
		local deja, liste = {}, {}
		for _, nom in Config.profiles.tranche.features do
			deja[nom] = true
		end
		for nom in Config.features do
			if not deja[nom] and not HORS[nom] then
				table.insert(liste, nom)
			end
		end
		table.sort(liste)
		return liste
	end

	local function nouveaux(problemes)
		local restes = {}
		for _, ligne in problemes do
			local connu = false
			for _, motif in CONNUS do
				connu = connu or string.find(ligne, motif, 1, true) ~= nil
			end
			if not connu then
				table.insert(restes, ligne)
			end
		end
		return table.concat(restes, "\n")
	end

	-- Un DataStore refuse les tables à la fois liste et dictionnaire, et les listes trouées.
	local function enregistrable(valeur, chemin)
		if type(valeur) ~= "table" then
			return
		end
		local textes, nombres, haut = 0, 0, 0
		for cle, fils in valeur do
			if type(cle) == "number" then
				nombres += 1
				haut = math.max(haut, cle)
			else
				textes += 1
			end
			enregistrable(fils, `{chemin}.{tostring(cle)}`)
		end
		assert(textes == 0 or nombres == 0, chemin .. " : liste et dictionnaire mêlés")
		assert(haut == nombres, chemin .. " : liste trouée")
	end

	describe("tous les drapeaux ensemble", function()
		it("démarre, joue, sauvegarde et relit le profil", function()
			local r = Essai.lance("tranche", nil, tousLesDrapeaux())
			expect(nouveaux(r.problemes)).to.equal("")

			local serveur = r.serveur
			local player = serveur.player
			local Donnees = r.module("src/server/persistence/DataService.lua")
			local Faits = r.module("src/server/services/GameEvents.lua")
			local data = Donnees.get(player)
			expect(data).to.be.ok()

			-- Deux invites différentes au même point : le joueur ne pourrait plus choisir.
			local invites, colles = {}, {}
			for _, objet in serveur.env.game:GetService("Workspace"):GetDescendants() do
				local support = objet.Parent
				if objet.ClassName == "ProximityPrompt" and support and support:IsA("BasePart") then
					local point = support.Position
					for _, autre in invites do
						local differe = autre.support ~= support.Name or autre.nom ~= objet.Name
						if differe and (autre.point - point).Magnitude < 4 then
							table.insert(
								colles,
								`{support.Name}.{objet.Name} / {autre.support}.{autre.nom}`
							)
						end
					end
					table.insert(
						invites,
						{ point = point, support = support.Name, nom = objet.Name }
					)
				end
			end
			expect(table.concat(colles, "\n")).to.equal("")

			local vus = #serveur.avertissements
			local journal = {}
			local function controle(titre)
				serveur.avance(2, 0.1)
				for i = vus + 1, #serveur.avertissements do
					local message = serveur.avertissements[i]
					if not string.find(message, "chargement impossible", 1, true) then
						table.insert(journal, titre .. " : " .. message)
					end
				end
				vus = #serveur.avertissements
				for _, message in serveur.errors do
					table.insert(journal, titre .. " : " .. message)
				end
				table.clear(serveur.errors)
			end
			local function appelle(nom, ...)
				local remote, args = r.remotes[nom], table.pack(...)
				assert(remote, "remote absent : " .. nom)
				local reponse = serveur.fait(function()
					return remote.OnServerInvoke(player, table.unpack(args, 1, args.n))
				end)
				controle(nom)
				return reponse
			end

			for _, fait in
				{
					{ "resourceGathered", { target = "bois_cendre", amount = 3, kind = "arbre" } },
					{ "monsterKilled", { species = "rongeur_gris_creme" } },
					{ "bossKilled", { target = "vieux_crabe_roi", species = "vieux_crabe_roi" } },
					{ "dungeonCleared", { target = "galeries_du_phare" } },
					{ "shopPurchase", {} },
				}
			do
				serveur.fait(function()
					Faits.emit(player, fait[1], fait[2])
				end)
				controle(fait[1])
			end

			data.ecus = 50000
			data.materials.bois_cendre = 10
			local vente = appelle("MarketTrade", "sell", "material:bois_cendre", 2, 10)
			expect(vente.reason).to.equal(nil)
			local fonde = appelle("GuildeJoueursFonder", "Les Lanternes")
			expect(fonde.reason).to.equal(nil)
			expect(fonde.ok).to.equal(true)
			for _, nom in
				{
					"GuildeJoueursEtat",
					"ProjetsGuildeEtat",
					"EtageEtat",
					"CourrierEtat",
					"GetMarketState",
				}
			do
				appelle(nom)
			end

			serveur.humanoid.Health = 0
			serveur.humanoid.Died:Fire()
			controle("mort")
			local ecus, niveau = data.ecus, data.level

			serveur.env.game:GetService("Players").PlayerRemoving:Fire(player)
			controle("départ")
			expect(table.concat(journal, "\n")).to.equal("")

			local texte =
				r.sauvegardes[`{Config.profiles.tranche.storeName}/Player_{player.UserId}`]
			expect(texte).to.be.ok()
			local relu = (require :: any)("@lune/serde").decode("json", texte)
			enregistrable(relu, "profil")
			expect(relu.ecus).to.equal(ecus)
			expect(relu.level).to.equal(niveau)
			local Schema = (require :: any)("../src/shared/logic/DataSchema")
			local schema = Schema.new((require :: any)("../src/shared/data/PlayerDefaults"))
			local migre, _, erreur = schema.migrate(relu, 1798000100)
			expect(erreur).to.equal(nil)
			local valide, pourquoi = schema.validate(migre)
			assert(valide, tostring(pourquoi))

			-- Aucun magasin du vrai jeu n'a été ouvert.
			local reels = {}
			for nom in r.magasins do
				if
					nom ~= Config.profiles.tranche.storeName
					and string.sub(nom, -8) ~= "_tranche"
				then
					table.insert(reels, nom)
				end
			end
			expect(table.concat(reels, " ")).to.equal("")
		end)

		it("deux fenêtres d'arrivée passent l'une après l'autre", function()
			local w = (require :: any)("../tools/interface/faux_roblox").monde({
				width = 844,
				height = 390,
				insets = { left = 0, right = 0, top = 36, bottom = 0 },
			})
			local pages = w.module("src/client/ui/PageManager.lua")
			local vues = {}
			w.fait(function()
				for _, nom in { "cadeau", "notes" } do
					pages.whenFree(function()
						pages.capture(nom, function()
							table.insert(vues, nom .. " fermée par une autre")
						end)
						table.insert(vues, nom)
					end)
				end
			end)
			w.avance(1, 0.1)
			expect(table.concat(vues, ", ")).to.equal("cadeau")
			w.fait(function()
				pages.release("cadeau")
			end)
			w.avance(1, 0.1)
			expect(table.concat(vues, ", ")).to.equal("cadeau, notes")
		end)

		it("menu : ni entrée, ni page, ni touche en double", function()
			local allumes = setmetatable({}, {
				__index = function()
					return true
				end,
			})
			local ids, touches = {}, {}
			for _, spec in MenuEntries.optional(allumes) do
				assert(not ids[spec.id], "entrée en double : " .. spec.id)
				ids[spec.id] = true
				if spec.shortcut ~= "Unknown" then
					assert(not touches[spec.shortcut], "touche en double : " .. spec.shortcut)
					touches[spec.shortcut] = spec.id
				end
			end
		end)
	end)

	describe("drapeaux neufs éteints", function()
		it("rien de ce qu'ils gardent n'est chargé au démarrage", function()
			local r = Essai.lance("tranche")
			expect(nouveaux(r.problemes)).to.equal("")
			local trouves = {}
			for _, module in
				{
					"SacDosService",
					"GardesService",
					"PrisonService.lua",
					"GuildeJoueursService",
					"EtageService",
					"ContratJoueurService",
					"BoutiqueLoueeService",
					"CourrierService",
					"ChantierService",
					"CityAttackService",
					"RiftService",
					"HazardService",
					"MountService",
					"QueteRareService",
					"BossConnusService",
					"PresenceRecitService",
					"WorldStateService",
					"ProjetsGuildeService",
				}
			do
				for chemin in r.charges do
					if
						string.find(chemin, "^src/server/")
						and string.find(chemin, module, 1, true)
					then
						table.insert(trouves, chemin)
					end
				end
			end
			table.sort(trouves)
			expect(table.concat(trouves, "\n")).to.equal("")
		end)
	end)
end
