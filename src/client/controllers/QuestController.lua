--!strict
-- Contrôleur client de la quête principale et du tutoriel. Il écoute QuestState, garde le dernier état
-- reçu et prévient les abonnés. Aucune interface ici : le HUD s'abonne. Il n'envoie que des intentions
-- (passer le tutoriel, choisir la quête suivie) ; le serveur valide tout, et ce contrôleur ne valide
-- jamais une étape. Toute écoute, tout envoi et tout abonné passent par pcall.

local RemoteClient = require(script.Parent.RemoteClient)

local QuestController = {}

local started = false
local listening: RBXScriptConnection? = nil
local state: any = nil
local nextSubscriberId = 0
local subscribers: { [number]: (any) -> () } = {}

-- Vérifie la forme minimale d'un QuestState reçu. Une charge inattendue est ignorée.
local function isView(value: any): boolean
	return typeof(value) == "table"
		and typeof(value.tutorial) == "table"
		and typeof(value.messages) == "table"
end

-- Appelle chaque abonné séparément : un abonné fautif ne doit pas empêcher les autres d'être prévenus.
local function dispatch(view: any)
	for _, callback in subscribers do
		local ok, err = pcall(function()
			callback(view)
		end)
		if not ok then
			warn("[RobloxForge] QuestController : abonné en erreur : " .. tostring(err))
		end
	end
end

local function onState(payload: any)
	if not isView(payload) then
		return
	end
	state = payload
	dispatch(payload)
end

-- Démarre l'écoute de QuestState. Sans effet si elle est déjà active.
function QuestController.start()
	if started then
		return
	end
	started = true
	local ok, connection = pcall(function()
		return RemoteClient.listen("QuestState", onState)
	end)
	if ok then
		listening = connection
	else
		warn("[RobloxForge] QuestController : écoute impossible : " .. tostring(connection))
	end
end

-- Dernier état reçu, ou nil tant que le serveur n'a rien envoyé.
function QuestController.getState(): any
	return state
end

-- Abonne une fonction aux changements. Renvoie la fonction qui annule l'abonnement.
function QuestController.onChanged(callback: (any) -> ()): () -> ()
	nextSubscriberId += 1
	local id = nextSubscriberId
	subscribers[id] = callback
	return function()
		subscribers[id] = nil
	end
end

-- Journal complet reçu (toutes les quêtes connues du serveur). Compatibilité : un état sans `journal`
-- (ancienne version du serveur) donne simplement une liste vide.
function QuestController.getJournal(): { any }
	if state ~= nil and typeof(state.journal) == "table" then
		return state.journal
	end
	return {}
end

-- Identifiant de la quête suivie, ou nil si rien n'est suivi ou si le serveur ne le transmet pas.
function QuestController.getTrackedId(): string?
	if state ~= nil and typeof(state.trackedId) == "string" then
		return state.trackedId
	end
	return nil
end

-- Demande de passer l'étape en cours (« step ») ou tout le tutoriel (« tutorial »).
function QuestController.skipTutorial(choice: string): boolean
	local ok, sent = pcall(RemoteClient.fire, "TutorialSkip", choice)
	return ok and sent == true
end

-- Suit une quête du journal (identifiant), ou ne suit plus rien avec une chaîne vide.
function QuestController.track(questId: string): boolean
	local ok, sent = pcall(RemoteClient.fire, "QuestTrack", questId)
	return ok and sent == true
end

-- Coupe l'écoute du remote. Le contrôleur peut être redémarré ensuite.
function QuestController.stop()
	if listening ~= nil then
		pcall(function()
			listening:Disconnect()
		end)
		listening = nil
	end
	started = false
end

return QuestController
