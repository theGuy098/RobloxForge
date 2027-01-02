--!strict
-- Petits lieux le long des routes (drapeau `lieuxVivants`, éteint : `start` ne fait rien). Lit les repères posés par
-- tools/carte/lieux.py (Workspace.Carte.Lieux.<groupe>.Reperes : Raison, Genre, Ancre, Objet) et réveille l'existant :
-- feu = repos (DeathService) et cuisine (RepasService), coffre = ChestService, récolte = GatherService,
-- vue = LieuxVivantsController, habitant = NpcService. Un lieu dont l'objet n'est pas posé reste muet.
-- Les trouvailles (`lieu_trouvailles_*`) restent au carnet de découvertes.
-- Branchement : docs/reprise/branchement/lieux_vivants.md.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ChestData = require(Shared.data.ChestData)
local ContinentData = require(Shared.data.ContinentData)
local CuisineData = require(Shared.data.CuisineData)
local GatherData = require(Shared.data.GatherData)
local NpcData = require(Shared.data.NpcData)
local NpcLines = require(Shared.data.NpcLines)
local ServerConfig = require(Shared.data.ServerConfig)
local Textes = require(Shared.data.textes.Lieux)
local LieuxVivants = require(Shared.logic.LieuxVivants)
local NpcRoster = require(Shared.logic.NpcRoster)
local AuditLog = require(script.Parent.AuditLog)
local ChestService = require(script.Parent.ChestService)
local DataService = require(script.Parent.Parent.persistence.DataService)
local DeathService = require(script.Parent.DeathService)
local DestinyService = require(script.Parent.DestinyService)
local GameEvents = require(script.Parent.GameEvents)
local GatherService = require(script.Parent.GatherService)
local LootService = require(script.Parent.LootService)
local NpcService = require(script.Parent.NpcService)
local RemoteService = require(script.Parent.Parent.remotes.RemoteService)

local LieuxVivantsService = {}

local ATTENTE_CARTE = 30
local PORTEE = 12
local ETAT_COFFRES = 300 -- studs : à cette distance d'un coffre, le joueur reçoit ses coffres déjà ouverts

type Lieu = {
	id: string,
	genre: string,
	raison: string,
	ancre: Instance,
	objet: string,
	sol: Vector3,
}

local random = Random.new()
local started = false
local dossier: Folder? = nil
local coffres: { Vector3 } = {}

local function rng(): number
	return random:NextNumber()
end

-- Lieux posés et utilisables : le repère, et l'objet qui porte sa raison.
local function lieux(carte: Instance): { Lieu }
	local out: { Lieu } = {}
	local racine = carte:FindFirstChild("Lieux")
	if racine == nil then
		return out
	end
	for _, groupe in racine:GetChildren() do
		local reperes = groupe:FindFirstChild("Reperes")
		if reperes == nil or string.find(groupe.Name, "lieu_trouvailles_", 1, true) ~= nil then
			continue
		end
		for _, repere in reperes:GetChildren() do
			local ancre = repere:GetAttribute("Ancre")
			local raison = repere:GetAttribute("Raison")
			local objet = if type(ancre) == "string"
				then groupe:FindFirstChild(ancre, true)
				else nil
			if objet == nil or type(raison) ~= "string" or not repere:IsA("BasePart") then
				continue
			end
			table.insert(out, {
				id = repere.Name,
				genre = tostring(repere:GetAttribute("Genre")),
				raison = raison,
				ancre = objet,
				objet = tostring(repere:GetAttribute("Objet")),
				-- Le repère est posé 2 studs au-dessus du sol.
				sol = repere.Position - Vector3.new(0, 2, 0),
			})
		end
	end
	return out
end

local function positionDe(objet: Instance, defaut: Vector3): CFrame
	return if objet:IsA("PVInstance") then objet:GetPivot() else CFrame.new(defaut)
end

local function repere(nom: string, position: Vector3): Part
	local part = Instance.new("Part")
	part.Name = nom
	part.Size = Vector3.new(2, 1, 2)
	part.Position = position
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.Transparency = 1
	part.Parent = dossier
	return part
end

local function invite(part: BasePart, action: string, objet: string): ProximityPrompt
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = action
	prompt.ObjectText = objet
	prompt.MaxActivationDistance = PORTEE
	prompt.RequiresLineOfSight = false
	prompt.HoldDuration = 0.4
	prompt.Parent = part
	return prompt
end

local function proche(player: Player, position: Vector3): boolean
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	return root ~= nil and (root.Position - position).Magnitude <= PORTEE + 8
end

local function feu(lieu: Lieu)
	local part = repere(lieu.id, positionDe(lieu.ancre, lieu.sol).Position + Vector3.new(0, 2, 0))
	CollectionService:AddTag(part, DeathService.FIRE_TAG)
	-- La cuisine seulement sur un vrai foyer, et seulement quand elle tourne.
	if (ServerConfig.features :: any).cuisine == true and lieu.objet == "foyer_marmite" then
		part:SetAttribute("StationId", lieu.id)
		part:SetAttribute("Village", false)
		CollectionService:AddTag(part, CuisineData.fireTag)
	end
end

local function coffre(lieu: Lieu)
	local cadre = positionDe(lieu.ancre, lieu.sol)
	-- Le coffre de décor laisse sa place au coffre qui s'ouvre (en jeu seulement : la carte enregistrée ne change pas).
	for _, item in lieu.ancre:GetDescendants() do
		if item:IsA("BasePart") then
			item.Transparency = 1
			item.CanCollide = false
			item.CanQuery = false
		end
	end
	local _, yaw = cadre:ToOrientation()
	local id = "lieu:" .. lieu.id
	local region = LieuxVivants.region(lieu.sol.X, lieu.sol.Z)
	ChestService.place(id, "commun", cadre.Position, yaw, dossier :: Folder, function(model, player)
		local data = DataService.get(player)
		local base = model.PrimaryPart
		if data == nil or base == nil or not proche(player, base.Position) then
			return
		end
		local butin, readyAt = LieuxVivants.ouvrir(data, lieu.id, region, os.time(), rng)
		if butin ~= nil then
			LootService.apply(player, "coffre", butin)
			DestinyService.action(player, "chest")
			AuditLog.record("chest_open", { userId = player.UserId, chest = id, rarity = "commun" })
			pcall(GameEvents.emit, player, "chestOpened", { target = id })
		end
		RemoteService.push(player, "ChestOpened", { id = id, readyAt = readyAt })
	end)
	table.insert(coffres, cadre.Position)
end

local function recolte(lieu: Lieu)
	local sorte = (LieuxVivants.SORTES :: any)[lieu.genre]
	local region = LieuxVivants.region(lieu.sol.X, lieu.sol.Z)
	if sorte == nil or not LieuxVivants.recoltable(sorte, region) then
		return
	end
	local part = repere(lieu.id, positionDe(lieu.ancre, lieu.sol).Position + Vector3.new(0, 2, 0))
	local prompt = invite(part, Textes.fr.lv_recolter, (Textes.fr :: any)["lv_recolte_" .. sorte])
	prompt.Triggered:Connect(function(player: Player)
		if not prompt.Enabled or not proche(player, part.Position) then
			return
		end
		if DataService.get(player) ~= nil and GatherService.give(player, sorte, region) then
			prompt.Enabled = false
			task.delay(GatherData.kinds[sorte].respawn, function()
				prompt.Enabled = true
			end)
		end
	end)
end

local function vue(lieu: Lieu)
	local part = repere(lieu.id, lieu.sol + Vector3.new(0, 2, 0))
	part:SetAttribute("LieuVue", true)
	local prompt = invite(part, Textes.fr.lv_regarder, Textes.fr.lv_vue)
	prompt.Triggered:Connect(function(player: Player)
		local data = DataService.get(player)
		if data == nil or not proche(player, part.Position) then
			return
		end
		if LieuxVivants.noter(data, "vue", lieu.id, os.time()) then
			DestinyService.action(player, "discover")
			RemoteService.push(player, "NpcNotice", { text = Textes.fr.lv_vue_neuve })
		end
	end)
end

-- Un voyageur par lieu, avec trois répliques à la suite. Les textes sont traduits chez le client par `textKey`.
local function voyageurs(liste: { Lieu })
	local places, gens = {}, {}
	for _, lieu in liste do
		local id = "voyageur_" .. lieu.id
		local dits = LieuxVivants.repliques(lieu.id)
		local female = dits[1] % 2 == 0
		local function noeud(rang: number): any
			local cle = "lv_dit_" .. dits[rang]
			return {
				text = (Textes.fr :: any)[cle],
				textKey = cle,
				choices = if rang < #dits
					then { { label = "…", next = "dit" .. (rang + 1) } }
					else {},
			}
		end
		-- La hauteur d'un habitant est celle de son lieu, plus le décalage du continent.
		table.insert(places, {
			id = id,
			name = Textes.fr.lv_bord,
			x = 0,
			y = lieu.sol.Y - ContinentData.groundOffset,
			z = 0,
		})
		table.insert(gens, {
			id = id,
			place = id,
			role = "habitant",
			name = if female then Textes.fr.lv_voyageuse else Textes.fr.lv_voyageur,
			authored = true,
			female = female,
			x = lieu.sol.X,
			z = lieu.sol.Z,
			faceX = lieu.sol.X,
			faceZ = lieu.sol.Z + 1,
			look = NpcRoster.look(NpcLines, id, NpcData.outfits.habitant),
			dialogue = { start = noeud(1), dit2 = noeud(2), dit3 = noeud(3) },
		})
	end
	NpcService.addPeople(places, gens :: any)
end

-- À appeler avant que NpcService ne fasse apparaître ses habitants (donc avant NpcValDAubeService).
function LieuxVivantsService.start()
	if started or (ServerConfig.features :: any).lieuxVivants ~= true then
		return
	end
	started = true
	local carte = Workspace:FindFirstChild("Carte")
		or Workspace:WaitForChild("Carte", ATTENTE_CARTE)
	if carte == nil then
		return
	end
	local made = Instance.new("Folder")
	made.Name = "LieuxVivants"
	made.Parent = Workspace
	dossier = made
	local gens: { Lieu } = {}
	local actions: { [string]: (Lieu) -> () } =
		{ feu = feu, coffre = coffre, [LieuxVivants.RAISON_RECOLTE] = recolte, vue = vue }
	for _, lieu in lieux(carte) do
		if lieu.raison == "habitant" then
			table.insert(gens, lieu)
		elseif actions[lieu.raison] ~= nil then
			actions[lieu.raison](lieu)
		end
	end
	if #gens > 0 then
		voyageurs(gens)
		-- Sans les habitants du Val, personne d'autre ne les ferait apparaître ; avec eux, c'est leur service.
		if (ServerConfig.features :: any).habitantsVal ~= true then
			task.defer(NpcService.spawnWorld)
		end
	end
	if #coffres == 0 then
		return
	end
	-- Chaque joueur reçoit une fois la liste de ses coffres ouverts, en arrivant près d'un coffre.
	local informes: { [Player]: boolean } = setmetatable({}, { __mode = "k" }) :: any
	task.spawn(function()
		while true do
			task.wait(ChestData.loadRadius / 200)
			for _, player in Players:GetPlayers() do
				local character = player.Character
				if informes[player] or character == nil then
					continue
				end
				local at = character:GetPivot().Position
				for _, position in coffres do
					if (position - at).Magnitude < ETAT_COFFRES then
						informes[player] = true
						ChestService.pushInitial(player)
						break
					end
				end
			end
		end
	end)
end

return LieuxVivantsService
