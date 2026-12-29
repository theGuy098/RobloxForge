--!strict
-- Couche Roblox du détecteur de mouvement. La logique (seuils, fenêtres, score) est dans
-- shared/logic/AntiCheat.lua ; ce service ne fait que lire les positions, appliquer le verdict et
-- journaliser. Un seul Heartbeat échantillonne tous les joueurs : jamais un thread par joueur.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Strings = require(Shared.data.Strings)
local AntiCheat = require(Shared.logic.AntiCheat)
local AuditLog = require(script.Parent.AuditLog)

-- Période d'échantillonnage (secondes) : assez fine pour voir une téléportation, assez lâche pour
-- rester négligeable pour le serveur.
local SAMPLE_INTERVAL = 0.25
-- Grâce accordée à chaque réapparition : le personnage peut être repositionné par le chargement.
local RESPAWN_GRACE = 2

-- Mode observation : tant que les seuils n'ont pas été validés en Studio, le détecteur journalise
-- (AuditLog) sans renvoyer ni expulser personne. Passer à true une fois les faux positifs écartés.
local ENFORCE = false

local AntiCheatService = {}

local detector = AntiCheat.new()
local accumulator = 0
local started = false
local lastSampleAt: { [Player]: number } = {}

-- Lit la position et l'appui au sol du personnage. Un personnage absent ou mort n'est pas surveillé.
local function readCharacter(player: Player): (Model?, BasePart?, boolean)
	local character = player.Character
	if character == nil then
		return nil, nil, false
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if root == nil or not root:IsA("BasePart") or humanoid == nil or humanoid.Health <= 0 then
		return nil, nil, false
	end
	-- Un personnage qui ne touche aucune surface est en l'air (saut, chute, vol).
	local grounded = humanoid.FloorMaterial ~= Enum.Material.Air
	return character, root, grounded
end

-- Lit l'état de vitesse du joueur depuis ses attributs, posés par les autres services :
--   `Mounted` (nombre) : vitesse maximale de la monture montée, absent à pied ;
--   `Gliding` (booléen) : vrai pendant un vol au planeur ;
--   `SpeedBoost` (nombre) : multiplicateur accordé, 1 ou absent = aucun.
-- Un attribut de type inattendu est ignoré : le joueur retombe alors sur le plafond de base.
local function speedStateOf(player: Player): AntiCheat.SpeedState
	local mounted = player:GetAttribute("Mounted")
	local boost = player:GetAttribute("SpeedBoost")
	return {
		mountSpeed = if type(mounted) == "number" then mounted else nil,
		gliding = player:GetAttribute("Gliding") == true,
		speedBoost = if type(boost) == "number" then boost else nil,
	}
end

-- Ramène le personnage à `target` en gardant son orientation, et annule sa vitesse résiduelle.
local function snapBack(
	character: Model,
	root: BasePart,
	target: { x: number, y: number, z: number }
)
	local position = Vector3.new(target.x, target.y, target.z)
	character:PivotTo(root.CFrame - root.Position + position)
	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
end

local function sample(player: Player, now: number)
	local character, root, grounded = readCharacter(player)
	if character == nil or root == nil then
		-- Personnage absent ou mort : la prochaine mesure repartira de la nouvelle position.
		lastSampleAt[player] = nil
		return
	end
	local previous = lastSampleAt[player]
	lastSampleAt[player] = now
	if previous == nil then
		return
	end
	local elapsed = now - previous
	if elapsed <= 0 then
		return
	end

	-- Plafond propre au joueur : monture, planeur ou boost relèvent le seuil ; à pied, c'est le plafond de base.
	local speedCap = AntiCheat.speedCapFor(speedStateOf(player))
	local position = root.Position
	local verdict = detector:check(
		player.UserId,
		now,
		{ x = position.X, y = position.Y, z = position.Z },
		grounded,
		elapsed,
		speedCap
	)
	if verdict.action == "none" then
		return
	end

	local details = {
		userId = player.UserId,
		reason = verdict.reason,
		suspicion = math.floor(verdict.suspicion * 100) / 100,
	}
	if verdict.action == "snapback" then
		local valid = detector:lastValid(player.UserId)
		if ENFORCE and valid ~= nil then
			snapBack(character, root, valid)
		end
		AuditLog.record("anticheat_snapback", details, "warn")
	elseif verdict.action == "kick" then
		AuditLog.record("anticheat_kick", details, "warn")
		if ENFORCE then
			player:Kick(Strings.get("interfaces_mouvement_anormal"))
		end
	end
end

local function onHeartbeat(deltaTime: number)
	accumulator += deltaTime
	if accumulator < SAMPLE_INTERVAL then
		return
	end
	-- Remise à zéro (et non soustraction) : après une longue pause, on ne rattrape pas toutes les mesures.
	accumulator = 0
	local now = os.clock()
	for _, player in Players:GetPlayers() do
		sample(player, now)
	end
end

local function watch(player: Player)
	player.CharacterAdded:Connect(function()
		lastSampleAt[player] = nil
		detector:reset(player.UserId)
		detector:grantGrace(player.UserId, RESPAWN_GRACE)
	end)
end

-- Accorde une grâce de téléportation pendant `seconds` secondes (voyage entre villes, etc.).
-- À appeler côté serveur uniquement, juste avant le déplacement légitime du personnage.
function AntiCheatService.grantGrace(player: Player, seconds: number): boolean
	return detector:grantGrace(player.UserId, seconds)
end

function AntiCheatService.start()
	assert(not started, "AntiCheatService already started")
	started = true

	RunService.Heartbeat:Connect(onHeartbeat)

	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end

	Players.PlayerRemoving:Connect(function(player: Player)
		lastSampleAt[player] = nil
		detector:forget(player.UserId)
	end)

	AuditLog.record("anticheat_ready", { samplePeriod = SAMPLE_INTERVAL })
end

return AntiCheatService
