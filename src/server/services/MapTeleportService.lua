--!strict
-- Téléportation depuis la carte : réservée à l'administrateur. Le client n'envoie que l'identifiant
-- du lieu ; l'identité, le lieu et la destination sont revérifiés ici.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Players = game:GetService("Players")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ContinentData = require(Shared.data.ContinentData)
local MapAdmin = require(Shared.logic.MapAdmin)
local NpcData = require(Shared.data.NpcData)
local AuditLog = require(script.Parent.AuditLog)
local RemoteService = require(script.Parent.Parent.remotes.RemoteService)

local TEXT_FORBIDDEN = "Réservé à l'administrateur."
local TEXT_UNAVAILABLE = "Téléportation impossible pour le moment."
local TEXT_UNKNOWN_PLACE = "Lieu inconnu."

local RAY_START_HEIGHT = 3000
local RAY_LENGTH = 6000
local LIFT = 5
-- Attente maximale de la génération du terrain à l'arrivée (secondes).
local STREAM_WAIT = 15
local STREAM_STEP = 0.1

type City = { id: string, x: number, z: number, y: number?, radius: number, kind: string }

local MapTeleportService = {}

local placesById: { [string]: City } = {}
for _, city in ContinentData.cities do
	placesById[city.id] = city
end

-- Joueurs en cours de téléportation (évite les appels qui se chevauchent).
local busy: { [Player]: boolean } = {}

local function livingCharacter(player: Player): (Model?, BasePart?)
	local character = player.Character
	if character == nil then
		return nil, nil
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if root == nil or not root:IsA("BasePart") or humanoid == nil or humanoid.Health <= 0 then
		return nil, nil
	end
	return character, root
end

local function placeName(id: string): string
	local name = NpcData.placeNames[id]
	if name ~= nil then
		return name
	end
	-- Repli : identifiant embelli (« relais_du_gue » -> « Relais du gue »).
	local spaced = string.gsub(id, "_", " ")
	return string.upper(string.sub(spaced, 1, 1)) .. string.sub(spaced, 2)
end

-- Hauteur du sol (terrain) en (x, z), ou nil si le terrain n'est pas encore généré.
local function groundHeight(x: number, z: number): number?
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { Workspace.Terrain }
	local result = Workspace:Raycast(
		Vector3.new(x, RAY_START_HEIGHT, z),
		Vector3.new(0, -RAY_LENGTH, 0),
		params
	)
	if result == nil then
		return nil
	end
	return result.Position.Y
end

local function destination(city: City): Vector3?
	local ground = groundHeight(city.x, city.z)
	if ground ~= nil then
		return Vector3.new(city.x, ground + LIFT, city.z)
	end
	-- Terrain pas encore généré : on se rabat sur l'altitude connue du lieu.
	local known = city.y
	if type(known) == "number" then
		return Vector3.new(city.x, known + LIFT + 1, city.z)
	end
	return nil
end

local function arrive(player: Player, character: Model, root: BasePart, target: Vector3)
	busy[player] = true
	task.spawn(function()
		-- Le personnage reste figé tant que le terrain d'arrivée n'est pas généré.
		local wasAnchored = root.Anchored
		root.Anchored = true
		pcall(function()
			player:RequestStreamAroundAsync(target)
		end)
		character:PivotTo(CFrame.new(target))
		root.AssemblyLinearVelocity = Vector3.zero
		root.AssemblyAngularVelocity = Vector3.zero

		local waited = 0
		local ground = groundHeight(target.X, target.Z)
		while ground == nil and waited < STREAM_WAIT and root.Parent ~= nil do
			task.wait(STREAM_STEP)
			waited += STREAM_STEP
			ground = groundHeight(target.X, target.Z)
		end
		if root.Parent ~= nil then
			if ground ~= nil then
				character:PivotTo(CFrame.new(target.X, ground + LIFT, target.Z))
			end
			root.AssemblyLinearVelocity = Vector3.zero
			root.Anchored = wasAnchored
		end
		busy[player] = nil
	end)
end

local function onTeleport(player: Player, placeId: string): any
	local isAdmin = MapAdmin.isAdmin(player.Name, player.UserId, {
		studioCreatorId = if RunService:IsStudio() then game.CreatorId else nil,
	})
	if not isAdmin then
		AuditLog.record(
			"map_teleport_denied",
			{ userId = player.UserId, place = tostring(placeId) },
			"warn"
		)
		return { ok = false, message = TEXT_FORBIDDEN }
	end

	local city = if type(placeId) == "string" then placesById[placeId] else nil
	if city == nil then
		AuditLog.record(
			"map_teleport_refused",
			{ userId = player.UserId, reason = "unknown_place" },
			"warn"
		)
		return { ok = false, message = TEXT_UNKNOWN_PLACE }
	end

	local character, root = livingCharacter(player)
	if character == nil or root == nil or busy[player] then
		return { ok = false, message = TEXT_UNAVAILABLE }
	end

	local target = destination(city)
	if target == nil then
		AuditLog.record(
			"map_teleport_refused",
			{ userId = player.UserId, place = city.id, reason = "no_ground" },
			"warn"
		)
		return { ok = false, message = TEXT_UNAVAILABLE }
	end

	arrive(player, character, root, target)
	AuditLog.record("map_teleport", { userId = player.UserId, place = city.id })
	return { ok = true, message = placeName(city.id) }
end

function MapTeleportService.start()
	RemoteService.on("MapTeleport", onTeleport)
	Players.PlayerRemoving:Connect(function(player: Player)
		busy[player] = nil
	end)
end

return MapTeleportService
