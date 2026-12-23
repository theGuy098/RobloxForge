--!strict
-- Côté client : reçoit le résumé de la dernière mort et le transmet à des callbacks. Aucune interface ici :
-- un écran s'abonne via onDeathState. Le client ne décide de rien et n'envoie aucune requête.
-- Chaque callback passe par pcall : une erreur d'affichage n'interrompt jamais le jeu.

local RemoteClient = require(script.Parent.RemoteClient)

local DeathController = {}

export type DeathSummary = {
	cause: string,
	xpLost: number,
	levelsLost: number,
	durabilityLossPct: number,
	damagedItems: number,
	brokenItems: number,
	droppedItems: number,
}

local lastSummary: DeathSummary? = nil
local callbacks: { (DeathSummary) -> any } = {}
local started = false

-- Vrai si la valeur est un nombre fini et positif ou nul : un résumé aberrant est ignoré.
local function isCount(value: any): boolean
	return typeof(value) == "number" and value == value and value >= 0 and value < math.huge
end

-- Convertit le payload reçu en résumé. Un payload mal formé donne nil et n'est pas retenu.
local function toSummary(payload: any): DeathSummary?
	if typeof(payload) ~= "table" then
		return nil
	end
	if
		not isCount(payload.xpLost)
		or not isCount(payload.levelsLost)
		or not isCount(payload.durabilityLossPct)
		or not isCount(payload.damagedItems)
		or not isCount(payload.brokenItems)
		or not isCount(payload.droppedItems)
	then
		return nil
	end
	return {
		cause = if payload.cause == "player" then "player" else "monster",
		xpLost = payload.xpLost,
		levelsLost = payload.levelsLost,
		durabilityLossPct = payload.durabilityLossPct,
		damagedItems = payload.damagedItems,
		brokenItems = payload.brokenItems,
		droppedItems = payload.droppedItems,
	}
end

local function notify(summary: DeathSummary)
	for _, callback in callbacks do
		local ok, err = pcall(callback, summary)
		if not ok then
			warn("[RobloxForge] DeathController : callback en erreur : " .. tostring(err))
		end
	end
end

-- Abonne une fonction aux résumés de mort. Renvoie la fonction qui retire l'abonnement.
function DeathController.onDeathState(callback: (DeathSummary) -> ()): () -> ()
	table.insert(callbacks, callback)
	return function()
		local index = table.find(callbacks, callback)
		if index ~= nil then
			table.remove(callbacks, index)
		end
	end
end

-- Dernier résumé reçu (nil tant qu'il n'y a pas eu de mort depuis la connexion).
function DeathController.getLastSummary(): DeathSummary?
	return lastSummary
end

function DeathController.start()
	if started then
		return
	end
	started = true
	task.spawn(function()
		local ok, err = pcall(function()
			RemoteClient.listen("DeathState", function(payload: any)
				local summary = toSummary(payload)
				if summary == nil then
					return
				end
				lastSummary = summary
				notify(summary)
			end)
		end)
		if not ok then
			warn("[RobloxForge] DeathController : écoute impossible : " .. tostring(err))
		end
	end)
end

return DeathController
