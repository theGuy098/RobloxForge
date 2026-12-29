--!strict
-- L'arbre de la marque côté serveur : achat d'un nœud et réinitialisation payée en écus. Les règles sont dans
-- shared/logic/ArbreMarque ; le profil porte `arbre.noeuds`. Rien ne se passe sans le drapeau « arbreMarque ».

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ArbreMarque = require(Shared.logic.ArbreMarque)
local ProgressionData = require(Shared.data.ProgressionData)
local ServerConfig = require(Shared.data.ServerConfig)
local AuditLog = require(script.Parent.AuditLog)
local ProgressionService = require(script.Parent.ProgressionService)
local DataService = require(script.Parent.Parent.persistence.DataService)
local RemoteService = require(script.Parent.Parent.remotes.RemoteService)
local TradeGel = require(script.Parent.TradeGel)

local ArbreService = {}

local started = false

-- Prix déjà prévu pour réattribuer les stats : 2 heures de revenu pour tout, 0,6 pour une branche.
local function prix(level: number, branche: boolean): number
	local economy = ProgressionData.economy
	local horaire = economy.baseHourlyIncome * (1 + level / economy.incomePivotLevel)
	local heures = if branche then economy.respecOneHours else economy.respecAllHours
	return math.floor(heures * horaire + 0.5)
end

-- Profil prêt pour l'arbre : chargé, et ses anciens points déjà convertis (sinon ils compteraient deux fois).
local function profil(player: Player): any
	local data: any = DataService.get(player)
	if data == nil or data.arbre == nil or data.arbre.converti ~= true then
		return nil
	end
	return data
end

local function vue(data: any): { [string]: any }
	return {
		noeuds = data.arbre.noeuds,
		niveau = data.level,
		ecus = data.ecus,
		prixTout = prix(data.level, false),
		prixBranche = prix(data.level, true),
	}
end

local function reponse(data: any, ok: boolean, reason: string?): { [string]: any }
	return { ok = ok, reason = reason, vue = vue(data) }
end

function ArbreService.etat(player: Player): any
	local data = profil(player)
	if data == nil then
		return { ok = false, reason = "indisponible" }
	end
	return reponse(data, true, nil)
end

function ArbreService.acheter(player: Player, id: string): any
	local data = profil(player)
	if data == nil then
		return { ok = false, reason = "indisponible" }
	end
	local ok, reason = ArbreMarque.acheter(data, id)
	if ok then
		AuditLog.record("arbre_achat", { userId = player.UserId, noeud = id })
		ProgressionService.pushInitial(player) -- les stats ont changé
	end
	return reponse(data, ok, reason)
end

function ArbreService.reinitialiser(player: Player, secteur: number): any
	local data = profil(player)
	if data == nil then
		return { ok = false, reason = "indisponible" }
	end
	local cout = prix(data.level, secteur ~= 0)
	-- Des écus proposés dans un échange ne se dépensent pas.
	if data.ecus - TradeGel.frozenEcus(player) < cout then
		return reponse(data, false, "in_trade")
	end
	local ok, reason, rendus = ArbreMarque.reinitialiser(data, secteur, cout)
	if ok then
		AuditLog.record(
			"arbre_reset",
			{ userId = player.UserId, secteur = secteur, noeuds = rendus, cost = cout }
		)
		ProgressionService.pushInitial(player)
	end
	return reponse(data, ok, reason)
end

function ArbreService.start()
	if started or (ServerConfig.features :: any).arbreMarque ~= true then
		return
	end
	started = true
	RemoteService.on("ArbreEtat", ArbreService.etat)
	RemoteService.on("ArbreAcheter", ArbreService.acheter)
	RemoteService.on("ArbreReinitialiser", ArbreService.reinitialiser)
end

return ArbreService
