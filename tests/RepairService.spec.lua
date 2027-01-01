--!nocheck
-- Le vrai RepairService, joué sous Lune avec des doublures : abus (double envoi, objet porté ou d'histoire,
-- nom répété, prix changé après la demande). Ne tourne pas dans Studio.
local HORS_ROBLOX = game == nil

local function charger()
	local fs = require("@lune/fs")
	local luau = require("@lune/luau")
	local DataSchema = require("../src/shared/logic/DataSchema")
	local PlayerDefaults = require("../src/shared/data/PlayerDefaults")
	local schema = DataSchema.new(PlayerDefaults)
	local monde = { remotes = {}, pousses = {}, data = {}, joueurs = {}, pres = true, filtre = nil }
	local doublures = {
		["src/server/services/AuditLog"] = { record = function() end },
		["src/server/remotes/RemoteService"] = {
			on = function(nom, f)
				monde.remotes[nom] = f
			end,
			push = function(joueur, nom, charge)
				table.insert(monde.pousses, { joueur = joueur.UserId, nom = nom, charge = charge })
			end,
		},
		["src/server/services/ForgeService"] = {
			nearestForge = function()
				return if monde.pres then {} else nil
			end,
			pushInitial = function() end,
		},
		["src/server/services/ProgressionService"] = { pushInitial = function() end },
		["src/server/services/CraftingService"] = { pushInitial = function() end },
		["src/server/persistence/DataService"] = {
			get = function(joueur)
				return monde.data[joueur.UserId]
			end,
		},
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
	local signal = { Connect = function() end }
	local services = {
		ReplicatedStorage = {
			WaitForChild = function()
				return noeud("src/shared")
			end,
		},
		Players = {
			PlayerRemoving = signal,
			GetPlayerByUserId = function(_, id)
				return monde.joueurs[id]
			end,
		},
		CollectionService = {
			GetTagged = function()
				return {}
			end,
		},
		TextService = {
			FilterStringAsync = function(_, texte)
				return {
					GetNonChatStringForBroadcastAsync = function()
						return monde.filtre or texte
					end,
				}
			end,
		},
	}
	local source = fs.readFile("src/server/services/RepairService.lua")
	local service = luau.load(source, {
		debugName = "RepairService",
		injectGlobals = true,
		environment = {
			game = {
				GetService = function(_, nom)
					return services[nom]
				end,
			},
			script = noeud("src/server/services/RepairService"),
			require = function(cible)
				return doublures[cible.chemin] or require("../" .. cible.chemin)
			end,
			Random = {
				new = function()
					return {
						NextNumber = function()
							return monde.tirage or 0
						end,
					}
				end,
			},
		},
	})()

	function monde.arrive(id, items)
		local position = setmetatable({}, {
			__sub = function()
				return { Magnitude = 0 }
			end,
		})
		local racine = {
			Position = position,
			IsA = function()
				return true
			end,
		}
		local joueur = {
			UserId = id,
			DisplayName = "J" .. id,
			Character = {
				FindFirstChild = function()
					return racine
				end,
			},
		}
		local data = schema.default(1000)
		data.ecus, data.forgeLevel, data.items = 1000000, 40, items or {}
		data.materials.lingot_fer, data.materials.planche_cendre = 1000, 1000
		monde.joueurs[id], monde.data[id] = joueur, data
		return joueur, data
	end
	-- Démarrage sans dépendance injectée : ce que fait init.server.
	service.start()
	return monde
end

local function objet(extra)
	local it =
		{ defId = "epees_001", itemLevel = 30, rarity = "commun", power = 30, damaged = false }
	for key, value in extra or {} do
		it[key] = value
	end
	return it
end

return function()
	if not HORS_ROBLOX then
		return
	end
	describe("RepairService", function()
		it("trouve la forge comme ForgeService (enclume de la carte comprise)", function()
			local monde = charger()
			local joueur = monde.arrive(1, { a = objet() })
			expect(monde.remotes.AtelierQuote(joueur, "a").ok).to.equal(true)
			monde.pres = false
			expect(monde.remotes.AtelierQuote(joueur, "a").reason).to.equal("too_far")
		end)

		it("un double envoi d'amélioration ne lance pas le pari suivant", function()
			local monde = charger()
			local joueur, data = monde.arrive(1, { a = objet({ upgrade = 4, smithName = "K" }) })
			monde.tirage = 0.999
			expect(monde.remotes.AtelierUpgrade(joueur, "a", 5).success).to.equal(true)
			local ecus = data.ecus
			expect(monde.remotes.AtelierUpgrade(joueur, "a", 5).reason).to.equal("changed")
			expect(data.items.a.damaged).to.equal(false)
			expect(data.ecus).to.equal(ecus)
		end)

		it("un objet porté ou d'histoire ne se fond pas, et le devis le dit", function()
			local monde = charger()
			local joueur, data =
				monde.arrive(1, { a = objet(), b = objet({ storyItem = true }), c = objet() })
			data.equippedWeaponId = "a"
			data.equipment = { casque = "c" }
			for id, raison in { a = "equipped", b = "story_item", c = "equipped" } do
				local devis = monde.remotes.AtelierQuote(joueur, id)
				expect(devis.melt).to.equal(nil)
				expect(devis.meltReason).to.equal(raison)
				expect(monde.remotes.AtelierMelt(joueur, id).reason).to.equal(raison)
				expect(data.items[id]).to.be.ok()
			end
		end)

		it("une fonte envoyée deux fois ne rend les matériaux qu'une fois", function()
			local monde = charger()
			local joueur, data = monde.arrive(1, { a = objet() })
			expect(monde.remotes.AtelierMelt(joueur, "a").ok).to.equal(true)
			local fer = data.materials.lingot_fer
			expect(monde.remotes.AtelierMelt(joueur, "a").reason).to.equal("unknown_item")
			expect(data.materials.lingot_fer).to.equal(fer)
		end)

		it("renommer en boucle n'efface pas les souvenirs de l'objet", function()
			local monde = charger()
			local historique = { "forge|1|K|" }
			for jour = 2, 11 do
				table.insert(historique, "boss|" .. jour .. "|mere|3")
			end
			local joueur, data = monde.arrive(1, { a = objet({ history = historique }) })
			for i = 1, 20 do
				expect(monde.remotes.AtelierName(joueur, "a", "Lueur " .. i).ok).to.equal(true)
			end
			expect(monde.remotes.AtelierName(joueur, "a", "Lueur 20").ok).to.equal(true)
			local boss = 0
			for _, ligne in data.items.a.history do
				if string.sub(ligne, 1, 4) == "boss" then
					boss += 1
				end
			end
			expect(boss).to.equal(10)
			expect(data.items.a.givenName).to.equal("Lueur 20")
		end)

		it("l'artisan ne fait pas payer plus que le prix annoncé, ni deux fois", function()
			local monde = charger()
			local client, data = monde.arrive(1, { a = objet({ durability = 95 }) })
			local artisan = monde.arrive(2)
			local devis = monde.remotes.AtelierQuote(client, "a")
			local annonce = monde.remotes.AtelierAsk(client, 2, "a")
			expect(annonce.price).to.equal(devis.repairArtisan.price)
			data.items.a.durability = 10
			local ecus = data.ecus
			expect(monde.remotes.AtelierAccept(artisan, 1).reason).to.equal("price_changed")
			expect(data.ecus).to.equal(ecus)
			monde.remotes.AtelierAsk(client, 2, "a")
			expect(monde.remotes.AtelierAccept(artisan, 1).ok).to.equal(true)
			expect(monde.remotes.AtelierAccept(artisan, 1).reason).to.equal("no_request")
		end)
	end)
end
