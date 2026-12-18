--!strict
-- Règles de bout en bout des cinématiques, côté serveur et côté client, en fonctions pures :
-- identifiant connu, déjà vu (texte du profil), saut autorisé, durée plafonnée, restitution de la
-- caméra, et nettoyage du contexte reçu par le réseau. Aucun appel Roblox : le texte du profil, le
-- type de caméra et le contexte sont fournis par l'appelant. Les règles de lecture elles-mêmes
-- (file, variantes) restent dans CinematicPlan.

local CinematicData = (require :: any)(
	if game ~= nil then script.Parent.Parent.data.CinematicData else "../data/CinematicData"
)
local CinematicPlan = (require :: any)(
	if game ~= nil then script.Parent.CinematicPlan else "./CinematicPlan"
)
local DataSchema = (require :: any)(
	if game ~= nil then script.Parent.DataSchema else "./DataSchema"
)

-- Même forme que CinematicPlan.Context, déclarée ici : le module de règles est chargé sans type.
type Context = {
	inCombat: boolean?,
	groupSize: number?,
	groupAgreed: boolean?,
	replay: boolean?,
}

-- Plafond de sécurité sur la taille d'un groupe reçu : une valeur plus grande est forgée.
local MAX_GROUP_SIZE = 100

local CinematicFlow = {}

-- Vrai si l'identifiant désigne une cinématique livrée (les autres valeurs sont refusées).
function CinematicFlow.isKnown(id: any): boolean
	return CinematicPlan.get(id) ~= nil
end

-- Décision serveur : faut-il envoyer la cinématique à ce joueur ? `seenText` est la valeur de
-- `cinematicSeen` dans le profil, `context` ce que le serveur sait de la situation.
-- Renvoie (accepté, raison en français).
function CinematicFlow.decideServerPlay(id: any, seenText: any, context: any): (boolean, string)
	local def = CinematicPlan.get(id)
	if def == nil then
		return false, "identifiant inconnu"
	end
	local ctx: Context = CinematicFlow.parseContext(context) or {}
	local seen = CinematicPlan.deserialize(seenText)
	-- Une ville déjà visitée ne se rejoue pas, sauf demande explicite. Ce test est fait avant
	-- CinematicPlan.shouldPlay pour que la raison donnée soit la bonne.
	if def.kind == "town" and seen[id] == true and ctx.replay ~= true then
		return false, "déjà vue"
	end
	if not CinematicPlan.shouldPlay(id, seen, ctx) then
		return false, "contexte de jeu défavorable"
	end
	return true, "accepté"
end

-- Nouveau texte de `cinematicSeen` avec `id` ajouté, ou nil si `id` est inconnu ou si le texte
-- dépasserait la limite du profil. Un texte non valable compte comme vide, et les identifiants
-- retirés des données sont abandonnés au passage.
function CinematicFlow.markSeenText(seenText: any, id: any): string?
	if not CinematicFlow.isKnown(id) then
		return nil
	end
	local seen = CinematicPlan.markSeen(CinematicPlan.deserialize(seenText), id)
	local text = CinematicPlan.serialize(seen)
	-- Un texte trop long ferait refuser le profil entier à la validation : on ne l'écrit pas.
	if #text > DataSchema.LIMITS.cinematicText then
		return nil
	end
	return text
end

-- Enregistre une lecture envoyée au joueur, en attente de sa fin signalée. Un identifiant inconnu n'est pas mis
-- en attente : il n'a jamais de lecture à terminer. `pending` est la table propre à ce joueur.
function CinematicFlow.markPending(pending: { [any]: boolean }, id: any)
	if CinematicFlow.isKnown(id) then
		pending[id] = true
	end
end

-- Consomme la lecture en attente de `id` : vrai si elle existait, et elle est alors retirée. Une fin ne compte
-- donc qu'une fois, et seulement si le serveur a effectivement envoyé la lecture.
function CinematicFlow.consumePending(pending: { [any]: boolean }?, id: any): boolean
	if pending == nil or type(id) ~= "string" or pending[id] ~= true then
		return false
	end
	pending[id] = nil
	return true
end

-- Vrai si le joueur peut passer la cinématique (bouton, Espace, Entrée). Un identifiant inconnu
-- ne se passe pas : il n'a pas de lecture à interrompre.
function CinematicFlow.skipAllowed(id: any): boolean
	local def = CinematicPlan.get(id)
	return def ~= nil and def.skippable == true
end

-- Durée réelle d'une lecture en secondes : la durée de la donnée, plafonnée à la limite de
-- sécurité (version complète) ou à la limite du mode à mouvement réduit. nil si l'identifiant est
-- inconnu.
function CinematicFlow.playbackSeconds(id: any, reducedMotion: boolean): number?
	local def = CinematicPlan.get(id)
	if def == nil then
		return nil
	end
	local rules = CinematicData.rules
	local cap = if reducedMotion then rules.reducedSeconds else rules.maxSeconds
	return math.min(def.duration, cap)
end

-- Vrai si la caméra est restée dans le mode que pose la cinématique alors qu'aucune lecture ne
-- tourne : c'est l'état à corriger après une erreur. `cameraType` est le nom de l'énumération
-- (« Scriptable », « Custom »...).
function CinematicFlow.needsCameraRestore(cameraType: string?, playing: boolean): boolean
	return cameraType == "Scriptable" and not playing
end

-- Nettoie le contexte reçu par le réseau. Chaque champ prend une valeur sûre si son type est
-- faux : un client ne peut donc pas forcer un état qu'il n'a pas. Renvoie nil si rien n'est exploitable.
function CinematicFlow.parseContext(raw: any): Context?
	if type(raw) ~= "table" then
		return nil
	end
	local size = 1
	local groupSize = raw.groupSize
	-- NaN ne vaut pas lui-même : le test `groupSize == groupSize` l'écarte.
	if type(groupSize) == "number" and groupSize == groupSize then
		size = math.clamp(math.floor(groupSize), 1, MAX_GROUP_SIZE)
	end
	return {
		inCombat = raw.inCombat == true,
		groupSize = size,
		groupAgreed = raw.groupAgreed == true,
		replay = raw.replay == true,
	}
end

return CinematicFlow
