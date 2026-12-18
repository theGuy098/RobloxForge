--!strict
-- Enchaînement d'une mort (logique pure) : décide si une pénalité s'applique (anti-boucle), calcule la
-- durabilité perdue par objet équipé, rembourse la dette d'XP et prépare le résumé envoyé au joueur.
-- Rien ici ne détruit un objet ni ne retire un niveau : le pire cas est une durabilité à 0, l'objet
-- restant équipable (plus faible) et réparable. Le temps, l'historique des morts et la config viennent
-- de l'appelant (DeathService) ; ce module n'appelle aucun service Roblox.

local DeathPenalty = (require :: any)(
	if game ~= nil
		then game:GetService("ReplicatedStorage")
			:WaitForChild("Shared")
			:WaitForChild("logic")
			:WaitForChild("DeathPenalty")
		else "./DeathPenalty"
)

local DeathFlow = {}

-- Fenêtre des « morts récentes » : la même que celle que DeathPenalty décrit (10 minutes).
DeathFlow.RECENT_WINDOW_SECONDS = 600
-- Une seule pénalité par mort et par 5 s : un double signal de mort n'applique jamais deux fois la pénalité.
DeathFlow.COOLDOWN_SECONDS = 5
-- Historique borné. Au-delà, les morts les plus anciennes ne comptent plus : la fenêtre les a déjà oubliées.
DeathFlow.MAX_HISTORY = 20

export type Position = { x: number, y: number, z: number }

-- Un objet équipé : durabilité maximum et durabilité courante, identifiées par `uid`.
export type EquippedItem = {
	uid: string,
	maxDurability: number,
	current: number,
}

-- Nouvelle durabilité d'un objet après la mort. `lost` vaut 0 si l'objet n'a pas été touché.
export type ItemChange = {
	uid: string,
	current: number,
	lost: number,
}

export type Penalty = {
	ecusLost: number,
	durabilityLossPct: number,
	xpDebt: number,
}

-- Résumé envoyé au joueur : des nombres seulement, jamais d'identifiant d'objet.
export type Summary = {
	ecusLost: number,
	durabilityLossPct: number,
	xpDebt: number,
	damagedItems: number,
}

local function isFinite(value: any): boolean
	return type(value) == "number" and value == value and math.abs(value) < math.huge
end

-- Valeur numérique utilisable : un nombre fini, jamais négatif. Le reste compte comme zéro.
local function nonNegative(value: any): number
	if not isFinite(value) or value < 0 then
		return 0
	end
	return value
end

local function isValidPosition(position: any): boolean
	return type(position) == "table"
		and isFinite(position.x)
		and isFinite(position.y)
		and isFinite(position.z)
end

-- Nombre de morts dans la fenêtre récente qui précède `now`. Un horodatage invalide ou futur est ignoré
-- (une horloge qui a reculé ne doit pas gonfler la pénalité). Une mort à la seconde exacte compte.
function DeathFlow.recentDeaths(history: { number }, now: number, windowSeconds: number?): number
	if not isFinite(now) or type(history) ~= "table" then
		return 0
	end
	local window = DeathFlow.RECENT_WINDOW_SECONDS
	if isFinite(windowSeconds) and (windowSeconds :: number) > 0 then
		window = windowSeconds :: number
	end
	local count = 0
	for _, at in history do
		if isFinite(at) and at <= now and now - at < window then
			count += 1
		end
	end
	return count
end

-- Historique après une nouvelle mort : une nouvelle table, sans les morts sorties de la fenêtre, avec la
-- mort `now` ajoutée et bornée à MAX_HISTORY. La table reçue n'est jamais modifiée.
function DeathFlow.recordDeath(history: { number }, now: number): { number }
	local kept: { number } = {}
	if type(history) == "table" then
		for _, at in history do
			if not isFinite(at) then
				continue
			end
			-- Sans horloge valide, on ne peut pas juger la fenêtre : on conserve les entrées valides.
			if not isFinite(now) or (at <= now and now - at < DeathFlow.RECENT_WINDOW_SECONDS) then
				table.insert(kept, at)
			end
		end
	end
	if isFinite(now) then
		table.insert(kept, now)
	end
	while #kept > DeathFlow.MAX_HISTORY do
		table.remove(kept, 1)
	end
	return kept
end

-- Anti-boucle : vrai si aucune pénalité n'a été appliquée depuis au moins `cooldownSeconds` (5 s par défaut).
-- Renvoie (false, "cooldown") pendant le délai, ou (false, "invalid_input") si une valeur est aberrante
-- ou si l'horloge a reculé depuis la dernière pénalité.
function DeathFlow.canPenalize(
	lastPenaltyAt: number?,
	now: number,
	cooldownSeconds: number?
): (boolean, string?)
	if not isFinite(now) then
		return false, "invalid_input"
	end
	if lastPenaltyAt == nil then
		return true, nil
	end
	local last = lastPenaltyAt :: number
	if not isFinite(last) or now < last then
		return false, "invalid_input"
	end
	local cooldown = DeathFlow.COOLDOWN_SECONDS
	if isFinite(cooldownSeconds) and (cooldownSeconds :: number) >= 0 then
		cooldown = cooldownSeconds :: number
	end
	if now - last < cooldown then
		return false, "cooldown"
	end
	return true, nil
end

-- Pénalité d'une mort : anti-boucle, puis DeathPenalty.compute avec les morts récentes de l'historique.
-- Renvoie (pénalité, nil) ou (nil, raison) avec raison "invalid_input" ou "cooldown". Une pénalité nulle
-- (zone de départ) est une vraie pénalité : elle est renvoyée, pas refusée.
function DeathFlow.planPenalty(
	level: number,
	ecus: number,
	history: { number },
	now: number,
	lastPenaltyAt: number?,
	config: any?
): (Penalty?, string?)
	if
		not isFinite(level)
		or level < 0
		or not isFinite(ecus)
		or ecus < 0
		or not isFinite(now)
		or type(history) ~= "table"
	then
		return nil, "invalid_input"
	end
	local allowed, reason = DeathFlow.canPenalize(lastPenaltyAt, now)
	if not allowed then
		return nil, reason
	end
	local recent = DeathFlow.recentDeaths(history, now)
	return DeathPenalty.compute(level, ecus, recent, config), nil
end

-- Usure de la durabilité des objets équipés pour une perte de `lossPct` % de la durabilité maximum.
-- Une durabilité ne descend jamais sous 0 et aucun objet n'est retiré : la liste renvoyée a la même taille
-- que la liste valide reçue. Les entrées invalides (uid absent, durabilité maximum nulle ou non finie) sont
-- ignorées, et un uid apparaissant deux fois n'est usé qu'une fois.
function DeathFlow.wearEquipment(equipped: { EquippedItem }, lossPct: number): { ItemChange }
	local changes: { ItemChange } = {}
	if type(equipped) ~= "table" then
		return changes
	end
	local pct = math.clamp(nonNegative(lossPct), 0, 100)
	local seen: { [string]: boolean } = {}
	for _, item in equipped do
		local valid = type(item) == "table"
			and type(item.uid) == "string"
			and item.uid ~= ""
			and isFinite(item.maxDurability)
			and item.maxDurability > 0
			and isFinite(item.current)
		if valid and not seen[item.uid] then
			seen[item.uid] = true
			local maxDur = item.maxDurability
			local before = math.clamp(item.current, 0, maxDur)
			local after = math.max(0, before - maxDur * pct / 100)
			table.insert(changes, { uid = item.uid, current = after, lost = before - after })
		end
	end
	return changes
end

-- Dette d'XP après une nouvelle mort, bornée par `cap` sur le cumul. Une dette déjà au-dessus du plafond
-- (plafond abaissé par une config) n'est jamais réduite par cet ajout.
function DeathFlow.addXpDebt(current: number, added: number, cap: number): number
	local base = nonNegative(current)
	local total = base + nonNegative(added)
	return math.max(base, math.min(nonNegative(cap), total))
end

-- Rembourse la dette avec un gain d'XP. Renvoie (dette restante, XP effectivement versée). La dette se
-- rembourse avant toute XP normale, et le gain ne fait jamais perdre de niveau.
function DeathFlow.payXpDebt(debt: number, gained: number): (number, number)
	local owed = nonNegative(debt)
	local gain = nonNegative(gained)
	local repaid = math.min(owed, gain)
	return owed - repaid, gain - repaid
end

-- Point de réapparition : le dernier point sûr s'il est valide, sinon le point de repli. Renvoie nil si
-- aucun des deux n'est utilisable. La table renvoyée est une copie.
function DeathFlow.respawnPoint(lastSafe: Position?, fallback: Position): Position?
	local source: Position? = nil
	if isValidPosition(lastSafe) then
		source = lastSafe
	elseif isValidPosition(fallback) then
		source = fallback
	end
	if source == nil then
		return nil
	end
	local point = source :: Position
	return { x = point.x, y = point.y, z = point.z }
end

-- Résumé de la mort pour le client. Ne contient que des nombres ; le nombre d'objets abîmés
-- est celui des objets dont la durabilité a effectivement baissé.
function DeathFlow.summary(penalty: Penalty, changes: { ItemChange }): Summary
	local damaged = 0
	for _, change in changes do
		if change.lost > 0 then
			damaged += 1
		end
	end
	return {
		ecusLost = nonNegative(penalty.ecusLost),
		durabilityLossPct = nonNegative(penalty.durabilityLossPct),
		xpDebt = nonNegative(penalty.xpDebt),
		damagedItems = damaged,
	}
end

return DeathFlow
