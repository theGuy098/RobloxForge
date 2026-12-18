--!strict
-- Canaux de chat : commandes, normalisation, cadence, anti-spam, mute, blocage et routage.
-- Logique pure : l'horloge (`sentAt`, en secondes) et l'état d'émission sont fournis par l'appelant.
--
-- EXIGENCE DE SÉCURITÉ : ce module ne filtre JAMAIS le contenu lui-même. Tout message accepté ici
-- doit passer par TextService:FilterStringAsync côté serveur (service Roblox) avant d'être affiché
-- à un autre joueur. `ChatChannels.needsFilter` renvoie donc toujours vrai.

local SocialConfig = (require :: any)(
	if game ~= nil then script.Parent.Parent.data.SocialConfig else "../data/SocialConfig"
)

export type SenderState = {
	-- Jetons du seau : un message en consomme un, ils se remplissent avec le temps (plafond = rafale).
	tokens: number,
	lastAt: number,
	-- Dernier message (en minuscules) et nombre de fois qu'il a été envoyé d'affilée.
	lastKey: string?,
	repeats: number,
	-- Instant de fin du mute ; 0 quand le joueur n'est pas muet.
	mutedUntil: number,
}

export type Message = {
	senderId: number,
	text: string,
	sentAt: number,
	-- Renseignés par le service pour les canaux « groupe » et « guilde ».
	groupId: string?,
	guildId: string?,
}

export type Recipient = {
	userId: number,
	-- Distance au joueur émetteur, en studs. Absente = hors de portée pour le canal local.
	distance: number?,
	groupId: string?,
	guildId: string?,
	-- Liste de blocage du destinataire : identifiants bloqués, sous forme { [userId] = true }.
	blockList: { [number]: boolean }?,
}

local ChatChannels = {}

ChatChannels.CHANNELS = { "local", "group", "guild", "trade", "system" }

-- Le canal « système » n'a aucune commande joueur : il ne sert qu'aux annonces du serveur.
local function isTime(value: any): boolean
	return type(value) == "number" and value == value and math.abs(value) < math.huge
end

local function isUserId(value: any): boolean
	return type(value) == "number"
		and value > 0
		and value < math.huge
		and math.floor(value) == value
end

-- Un état vide, prêt pour le premier message du joueur.
function ChatChannels.newState(now: number): SenderState
	return {
		tokens = SocialConfig.chat.burst,
		lastAt = now,
		lastKey = nil,
		repeats = 0,
		mutedUntil = 0,
	}
end

-- Espaces normalisés : espaces réduits à un seul, bords coupés, caractères de contrôle retirés.
-- Un message qui n'est que des espaces devient vide, donc refusé plus loin.
function ChatChannels.normalize(text: string): string
	local collapsed = string.gsub(text, "%s+", " ")
	collapsed = string.gsub(collapsed, "%c", "")
	return string.match(collapsed, "^%s*(.-)%s*$") or ""
end

-- Reconnaît une commande de canal en tête du message : « /g », « /p », « /l » ou « /t ».
-- Renvoie (canal, texte sans la commande), ou (nil, texte d'origine) s'il n'y a pas de commande connue.
function ChatChannels.parse(text: string): (string?, string)
	local letter, rest = string.match(text, "^/(%a)(%s.*)$")
	if letter == nil then
		letter = string.match(text, "^/(%a)$")
		rest = ""
	end
	if letter == nil then
		return nil, text
	end
	local channel = SocialConfig.chat.commands[string.lower(letter)]
	if channel == nil then
		return nil, text
	end
	return channel, rest or ""
end

-- Exigence de filtrage : toujours vraie. Le filtrage réel est fait par le service (TextService).
function ChatChannels.needsFilter(_message: Message): boolean
	return true
end

-- Vrai si `senderId` figure dans la liste de blocage du destinataire.
function ChatChannels.isBlocked(blockList: { [number]: boolean }?, senderId: number): boolean
	return blockList ~= nil and blockList[senderId] == true
end

-- Calcule le nouvel état de cadence à l'instant `now`, sans consommer de jeton.
local function refilled(state: SenderState, now: number): SenderState
	local elapsed = math.max(0, now - state.lastAt)
	-- Division (et non multiplication par l'inverse) : 1,5 s donne exactement un jeton.
	local tokens = math.min(
		SocialConfig.chat.burst,
		state.tokens + elapsed / SocialConfig.chat.intervalSeconds
	)
	return {
		tokens = tokens,
		lastAt = now,
		lastKey = state.lastKey,
		repeats = state.repeats,
		mutedUntil = state.mutedUntil,
	}
end

-- Routage d'un message. Renvoie (destinataires, raison ou nil, nouvel état d'émission).
--   - destinataires : identifiants qui reçoivent le message (liste vide si refusé ou si personne n'est là) ;
--   - raison : texte d'erreur quand le message est refusé, nil sinon ;
--   - nouvel état : à conserver pour le prochain message du même joueur. L'état reçu n'est jamais modifié.
function ChatChannels.route(
	message: Message,
	senderState: SenderState,
	recipients: { Recipient }
): ({ number }, string?, SenderState)
	if not isUserId(message.senderId) or not isTime(message.sentAt) then
		return {}, "message invalide", senderState
	end

	-- Sans commande reconnue, le message part sur le canal local.
	local parsedChannel, rawBody = ChatChannels.parse(message.text)
	local channel: string = parsedChannel or "local"

	local body = ChatChannels.normalize(rawBody)
	local length = utf8.len(body)
	if length == nil then
		return {}, "texte invalide", senderState
	end
	if length < SocialConfig.chat.minLength then
		return {}, "message vide", senderState
	end
	if length > SocialConfig.chat.maxLength then
		return {}, "message trop long", senderState
	end

	if channel == "group" and message.groupId == nil then
		return {}, "pas de groupe", senderState
	end
	if channel == "guild" and message.guildId == nil then
		return {}, "pas de guilde", senderState
	end

	-- Mute en cours : rien ne part, et l'état reste tel quel.
	if message.sentAt < senderState.mutedUntil then
		return {}, "muet temporairement", senderState
	end

	-- Cadence : un jeton par message. Un refus pour cadence ne consomme rien.
	local state = refilled(senderState, message.sentAt)
	if state.tokens < 1 then
		return {}, "envoi trop rapide", state
	end
	state.tokens -= 1

	-- Anti-spam : le même message envoyé plusieurs fois de suite déclenche un mute.
	local key = string.lower(body)
	if key == state.lastKey then
		state.repeats += 1
	else
		state.lastKey = key
		state.repeats = 1
	end
	if state.repeats >= SocialConfig.chat.repeatLimit then
		state.mutedUntil = message.sentAt + SocialConfig.chat.muteSeconds
		state.repeats = 0
		state.lastKey = nil
		return {},
			"messages répétés : muet pendant " .. SocialConfig.chat.muteSeconds .. " s",
			state
	end

	local delivered: { number } = {}
	for _, recipient in recipients do
		if
			recipient.userId ~= message.senderId
			and not ChatChannels.isBlocked(recipient.blockList, message.senderId)
		then
			if ChatChannels.reaches(channel, message, recipient) then
				table.insert(delivered, recipient.userId)
			end
		end
	end
	return delivered, nil, state
end

-- Un destinataire est-il concerné par ce message, selon le canal ?
function ChatChannels.reaches(channel: string, message: Message, recipient: Recipient): boolean
	if channel == "local" then
		return recipient.distance ~= nil and recipient.distance <= SocialConfig.chat.localRadius
	end
	if channel == "group" then
		return message.groupId ~= nil and recipient.groupId == message.groupId
	end
	if channel == "guild" then
		return message.guildId ~= nil and recipient.guildId == message.guildId
	end
	-- « trade » : tout le serveur. « system » : annonces serveur (maintenance, événements), elles
	-- aussi destinées à tous les joueurs connectés. Aucune commande ne mène à ce canal : seul le
	-- serveur peut l'émettre, la distance et le groupe du destinataire n'entrent donc pas en jeu.
	return channel == "trade" or channel == "system"
end

return ChatChannels
