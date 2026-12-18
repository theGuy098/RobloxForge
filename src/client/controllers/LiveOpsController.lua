--!strict
-- Côté client : affiche les notes de patch non vues à la connexion, puis signale la version lue à la fermeture.
-- Le serveur décide de tout (quelles versions, quelle version est retenue comme vue). Ce contrôleur n'envoie
-- que « j'ai lu telle version » et, pour un futur écran de retour, le retour joueur (sendFeedback).
-- Chaque appel aux remotes et à l'interface passe par pcall : une erreur n'interrompt jamais le jeu.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveOpsFlow = require(Shared.logic.LiveOpsFlow)
local RemoteClient = require(script.Parent.RemoteClient)
local PatchNotesPopup = require(script.Parent.Parent.ui.PatchNotesPopup)

local LiveOpsController = {}

-- Plafond de fréquence des notes, pour éviter qu'une liste déformée ouvre une fenêtre démesurée.
local MAX_SHOWN_VERSIONS = LiveOpsFlow.MAX_NOTES_SENT
-- Bornes du compteur « masqué » reçu du serveur : un nombre fini et positif.
local MAX_HIDDEN = 1000

local started = false
-- Liste déjà proposée pendant cette session : la même liste n'ouvre pas la fenêtre une seconde fois.
local shownKey: string? = nil

-- Lit le message du serveur. Renvoie les versions et le nombre masqué ; une forme incorrecte donne nil.
local function readPayload(payload: any): ({ string }?, number)
	if typeof(payload) ~= "table" or typeof(payload.versions) ~= "table" then
		return nil, 0
	end
	local versions: { string } = {}
	for _, version in payload.versions do
		if typeof(version) ~= "string" or #versions >= MAX_SHOWN_VERSIONS then
			return nil, 0
		end
		table.insert(versions, version)
	end
	local hidden = 0
	if
		typeof(payload.hidden) == "number"
		and payload.hidden >= 0
		and payload.hidden <= MAX_HIDDEN
	then
		hidden = math.floor(payload.hidden)
	end
	return versions, hidden
end

local function onPending(payload: any)
	local versions, hidden = readPayload(payload)
	if versions == nil or #versions == 0 then
		return
	end
	local key = table.concat(versions, ",") .. "|" .. tostring(hidden)
	if key == shownKey then
		return
	end
	shownKey = key
	-- À la fermeture, seule la version la plus récente est signalée : le serveur garde la plus récente vue.
	local latest = versions[1]
	local ok, err = pcall(function(): any
		PatchNotesPopup.show(versions, hidden, function(): any
			RemoteClient.fire("PatchNotesSeen", latest)
			return nil
		end)
		return nil
	end)
	if not ok then
		warn(
			"[RobloxForge] LiveOpsController : fenêtre des notes indisponible : " .. tostring(err)
		)
	end
end

-- Écoute les notes envoyées par le serveur et demande celles déjà prêtes. Idempotent.
-- Les deux voies sont nécessaires : un envoi peut partir avant que ce contrôleur n'écoute, et la demande
-- peut arriver avant que le profil ne soit chargé (dans ce cas le serveur ne répond pas et l'envoi suit).
function LiveOpsController.start()
	if started then
		return
	end
	started = true
	RemoteClient.listen("PatchNotesPending", function(payload: any)
		local ok, err = pcall(function(): any
			onPending(payload)
			return nil
		end)
		if not ok then
			warn("[RobloxForge] LiveOpsController : " .. tostring(err))
		end
	end)
	local ok, result = RemoteClient.invoke("PatchNotesRequest")
	if ok then
		onPending(result)
	end
end

-- Envoie un retour joueur. Renvoie true si le serveur l'a accepté ; sinon false et la raison renvoyée.
-- Aucun écran ne l'appelle encore : l'interface de retour n'est pas dans ce lot (voir docs/liveops_integration.md).
function LiveOpsController.sendFeedback(category: string, text: string): (boolean, string?)
	local ok, result = RemoteClient.invoke("FeedbackSend", category, text)
	if not ok or typeof(result) ~= "table" then
		return false, "noResponse"
	end
	if result.ok == true then
		return true, nil
	end
	return false, if typeof(result.reason) == "string" then result.reason else "refused"
end

return LiveOpsController
