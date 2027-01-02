--!strict
-- Paie l'expérience des métiers sur les faits comptés par le serveur (drapeau `experienceMetiers`, éteint).
-- Appelé par GameEvents ; rien à démarrer. Règles dans shared/logic/ExperienceMetiers.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Data = require(Shared.data.ExperienceMetiersData)
local ProgressionData = require(Shared.data.ProgressionData)
local ServerConfig = require(Shared.data.ServerConfig)
local Logic = require(Shared.logic.ExperienceMetiers)
local Progression = require(Shared.logic.Progression)
local DataService = require(script.Parent.Parent.persistence.DataService)
local ProgressionService = require(script.Parent.ProgressionService)
local RemoteService = require(script.Parent.Parent.remotes.RemoteService)

local progression = Progression.new(ProgressionData.xp)

local ExperienceMetiersService = {}

function ExperienceMetiersService.receive(player: Player, eventName: string, payload: any?)
	if (ServerConfig.features :: any).experienceMetiers ~= true then
		return
	end
	if eventName ~= "tradeBought" and (Data.faits :: any)[eventName] == nil then
		return
	end
	local data: any = DataService.get(player)
	if data == nil then
		return
	end
	local jour = math.floor(os.time() / 86400)
	local source = Logic.appliquer(data, eventName, payload, jour, tostring(player.UserId))
	if source == nil then
		return
	end
	local info = (Data.sources :: any)[source]
	local xp = math.floor(info.minutes * progression.xpPerMinute(data.level))
	ProgressionService.grant(player, xp, 0)
	local en = string.sub(tostring(player.LocaleId), 1, 2) == "en"
	local message = if en then Data.message.en else Data.message.fr
	local nom = if en then info.en else info.fr
	RemoteService.push(player, "NpcNotice", { text = string.format(message, xp, nom) })
end

return ExperienceMetiersService
