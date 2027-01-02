--!strict
-- Fêtes de saison côté serveur : compte les faits de jeu, paie une fois, annonce à l'arrivée. Les règles sont dans
-- shared/logic/Fetes. Drapeau `fetesSaison`, éteint : `start` ne fait rien et aucun fait n'est compté.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ServerConfig = require(Shared.data.ServerConfig)
local Fetes = require(Shared.logic.Fetes)
local FetesVie = require(Shared.logic.FetesVie)
local SeasonEvents = require(Shared.logic.SeasonEvents)
local DataService = require(script.Parent.Parent.persistence.DataService)
local ProgressionService = require(script.Parent.ProgressionService)
local TradeGel = require(script.Parent.TradeGel)
local RemoteService = require(script.Parent.Parent.remotes.RemoteService)
local FetesPlace = require(script.Parent.FetesPlace)

-- Laisse le temps au profil et à l'interface d'arriver avant l'annonce (s).
local ANNONCE_SECONDS = 15

-- Faits de quête (GameEventMap) qui comptent.
local FAITS: { [string]: string } = { kill = "chasse", gathered = "recolte" }

local FetesService = {}

local started = false

local function actif(): boolean
	return (ServerConfig.features :: any).fetesSaison == true
end

local function cuisine(): boolean
	return (ServerConfig.features :: any).cuisine == true
end

function FetesService.fait(player: Player, kind: string)
	if not actif() then
		return
	end
	local data = DataService.get(player)
	if data == nil then
		return
	end
	if kind == "chasse" then
		FetesPlace.abattu(player)
	end
	-- Noté payé puis versé, sans attente entre les deux.
	local gains = Fetes.compter(data, os.time(), kind, cuisine())
	local ecus = 0
	for _, gain in gains do
		ecus += gain.ecus
		-- Tout fini : la tenue de la fête.
		if gain.activite == nil then
			(gain :: any).tenue = FetesVie.offrir(data, gain.fete)
		end
	end
	if ecus > 0 then
		ProgressionService.grant(player, 0, ecus)
		RemoteService.push(player, "FetesAvis", { gains = gains })
	end
end

-- Destinataire de GameEvents (QUEST_RECEIVERS).
function FetesService.receive(player: Player, eventName: string, _payload: any)
	local kind = FAITS[eventName]
	if kind ~= nil then
		FetesService.fait(player, kind)
	end
end

local function etat(player: Player): any
	local data: any = DataService.get(player)
	if data == nil then
		return nil
	end
	local now = os.time()
	local possede, porte = FetesVie.lire(data)
	return {
		fetes = Fetes.calendrier(data, now, cuisine()),
		ecus = data.ecus,
		possede = possede,
		porte = porte,
		remise = SeasonEvents.combinedBonus(now).price,
	}
end

local function agir(player: Player, action: string, id: string): any
	local data: any = DataService.get(player)
	if data == nil then
		return { ok = false, raison = "pas_en_vente" }
	end
	if action == "acheter" then
		if not FetesPlace.pres(player) then
			return { ok = false, raison = "loin", etat = etat(player) }
		end
		if TradeGel.frozenEcus(player) > 0 then
			return { ok = false, raison = "echange", etat = etat(player) }
		end
		-- Noté puis payé, sans attente entre les deux.
		local prix, raison = FetesVie.acheter(data, id, os.time(), data.ecus)
		if prix == nil then
			return { ok = false, raison = raison, etat = etat(player) }
		end
		data.ecus -= prix
		ProgressionService.pushInitial(player)
		return { ok = true, etat = etat(player) }
	end
	local porte: string? = if action == "porter" then id else nil
	local ok = FetesVie.porter(data, porte)
	if ok then
		FetesPlace.habiller(player)
	end
	return { ok = ok, etat = etat(player) }
end

local function annoncer(player: Player)
	task.delay(ANNONCE_SECONDS, function()
		if player.Parent == nil then
			return
		end
		for _, event in SeasonEvents.active(os.time()) do
			RemoteService.push(player, "FetesAvis", { arrivee = event.id })
		end
	end)
end

function FetesService.start()
	if started or not actif() then
		return
	end
	started = true
	RemoteService.on("FetesEtat", etat)
	RemoteService.on("FetesAction", agir)
	FetesPlace.start()
	Players.PlayerAdded:Connect(annoncer)
	for _, player in Players:GetPlayers() do
		annoncer(player)
	end
end

return FetesService
