--!strict
-- Boîte à retours des joueurs (logique pure) : validation du texte, limitation de fréquence,
-- joint du contexte technique utile pour reproduire un bug.
--
-- Garanties :
-- - le contexte est une liste blanche : version, zone, niveau, préréglage graphique, fps.
--   Aucun nom, aucun UserId et aucun autre champ n'est jamais copié, même si l'appelant en fournit ;
-- - le texte est nettoyé (espaces et caractères de contrôle) avant d'être vérifié ;
-- - les liens sont refusés (http, www., .com). C'est une règle de forme, pas un filtre complet.
--
-- Filtrage obligatoire côté SERVEUR (hors de ce module) : tout texte saisi par un joueur et enregistré
-- pour être lu par l'équipe doit passer par le filtrage officiel de Roblox (TextService:FilterStringAsync),
-- fait avec l'UserId de l'auteur, AVANT d'être stocké. Ce module ne remplace pas ce filtrage.
--
-- L'horloge est passée en paramètre (secondes Unix). Aucun service Roblox n'est appelé.

local Feedback = {}

export type Submission = {
	category: string,
	text: string,
	context: Context?,
}

export type Context = {
	version: string?,
	zone: string?,
	level: number?,
	graphicsPreset: string?,
	fps: number?,
}

export type FeedbackState = {
	-- Instant (secondes Unix) du dernier retour accepté ; nil si aucun.
	lastAt: number?,
	-- Jour UTC (entier) du compteur `countToday`.
	day: number?,
	countToday: number,
}

Feedback.CATEGORIES =
	{ ["bug"] = true, ["idée"] = true, ["équilibrage"] = true, ["autre"] = true }
Feedback.MIN_CHARS = 10
Feedback.MAX_CHARS = 500
Feedback.COOLDOWN_SECONDS = 120
Feedback.DAILY_LIMIT = 10
Feedback.DAY_SECONDS = 86400

local MAX_VERSION_CHARS = 20
local MAX_ZONE_CHARS = 64
local MAX_PRESET_CHARS = 32
local MAX_LEVEL = 1000
local MAX_FPS = 1000
-- Fragments qui signalent un lien. Le mot « http » couvre aussi « https ».
local LINK_MARKERS = { "http", "www.", ".com" }

-- Nettoyage : les retours à la ligne et tabulations deviennent des espaces, les espaces se réduisent,
-- le texte est rogné aux deux bouts. Une catégorie inconnue reste telle quelle (elle sera refusée par validate).
function Feedback.normalize(submission: Submission): Submission
	local text = submission.text
	if type(text) == "string" then
		text = string.gsub(text, "%c+", " ")
		text = string.gsub(text, " +", " ")
		text = string.match(text, "^%s*(.-)%s*$") or ""
	end
	return {
		category = submission.category,
		text = text,
		context = submission.context,
	}
end

-- Vérifie un retour après nettoyage. Renvoie true si tout va bien, sinon false et la liste des erreurs
-- en français (une par problème, pour les afficher telles quelles).
function Feedback.validate(submission: Submission): (boolean, { string })
	if type(submission) ~= "table" then
		return false, { "Retour invalide." }
	end
	local cleaned = Feedback.normalize(submission)
	local errors: { string } = {}

	if Feedback.CATEGORIES[cleaned.category] == nil then
		table.insert(errors, "Catégorie inconnue : choisis bug, idée, équilibrage ou autre.")
	end

	if type(cleaned.text) ~= "string" then
		table.insert(errors, "Le texte est manquant.")
		return false, errors
	end
	local length = utf8.len(cleaned.text)
	if length == nil then
		table.insert(errors, "Le texte contient des caractères illisibles.")
		return false, errors
	end
	if length < Feedback.MIN_CHARS then
		table.insert(
			errors,
			string.format("Texte trop court (%d caractères minimum).", Feedback.MIN_CHARS)
		)
	elseif length > Feedback.MAX_CHARS then
		table.insert(
			errors,
			string.format("Texte trop long (%d caractères maximum).", Feedback.MAX_CHARS)
		)
	end

	local lowered = string.lower(cleaned.text)
	for _, marker in LINK_MARKERS do
		if string.find(lowered, marker, 1, true) ~= nil then
			table.insert(errors, "Les liens ne sont pas acceptés dans un retour.")
			break
		end
	end

	return #errors == 0, errors
end

-- État initial de la limitation de fréquence pour un joueur.
function Feedback.newState(): FeedbackState
	return { lastAt = nil, day = nil, countToday = 0 }
end

-- Dit si un joueur peut envoyer un retour maintenant : un retour toutes les 2 minutes au plus,
-- et 10 par jour UTC. Une horloge qui recule est refusée, pour qu'on ne contourne pas la limite
-- en réglant l'heure. Renvoie true, ou false et la raison.
function Feedback.canSubmit(state: FeedbackState, now: number): (boolean, string?)
	if type(now) ~= "number" or now ~= now or now < 0 or now == math.huge then
		return false, "invalidTime"
	end
	if state.lastAt ~= nil then
		if now < state.lastAt then
			return false, "clockBackwards"
		end
		if now - state.lastAt < Feedback.COOLDOWN_SECONDS then
			return false, "tooSoon"
		end
	end
	local today = math.floor(now / Feedback.DAY_SECONDS)
	local countToday = if state.day == today then state.countToday else 0
	if countToday >= Feedback.DAILY_LIMIT then
		return false, "dailyLimit"
	end
	return true, nil
end

-- Renvoie l'état après l'envoi d'un retour à `now`. Ne modifie pas l'état fourni.
-- À n'appeler qu'après un canSubmit réussi.
function Feedback.recordSubmission(state: FeedbackState, now: number): FeedbackState
	local today = math.floor(now / Feedback.DAY_SECONDS)
	local countToday = if state.day == today then state.countToday else 0
	return {
		lastAt = now,
		day = today,
		countToday = countToday + 1,
	}
end

local function isFiniteNumber(value: any): boolean
	return type(value) == "number" and value == value and value > -math.huge and value < math.huge
end

-- Garde une chaîne seulement si elle est non vide et assez courte.
local function shortText(value: any, maxChars: number): string?
	if type(value) ~= "string" or value == "" then
		return nil
	end
	local length = utf8.len(value)
	if length == nil or length > maxChars then
		return nil
	end
	return value
end

-- Joint le contexte technique au retour. Seuls les champs de la liste blanche sont copiés ; une valeur
-- absente ou hors bornes est simplement omise. Le retour d'origine n'est pas modifié.
function Feedback.attachContext(submission: Submission, context: any): Submission
	local kept: Context = {}
	if type(context) == "table" then
		kept.version = shortText(context.version, MAX_VERSION_CHARS)
		kept.zone = shortText(context.zone, MAX_ZONE_CHARS)
		kept.graphicsPreset = shortText(context.graphicsPreset, MAX_PRESET_CHARS)
		local level = context.level
		if
			isFiniteNumber(level)
			and level >= 1
			and level <= MAX_LEVEL
			and math.floor(level) == level
		then
			kept.level = level
		end
		local fps = context.fps
		if isFiniteNumber(fps) and fps >= 0 and fps <= MAX_FPS then
			-- Les fps sont arrondis à l'entier : la précision d'un compteur n'apporte rien au diagnostic.
			kept.fps = math.floor(fps)
		end
	end
	return {
		category = submission.category,
		text = submission.text,
		context = kept,
	}
end

return Feedback
