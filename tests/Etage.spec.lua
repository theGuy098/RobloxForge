--!nocheck
-- Étage de guilde : les vrais EtageService et GuildeJoueursService sous Lune, deux serveurs sur un même magasin
-- (la pièce 3D est un double).
return function()
	if game ~= nil then
		return
	end
	local Faux = (require :: any)("./support/FauxServeur")
	local ServerConfig = require("../src/shared/data/ServerConfig")
	local EtageData = require("../src/shared/data/EtageData")
	local HouseData = require("../src/shared/data/HouseData")
	local Etage = require("../src/shared/logic/Etage")
	local Validators = require("../src/shared/logic/Validators")
	local definitions = require("../src/shared/data/remotes/Etage")(Validators)
	local Textes = require("../src/shared/data/textes/Etage")

	local LIFT = EtageData.elevator

	local function copy(value)
		if type(value) ~= "table" then
			return value
		end
		local result = {}
		for k, v in value do
			result[k] = copy(v)
		end
		return result
	end

	-- Le DataStore commun. `between` : un autre serveur écrit entre la lecture et l'écriture, UpdateAsync rappelle
	-- alors la fonction sur la valeur fraîche. `fail` : "before" (rien écrit) ou "after" (écrit, réponse perdue).
	local function shop()
		local s = { docs = {}, between = nil, fail = nil, down = false }
		function s.get(key)
			if s.down then
				return false, "panne"
			end
			return true, copy(s.docs[key])
		end
		function s.update(key, transform)
			local mode = s.fail
			if mode == "before" or s.down then
				return false, "panne"
			end
			local value = transform(copy(s.docs[key]))
			local between = s.between
			if between and string.sub(key, 1, 2) == "g/" then
				s.between = nil
				between()
				value = transform(copy(s.docs[key]))
			end
			if value ~= nil then
				s.docs[key] = copy(value)
			end
			if mode == "after" then
				return false, "réponse perdue"
			end
			return true, copy(value)
		end
		return s
	end

	local function serveur(store, prefix)
		local s = { built = {}, pvp = {} }
		local rien = { pushInitial = function() end }
		local m = Faux.monde({
			doubles = {
				ClassService = rien,
				SuccesEnvois = { envoyer = function() end },
				TradeGel = {
					frozenEcus = function()
						return 0
					end,
					frozenQuantity = function()
						return 0
					end,
				},
				PvpService = {
					inCombat = function(player)
						return s.pvp[player] == true
					end,
				},
				EtagePiece = {
					elevator = function() end,
					build = function(_, slot)
						local room = { open = true }
						function room.Destroy()
							room.open = false
						end
						s.built[slot] = room
						return room
					end,
					furnish = function(room, _, plan)
						room.plan = plan
					end,
				},
			},
		})
		local function now()
			return m.unix
		end
		local ids = 0
		s.guilds = m.service("GuildeJoueursService")
		s.guilds.start({
			store = store,
			now = now,
			filter = function(text)
				return text
			end,
			newId = function()
				ids += 1
				return prefix .. ids
			end,
		})
		s.etage = m.service("EtageService")
		s.etage.start({ store = store, now = now })
		s.m = m

		function s.join(id, data)
			local profile = data
			if profile == nil then
				profile = Faux.profil(1)
				profile.ecus = 5000
				profile.materials = { planche_cendre = 50, bois_cendre = 50 }
			end
			return m.joueur(id, profile, LIFT.x, LIFT.y, LIFT.z), profile
		end
		function s.call(player, name, ...)
			return m.appelle(player, name, ...)
		end
		return s
	end

	local function essai(run)
		local features = ServerConfig.features :: any
		local before = { features.etageGuilde, features.guildeJoueurs }
		features.etageGuilde, features.guildeJoueurs = true, true
		local ok, err = pcall(function()
			local store = shop()
			run(store, serveur(store, "a"), serveur(store, "b"))
		end)
		features.etageGuilde, features.guildeJoueurs = before[1], before[2]
		assert(ok, err)
	end

	-- Chef (1) et, au choix, officier (2) : membres réels, coffre rempli directement dans le document.
	local function founded(store, server, officer)
		local chief = server.join(1)
		assert(server.call(chief, "GuildeJoueursFonder", "Les Enclumes").ok, "fondation")
		local id = store.docs["p/1"].g
		local second = nil
		if officer then
			second = server.join(2)
			server.call(chief, "GuildeJoueursInviter", 2)
			assert(server.call(second, "GuildeJoueursRepondre", id, true).ok, "adhésion")
			store.docs["g/" .. id].members["2"].rank = "officier"
		end
		store.docs["g/" .. id].bank = {
			ecus = 1000,
			["item:material:planche_cendre"] = 10,
			["item:material:bois_cendre"] = 10,
		}
		return id, chief, second
	end

	local function items(store, id)
		local layout, box = Etage.read(store.docs["g/" .. id])
		return layout.items, box
	end

	describe("étage de guilde", function()
		it("monte, pose avec le coffre, range au carton, repose, sans toucher au profil", function()
			essai(function(store, a)
				local id, chief = founded(store, a)
				local profile = copy(a.m.profils[chief])
				local start = chief.Character.HumanoidRootPart.Position

				expect(a.call(chief, "EtagePoser", "chaise", 4, 6, 0).reason).to.equal("chez_toi")
				local reply = a.call(chief, "EtageEntrer", "")
				expect(reply.ok).to.equal(true)
				expect(reply.vue.own).to.equal(true)
				expect(a.call(chief, "EtagePoser", "chaise", 4, 6, 0).ok).to.equal(true)
				expect(store.docs["g/" .. id].bank.ecus).to.equal(970)
				expect(store.docs["g/" .. id].bank["item:material:planche_cendre"]).to.equal(9)
				expect(a.built[1].plan).to.equal("3;chaise,4,6,0")

				expect(a.call(chief, "EtageRetirer", "chaise", 4, 6).ok).to.equal(true)
				expect(a.call(chief, "EtageRetirer", "chaise", 4, 6).reason).to.equal("introuvable")
				local _, box = items(store, id)
				expect(box.chaise).to.equal(1)
				expect(a.call(chief, "EtagePoser", "chaise", 5, 6, 1).ok).to.equal(true)
				expect(store.docs["g/" .. id].bank.ecus).to.equal(970)

				expect(chief.Character and a.m.profils[chief].ecus).to.equal(profile.ecus)
				expect(a.m.profils[chief].house).to.equal(profile.house)

				-- Les écritures de la guilde (message, réencodage du document) gardent l'étage.
				a.call(chief, "GuildeJoueursMessage", "Bienvenue")
				expect(store.docs["g/" .. id].motd).to.equal("Bienvenue")
				expect(#items(store, id)).to.equal(1)

				expect(a.call(chief, "EtageSortir").vue.inside).to.equal(false)
				expect((chief.Character.HumanoidRootPart.Position - start).Magnitude < 1).to.equal(
					true
				)
				expect(a.built[1].open).to.equal(false)
			end)
		end)

		it("accepte le vrai dépôt de matériaux au coffre comme paiement", function()
			essai(function(store, a)
				local id, chief = founded(store, a)
				store.docs["g/" .. id].bank = { ecus = 100 }
				local root = chief.Character.HumanoidRootPart
				root.Position = Faux.Vector3.new(-690, 120, -490)
				expect(a.call(chief, "GuildeJoueursDeposer", "material:planche_cendre", 1).ok).to.equal(
					true
				)
				root.Position = Faux.Vector3.new(LIFT.x, LIFT.y, LIFT.z)
				a.call(chief, "EtageEntrer", "")
				expect(a.call(chief, "EtagePoser", "chaise", 4, 6, 0).ok).to.equal(true)
				expect(store.docs["g/" .. id].bank["item:material:planche_cendre"]).to.equal(nil)
				expect(a.call(chief, "EtagePoser", "chaise", 5, 6, 0).reason).to.equal("coffre")
				expect(store.docs["g/" .. id].bank.ecus).to.equal(70)
			end)
		end)

		it("deux serveurs en même temps : rien de perdu, rien en double", function()
			essai(function(store, a, b)
				local id, chief = founded(store, a, true)
				local officer = b.join(2)
				a.call(chief, "EtageEntrer", "")
				expect(b.call(officer, "EtageEntrer", "").ok).to.equal(true)

				-- Même case : le second est refusé et ne paie pas.
				local second
				store.between = function()
					second = b.call(officer, "EtagePoser", "chaise", 4, 6, 0)
				end
				local first = a.call(chief, "EtagePoser", "chaise", 4, 6, 0)
				expect(second.ok).to.equal(true)
				expect(first.reason).to.equal("occupe")
				expect(#items(store, id)).to.equal(1)
				expect(store.docs["g/" .. id].bank.ecus).to.equal(970)

				-- Deux cases : les deux meubles restent.
				store.between = function()
					b.call(officer, "EtagePoser", "chaise", 5, 6, 0)
				end
				expect(a.call(chief, "EtagePoser", "chaise", 6, 6, 0).ok).to.equal(true)
				expect(#items(store, id)).to.equal(3)
				expect(store.docs["g/" .. id].bank.ecus).to.equal(910)

				-- Même retrait des deux côtés : un seul au carton.
				store.between = function()
					b.call(officer, "EtageRetirer", "chaise", 4, 6)
				end
				expect(a.call(chief, "EtageRetirer", "chaise", 4, 6).reason).to.equal("introuvable")
				local _, box = items(store, id)
				expect(box.chaise).to.equal(1)

				-- Un seul meuble au carton pour deux poses : la seconde l'achète.
				store.between = function()
					b.call(officer, "EtagePoser", "chaise", 4, 6, 0)
				end
				expect(a.call(chief, "EtagePoser", "chaise", 4, 8, 0).ok).to.equal(true)
				expect(#items(store, id)).to.equal(4)
				expect(store.docs["g/" .. id].bank.ecus).to.equal(880)

				-- Réponse perdue après écriture : le renvoi ne paie pas deux fois.
				store.fail = "after"
				expect(a.call(chief, "EtagePoser", "chaise", 8, 8, 0).reason).to.equal(
					"indisponible"
				)
				store.fail = nil
				expect(a.call(chief, "EtagePoser", "chaise", 8, 8, 0).reason).to.equal("occupe")
				expect(store.docs["g/" .. id].bank.ecus).to.equal(850)
				store.fail = "before"
				expect(a.call(chief, "EtagePoser", "chaise", 9, 8, 0).reason).to.equal(
					"indisponible"
				)
				store.fail = nil
				expect(store.docs["g/" .. id].bank.ecus).to.equal(850)
				expect(#items(store, id)).to.equal(5)

				-- Le serveur B relit et repose les meubles du serveur A.
				b.etage.sweep()
				expect(b.built[1].plan).to.equal(store.docs["g/" .. id].etage.plan)
			end)
		end)

		it("applique les droits de rang", function()
			essai(function(store, a)
				local id, chief, other = founded(store, a, true)
				-- Chaque écriture remplace le document : on le relit à chaque fois.
				local function rank(value)
					store.docs["g/" .. id].members["2"].rank = value
				end
				a.call(chief, "EtageEntrer", "")
				a.call(other, "EtageEntrer", "")
				a.call(chief, "EtagePoser", "chaise", 4, 6, 0)

				rank("recrue")
				expect(a.call(other, "EtagePoser", "chaise", 5, 6, 0).reason).to.equal("rang")
				expect(a.call(other, "EtageRetirer", "chaise", 4, 6).reason).to.equal("rang")
				expect(a.call(other, "EtageInviter", 1).reason).to.equal("rang")

				rank("membre")
				expect(a.call(other, "EtagePoser", "chaise", 5, 6, 0).reason).to.equal("rang_achat")
				expect(a.call(other, "EtageRetirer", "chaise", 4, 6).reason).to.equal("rang")
				a.call(chief, "EtageRetirer", "chaise", 4, 6)
				expect(a.call(other, "EtagePoser", "chaise", 5, 6, 0).ok).to.equal(true)
				expect(store.docs["g/" .. id].bank.ecus).to.equal(970)

				rank("officier")
				expect(a.call(other, "EtageRetirer", "chaise", 5, 6).ok).to.equal(true)
			end)
		end)

		it("refuse les abus de pose et d'entrée", function()
			essai(function(store, a)
				local id, chief = founded(store, a)
				local stranger = a.join(9)
				expect(a.call(stranger, "EtageEntrer", "").reason).to.equal("pas_membre")
				expect(a.call(stranger, "EtageEntrer", id).reason).to.equal("pas_invite")
				expect(a.call(stranger, "EtagePoser", "chaise", 4, 6, 0).reason).to.equal(
					"pas_membre"
				)

				local root = chief.Character.HumanoidRootPart
				root.Position = Faux.Vector3.new(0, 0, 0)
				expect(a.call(chief, "EtageEntrer", "").reason).to.equal("loin")
				root.Position = Faux.Vector3.new(LIFT.x, LIFT.y, LIFT.z)
				chief.Character:SetAttribute("Sheathed", false)
				expect(a.call(chief, "EtageEntrer", "").reason).to.equal("combat")
				chief.Character:SetAttribute("Sheathed", true)
				a.pvp[chief] = true
				expect(a.call(chief, "EtageEntrer", "").reason).to.equal("combat")
				a.pvp[chief] = nil
				expect(a.call(chief, "EtageEntrer", "").ok).to.equal(true)

				expect(a.call(chief, "EtagePoser", "chaise", 28, 6, 0).reason).to.equal("dehors")
				expect(a.call(chief, "EtagePoser", "table", 26, 6, 0).reason).to.equal("dehors")
				expect(a.call(chief, "EtagePoser", "chaise", 13, 27, 0).reason).to.equal("porte")
				expect(a.call(chief, "EtagePoser", "chaise", 12, 13, 0).reason).to.equal("occupe")
				expect(a.call(chief, "EtagePoser", "armoire", 5, 5, 0).reason).to.equal("mur")
				expect(a.call(chief, "EtagePoser", "blason", 0, 20, 0).reason).to.equal("inconnu")
				expect(store.docs["g/" .. id].bank.ecus).to.equal(1000)
				expect(store.docs["g/" .. id].etage).to.equal(nil)

				store.docs["g/" .. id].etage = { plan = "cassé", box = {} }
				expect(a.call(chief, "EtagePoser", "chaise", 4, 6, 0).reason).to.equal("illisible")
				expect(store.docs["g/" .. id].etage.plan).to.equal("cassé")
			end)
		end)

		it(
			"invite un ami, le raccompagne, et raccompagne l'exclu même depuis un autre serveur",
			function()
				essai(function(store, a, b)
					local id, chief, member = founded(store, a, true)
					local friend = a.join(9)
					local outside = friend.Character.HumanoidRootPart.Position

					expect(a.call(chief, "EtageInviter", 9).ok).to.equal(true)
					expect(a.call(friend, "EtageEntrer", id).vue.inside).to.equal(true)
					expect(a.call(friend, "EtagePoser", "chaise", 4, 6, 0).reason).to.equal(
						"pas_membre"
					)
					expect(a.call(chief, "EtageExpulser", 9).ok).to.equal(true)
					expect((friend.Character.HumanoidRootPart.Position - outside).Magnitude < 1).to.equal(
						true
					)
					expect(a.call(friend, "EtageEntrer", id).reason).to.equal("pas_invite")

					-- Un membre ne se renvoie pas d'ici.
					a.call(chief, "EtageEntrer", "")
					a.call(member, "EtageEntrer", "")
					a.call(chief, "EtageExpulser", 2)
					expect(a.call(member, "EtageEtat").vue.inside).to.equal(true)

					-- Le chef, connecté ailleurs, l'exclut : la relecture le raccompagne.
					local away = b.join(1)
					expect(b.call(away, "GuildeJoueursMembre", "kick", 2).ok).to.equal(true)
					a.etage.sweep()
					expect((member.Character.HumanoidRootPart.Position - outside).Magnitude < 1).to.equal(
						true
					)
					expect(a.call(member, "EtageEntrer", "").reason).to.equal("pas_membre")
					expect(a.call(member, "EtagePoser", "chaise", 4, 6, 0).reason).to.equal(
						"pas_membre"
					)
					expect(a.call(chief, "EtageEtat").vue.inside).to.equal(true)
				end)
			end
		)

		it("guilde dissoute pendant la visite : tout le monde dehors, rien ne casse", function()
			essai(function(store, a, b)
				local id, chief = founded(store, a)
				store.docs["g/" .. id].bank = {}
				local friend = a.join(9)
				a.call(chief, "EtageInviter", 9)
				a.call(friend, "EtageEntrer", id)
				local away = b.join(1)
				expect(b.call(away, "GuildeJoueursPartir").ok).to.equal(true)

				store.down = true
				a.etage.sweep()
				expect(a.built[1].open).to.equal(true)
				store.down = false
				a.etage.sweep()
				expect(a.built[1].open).to.equal(false)
				expect(friend.Character.HumanoidRootPart.Position.X).to.equal(LIFT.x)
				expect(a.call(friend, "EtageEntrer", id).reason).to.equal("dissoute")
				expect(a.call(chief, "EtageEntrer", "").reason).to.equal("pas_membre")
				expect(a.call(chief, "EtagePoser", "chaise", 4, 6, 0).reason).to.equal("pas_membre")
				a.etage.sweep()
			end)
		end)

		it(
			"la dernière personne ne part pas avec des meubles : carton rendu au coffre, sans rien créer",
			function()
				essai(function(store, a)
					local id, chief = founded(store, a)
					store.docs["g/" .. id].bank =
						{ ecus = 30, ["item:material:planche_cendre"] = 1 }
					a.call(chief, "EtageEntrer", "")
					expect(a.call(chief, "EtagePoser", "chaise", 4, 6, 0).ok).to.equal(true)
					expect(a.call(chief, "GuildeJoueursPartir").reason).to.equal("etage_non_vide")
					a.call(chief, "EtageRetirer", "chaise", 4, 6)
					expect(a.call(chief, "GuildeJoueursPartir").reason).to.equal("etage_non_vide")
					expect(a.call(chief, "EtageRendre", "chaise").ok).to.equal(true)
					expect(a.call(chief, "EtageRendre", "chaise").reason).to.equal("introuvable")
					expect(store.docs["g/" .. id].bank.ecus).to.equal(30)
					expect(store.docs["g/" .. id].bank["item:material:planche_cendre"]).to.equal(1)
					expect(a.call(chief, "GuildeJoueursPartir").reason).to.equal("coffre_non_vide")
					store.docs["g/" .. id].bank = {}
					expect(a.call(chief, "GuildeJoueursPartir").ok).to.equal(true)
				end)
			end
		)

		it("ne propose que des meubles et des repères qui ont un modèle et un nom", function()
			local fs = (require :: any)("@lune/fs")
			local known = {}
			for _, def in HouseData.items do
				known[def.id] = true
			end
			for itemId, model in EtageData.models do
				expect(known[itemId]).to.equal(true)
				expect(fs.isFile(`art/export/carte/{model.folder}/{model.name}.glb`)).to.equal(true)
				expect(Textes.fr["etage_item_" .. itemId]).to.be.ok()
			end
			for _, fixture in EtageData.fixtures do
				expect(fs.isFile(`art/export/carte/{fixture.folder}/{fixture.name}.glb`)).to.equal(
					true
				)
				expect(Textes.fr["etage_fixe_" .. fixture.id]).to.be.ok()
			end
			for key in Textes.fr do
				expect(Textes.en[key]).to.be.ok()
			end
			for key in Textes.en do
				expect(Textes.fr[key]).to.be.ok()
			end
			expect(#definitions).to.equal(9)
		end)
	end)
end
