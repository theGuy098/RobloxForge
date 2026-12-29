--!nocheck
-- La chaîne des monstres du Val d'Aube avec les VRAIS ReperesMonstresService et MonsterModelService, sous Lune :
-- apparition là où le client regarde, activité envoyée aux modèles 3D, modèle publié, arrêt propre.
-- Le monde est factice (sol plat, InsertService simulé) : rien de cela ne remplace un essai dans Studio.
local HORS_ROBLOX = game == nil

local ESPECES = 8

local function charger(reglages)
	reglages = reglages or {}
	local fs = require("@lune/fs")
	local luau = require("@lune/luau")
	local roblox = require("@lune/roblox")
	local Faux = require("./support/FauxServeur")
	local monde = Faux.monde()
	local Vector3 = Faux.Vector3
	local workspace = monde.workspace
	workspace.Raycast = function(_, origine)
		return {
			Position = Vector3.new(origine.X, 73, origine.Z),
			Material = roblox.Enum.Material.Grass,
		}
	end
	workspace.GetPartBoundsInRadius = function()
		return {}
	end
	monde.create("Terrain").Parent = workspace

	local essai = { monde = monde, listes = {}, zones = 0, sources = 0, charges = {} }
	local horloge = 1000
	local fils = {}
	local tache = {
		spawn = function(f)
			local fil = coroutine.create(f)
			assert(coroutine.resume(fil))
			table.insert(fils, fil)
		end,
		wait = function()
			coroutine.yield()
		end,
		delay = function() end, -- les rappels différés ne servent à aucun de ces essais
	}
	-- Un tour de chaque boucle, cinq secondes plus tard.
	function essai.tourne(fois)
		for _ = 1, fois or 1 do
			horloge += 5
			for _, fil in table.clone(fils) do
				if coroutine.status(fil) == "suspended" then
					assert(coroutine.resume(fil))
				end
			end
		end
	end

	local repliquee = monde.create("ReplicatedStorage")
	local serveur = monde.create("ServerStorage")
	essai.repliquee = repliquee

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
	repliquee.WaitForChild = function()
		return noeud("src/shared")
	end

	-- Chaque asset contient les nœuds des 8 espèces : peu importe lequel est demandé.
	local Data = require("../src/shared/data/ReperesMonstresData")
	local InsertService = {
		LoadAsset = function(_, numero)
			essai.charges[numero] = true
			local conteneur, modele = monde.create("Model"), monde.create("Model")
			modele.Parent = conteneur
			for _, id in Data.regions.val_d_aube.especes do
				local monstre = monde.create("Model")
				monstre.Name = "Monstre_" .. id
				local piece = monde.create("MeshPart")
				piece.Parent = monstre
				monstre.Parent = modele
			end
			return conteneur
		end,
	}
	local services = {
		Players = {
			GetPlayers = function()
				return table.clone(monde.players)
			end,
			GetPlayerByUserId = function() end,
		},
		ReplicatedStorage = repliquee,
		ServerStorage = serveur,
		Workspace = workspace,
		InsertService = InsertService,
	}

	local rien = function() end
	local doublures = {
		["src/server/services/AuditLog"] = { record = rien },
		["src/server/services/CombatService"] = {
			registerFoes = function(f)
				essai.sources += 1
				essai.cibles = f
			end,
		},
		["src/server/services/GameEvents"] = { emit = rien },
		["src/server/services/LootService"] = { monsterDrop = rien, bossDrop = rien },
		["src/server/services/MonsterService"] = {
			addSafeZone = function()
				essai.zones += 1
			end,
			newBody = function()
				return { effects = {}, boss = false }
			end,
			register = function(liste)
				essai.listes[liste] = true
				essai.liste = liste
			end,
			reset = rien,
			isEngaged = function()
				return false
			end,
		},
		["src/server/services/ProgressionService"] = {
			referenceDamage = function()
				return 100
			end,
		},
		-- Les fichiers de ces modèles sont de la première génération : ils ne se chargent que dans l'ancien monde.
		["src/shared/data/ServerConfig"] = {
			profile = reglages.profil or "ancien",
			features = { monsterModels = reglages.modeles ~= false },
		},
	}

	local env
	local charges = {}
	local function demander(cible)
		local chemin = cible.chemin
		if doublures[chemin] then
			return doublures[chemin]
		elseif string.sub(chemin, 1, 11) == "src/shared/" then
			return require("../" .. chemin)
		end
		if charges[chemin] == nil then
			local propre = setmetatable(
				{ script = noeud(chemin), require = demander },
				{ __index = env }
			)
			charges[chemin] = luau.load(fs.readFile(chemin .. ".lua"), {
				debugName = chemin,
				environment = propre,
				injectGlobals = false,
			})()
		end
		return charges[chemin]
	end
	local params = {
		new = function()
			return {}
		end,
	}
	env = setmetatable({
		game = {
			GetService = function(_, nom)
				return services[nom] or error("service absent : " .. nom)
			end,
		},
		task = tache,
		os = {
			clock = function()
				return horloge
			end,
		},
		Instance = { new = monde.create },
		Vector3 = Vector3,
		CFrame = Faux.CFrame,
		Color3 = roblox.Color3,
		Enum = roblox.Enum,
		RaycastParams = params,
		OverlapParams = params,
		Random = {
			new = function()
				return {
					NextNumber = function()
						return 0.5
					end,
				}
			end,
		},
		warn = rien,
	}, { __index = getfenv() })

	essai.modeles = demander(noeud("src/server/services/MonsterModelService"))
	essai.service = demander(noeud("src/server/services/ReperesMonstresService"))

	function essai.pres(monstre)
		local joueur = monde.create("Player")
		local corps = monde.create("Model")
		local racine = monde.create("Part")
		racine.Name = "HumanoidRootPart"
		racine.Position = monstre.part.Position
		racine.Parent = corps
		joueur.Character = corps
		table.insert(monde.players, joueur)
	end
	function essai.presents()
		local dossier = workspace:FindFirstChild("Greybox")
		return if dossier then #dossier:GetChildren() else 0
	end
	return essai
end

return function()
	if not HORS_ROBLOX then
		return
	end
	describe("Monstres du Val d'Aube : la chaîne serveur", function()
		it("pose les 8 espèces là où le client les cherche (Workspace.Greybox)", function()
			local essai = charger()
			essai.service.start()
			local especes, nombre = {}, 0
			for _, monstre in essai.liste do
				if not especes[monstre.vfxId] then
					especes[monstre.vfxId] = true
					nombre += 1
				end
			end
			expect(nombre).to.equal(ESPECES)
			expect(essai.presents()).to.equal(#essai.liste)
		end)

		it("ne charge aucun modèle tant qu'aucun joueur n'est près d'un monstre", function()
			local essai = charger()
			essai.modeles.start()
			essai.service.start()
			essai.tourne(3)
			expect(next(essai.charges)).to.equal(nil)
		end)

		it("charge puis publie le modèle de l'espèce dont un joueur s'approche", function()
			local essai = charger()
			essai.modeles.start()
			essai.service.start()
			local monstre = essai.liste[1]
			essai.pres(monstre)
			essai.tourne(4)
			expect(next(essai.charges) ~= nil).to.equal(true)
			local dossier = essai.repliquee:FindFirstChild("MonsterModels")
			expect(dossier ~= nil).to.equal(true)
			local publie = dossier:FindFirstChild(monstre.vfxId)
			expect(publie ~= nil).to.equal(true)
			expect(publie:IsA("Model")).to.equal(true)
		end)

		it("ne charge rien pour une espèce qui a déjà son modèle dans la place", function()
			local essai = charger()
			local gabarits = essai.monde.create("Folder")
			gabarits.Name = "MonsterVisuals"
			gabarits.Parent = essai.repliquee
			local Data = require("../src/shared/data/ReperesMonstresData")
			for _, id in Data.regions.val_d_aube.especes do
				local gabarit = essai.monde.create("Model")
				gabarit.Name = id
				gabarit.Parent = gabarits
			end
			essai.modeles.start()
			essai.service.start()
			essai.pres(essai.liste[1])
			essai.tourne(4)
			expect(next(essai.charges)).to.equal(nil)
		end)

		it("ne charge rien avec le drapeau monsterModels éteint", function()
			local essai = charger({ modeles = false })
			essai.modeles.start()
			essai.service.start()
			essai.pres(essai.liste[1])
			essai.tourne(4)
			expect(next(essai.charges)).to.equal(nil)
		end)

		it("hors de l'ancien monde, ne charge ni ne publie aucun fichier", function()
			local essai = charger({ profil = "tranche" })
			essai.modeles.start()
			essai.service.start()
			essai.pres(essai.liste[1])
			essai.tourne(4)
			expect(next(essai.charges)).to.equal(nil)
			expect(essai.modeles.publier(essai.liste[1].vfxId)).to.equal(false)
			expect(essai.repliquee:FindFirstChild("MonsterModels")).to.equal(nil)
		end)

		it("à l'arrêt, retire ses monstres et ses traces", function()
			local essai = charger()
			essai.service.start()
			local liste = essai.liste
			local premier = liste[1]
			essai.service.stop()
			expect(#liste).to.equal(0)
			expect(essai.presents()).to.equal(0)
			expect(premier.health).to.equal(0)
			expect(#essai.cibles()).to.equal(0)
			expect(essai.monde.workspace:FindFirstChild("TracesMonstres")).to.equal(nil)
		end)

		it("se relance sans rien doubler", function()
			local essai = charger()
			essai.service.start()
			local nombre, zones = #essai.liste, essai.zones
			essai.service.stop()
			essai.service.start()
			essai.tourne(1)
			expect(#essai.liste).to.equal(nombre)
			expect(essai.presents()).to.equal(nombre)
			expect(essai.zones).to.equal(zones)
			expect(essai.sources).to.equal(1)
		end)
	end)
end
