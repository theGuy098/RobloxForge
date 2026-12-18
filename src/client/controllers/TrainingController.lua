--!strict
-- Contrôleur client du mannequin d'entraînement : écoute TrainingStats, contrôle chaque relevé avec
-- TrainingFlow.readPayload et garde le dernier relevé valide. Aucune interface ici : un HUD s'abonne à
-- onUpdate ou lit latest(). Le serveur décide de tout ; ce contrôleur n'affiche jamais un relevé mal formé.
-- Toute écoute et tout abonné passent par pcall : une erreur n'en casse aucun autre.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local TrainingFlow = require(Shared.logic.TrainingFlow)
local RemoteClient = require(script.Parent.RemoteClient)

local TrainingController = {}

local started = false
local current: TrainingFlow.Stats? = nil
local nextSubscriberId = 0
local subscribers: { [number]: (TrainingFlow.Stats) -> () } = {}

-- Appelle chaque abonné séparément : un abonné fautif ne doit pas empêcher les autres d'être prévenus.
local function dispatch(stats: TrainingFlow.Stats)
	for _, callback in subscribers do
		local ok, err = pcall(function()
			callback(stats)
		end)
		if not ok then
			warn("[RobloxForge] TrainingController : abonné en erreur : " .. tostring(err))
		end
	end
end

local function onStats(payload: any)
	local stats, reason = TrainingFlow.readPayload(payload)
	if stats == nil then
		warn(
			"[RobloxForge] TrainingController : TrainingStats ignoré (" .. tostring(reason) .. ")"
		)
		return
	end
	current = stats
	dispatch(stats)
end

-- Écoute le remote serveur. Démarré en tâche séparée : RemoteClient attend le dossier des remotes.
function TrainingController.start()
	if started then
		return
	end
	started = true
	task.spawn(function()
		local ok, err = pcall(function()
			local connection = RemoteClient.listen("TrainingStats", onStats)
			if connection == nil then
				warn("[RobloxForge] TrainingController : remote TrainingStats absent")
			end
		end)
		if not ok then
			warn("[RobloxForge] TrainingController : " .. tostring(err))
		end
	end)
end

-- Dernier relevé reçu, ou nil si aucun combat n'a encore été relevé.
function TrainingController.latest(): TrainingFlow.Stats?
	return current
end

-- Abonnement aux nouveaux relevés. Renvoie une fonction qui annule l'abonnement.
function TrainingController.onUpdate(callback: (TrainingFlow.Stats) -> ()): () -> ()
	nextSubscriberId += 1
	local id = nextSubscriberId
	subscribers[id] = callback
	return function()
		subscribers[id] = nil
	end
end

return TrainingController
