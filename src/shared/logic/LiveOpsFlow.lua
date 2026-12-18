--!strict
-- Flux des notes de patch et des retours joueurs (logique pure) : quelles versions montrer à un joueur,
-- quelle version il a vue, et si un retour envoyé est recevable.
--
-- Rien ici ne lit le profil ni ne parle au réseau. LiveOpsService lit `patchNotesSeen`, applique le
-- résultat, puis fait passer le texte par le filtrage Roblox (TextService) avant de le retenir.
-- L'horloge est passée en paramètre (secondes Unix), comme dans Feedback.
--
-- Règles propres à ce flux. Quand une règle de Feedback est plus souple, c'est la plus stricte qui s'applique :
-- - texte de 300 caractères au plus (Feedback accepte 500) ;
-- - fréquence : celle de Feedback (un retour toutes les 2 minutes, 10 par jour UTC), plus stricte
--   que la règle « 1 par minute » demandée pour l'entrée en jeu.

local PatchNotes = (require :: any)(
	if game ~= nil then script.Parent.PatchNotes else "./PatchNotes"
)
local Feedback = (require :: any)(if game ~= nil then script.Parent.Feedback else "./Feedback")

type Entry = {
	version: string,
	date: string,
	title: string,
	sections: { any },
}

export type FeedbackState = {
	lastAt: number?,
	day: number?,
	countToday: number,
}

export type Submission = {
	category: string,
	text: string,
	context: any,
}

local LiveOpsFlow = {}

-- Catégories proposées au joueur. Même ensemble que Feedback.CATEGORIES (vérifié par les tests), dans un ordre fixe.
LiveOpsFlow.CATEGORIES = { "bug", "idée", "équilibrage", "autre" }
-- Longueur maximale d'un retour saisi en jeu, en caractères.
LiveOpsFlow.MAX_TEXT_CHARS = 300
-- Un caractère UTF-8 occupe au plus 4 octets : cette limite d'octets du remote couvre tout texte accepté.
LiveOpsFlow.MAX_TEXT_BYTES = 4 * LiveOpsFlow.MAX_TEXT_CHARS
-- Nombre maximal de versions envoyées d'un coup au client. Les plus anciennes ne sont que comptées.
-- Cinq versions tiennent largement dans une fenêtre ; au-delà, la liste ferait grossir inutilement le message.
LiveOpsFlow.MAX_NOTES_SENT = 5

local function isCategory(value: any): boolean
	for _, category in LiveOpsFlow.CATEGORIES do
		if value == category then
			return true
		end
	end
	return false
end

-- Vrai si `version` est une version valide présente dans les données. Une version inventée n'est jamais acceptée.
local function isKnownVersion(entries: { Entry }, version: any): boolean
	if PatchNotes.parseVersion(version) == nil then
		return false
	end
	for _, entry in entries do
		if entry.version == version then
			return true
		end
	end
	return false
end

-- Versions à montrer au joueur : celles plus récentes que sa version vue, la plus récente en premier.
-- Sans version vue (première connexion, ou valeur illisible), toutes les versions sont à montrer.
-- `hidden` compte les versions qui dépassent MAX_NOTES_SENT.
function LiveOpsFlow.pending(
	entries: { Entry },
	lastSeen: any
): { versions: { string }, hidden: number }
	local unseen = PatchNotes.unseen(entries, lastSeen)
	local versions: { string } = {}
	for index, entry in unseen do
		if index > LiveOpsFlow.MAX_NOTES_SENT then
			break
		end
		table.insert(versions, entry.version)
	end
	return { versions = versions, hidden = #unseen - #versions }
end

-- Nouvelle valeur de `patchNotesSeen` après que le client a signalé avoir lu `claimed`.
-- La valeur ne recule jamais : une version plus ancienne ou égale laisse la valeur actuelle.
-- Renvoie la valeur à stocker, et une raison si la demande est refusée (la valeur actuelle est alors renvoyée).
function LiveOpsFlow.acceptSeen(entries: { Entry }, lastSeen: any, claimed: any): (string, string?)
	local current = if type(lastSeen) == "string" then lastSeen else ""
	if PatchNotes.parseVersion(claimed) == nil then
		return current, "invalidVersion"
	end
	if not isKnownVersion(entries, claimed) then
		return current, "unknownVersion"
	end
	-- Une valeur actuelle illisible ne bloque pas : la version valide remplace simplement cette valeur.
	if PatchNotes.parseVersion(current) == nil then
		return claimed :: string, nil
	end
	if PatchNotes.compare(claimed, current) == 1 then
		return claimed :: string, nil
	end
	return current, nil
end

-- Contrôle un retour reçu du client. Renvoie le retour prêt à être filtré et enregistré, avec le contexte
-- de la liste blanche, et l'état de limitation à enregistrer une fois le filtrage réussi.
-- En cas de refus : nil, la raison (un code court, à traduire par l'appelant), et aucun état n'est produit.
-- `input` est la table brute du client ({ category, text }) : rien d'autre n'en est lu.
function LiveOpsFlow.prepareFeedback(
	input: any,
	context: any,
	state: FeedbackState,
	now: number
): (Submission?, string?, FeedbackState?)
	-- La fréquence est vérifiée d'abord : un joueur qui spamme ne fait travailler aucune autre validation.
	local allowed, rateReason = Feedback.canSubmit(state, now)
	if not allowed then
		return nil, rateReason
	end
	if type(input) ~= "table" then
		return nil, "invalidInput"
	end
	local category = input.category
	if not isCategory(category) then
		return nil, "invalidCategory"
	end
	if type(input.text) ~= "string" then
		return nil, "invalidText"
	end
	-- Même nettoyage que Feedback (espaces, caractères de contrôle) avant de mesurer le texte.
	local cleaned =
		Feedback.normalize({ category = category, text = input.text, context = nil }).text
	local length = utf8.len(cleaned)
	if length == nil then
		return nil, "invalidText"
	end
	if length == 0 then
		return nil, "emptyText"
	end
	if length < Feedback.MIN_CHARS then
		return nil, "textTooShort"
	end
	if length > LiveOpsFlow.MAX_TEXT_CHARS then
		return nil, "textTooLong"
	end
	-- Catégorie, longueur et texte sont déjà contrôlés ci-dessus : le seul refus restant de Feedback.validate
	-- est la présence d'un lien.
	local submission = { category = category, text = cleaned, context = nil }
	local valid = Feedback.validate(submission)
	if not valid then
		return nil, "linkNotAllowed"
	end
	return Feedback.attachContext(submission, context), nil, Feedback.recordSubmission(state, now)
end

return LiveOpsFlow
