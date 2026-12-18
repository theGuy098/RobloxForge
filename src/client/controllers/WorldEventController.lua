--!strict
-- Reçoit l'état des évènements mondiaux (remote WorldEventState, envoyé par WorldEventService) et le rend
-- accessible au reste du client : état courant et abonnements. Ce contrôleur n'affiche rien : le bandeau
-- est dans ui/WorldEventBanner. Désactivé par défaut (ServerConfig.features.worldEvents).

local RemoteClient = require(script.Parent.RemoteClient)

export type BossState = {
	id: string,
	name: string,
	zone: string,
	phase: string, -- prealerte, alerte, apparition, mort
	startsAt: number,
	endsAt: number,
	minutesLeft: number,
}

export type SeasonState = { id: string, name: string }

export type WorldEventState = {
	boss: BossState?,
	seasons: { SeasonState },
	nextSeason: { id: string, name: string, startsAt: number }?,
}

local WorldEventController = {}

local started = false
local current: WorldEventState? = nil
local listeners: { [number]: (WorldEventState) -> () } = {}
local nextListenerId = 0

-- Un état reçu doit ressembler à un instantané ; un paquet inattendu est ignoré, sans effacer le dernier bon.
local function isState(value: any): boolean
	return type(value) == "table" and type(value.seasons) == "table"
end

-- Démarre l'écoute du serveur. Idempotent : un second appel ne double pas l'écouteur.
function WorldEventController.start()
	if started then
		return
	end
	started = true
	local connection = RemoteClient.listen("WorldEventState", function(payload: any)
		if not isState(payload) then
			warn("[RobloxForge] WorldEventController : état invalide ignoré")
			return
		end
		local state = payload :: WorldEventState
		current = state
		for _, callback in listeners do
			pcall(callback, state)
		end
	end)
	if connection == nil then
		warn("[RobloxForge] WorldEventController : remote WorldEventState introuvable")
	end
end

-- Dernier état reçu, ou nil si le serveur n'a encore rien envoyé.
function WorldEventController.current(): WorldEventState?
	return current
end

-- S'abonne aux changements. Si un état est déjà connu, le callback le reçoit tout de suite. Renvoie la
-- fonction qui retire l'abonnement.
function WorldEventController.onChanged(callback: (WorldEventState) -> ()): () -> ()
	nextListenerId += 1
	local id = nextListenerId
	listeners[id] = callback
	if current ~= nil then
		pcall(callback, current)
	end
	return function()
		listeners[id] = nil
	end
end

return WorldEventController
