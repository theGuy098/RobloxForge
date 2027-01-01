--!nocheck
-- Le vrai GuildeJoueursService sous Lune : deux serveurs sur un même magasin, profils « sauvegardés », pannes au milieu
-- d'un dépôt, départs, noms filtrés. Le faux magasin refuse ce qu'un DataStore refuserait (clés numériques éparses).
local HORS_ROBLOX = game == nil

local function copie(value)
	if type(value) ~= "table" then
		return value
	end
	local result = {}
	for k, v in value do
		result[k] = copie(v)
	end
	return result
end

local function verifierFormat(value, chemin)
	if type(value) ~= "table" then
		return
	end
	local n = 0
	for _ in value do
		n += 1
	end
	for k, v in value do
		assert(
			type(k) == "string" or (type(k) == "number" and k >= 1 and k <= n),
			"clé refusée par un DataStore : " .. chemin .. " " .. tostring(k)
		)
		verifierFormat(v, chemin .. "." .. tostring(k))
	end
end

-- Magasin commun. `panne(genre, clé)` : "avant" (rien n'est écrit) ou "apres" (écrit, réponse perdue).
local function magasin()
	local m = { docs = {}, panne = nil }
	function m.get(key)
		if m.panne and m.panne("get", key) then
			return false, "panne"
		end
		return true, copie(m.docs[key])
	end
	function m.update(key, transform)
		local mode = m.panne and m.panne("update", key)
		if mode == "avant" then
			return false, "panne"
		end
		local value = transform(copie(m.docs[key]))
		if value ~= nil then
			verifierFormat(value, key)
			m.docs[key] = copie(value)
		end
		if mode == "apres" then
			return false, "réponse perdue"
		end
		return true, copie(value)
	end
	return m
end

local function univers()
	local fs = require("@lune/fs")
	local luau = require("@lune/luau")
	local roblox = require("@lune/roblox")
	local u = { now = 20816 * 86400 + 3600, store = magasin(), saved = {}, ids = 0 }

	function u.serveur()
		local s = { remotes = {}, players = {}, data = {}, pushes = {}, flushOk = true }
		local function signal()
			return { Connect = function() end }
		end
		local playersService = {
			PlayerRemoving = signal(),
			GetPlayerByUserId = function(_, id)
				return s.players[id]
			end,
			GetPlayers = function()
				local list = {}
				for _, player in s.players do
					table.insert(list, player)
				end
				return list
			end,
		}
		local rien = { pushInitial = function() end }
		local doublures = {
			["src/server/persistence/NomMagasin"] = function(nom)
				return nom
			end,
			["src/server/services/AuditLog"] = { record = function() end },
			["src/server/services/ProgressionService"] = rien,
			["src/server/services/ForgeService"] = rien,
			["src/server/services/CraftingService"] = rien,
			["src/server/services/ClassService"] = rien,
			["src/server/services/TradeGel"] = {
				frozenQuantity = function()
					return 0
				end,
				frozenEcus = function()
					return 0
				end,
			},
			["src/server/persistence/DataService"] = {
				get = function(player)
					return s.data[player.UserId]
				end,
				flush = function(player)
					local data = s.data[player.UserId]
					if data == nil or not s.flushOk then
						return false
					end
					u.saved[player.UserId] = copie(data)
					if s.pendantFlush then
						s.pendantFlush(player)
					end
					return true
				end,
			},
			["src/server/remotes/RemoteService"] = {
				on = function(name, f)
					s.remotes[name] = f
				end,
				push = function(player, name, payload)
					table.insert(s.pushes, { to = player.UserId, name = name, payload = payload })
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
			Players = playersService,
		}
		s.service = luau.load(fs.readFile("src/server/services/GuildeJoueursService.lua"), {
			debugName = "GuildeJoueursService",
			injectGlobals = true,
			environment = {
				game = {
					GetService = function(_, name)
						return services[name]
					end,
				},
				script = noeud("src/server/services/GuildeJoueursService"),
				require = function(target)
					return doublures[target.chemin] or require("../" .. target.chemin)
				end,
				task = { spawn = function() end, wait = function() end },
			},
		})()
		s.service.start({
			store = u.store,
			now = function()
				return u.now
			end,
			filter = function(text)
				return (string.gsub(text, "vilain", "######"))
			end,
			newId = function()
				u.ids += 1
				return "guilde" .. u.ids
			end,
		})

		-- Arrivée d'un joueur : son profil est la dernière sauvegarde. Place : Auréval, devant le coffre.
		function s.arrive(id)
			if u.saved[id] == nil then
				u.saved[id] = {
					level = 10,
					classId = "forgeron",
					ecus = 1000,
					materials = { iron = 20 },
					consumables = {},
					items = {},
					books = {},
					equipment = {},
					stats = {},
					townStorage = {},
					vip = { active = false, expiresAt = 0 },
				}
			end
			s.data[id] = copie(u.saved[id])
			local humanoid = { Health = 100 }
			local root = { Position = roblox.Vector3.new(-690, 120, -490) }
			local player = {
				UserId = id,
				Name = "j" .. id,
				DisplayName = "Joueur" .. id,
				racine = root,
				Character = {
					FindFirstChildOfClass = function()
						return humanoid
					end,
					FindFirstChild = function()
						return root
					end,
				},
			}
			s.players[id] = player
			return player
		end
		function s.part(player)
			s.players[player.UserId] = nil
			s.data[player.UserId] = nil
		end
		function s.appel(name, player, ...)
			return s.remotes["GuildeJoueurs" .. name](player, ...)
		end
		return s
	end
	return u
end

-- Deux joueurs dans la même guilde, le premier chef.
local function duo(s)
	local a, b = s.arrive(1), s.arrive(2)
	assert(s.appel("Fonder", a, "Les Lames").ok, "fondation refusée")
	assert(s.appel("Inviter", a, 2).ok, "invitation refusée")
	assert(s.appel("Repondre", b, "guilde1", true).ok, "adhésion refusée")
	return a, b
end

local function fer(u)
	local doc = u.store.docs["g/guilde1"]
	return doc.bank["item:material:iron"] or 0
end

-- Tout le fer du monde : sacs vivants (ou sauvegardés) et coffre.
local function total(u, s)
	local n = fer(u)
	for _, id in { 1, 2 } do
		local data = s.data[id] or u.saved[id]
		n += data.materials.iron or 0
	end
	return n
end

local function surGuilde(mode)
	local once = false
	return function(kind, key)
		if kind == "update" and key == "g/guilde1" and not once then
			once = true
			return mode
		end
		return nil
	end
end

return function()
	if not HORS_ROBLOX then
		return
	end

	describe("fonder, inviter, donner des rangs", function()
		it("parcours complet, vu par un autre serveur", function()
			local u = univers()
			local s = u.serveur()
			local a, b = duo(s)
			expect(s.appel("Membre", a, "promote", 2).ok).to.equal(true)
			expect(s.appel("Membre", a, "promote", 2).ok).to.equal(true)
			local vue = s.appel("Membre", a, "demote", 2).vue
			expect(vue.members[2].rank).to.equal("membre")
			expect(s.appel("Membre", b, "kick", 1).reason).to.equal("rang")
			expect(s.appel("Message", a, "Ce soir, la mine.").ok).to.equal(true)
			local s2 = u.serveur()
			local c = s2.arrive(2)
			local ailleurs = s2.appel("Etat", c).vue
			expect(ailleurs.name).to.equal("Les Lames")
			expect(ailleurs.motd).to.equal("Ce soir, la mine.")
			expect(ailleurs.rank).to.equal("membre")
		end)

		it("nom filtré, nom pris, une seule guilde par joueur", function()
			local u = univers()
			local s = u.serveur()
			local a = s.arrive(1)
			expect(s.appel("Fonder", a, "Les vilain").reason).to.equal("nom_filtre")
			expect(s.appel("Fonder", a, "Admin").reason).to.equal("nom_interdit")
			expect(s.appel("Fonder", a, "Les Lames").ok).to.equal(true)
			expect(s.appel("Fonder", a, "Autre").reason).to.equal("deja")
			local s2 = u.serveur()
			local b = s2.arrive(2)
			expect(s2.appel("Fonder", b, "les lamés").reason).to.equal("nom_pris")
			expect(s2.appel("Fonder", b, "Les Marteaux").ok).to.equal(true)
			expect(s.appel("Inviter", a, 1).reason).to.equal("absent")
			expect(s.appel("Repondre", a, "inconnue", true).reason).to.equal("invitation")
		end)

		it("exclure, dissoudre (coffre vide seulement) et libérer le nom", function()
			local u = univers()
			local s = u.serveur()
			local a, b = duo(s)
			expect(s.appel("Partir", a).reason).to.equal("chef")
			expect(s.appel("Membre", a, "kick", 2).ok).to.equal(true)
			expect(s.appel("Etat", b).vue.enGuilde).to.equal(false)
			expect(s.appel("Deposer", a, "material:iron", 5).ok).to.equal(true)
			expect(s.appel("Partir", a).reason).to.equal("coffre_non_vide")
			expect(s.appel("Retirer", a, "material:iron", 5).ok).to.equal(true)
			expect(s.appel("Partir", a).ok).to.equal(true)
			expect(s.appel("Fonder", b, "Les Lames").ok).to.equal(true)
		end)

		it("panne pendant la fondation : la réservation orpheline se libère", function()
			local u = univers()
			local s = u.serveur()
			local a = s.arrive(1)
			u.store.panne = surGuilde("avant")
			expect(s.appel("Fonder", a, "Les Lames").reason).to.equal("indisponible")
			u.store.panne = nil
			u.now += 61
			expect(s.appel("Fonder", a, "Les Lames").ok).to.equal(true)
		end)
	end)

	describe("coffre", function()
		it("dépôt, retrait, plafond du rang, ecus et équipement", function()
			local u = univers()
			local s = u.serveur()
			local a, b = duo(s)
			s.data[1].items.epee =
				{ kind = "weapon", defId = "x", rarity = "commun", itemLevel = 1 }
			expect(s.appel("Deposer", a, "item:epee", 1).ok).to.equal(true)
			expect(s.data[1].items.epee).to.equal(nil)
			expect(s.appel("Deposer", a, "ecus", 300).ok).to.equal(true)
			expect(s.appel("Deposer", a, "material:iron", 8).ok).to.equal(true)
			expect(s.appel("Retirer", b, "material:iron", 1).reason).to.equal("rang")
			expect(s.appel("Membre", a, "promote", 2).ok).to.equal(true)
			expect(s.appel("Retirer", b, "material:iron", 6).reason).to.equal("plafond")
			local vue = s.appel("Retirer", b, "material:iron", 5).vue
			expect(vue.leftItems).to.equal(0)
			expect(s.data[2].materials.iron).to.equal(25)
			local cle
			for _, ligne in vue.bank do
				if string.sub(ligne.key, 1, 5) == "item:" then
					cle = ligne.key
					expect(ligne.detail.defId).to.equal("x")
				end
			end
			expect(s.appel("Retirer", a, cle, 1).ok).to.equal(true)
			expect(s.data[1].items[string.sub(cle, 6)].defId).to.equal("x")
			expect(s.appel("Retirer", a, "ecus", 300).ok).to.equal(true)
			expect(s.data[1].ecus).to.equal(1000)
			expect(total(u, s)).to.equal(40)
		end)

		it("loin de la Tour : rien ne bouge", function()
			local u = univers()
			local s = u.serveur()
			local a = duo(s)
			local roblox = require("@lune/roblox")
			a.racine.Position = roblox.Vector3.new(9999, 0, 9999)
			expect(s.appel("Deposer", a, "material:iron", 1).reason).to.equal("loin")
			expect(s.data[1].materials.iron).to.equal(20)
		end)

		it("sauvegarde refusée : le dépôt revient au sac et ne part pas", function()
			local u = univers()
			local s = u.serveur()
			local a = duo(s)
			s.flushOk = false
			expect(s.appel("Deposer", a, "material:iron", 7).reason).to.equal("sauvegarde")
			expect(s.data[1].materials.iron).to.equal(20)
			expect(fer(u)).to.equal(0)
		end)

		for _, mode in { "avant", "apres" } do
			it("panne du magasin au milieu d'un dépôt (" .. mode .. " l'écriture)", function()
				local u = univers()
				local s = u.serveur()
				local a = duo(s)
				u.store.panne = surGuilde(mode)
				expect(s.appel("Deposer", a, "material:iron", 7).reason).to.equal("en_attente")
				expect(s.data[1].materials.iron).to.equal(13)
				u.store.panne = nil
				s.service.replayAll()
				s.service.replayAll()
				expect(fer(u)).to.equal(7)
				expect(total(u, s)).to.equal(40)
				expect(next(s.data[1].guildOutbox.ops)).to.equal(nil)
			end)

			it("serveur tombé, retrait repris ailleurs (" .. mode .. ")", function()
				local u = univers()
				local s = u.serveur()
				local a = duo(s)
				expect(s.appel("Deposer", a, "material:iron", 10).ok).to.equal(true)
				u.store.panne = surGuilde(mode)
				expect(s.appel("Retirer", a, "material:iron", 4).reason).to.equal("en_attente")
				u.store.panne = nil
				s.part(a)
				local s2 = u.serveur()
				local a2 = s2.arrive(1)
				s2.appel("Etat", a2)
				s2.appel("Etat", a2)
				expect(fer(u)).to.equal(6)
				expect(s2.data[1].materials.iron).to.equal(14)
			end)
		end

		it(
			"serveur tombé après la livraison, avant la sauvegarde : livré une seule fois",
			function()
				local u = univers()
				local s = u.serveur()
				local a = duo(s)
				expect(s.appel("Deposer", a, "material:iron", 10).ok).to.equal(true)
				expect(s.appel("Retirer", a, "material:iron", 4).ok).to.equal(true)
				-- La sauvegarde date d'avant l'envoi : l'intention y est encore.
				s.part(a)
				local s2 = u.serveur()
				local a2 = s2.arrive(1)
				expect(next(s2.data[1].guildOutbox.ops) ~= nil).to.equal(true)
				s2.appel("Etat", a2)
				expect(s2.data[1].materials.iron).to.equal(14)
				expect(fer(u)).to.equal(6)
			end
		)

		it("joueur parti pendant la sauvegarde : déposé à son retour, une fois", function()
			local u = univers()
			local s = u.serveur()
			local a = duo(s)
			s.pendantFlush = function(player)
				s.part(player)
			end
			s.appel("Deposer", a, "material:iron", 7)
			expect(fer(u)).to.equal(0)
			local s2 = u.serveur()
			local a2 = s2.arrive(1)
			s2.appel("Etat", a2)
			expect(fer(u)).to.equal(7)
			expect(s2.data[1].materials.iron).to.equal(13)
		end)

		it("exclu avant le renvoi d'un dépôt : le bien revient", function()
			local u = univers()
			local s = u.serveur()
			local a, b = duo(s)
			u.store.panne = surGuilde("avant")
			s.appel("Deposer", b, "material:iron", 7)
			u.store.panne = nil
			expect(s.appel("Membre", a, "kick", 2).ok).to.equal(true)
			s.service.replayAll()
			expect(s.data[2].materials.iron).to.equal(20)
			expect(fer(u)).to.equal(0)
		end)

		it("deux serveurs retirent en même temps : un seul est servi", function()
			local u = univers()
			local s = u.serveur()
			local a, b = duo(s)
			expect(s.appel("Membre", a, "promote", 2).ok).to.equal(true)
			expect(s.appel("Membre", a, "promote", 2).ok).to.equal(true)
			expect(s.appel("Deposer", a, "material:iron", 5).ok).to.equal(true)
			s.part(b)
			local s2 = u.serveur()
			local b2 = s2.arrive(2)
			local autre
			-- Pendant que le premier serveur sauvegarde, le second prend tout.
			s.pendantFlush = function()
				s.pendantFlush = nil
				autre = s2.appel("Retirer", b2, "material:iron", 5)
			end
			local moi = s.appel("Retirer", a, "material:iron", 5)
			expect(autre.ok).to.equal(true)
			expect(moi.reason).to.equal("stock")
			expect(s.data[1].materials.iron).to.equal(15)
			expect(s2.data[2].materials.iron).to.equal(25)
			expect(fer(u)).to.equal(0)
		end)

		it("une opération renvoyée en double ne compte qu'une fois", function()
			local Logic = require("../src/shared/logic/GuildeJoueurs")
			local Guild = require("../src/shared/logic/Guild")
			local Data = require("../src/shared/data/GuildeJoueursData")
			local _, guild = Guild.create("Les Lames", 1, 1000)
			local doc = Logic.encode(guild, nil)
			local data = { ecus = 100 }
			local op =
				Logic.begin(data, 1, { kind = "deposit", guild = "g", ecus = 40 }, Data, 1000)
			local apres = Logic.apply(doc, op, 1, Data, 1001)
			local rien, reponse = Logic.apply(apres, op, 1, Data, 1002)
			expect(rien).to.equal(nil)
			expect(reponse.ok).to.equal(true)
			expect(apres.bank.ecus).to.equal(40)
			-- Un plancher plus haut rend les vieux numéros sans effet.
			local suivant =
				Logic.begin(data, 1, { kind = "deposit", guild = "g", ecus = 10 }, Data, 1003)
			suivant.floor = suivant.seq
			apres = Logic.apply(apres, suivant, 1, Data, 1004)
			local _, vieux = Logic.apply(apres, op, 1, Data, 1005)
			expect(vieux.reason).to.equal("perime")
		end)
	end)

	-- La vraie page dans le Roblox simulé : rien ne se chevauche ni ne déborde, boutons au doigt.
	describe("page sur téléphone", function()
		local Controle = require("../tools/interface/controle")
		local Faux = require("../tools/interface/faux_roblox")
		local Scenes = require("../tools/interface/scenes")
		local long = "Morvane_la_Longue_Voix"
		local membre = {
			enGuilde = true,
			id = "g",
			name = "Les Lames du Nord-Est",
			level = 10,
			max = 95,
			motd = string.rep("Ce soir à la mine, apportez des pioches. ", 3),
			rank = "chef",
			rights = { invite = true, kick = true, promote = true, bank = true, motd = true },
			members = {
				{ userId = 1, name = long, rank = "chef", online = true, me = true },
				{ userId = 2, name = long, rank = "officier", online = true, me = false },
			},
			invitable = { { userId = 3, name = long } },
			chest = true,
			bankEcus = 1000000,
			bank = { { key = "material:iron", count = 999 } },
			bag = { { key = "item:abc", count = 1 } },
			ecus = 999999,
			leftEcus = 100000,
			leftItems = 50,
			pending = 1,
		}
		local dehors = {
			enGuilde = false,
			invites = { { guild = "g", name = "Les Lames du Nord-Est", from = long } },
		}
		local function fautes(ecran, langue, vue, toucher)
			local w = Scenes.ouvre(ecran, langue)
			w.reponses.GuildeJoueursEtat = { ok = true, vue = vue }
			w.fait(function()
				local page = w.module("src/client/ui/pages/GuildeJoueursPage.lua")
				local gui = w.env.Instance.new("ScreenGui")
				gui.Parent = w.playerGui
				w.pages.register(gui, page.id, page.titleKey, page.build)
				page.start()
				w.pages.open(page.id)
			end)
			w.avance(1)
			local scene = { name = "guilde_joueurs", fenetre = true, page = "guildeJoueurs" }
			local found = {}
			local function relever(nom)
				for _, line in Controle.fautes(w, scene, Faux) do
					table.insert(found, nom .. " : " .. line)
				end
			end
			relever("depart")
			local boutons = 0
			for _, label in toucher or {} do
				local cible
				for _, item in w.playerGui:GetDescendants() do
					if item:IsA("TextButton") and item.Text == label then
						cible = item
					end
				end
				assert(cible, "bouton absent : " .. label)
				boutons += 1
				w.fait(function()
					cible.Activated:Fire()
				end)
				w.avance(1)
				relever(label)
			end
			for _, list in { w.errors, w.avertissements } do
				for _, message in list do
					table.insert(found, string.sub(message, 1, 300))
				end
			end
			return table.concat(found, "\n"), boutons
		end
		local ecran = Scenes.ecrans[1]
		for _, candidat in Scenes.ecrans do
			if candidat.name == "640x360" then
				ecran = candidat
			end
		end
		it("sans guilde, en français et en anglais", function()
			expect((fautes(ecran, "fr", dehors))).to.equal("")
			expect((fautes(ecran, "en", dehors))).to.equal("")
		end)
		it("membres, coffre et message, sans faute à 640x360", function()
			local found, n = fautes(ecran, "fr", membre, { "Coffre", "Guilde", "Membres" })
			expect(found).to.equal("")
			expect(n).to.equal(3)
		end)
	end)
end
