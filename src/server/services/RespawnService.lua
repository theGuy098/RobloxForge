--!strict
-- Point de réapparition : la dernière ville ou le dernier relais visité, mémorisé dans le profil (`lastPlace`),
-- valable après une reconnexion. Un joueur neuf réapparaît à l'Anse-aux-Mouettes (RespawnPoint).
-- Roblox ramène le personnage mort à `Player.RespawnLocation` : ce service y pose, pour chaque ville, un
-- SpawnLocation invisible placé sur un sol vérifié (SafeTeleport), puis le met à jour à chaque nouvelle ville.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local RespawnPoint = require(Shared.logic.RespawnPoint)
local WorldPlaces = require(Shared.logic.WorldPlaces)
local AuditLog = require(script.Parent.AuditLog)
local PlayerService = require(script.Parent.PlayerService)
local SafeTeleport = require(script.Parent.SafeTeleport)
local DataService = require(script.Parent.Parent.persistence.DataService)

-- Nom du dossier des points de réapparition (SafeTeleport l'écarte de ses rayons).
local FOLDER_NAME = "RespawnPoints"
-- Période de la surveillance de la ville courante (secondes).
local CHECK_INTERVAL = 2
-- Taille du SpawnLocation invisible (studs) : assez large pour ne pas empiler les joueurs.
local SPAWN_SIZE = Vector3.new(6, 1, 6)
-- Un joueur qui revient est amené à sa dernière ville s'il en est plus loin que cela (studs).
local ARRIVAL_DISTANCE = 60
-- Après un échec de pose d'un point (terrain pas prêt), nouvel essai au plus tôt après (secondes).
local RETRY_SECONDS = 10

local RespawnService = {}

local running = false
local folder: Folder? = nil
local anchors: { [string]: SpawnLocation? } = {}
local retryAt: { [string]: number } = {}

local function currentPlaces(): { RespawnPoint.Place }
	local world = Workspace:FindFirstChild("World")
	return WorldPlaces.cities(WorldPlaces.isContinent(world)) :: any
end

local function pointsFolder(): Folder
	if folder ~= nil and folder.Parent ~= nil then
		return folder
	end
	local created = Instance.new("Folder")
	created.Name = FOLDER_NAME
	created.Parent = Workspace
	folder = created
	return created
end

-- SpawnLocation d'une ville, posé sur un sol vérifié. Nil si aucun sol sûr n'existe (encore) autour d'elle.
local function anchorFor(place: RespawnPoint.Place): SpawnLocation?
	local existing: SpawnLocation? = anchors[place.id]
	if existing ~= nil and existing.Parent ~= nil then
		return existing
	end
	local waitUntil = retryAt[place.id]
	if waitUntil ~= nil and os.clock() < waitUntil then
		return nil
	end
	local feet, reason = SafeTeleport.find(place.x, place.z)
	if feet == nil then
		retryAt[place.id] = os.clock() + RETRY_SECONDS
		AuditLog.record("respawn_anchor_failed", { place = place.id, reason = reason }, "warn")
		return nil
	end
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "Respawn_" .. place.id
	spawn.Anchored = true
	spawn.CanCollide = false
	spawn.CanQuery = false
	spawn.CanTouch = false
	spawn.Transparency = 1
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Size = SPAWN_SIZE
	-- La face du dessus est au niveau du sol : le personnage arrive debout sur le terrain.
	spawn.Position = feet - Vector3.new(0, SPAWN_SIZE.Y / 2, 0)
	spawn.Parent = pointsFolder()
	anchors[place.id] = spawn
	return spawn
end

-- Point de réapparition du joueur : sa dernière ville, sinon l'Anse, sinon le point par défaut du lieu.
local function applyRespawn(player: Player, lastPlace: string?): SpawnLocation?
	local places = currentPlaces()
	local place = RespawnPoint.resolve(places, lastPlace)
	local anchor = if place ~= nil then anchorFor(place) else nil
	if anchor == nil and place ~= nil and place.id ~= RespawnPoint.DEFAULT_ID then
		local fallback = RespawnPoint.resolve(places, nil)
		anchor = if fallback ~= nil then anchorFor(fallback) else nil
	end
	-- Les définitions de types refusent nil pour cette propriété alors que Roblox l'accepte (retour au défaut).
	(player :: any).RespawnLocation = anchor
	return anchor
end

local function livingRoot(player: Player): BasePart?
	local character = player.Character
	local humanoid = if character ~= nil then character:FindFirstChildOfClass("Humanoid") else nil
	local root = if character ~= nil then character:FindFirstChild("HumanoidRootPart") else nil
	if humanoid == nil or humanoid.Health <= 0 or root == nil or not root:IsA("BasePart") then
		return nil
	end
	return root
end

-- Un joueur qui se reconnecte apparaît d'abord au point de départ du lieu, avant le chargement du profil :
-- s'il a une dernière ville enregistrée, il y est amené (sol vérifié), sans déplacement si elle est proche.
local function bringToLastPlace(player: Player, anchor: SpawnLocation)
	local root = livingRoot(player)
	if root == nil then
		return
	end
	if (root.Position - anchor.Position).Magnitude <= ARRIVAL_DISTANCE then
		return
	end
	local moved = SafeTeleport.move(player, anchor.Position.X, anchor.Position.Z, nil)
	AuditLog.record("respawn_return", { userId = player.UserId, moved = moved })
end

local function onReady(player: Player, data: DataService.PlayerData)
	local anchor = applyRespawn(player, data.lastPlace)
	-- Un prisonnier est remis en cellule par CrimeService : il ne passe pas par la ville.
	local crime = (data :: any).crime
	local jailed = type(crime) == "table" and crime.state == "prison"
	if anchor ~= nil and not jailed then
		bringToLastPlace(player, anchor)
	end
end

-- Dès la connexion, avant le premier personnage : le point de départ du lieu (Anse). Sans cela, Roblox choisirait au
-- hasard parmi les points posés dans toutes les villes, et un nouveau joueur pourrait commencer n'importe où.
local function useStartSpawn(player: Player)
	local world = Workspace:FindFirstChild("World")
	local start = if world ~= nil then world:FindFirstChild("Spawn") else nil
	if (player :: any).RespawnLocation == nil and start ~= nil and start:IsA("SpawnLocation") then
		player.RespawnLocation = start
	end
end

local function watchCurrentPlace()
	local places = currentPlaces()
	for _, player in Players:GetPlayers() do
		local data = DataService.get(player)
		local root = if data ~= nil then livingRoot(player) else nil
		if data ~= nil and root ~= nil then
			local remembered =
				RespawnPoint.remember(places, data.lastPlace, root.Position.X, root.Position.Z)
			if remembered ~= data.lastPlace then
				data.lastPlace = remembered
				AuditLog.record("respawn_place", { userId = player.UserId, place = remembered })
				applyRespawn(player, remembered)
			elseif player.RespawnLocation == nil or player.RespawnLocation.Parent == nil then
				-- Terrain pas prêt à la connexion, ou point détruit : nouvel essai.
				applyRespawn(player, data.lastPlace)
			end
		end
	end
end

function RespawnService.start()
	assert(not running, "RespawnService already started")
	running = true
	Players.PlayerAdded:Connect(useStartSpawn)
	for _, player in Players:GetPlayers() do
		useStartSpawn(player)
	end
	PlayerService.onReady(onReady)
	task.spawn(function()
		while running do
			task.wait(CHECK_INTERVAL)
			local ok, err = pcall(function()
				watchCurrentPlace()
				return nil
			end)
			if not ok then
				AuditLog.record("respawn_watch_error", { error = tostring(err) }, "warn")
			end
		end
	end)
end

-- Arrête la surveillance (tests et arrêt propre) ; les points déjà posés restent valides.
function RespawnService.stop()
	running = false
end

return RespawnService
