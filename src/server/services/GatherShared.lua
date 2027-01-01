--!strict
-- Outils communs à la récolte et à la pêche côté serveur : lecteur de relief unique, registre des plafonds de chaque
-- joueur (expérience et unités sur une heure glissante, partagés entre récolte et pêche), heure de jeu, position.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Carte = require(Shared.data.carte)
local CarteRelief = require(Shared.logic.CarteRelief)
local GameClock = require(Shared.logic.GameClock)
local GatherRules = require(Shared.logic.GatherRules)
local ServerConfig = require(Shared.data.ServerConfig)

local GatherShared = {}

local reader: any = nil
local ledgers: { [number]: GatherRules.Ledger } = {}

-- Relief du continent dessiné (créé une seule fois).
function GatherShared.reader(): any
	if reader == nil then
		reader = CarteRelief.new(Carte :: any)
	end
	return reader
end

function GatherShared.enabled(flag: string): boolean
	return (ServerConfig :: any).features[flag] == true
end

function GatherShared.hour(): number
	return GameClock.hour(
		(ServerConfig :: any).features.dayNightWeather == true,
		Workspace:GetServerTimeNow(),
		Lighting.ClockTime
	)
end

-- Registre des plafonds du joueur : un seul pour la récolte et la pêche.
function GatherShared.ledger(player: Player): GatherRules.Ledger
	local ledger = ledgers[player.UserId]
	if ledger == nil then
		ledger = GatherRules.newLedger()
		ledgers[player.UserId] = ledger
	end
	return ledger
end

-- Au départ d'un joueur, le geste en cours est oublié mais ses plafonds horaires restent : se reconnecter sur le
-- même serveur ne les remet pas à zéro.
function GatherShared.forget(player: Player)
	local ledger = ledgers[player.UserId]
	if ledger ~= nil then
		ledger.open = nil
	end
end

function GatherShared.root(player: Player): BasePart?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root ~= nil and root:IsA("BasePart") then
		return root
	end
	return nil
end

function GatherShared.alive(player: Player): boolean
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return humanoid ~= nil and humanoid.Health > 0
end

function GatherShared.pos(part: BasePart): GatherRules.Pos
	local p = part.Position
	return { x = p.X, y = p.Y, z = p.Z }
end

-- Tous les joueurs présents.
function GatherShared.players(): { Player }
	return Players:GetPlayers()
end

return GatherShared
