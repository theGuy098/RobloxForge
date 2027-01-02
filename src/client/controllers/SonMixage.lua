--!strict
-- État commun aux lecteurs de sons (drapeau `sonVivant`) : volumes par catégorie, priorité de la voix et des
-- annonces de danger, et nombre de boucles en cours. Drapeau éteint : facteurs à 1, jamais de baisse.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ServerConfig = require(Shared.data.ServerConfig)
local SonVivant = require(Shared.logic.SonVivant)

local SonMixage = {}

local dangerUntil = 0
local voiceUntil = 0
local loops: { [string]: number } = {}

function SonMixage.enabled(): boolean
	return (ServerConfig.features :: any).sonVivant == true
end

-- `category` : "music", "effects", "ambience", "ui" ou "voices".
function SonMixage.factor(category: string): number
	if not SonMixage.enabled() then
		return 1
	end
	local player = Players.LocalPlayer
	return SonVivant.factor(
		category,
		player:GetAttribute("Mix_master"),
		player:GetAttribute("Mix_" .. category)
	)
end

-- `kind` : "voice" ou "danger". Le reste baisse pendant `seconds`.
function SonMixage.announce(kind: string, seconds: number?)
	if not SonMixage.enabled() then
		return
	end
	local now = os.clock()
	if kind == "voice" then
		voiceUntil = math.max(voiceUntil, now + (seconds or SonVivant.voiceSeconds))
	else
		dangerUntil = math.max(dangerUntil, now + (seconds or SonVivant.dangerSeconds))
	end
end

function SonMixage.announcing(): boolean
	return os.clock() < math.max(dangerUntil, voiceUntil)
end

-- Facteur des sons qui ne sont ni la voix ni le danger.
function SonMixage.duck(): number
	return if SonMixage.announcing() then SonVivant.DUCK else 1
end

-- Chaque lecteur de boucles dit combien il en joue.
function SonMixage.report(source: string, count: number)
	loops[source] = count
end

function SonMixage.busy(): number
	local total = if os.clock() < voiceUntil then 1 else 0
	for _, count in loops do
		total += count
	end
	return total
end

return SonMixage
