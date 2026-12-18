--!strict
-- Remappage des touches en fonctions pures, sans appel Roblox ni Enum : l'état est une table
-- « identifiant d'action → nom de touche ». Chaque fonction renvoie une nouvelle table et ne modifie
-- jamais celle qu'elle reçoit.
--
-- Règles : une touche appartient à une seule action par contexte (voir KeyBindingData) ; les touches
-- réservées (Échap, Tab...) sont refusées ; un remappage en conflit peut être accepté en échange, auquel
-- cas l'action et l'action concurrente échangent leurs touches. Les données brutes (sauvegarde,
-- attributs) passent par `sanitize`, qui garantit ces règles pour toute entrée.

local KeyBindingData = (require :: any)(
	if game ~= nil then script.Parent.Parent.data.KeyBindingData else "../data/KeyBindingData"
)

local KeyBindings = {}

export type Bindings = { [string]: string }

-- Résultat d'une affectation.
--   applied   : la touche a été affectée ;
--   unchanged : l'action avait déjà cette touche ;
--   conflict  : la touche est prise par `other` et rien n'a changé (à confirmer par un échange) ;
--   swapped   : échange accepté, `other` a reçu l'ancienne touche de l'action ;
--   refused   : affectation impossible, `reason` en donne la cause.
-- Les motifs de refus sont : unknown_action, not_remappable, invalid_key, forbidden_key.
export type Plan = {
	status: string,
	bindings: Bindings,
	other: string?,
	reason: string?,
}

-- Index construits une fois : recherche directe par identifiant, par nom de touche et par contexte.
local ORDER: { string } = {}
local ACTIONS: { [string]: { [string]: any } } = {}
for _, action in KeyBindingData.actions do
	table.insert(ORDER, action.id)
	ACTIONS[action.id] = action
end

local FIXED: { [string]: boolean } = {}
for _, entry in KeyBindingData.fixedKeys do
	FIXED[entry.id] = true
end

local FORBIDDEN: { [string]: string } = {}
for _, entry in KeyBindingData.forbiddenKeys do
	FORBIDDEN[entry.key] = entry.reason
end

local MAX_LENGTH: number = KeyBindingData.maxKeyNameLength

-- Séparateurs du format compact : ni « = » ni « ; » ne peuvent figurer dans un nom de touche valide.
local PAIR_SEPARATOR = ";"
local ASSIGN_SEPARATOR = "="

---------------------------------------------------------------------------------------------------
-- Consultation du catalogue

-- Identifiants remappables, dans l'ordre d'affichage.
function KeyBindings.actions(): { string }
	return table.clone(ORDER)
end

-- Spécification d'une action remappable (contexte, touche par défaut, libellés), ou nil si inconnue.
-- Renvoie une copie : le catalogue ne peut pas être modifié depuis l'extérieur.
function KeyBindings.spec(action: any): { [string]: any }?
	if type(action) ~= "string" or ACTIONS[action] == nil then
		return nil
	end
	return table.clone(ACTIONS[action])
end

function KeyBindings.isFixed(action: any): boolean
	return type(action) == "string" and FIXED[action] == true
end

-- Vrai si le nom est un nom de touche bien formé : lettres et chiffres seulement, longueur raisonnable.
function KeyBindings.isValidKey(key: any): boolean
	if type(key) ~= "string" or #key == 0 or #key > MAX_LENGTH then
		return false
	end
	return string.match(key, "^%w+$") ~= nil
end

-- Motif de réservation d'une touche, ou nil si elle est libre d'usage.
function KeyBindings.forbiddenReason(key: any): string?
	if type(key) ~= "string" then
		return nil
	end
	return FORBIDDEN[key]
end

-- Touches par défaut de toutes les actions remappables.
function KeyBindings.defaults(): Bindings
	local result: Bindings = {}
	for _, id in ORDER do
		result[id] = ACTIONS[id].defaultKey
	end
	return result
end

-- Touche d'une action dans l'état donné ; repli sur la touche par défaut, nil pour une action inconnue.
function KeyBindings.keyOf(bindings: Bindings, action: any): string?
	if type(action) ~= "string" or ACTIONS[action] == nil then
		return nil
	end
	local key = bindings[action]
	if type(key) == "string" then
		return key
	end
	return ACTIONS[action].defaultKey
end

---------------------------------------------------------------------------------------------------
-- Conflits et affectations

-- Motif de refus d'une affectation, ou nil si l'action et la touche sont acceptables.
local function refusalOf(action: any, key: any): string?
	if type(action) ~= "string" then
		return "unknown_action"
	end
	if FIXED[action] then
		return "not_remappable"
	end
	if ACTIONS[action] == nil then
		return "unknown_action"
	end
	if not KeyBindings.isValidKey(key) then
		return "invalid_key"
	end
	if FORBIDDEN[key] ~= nil then
		return "forbidden_key"
	end
	return nil
end

-- Action (autre que `action`) qui détient déjà `key` dans le même contexte, ou nil.
function KeyBindings.conflictOf(bindings: Bindings, action: string, key: string): string?
	local context = ACTIONS[action] and ACTIONS[action].context
	if context == nil then
		return nil
	end
	for _, other in ORDER do
		if other ~= action and ACTIONS[other].context == context and bindings[other] == key then
			return other
		end
	end
	return nil
end

-- Refus, sans changement d'état.
local function refused(bindings: Bindings, reason: string): Plan
	return { status = "refused", bindings = table.clone(bindings), reason = reason }
end

-- Affecte `key` à `action`. Sans `allowSwap`, un conflit renvoie le statut « conflict » et ne change rien ;
-- avec `allowSwap`, l'action concurrente reçoit l'ancienne touche de l'action (statut « swapped »).
function KeyBindings.assign(bindings: Bindings, action: any, key: any, allowSwap: boolean?): Plan
	local reason = refusalOf(action, key)
	if reason ~= nil then
		return refused(bindings, reason)
	end
	local name = action :: string
	local wanted = key :: string
	local current = table.clone(bindings)
	if current[name] == wanted then
		return { status = "unchanged", bindings = current }
	end
	local other = KeyBindings.conflictOf(current, name, wanted)
	if other == nil then
		current[name] = wanted
		return { status = "applied", bindings = current }
	end
	if not allowSwap then
		return { status = "conflict", bindings = current, other = other }
	end
	current[other] = KeyBindings.keyOf(current, name) :: string
	current[name] = wanted
	return { status = "swapped", bindings = current, other = other }
end

-- Remet une action à sa touche par défaut, ou toutes les actions si `action` est nil. Si la touche par
-- défaut est prise dans le même contexte, les deux actions échangent leurs touches.
function KeyBindings.reset(bindings: Bindings, action: any?): Plan
	if action == nil then
		return { status = "applied", bindings = KeyBindings.defaults() }
	end
	if type(action) ~= "string" or ACTIONS[action] == nil then
		return refused(bindings, "unknown_action")
	end
	return KeyBindings.assign(bindings, action, ACTIONS[action].defaultKey, true)
end

---------------------------------------------------------------------------------------------------
-- Validation des données brutes

-- Vrai si deux actions d'un même contexte partagent une touche, ou si une touche est invalide.
local function isConsistent(bindings: Bindings): boolean
	for _, id in ORDER do
		local key = bindings[id]
		if not KeyBindings.isValidKey(key) or FORBIDDEN[key] ~= nil then
			return false
		end
		if KeyBindings.conflictOf(bindings, id, key) ~= nil then
			return false
		end
	end
	return true
end

-- État valide à partir de données brutes (attributs, sauvegarde). Règles :
--   - une action inconnue ou figée est ignorée ;
--   - une touche invalide ou réservée est refusée ;
--   - une touche demandée n'est acceptée que si aucune autre action du contexte ne la garde, par défaut
--     ou par demande ; une touche par défaut non demandée reste donc réservée à son action.
-- Un état final incohérent (cas rare de chaînes de conflits) revient aux touches par défaut.
function KeyBindings.sanitize(raw: any): Bindings
	local fallback = KeyBindings.defaults()
	if type(raw) ~= "table" then
		return fallback
	end

	-- Demandes valides, et touches réservées : la touche par défaut d'une action qui ne demande rien
	-- de différent est réservée à cette action dans son contexte.
	local requested: { [string]: string } = {}
	local reserved: { [string]: { [string]: boolean } } = {}
	for _, id in ORDER do
		local context = ACTIONS[id].context
		reserved[context] = reserved[context] or {}
		local wanted = raw[id]
		if
			type(wanted) == "string"
			and refusalOf(id, wanted) == nil
			and wanted ~= ACTIONS[id].defaultKey
		then
			requested[id] = wanted
		else
			reserved[context][ACTIONS[id].defaultKey] = true
		end
	end

	local result = table.clone(fallback)
	local placed: { [string]: { [string]: boolean } } = {}
	for _, id in ORDER do
		local context = ACTIONS[id].context
		placed[context] = placed[context] or {}
		local wanted = requested[id]
		-- Une touche déjà réservée (défaut d'une action qui ne la demande pas) ou déjà placée refuse la
		-- demande : l'action garde alors sa touche par défaut, vérifiée plus bas.
		if wanted ~= nil and not reserved[context][wanted] and not placed[context][wanted] then
			result[id] = wanted
			placed[context][wanted] = true
		end
	end

	-- Une demande refusée revient à la touche par défaut de l'action : si elle est déjà prise par une
	-- action placée, l'état est incohérent et on revient aux défauts.
	if not isConsistent(result) then
		return fallback
	end
	return result
end

---------------------------------------------------------------------------------------------------
-- Format compact (sauvegarde)

-- Chaîne qui ne contient que les touches différentes de la valeur par défaut, par exemple
-- « inventory=H;combatDodge=C ». Chaîne vide quand tout est par défaut.
function KeyBindings.serialize(bindings: Bindings): string
	local clean = KeyBindings.sanitize(bindings)
	local defaults = KeyBindings.defaults()
	local parts: { string } = {}
	for _, id in ORDER do
		if clean[id] ~= defaults[id] then
			table.insert(parts, id .. ASSIGN_SEPARATOR .. clean[id])
		end
	end
	return table.concat(parts, PAIR_SEPARATOR)
end

-- Relit une chaîne produite par `serialize`. Un morceau mal formé est ignoré ; le résultat passe par
-- `sanitize`, donc il respecte toujours les règles. Une entrée qui n'est pas une chaîne donne les défauts.
function KeyBindings.deserialize(text: any): Bindings
	if type(text) ~= "string" then
		return KeyBindings.defaults()
	end
	local raw: { [string]: string } = {}
	for piece in string.gmatch(text, "[^" .. PAIR_SEPARATOR .. "]+") do
		local id, key = string.match(piece, "^(%w+)" .. ASSIGN_SEPARATOR .. "(%w+)$")
		if id ~= nil and key ~= nil then
			raw[id] = key
		end
	end
	return KeyBindings.sanitize(raw)
end

return KeyBindings
