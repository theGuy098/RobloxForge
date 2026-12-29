--!nocheck
-- Le vrai MentorService, joué sous Lune avec des doublures : accord des deux, distance, technique unique.
-- Ne tourne pas dans Studio.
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
		["src/server/services/ForgeFeux"] = {
			feux = { { id = "seve", fr = "Sève", en = "Sap" } },
		},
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
	}
	local source = fs.readFile("src/server/services/MentorService.lua")
	local service = luau.load(source, {
		debugName = "MentorService",
		injectGlobals = true,
		environment = {
			game = {
				GetService = function(_, nom)
					return services[nom]
				end,
			},
			script = noeud("src/server/services/MentorService"),
			require = function(cible)
				return doublures[cible.chemin] or require("../" .. cible.chemin)
			end,
		},
	})()

	function monde.arrive(id, forgeLevel)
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
		data.forgeLevel = forgeLevel
		monde.joueurs[id], monde.data[id] = joueur, data
		return joueur, data
	end
	-- Démarrage sans dépendance injectée : ce que fait init.server.
	service.start()
	return monde
end

return function()
	if not HORS_ROBLOX then
		return
	end
	describe("MentorService", function()
		it("il faut l'accord de l'apprenti, puis une seule transmission", function()
			local monde = charger()
			local maitre, donneesMaitre = monde.arrive(1, 60)
			local apprenti, donneesApprenti = monde.arrive(2, 5)
			donneesMaitre.mentor.techniques = { "feu_seve" }
			expect(monde.remotes.MentorAccept(apprenti, 1).reason).to.equal("no_offer")
			expect(monde.remotes.MentorOffer(maitre, 2).ok).to.equal(true)
			expect(donneesApprenti.mentor.master).to.equal(0)
			expect(monde.remotes.MentorAccept(apprenti, 1).ok).to.equal(true)
			expect(monde.remotes.MentorAccept(apprenti, 1).reason).to.equal("no_offer")
			local vue = monde.remotes.MentorState(maitre)
			expect(vue.apprentices[1].teachable[1].fr).to.equal("Sève")
			expect(monde.remotes.MentorTeach(apprenti, 1, "feu_seve").reason).to.equal("not_bound")
			expect(monde.remotes.MentorTeach(maitre, 2, "feu_seve").ok).to.equal(true)
			expect(monde.remotes.MentorTeach(maitre, 2, "feu_seve").reason).to.equal(
				"already_taught"
			)
		end)

		it("chacun peut rompre, même si l'autre est parti", function()
			local monde = charger()
			local maitre, donneesMaitre = monde.arrive(1, 60)
			local apprenti, donneesApprenti = monde.arrive(2, 5)
			monde.remotes.MentorOffer(maitre, 2)
			monde.remotes.MentorAccept(apprenti, 1)
			monde.joueurs[2] = nil
			expect(monde.remotes.MentorTeach(maitre, 2, "feu_seve").reason).to.equal("away")
			expect(monde.remotes.MentorEnd(maitre, 2).ok).to.equal(true)
			expect(#donneesMaitre.mentor.apprentices).to.equal(0)
			monde.joueurs[2] = apprenti
			monde.remotes.MentorState(apprenti)
			expect(donneesApprenti.mentor.master).to.equal(0)
		end)
	end)
end
