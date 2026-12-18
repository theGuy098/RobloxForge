--!strict
-- Service serveur des notes de patch et des retours joueurs. Les règles sont dans shared/logic/LiveOpsFlow
-- (et PatchNotes, Feedback) ; ce service ne fait que lire le profil, appliquer leurs décisions, filtrer le
-- texte et répondre aux remotes. Le client n'envoie ni identifiant ni contexte : tout est déduit ici.
-- Désactivé par défaut : ServerConfig.features.liveOps (voir docs/liveops_integration.md).
--
-- Données personnelles : seuls l'identifiant du joueur et le texte filtré d'un retour sont journalisés,
-- et la version lue est stockée dans le profil (patchNotesSeen). Rien d'autre n'est conservé.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local PatchNotesData = require(Shared.data.PatchNotesData)
local Feedback = require(Shared.logic.Feedback)
local LiveOpsFlow = require(Shared.logic.LiveOpsFlow)
local PatchNotes = require(Shared.logic.PatchNotes)
local AuditLog = require(script.Parent.AuditLog)
local DataService = require(script.Parent.Parent.persistence.DataService)
local PlayerService = require(script.Parent.PlayerService)
local RemoteService = require(script.Parent.Parent.remotes.RemoteService)

local LiveOpsService = {}

-- Horloge injectable : les tests la remplacent. Secondes Unix, comme la limitation de Feedback l'attend.
LiveOpsService.clock = os.time :: () -> number

-- État de limitation des retours, gardé pendant la session (non sauvegardé : une reconnexion le remet à zéro).
local feedbackStates: { [number]: Feedback.FeedbackState } = {}
-- Un seul retour à la fois par joueur : le filtrage TextService est asynchrone, deux envois pourraient
-- sinon passer la limitation avant que le premier ne soit enregistré.
local feedbackBusy: { [number]: boolean } = {}
local started = false

-- Les données de notes doivent être valides pour être montrées. Une entrée fautive désactive l'affichage
-- (au lieu d'afficher une note mal formée) et le signale dans le journal.
local function notesAreValid(): boolean
	local errors = PatchNotes.validate(PatchNotesData)
	if #errors > 0 then
		AuditLog.record("patch_notes_invalid", { count = #errors, first = errors[1] }, "warn")
		return false
	end
	return true
end

local notesValid = notesAreValid()

-- Notes non vues d'un profil. Renvoie une table vide si les données de notes sont invalides.
local function pendingFor(seen: any): { versions: { string }, hidden: number }
	if not notesValid then
		return { versions = {}, hidden = 0 }
	end
	return LiveOpsFlow.pending(PatchNotesData, seen)
end

local function pushPending(player: Player, seen: any)
	RemoteService.push(player, "PatchNotesPending", pendingFor(seen))
end

-- Filtrage officiel Roblox, fait avec l'identifiant de l'auteur AVANT tout stockage. Renvoie nil si le
-- filtre échoue : dans ce cas le retour est refusé, rien n'est gardé.
local function filterText(userId: number, text: string): string?
	local ok, result = pcall(function()
		local filtered = TextService:FilterStringAsync(text, userId)
		return filtered:GetNonChatStringForBroadcastAsync()
	end)
	if ok and type(result) == "string" then
		return result
	end
	-- Seule l'erreur est journalisée, jamais le texte du retour.
	AuditLog.record("feedback_filter_failed", { userId = userId, error = tostring(result) }, "warn")
	return nil
end

local function handleFeedback(
	player: Player,
	category: any,
	text: any
): { ok: boolean, reason: string? }
	local userId = player.UserId
	if DataService.get(player) == nil then
		return { ok = false, reason = "noProfile" }
	end
	if feedbackBusy[userId] then
		return { ok = false, reason = "busy" }
	end

	-- La version jointe au retour est celle de la dernière note publiée : le client n'envoie aucun contexte.
	local latest = PatchNotes.latest(PatchNotesData)
	local context = { version = if latest ~= nil then latest.version else nil }
	local state = feedbackStates[userId] or Feedback.newState()
	local submission, reason, nextState = LiveOpsFlow.prepareFeedback(
		{ category = category, text = text },
		context,
		state,
		LiveOpsService.clock()
	)
	if submission == nil or nextState == nil then
		AuditLog.record("feedback_refused", { userId = userId, reason = reason }, "info")
		return { ok = false, reason = reason }
	end

	feedbackBusy[userId] = true
	local filtered = filterText(userId, submission.text)
	feedbackBusy[userId] = nil
	if filtered == nil then
		return { ok = false, reason = "filterUnavailable" }
	end

	-- Le joueur a pu quitter pendant le filtrage : on ne garde alors plus rien pour lui.
	if player.Parent ~= Players then
		return { ok = false, reason = "noProfile" }
	end
	feedbackStates[userId] = nextState
	AuditLog.record("feedback_received", {
		userId = userId,
		category = submission.category,
		text = filtered,
		context = submission.context,
	})
	return { ok = true }
end

-- Le joueur a lu une version : on la retient seulement si elle est connue et plus récente que la version vue.
local function applySeen(player: Player, version: string)
	local data = DataService.get(player)
	if data == nil then
		return
	end
	local stored, reason = LiveOpsFlow.acceptSeen(PatchNotesData, data.patchNotesSeen, version)
	if reason ~= nil then
		AuditLog.record(
			"patch_notes_seen_refused",
			{ userId = player.UserId, reason = reason },
			"warn"
		)
		return
	end
	if stored ~= data.patchNotesSeen then
		data.patchNotesSeen = stored
		AuditLog.record("patch_notes_seen", { userId = player.UserId, version = stored })
	end
end

function LiveOpsService.start()
	if started then
		return
	end
	started = true

	-- Connexion : les notes non vues sont poussées une fois le profil chargé.
	PlayerService.onReady(function(player: Player, data: DataService.PlayerData)
		pushPending(player, data.patchNotesSeen)
	end)

	-- Le client peut demander les notes avant que le profil ne soit chargé : il reçoit alors rien et attend
	-- l'envoi de PatchNotesPending.
	RemoteService.on("PatchNotesRequest", function(player: Player): any
		local data = DataService.get(player)
		if data == nil then
			return nil
		end
		return pendingFor(data.patchNotesSeen)
	end)

	RemoteService.on("PatchNotesSeen", function(player: Player, version: string): any
		applySeen(player, version)
		return nil
	end)

	RemoteService.on("FeedbackSend", function(player: Player, category: string, text: string): any
		return handleFeedback(player, category, text)
	end)

	-- Départ : on oublie la limitation et l'état en attente du joueur.
	PlayerService.onLeaving(function(player: Player)
		feedbackStates[player.UserId] = nil
		feedbackBusy[player.UserId] = nil
	end)
end

return LiveOpsService
