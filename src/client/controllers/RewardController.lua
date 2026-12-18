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

-- Progression d'un succès, telle que le serveur la transmet (AchievementProgress).
export type AchievementProgress = {
	id: string,
	current: number,
	target: number,
	obtained: boolean,
}

local dailyState: DailyState? = nil
local dailyCallbacks: { (DailyState) -> any } = {}
local unlockCallbacks: { (Unlock) -> any } = {}
local progressCallbacks: { (any) -> any } = {}
-- Progression par identifiant de succès. Vide tant que le serveur n'a rien envoyé (ancienne version comprise).
local achievementProgress: { [string]: AchievementProgress } = {}
local started = false

-- Vrai si la valeur est un nombre fini et positif ou nul : une progression aberrante est ignorée.
local function isCount(value: any): boolean
	return typeof(value) == "number" and value == value and value >= 0 and value < math.huge
end

-- Convertit une ligne reçue en progression. Une ligne mal formée donne nil et n'est pas retenue.
local function toProgress(row: any): AchievementProgress?
	if typeof(row) ~= "table" then
		return nil
	end
	if typeof(row.id) ~= "string" or row.id == "" then
		return nil
	end
	if not isCount(row.current) or not isCount(row.target) or typeof(row.obtained) ~= "boolean" then
		return nil
	end
	return { id = row.id, current = row.current, target = row.target, obtained = row.obtained }
end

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

-- Reçoit la progression complète : chaque envoi remplace le précédent (le serveur envoie toujours la liste
-- entière). Un champ `entries` absent vide la progression au lieu de garder une valeur périmée.
local function onAchievementProgress(payload: any)
	local nextProgress: { [string]: AchievementProgress } = {}
	if type(payload) == "table" and type(payload.entries) == "table" then
		for _, row in payload.entries do
			local progress = toProgress(row)
			if progress ~= nil then
				nextProgress[progress.id] = progress
			end
		end
	end
	achievementProgress = nextProgress
	notify(progressCallbacks, nextProgress)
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
		-- Écoute séparée : si ce remote manque, les déblocages ci-dessus restent écoutés.
		local progressOk, progressErr = pcall(function()
			RemoteClient.listen("AchievementProgress", onAchievementProgress)
		end)
		if not progressOk then
			warn(
				"[RobloxForge] RewardController : progression des succès indisponible : "
					.. tostring(progressErr)
			)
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

-- Progression des succès, indexée par identifiant (vide tant que le serveur n'a rien envoyé).
function RewardController.getAchievementProgress(): { [string]: AchievementProgress }
	return achievementProgress
end

-- Abonne une fonction aux changements de progression ; reçoit la table complète. Renvoie la fonction
-- qui retire l'abonnement.
function RewardController.onAchievementProgress(callback: (any) -> ()): () -> ()
	return subscribe(progressCallbacks, callback)
end

function RewardController.onDailyState(callback: (DailyState) -> ()): () -> ()
	return subscribe(dailyCallbacks, callback)
end

function RewardController.onAchievementUnlocked(callback: (Unlock) -> ()): () -> ()
	return subscribe(unlockCallbacks, callback)
end

return RewardController
