--!strict
-- Téléportation depuis la carte, ouverte à tous les joueurs. Le client n'envoie que l'identifiant
-- du lieu ; le lieu, le personnage et la destination sont revérifiés ici.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Players = game:GetService("Players")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Strings = require(Shared.data.Strings)
local NpcData = require(Shared.data.NpcData)
local WorldPlaces = require(Shared.logic.WorldPlaces)
local AntiCheatService = require(script.Parent.AntiCheatService)
local SafeTeleport = require(script.Parent.SafeTeleport)
local AuditLog = require(script.Parent.AuditLog)
local RemoteService = require(script.Parent.Parent.remotes.RemoteService)

local TEXT_UNAVAILABLE = "interfaces_voyage_impossible"
local TEXT_UNKNOWN_PLACE = "interfaces_voyage_inconnu"

-- Grâce anti-triche accordée avant le déplacement (secondes ; plafonnée par le détecteur).
local TELEPORT_GRACE = 3

type City = WorldPlaces.Place

local MapTeleportService = {}

-- Le grand continent est généré autour du joueur ; le monde local, lui, existe en entier.
local function isContinent(): boolean
	return WorldPlaces.isContinent(Workspace:FindFirstChild("World"))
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

local function onTeleport(player: Player, placeId: string): any
	local city = if type(placeId) == "string" then WorldPlaces.byId(isContinent(), placeId) else nil
	if city == nil then
		AuditLog.record(
			"map_teleport_refused",
			{ userId = player.UserId, reason = "unknown_place" },
			"warn"
		)
		return { ok = false, message = Strings.get(TEXT_UNKNOWN_PLACE) }
	end

	local character, root = livingCharacter(player)
	if character == nil or root == nil or busy[player] then
		return { ok = false, message = Strings.get(TEXT_UNAVAILABLE) }
	end

	-- Le garde-fou commun vérifie le sol (hors eau, hors mur, 5 studs libres) : sans sol sûr, personne ne bouge.
	AntiCheatService.grantGrace(player, TELEPORT_GRACE)
	busy[player] = true
	local moved, reason = SafeTeleport.move(player, city.x, city.z, {
		continent = isContinent(),
		hintY = city.y,
		onDone = function()
			busy[player] = nil
		end,
	})
	if not moved then
		busy[player] = nil
		AuditLog.record(
			"map_teleport_refused",
			{ userId = player.UserId, place = city.id, reason = reason or "no_ground" },
			"warn"
		)
		return { ok = false, message = Strings.get(TEXT_UNAVAILABLE) }
	end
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
