--!strict
-- Lecture du lieu du joueur pour l'ambiance par région (drapeau `ambianceRegions`), partagée par SfxController,
-- AudioBaladeController et AtmosphereController : une seule mémoire de région, de ville et de combat.
-- Relue au plus toutes les demi-secondes. Les décisions sont dans shared/logic/AmbianceRegions.lua.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AmbianceRegions = require(Shared.logic.AmbianceRegions)
local AmbianceRegionsData = require(Shared.data.AmbianceRegionsData)
local DungeonData = require(Shared.data.DungeonData)
local ServerConfig = require(Shared.data.ServerConfig)

local REFRESH = 0.5
local MIN_MONSTER_SIZE = 1.5
local INTERIOR_TAG = "OrreLumiereZone"

export type Place = {
	region: string,
	town: string?,
	combat: boolean,
	indoors: boolean,
	dungeon: string?,
	-- Vrai si la région vient de la carte (Workspace.Carte) et peut donc guider la lumière.
	mapped: boolean,
}

local Sense = {}

local place: Place = {
	region = "val_d_aube",
	town = nil,
	combat = false,
	indoors = false,
	dungeon = nil,
	mapped = false,
}
local region: string? = nil
local lastCombat: number? = nil
local readAt = -math.huge
local weather, intensity = "clair", 0

function Sense.enabled(): boolean
	return (ServerConfig.features :: any).ambianceRegions == true
end

local function hostileNear(position: Vector3): boolean
	local folder = Workspace:FindFirstChild("Greybox")
	if folder == nil then
		return false
	end
	local range = AmbianceRegionsData.combat.range
	for _, item in folder:GetChildren() do
		if
			item:IsA("BasePart")
			and item.Transparency < 0.5
			and item.Size.X >= MIN_MONSTER_SIZE
			and item:GetAttribute("Passive") ~= true
			and (item.Position - position).Magnitude < range
		then
			return true
		end
	end
	return false
end

local function underRoof(position: Vector3): boolean
	for _, zone in CollectionService:GetTagged(INTERIOR_TAG) do
		if zone:IsA("BasePart") then
			local here = zone.CFrame:PointToObjectSpace(position)
			local half = zone.Size / 2
			if
				math.abs(here.X) <= half.X
				and math.abs(here.Y) <= half.Y
				and math.abs(here.Z) <= half.Z
			then
				return true
			end
		end
	end
	return false
end

local function dungeonTheme(position: Vector3): string?
	local slot = AmbianceRegions.dungeonSlot(position.X, position.Z)
	if slot == nil then
		return nil
	end
	local folder = Workspace:FindFirstChild(`Donjon_{slot}`)
	local id = folder and folder:GetAttribute("Donjon")
	for _, def in (DungeonData :: any).dungeons do
		if def.id == id and def.theme then
			return def.theme
		end
	end
	return AmbianceRegionsData.defaultDungeon
end

function Sense.read(): Place
	local now = os.clock()
	if now - readAt < REFRESH then
		return place
	end
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root == nil or not root:IsA("BasePart") then
		return place
	end
	readAt = now
	local position = root.Position
	local mapped = Workspace:FindFirstChild("Carte") ~= nil
	local dungeon = dungeonTheme(position)
	local town: string? = nil
	if mapped and dungeon == nil then
		region = AmbianceRegions.region(region, position.X, position.Z)
		town = AmbianceRegions.town(place.town, position.X, position.Z)
	end
	local combat
	combat, lastCombat = AmbianceRegions.combat(lastCombat, now, hostileNear(position))
	place = {
		region = region or "val_d_aube",
		town = town,
		combat = combat,
		indoors = underRoof(position),
		dungeon = dungeon,
		mapped = mapped,
	}
	return place
end

-- Publiée par AtmosphereController ; sans cycle météo, le ciel reste clair.
function Sense.setWeather(state: string, strength: number)
	weather, intensity = state, strength
end

function Sense.weather(): (string, number)
	return weather, intensity
end

return Sense
