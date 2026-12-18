--!strict
-- Côté client : reçoit l'état de la récompense quotidienne et les succès débloqués, puis les transmet à
-- des callbacks. Aucune interface ici : un écran s'abonne via onDailyState / onAchievementUnlocked.
-- Le client n'envoie que l'intention « réclamer » ; c'est le serveur qui décide du montant et du jour.
-- Chaque appel aux remotes et chaque callback passent par pcall : une erreur n'interrompt jamais le jeu.

local RemoteClient = require(script.Parent.RemoteClient)

local RewardController = {}

export type DailyState = {
	claimable: boolean,
	secondsUntilNext: number,
	streak: number,
	lastClaimDay: number,
	reward: { ecus: number, materials: { [string]: number } }?,
}

export type Unlock = {
	id: string,
	tier: string,
	ecus: number,
	title: string?,
	cosmetic: string?,
}

local dailyState: DailyState? = nil
local dailyCallbacks: { (DailyState) -> any } = {}
local unlockCallbacks: { (Unlock) -> any } = {}
local started = false

-- Appelle chaque callback séparément : un callback en erreur ne prive pas les autres de l'information.
local function notify<T>(callbacks: { (T) -> any }, payload: T)
	for _, callback in callbacks do
		local ok, err = pcall(callback, payload)
		if not ok then
			warn("[RobloxForge] RewardController : callback en erreur : " .. tostring(err))
		end
	end
end

-- Ajoute un callback et renvoie la fonction qui le retire.
local function subscribe<T>(callbacks: { (T) -> any }, callback: (T) -> ()): () -> ()
	table.insert(callbacks, callback)
	return function()
		local index = table.find(callbacks, callback)
		if index ~= nil then
			table.remove(callbacks, index)
		end
	end
end

-- Démarre l'écoute des remotes. Sans effet si déjà démarré. L'écoute tourne dans sa propre tâche :
-- RemoteClient.listen attend l'apparition des remotes, et l'appelant (le démarrage du client) ne doit pas attendre.
function RewardController.start()
	if started then
		return
	end
	started = true
	task.spawn(function()
		local ok, err = pcall(function()
			RemoteClient.listen("DailyRewardState", function(payload: any)
				if type(payload) ~= "table" then
					return
				end
				dailyState = payload
				notify(dailyCallbacks, payload)
			end)
			RemoteClient.listen("AchievementUnlocked", function(payload: any)
				if type(payload) ~= "table" then
					return
				end
				notify(unlockCallbacks, payload)
			end)
		end)
		if not ok then
			warn("[RobloxForge] RewardController : écoute impossible : " .. tostring(err))
		end
	end)
end

-- Dernier état de la récompense quotidienne reçu (nil tant que le serveur n'a rien envoyé).
function RewardController.getDailyState(): DailyState?
	return dailyState
end

-- Demande la réclamation du jour. Renvoie false si le remote est absent ; le résultat réel arrive
-- ensuite par DailyRewardState, que le serveur pousse après chaque tentative.
function RewardController.claimDaily(): boolean
	local ok, sent = pcall(RemoteClient.fire, "DailyRewardClaim")
	return ok and sent == true
end

function RewardController.onDailyState(callback: (DailyState) -> ()): () -> ()
	return subscribe(dailyCallbacks, callback)
end

function RewardController.onAchievementUnlocked(callback: (Unlock) -> ()): () -> ()
	return subscribe(unlockCallbacks, callback)
end

return RewardController
