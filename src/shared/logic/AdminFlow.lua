--!strict
-- Déroulé pur d'une commande d'administration, de la réception à la journalisation. Aucun service
-- Roblox ici : l'exécution réelle est injectée (`executors`), l'horloge aussi (`now`), et le joueur est
-- transmis tel quel (`actor`) pour que le service applique l'action à la bonne personne.
--
-- Ordre des contrôles, du moins coûteux au plus engagé :
--  1. droits : un non-administrateur est refusé EN SILENCE (aucune réponse, aucune indication) ;
--  2. analyse stricte de la ligne (format fermé, bornes) ;
--  3. droits sur la commande (AdminCommands.authorize) ;
--  4. action disponible : une commande sans exécuteur répond « non disponible » ;
--  5. rejeu : une ligne identique dans les secondes précédentes est ignorée (double envoi, clic répété) ;
--  6. cadence : au plus MAX_PER_WINDOW actions par fenêtre de WINDOW_SECONDS ;
--  7. exécution protégée par pcall, puis journal avec l'identité de l'administrateur.
--
-- Un nom envoyé par le client n'est jamais utilisé pour décider d'un droit : seul le UserId compte.

local AdminCommands = require("./AdminCommands")
local AdminPolicy = require("./AdminPolicy")

export type Executor = (args: { [string]: any }, actor: any) -> (boolean, string?)
export type Executors = { [string]: Executor }

-- Mémoire de l'administrateur entre deux commandes : fenêtre de cadence et dernière ligne acceptée.
export type State = {
	windowStart: number,
	count: number,
	lastText: string?,
	lastAt: number?,
}

export type Request = {
	actorId: any,
	actor: any,
	text: any,
	-- Politique construite par AdminPolicy.fromAdminConfig (administrateurs seuls).
	policy: any,
	executors: Executors,
	state: State?,
	now: number,
}

export type Outcome = {
	-- Vrai seulement si l'action a été exécutée avec succès.
	accepted: boolean,
	-- Vrai pour un refus qui ne doit pas être signalé au client (non-administrateur, console inactive).
	silent: boolean,
	-- Code stable : `ok`, un code d'analyse, `not_admin`, `replay`, `rate_limited`, `unavailable`, etc.
	code: string,
	state: State,
	auditLine: string?,
}

-- Fenêtre de cadence : au plus MAX_PER_WINDOW actions exécutées pendant WINDOW_SECONDS. Une dizaine de
-- secondes suffit à un administrateur humain ; au-delà, la rafale est traitée comme une erreur ou un abus.
local WINDOW_SECONDS = 10
local MAX_PER_WINDOW = 5
-- Une ligne identique reçue dans ce délai est un rejeu : un double envoi ne doit pas tout exécuter deux fois.
local REPLAY_SECONDS = 2

local AdminFlow = {}

AdminFlow.WINDOW_SECONDS = WINDOW_SECONDS
AdminFlow.MAX_PER_WINDOW = MAX_PER_WINDOW
AdminFlow.REPLAY_SECONDS = REPLAY_SECONDS

-- État initial d'un administrateur, à partir de l'instant `now`.
function AdminFlow.newState(now: number): State
	return { windowStart = now, count = 0, lastText = nil, lastAt = nil }
end

-- Refus sans exécution, journalisé avec son code. `silent` masque la réponse au client.
local function refused(
	state: State,
	actorId: any,
	code: string,
	now: number,
	silent: boolean
): Outcome
	return {
		accepted = false,
		silent = silent,
		code = code,
		state = state,
		auditLine = AdminCommands.auditLine(actorId, nil, "refus:" .. code, now),
	}
end

-- Ligne saisie sans espaces de bord : c'est elle qui sert à détecter un rejeu.
local function normalized(text: string): string
	return string.match(text, "^%s*(.-)%s*$") or ""
end

-- Traite une ligne reçue d'un joueur. Ne lève jamais d'erreur : tout incident donne un Outcome.
function AdminFlow.handle(request: Request): Outcome
	local now = request.now
	local state = request.state or AdminFlow.newState(now)
	local actorId = request.actorId
	local policy = request.policy

	-- Console inactive : aucun administrateur configuré. Rien n'est exécuté, rien n'est révélé.
	if type(policy) ~= "table" or type(policy.userIds) ~= "table" or #policy.userIds == 0 then
		return refused(state, actorId, "disabled", now, true)
	end
	if not AdminPolicy.isAdmin(actorId, policy) then
		return refused(state, actorId, "not_admin", now, true)
	end

	local command, parseError = AdminCommands.parse(request.text)
	if command == nil then
		-- Un administrateur qui se trompe de syntaxe reçoit le code d'erreur pour corriger sa ligne.
		return refused(state, actorId, parseError or "invalid_input", now, false)
	end

	local allowed, denyReason = AdminCommands.authorize(actorId, command, policy)
	if not allowed then
		return refused(state, actorId, denyReason or "not_authorized", now, true)
	end

	local action = request.executors[command.name]
	if action == nil then
		-- Commande reconnue mais sans branchement disponible : elle n'est pas exécutée ni comptée.
		return refused(state, actorId, "unavailable", now, false)
	end

	local text = normalized(request.text)
	if state.lastText == text and state.lastAt ~= nil and now - state.lastAt <= REPLAY_SECONDS then
		return refused(state, actorId, "replay", now, false)
	end

	-- Nouvelle fenêtre si la précédente est échue, ou si l'horloge a reculé (valeur à ignorer).
	local window = state
	if now - state.windowStart >= WINDOW_SECONDS or now < state.windowStart then
		window = AdminFlow.newState(now)
	end
	if window.count >= MAX_PER_WINDOW then
		return refused(window, actorId, "rate_limited", now, false)
	end

	-- Une erreur dans un exécuteur ne doit ni couper la console ni révéler son détail au client.
	local called, ran, detail = pcall(action, command.args, request.actor)
	local accepted = called and ran == true
	local code = "ok"
	if not called then
		code = "error"
	elseif not accepted then
		code = if type(detail) == "string" and detail ~= "" then detail else "failed"
	end

	local nextState: State = {
		windowStart = window.windowStart,
		count = window.count + 1,
		lastText = text,
		lastAt = now,
	}
	return {
		accepted = accepted,
		silent = false,
		code = code,
		state = nextState,
		auditLine = AdminCommands.auditLine(actorId, command, code, now),
	}
end

return AdminFlow
