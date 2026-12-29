--!strict
-- Réglages du joueur gardés dans son profil (`settings`). Le serveur repasse tout dans SettingsModel : ce qui est
-- invalide revient au défaut. La langue (`settings.options.language`) sert aussi de marque « déjà sauvé » : tant
-- qu'elle manque, on ne renvoie rien et le client garde ses réglages.
-- Rien ne se passe sans le drapeau « reglagesSauves » (voir docs/reprise/branchement/reglages.md).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local SettingsModel = require(Shared.logic.SettingsModel)
local ServerConfig = require(Shared.data.ServerConfig)
local DataService = require(script.Parent.Parent.persistence.DataService)
local RemoteService = require(script.Parent.Parent.remotes.RemoteService)

local ReglagesService = {}

local started = false

local function settingsOf(player: Player): any
	local data: any = DataService.get(player)
	if data == nil or type(data.settings) ~= "table" then
		return nil
	end
	return data.settings
end

local function read(player: Player): any
	local settings = settingsOf(player)
	if settings == nil then
		return { pret = false }
	end
	local options = settings.options
	if type(options) ~= "table" or type(options.language) ~= "string" then
		return { pret = true, saved = false }
	end
	return {
		pret = true,
		saved = true,
		settings = SettingsModel.serialize({
			accessibility = settings.accessibility,
			volumes = settings.audioMix,
			quality = settings.quality,
			language = options.language,
		}),
	}
end

local function write(player: Player, raw: any)
	local settings = settingsOf(player)
	if settings == nil then
		return
	end
	local clean = SettingsModel.serialize(SettingsModel.deserialize(raw))
	settings.accessibility = clean.accessibility
	settings.audioMix = clean.volumes
	settings.quality = clean.quality
	-- `options` sert aussi à d'autres réglages : on n'y touche qu'à la langue.
	if type(settings.options) ~= "table" then
		settings.options = {}
	end
	settings.options.language = clean.language
end

function ReglagesService.start()
	if started or (ServerConfig.features :: any).reglagesSauves ~= true then
		return
	end
	started = true
	RemoteService.on("ReglagesLire", read)
	RemoteService.on("ReglagesEnvoyer", function(player: Player, raw: any): any
		write(player, raw)
		return nil
	end)
end

return ReglagesService
