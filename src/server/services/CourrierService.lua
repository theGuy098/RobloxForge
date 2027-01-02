--!strict
-- Courrier côté serveur : rassemble, en lecture, ce que les services gardent déjà. Ne verse jamais d'argent ni
-- d'objet. Les services allumés s'inscrivent (releveur, dépôt des Halles) et préviennent ; les règles sont dans
-- shared/logic/Courrier. Drapeau `courrier`, éteint : `start` ne fait rien et aucun service ne charge ce module.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ServerConfig = require(Shared.data.ServerConfig)
local Courrier = require(Shared.logic.Courrier)
local DataService = require(script.Parent.Parent.persistence.DataService)
local PlayerService = require(script.Parent.PlayerService)
local RemoteService = require(script.Parent.Parent.remotes.RemoteService)

-- Temps laissé aux services pour charger après l'arrivée, avant l'unique avis de retour (s).
local RETOUR_SECONDS = 12
-- Les documents partagés sont relus au plus à cette cadence par joueur (s).
local RELEVE_SECONDS = 20

local releveurs: { (player: Player) -> () } = {}
local halles: ((player: Player) -> any)? = nil
local releve: { [Player]: number } = {}
local started = false

local CourrierService = {}

function CourrierService.actif(): boolean
	return (ServerConfig.features :: any).courrier == true
end

-- Lit les journaux partagés d'un service (peut suspendre) et les remet avec `CourrierService.relever`.
function CourrierService.inscrire(releveur: (player: Player) -> ())
	table.insert(releveurs, releveur)
end

-- Dépôts des Halles d'un joueur présent : ville -> { ecus, goods }.
function CourrierService.inscrireHalles(lire: (player: Player) -> any)
	halles = lire
end

local function pastille(player: Player, data: any)
	RemoteService.push(player, "CourrierPastille", { nonLus = Courrier.nonLus(data) })
end

function CourrierService.recevoir(player: Player, ligne: any)
	local data = DataService.get(player)
	if data ~= nil then
		Courrier.ajouter(data, ligne)
		pastille(player, data)
	end
end

function CourrierService.relever(
	player: Player,
	source: string,
	bloc: any,
	garder: ((ligne: any) -> boolean)?
)
	local data = DataService.get(player)
	if data ~= nil and Courrier.relever(data, source, bloc, garder) > 0 then
		pastille(player, data)
	end
end

local function relire(player: Player)
	local last = releve[player]
	if last ~= nil and os.clock() - last < RELEVE_SECONDS then
		return
	end
	releve[player] = os.clock()
	for _, releveur in releveurs do
		local ok, err = pcall(releveur :: any, player)
		if not ok then
			warn("[RobloxForge] CourrierService : " .. tostring(err))
		end
	end
end

local function attente(player: Player, data: any): { any }
	local depots = nil
	if halles ~= nil then
		local ok, result = pcall(halles, player)
		depots = if ok then result else nil
	end
	return Courrier.attente(data, depots)
end

local function etat(player: Player): any
	relire(player)
	local data: any = DataService.get(player)
	if data == nil then
		return nil
	end
	local box: any = data.courrier
	return {
		lignes = if box then box.lignes else {},
		lu = if box then box.lu else 0,
		attente = attente(player, data),
		ecus = data.ecus,
	}
end

local function retour(player: Player)
	task.wait(RETOUR_SECONDS)
	if player.Parent ~= Players or DataService.get(player) == nil then
		return
	end
	relire(player)
	local data = DataService.get(player)
	if data == nil then
		return
	end
	local nonLus, attend = Courrier.nonLus(data), #attente(player, data)
	if nonLus > 0 or attend > 0 then
		RemoteService.push(player, "CourrierAvis", { nonLus = nonLus, attente = attend })
	end
end

function CourrierService.start()
	if started or not CourrierService.actif() then
		return
	end
	started = true
	RemoteService.on("CourrierEtat", etat)
	RemoteService.on("CourrierLu", function(player: Player, n: number): any
		local data = DataService.get(player)
		if data ~= nil then
			Courrier.marquerLu(data, n)
		end
		return nil
	end)
	PlayerService.onReady(function(player: Player)
		task.spawn(retour, player)
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		releve[player] = nil
	end)
end

return CourrierService
