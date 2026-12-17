--!strict
-- Chiffres de dégâts flottants, en fonctions pures : formatage lisible, couleur selon le type,
-- taille selon la part de vie infligée, trajectoire de montée avec dérive déterministe, regroupement
-- des petits nombres rapprochés et plafond de nombres affichés en même temps. Aucun appel Roblox :
-- le contrôleur client pose les textes et les couleurs sur ses BillboardGui.

export type Entry = {
	amount: number,
	kind: string,
	at: number, -- instant d'apparition (s), horloge injectée
	seed: number?, -- graine de la dérive, pour un résultat stable d'une exécution à l'autre
	count: number?, -- nombre de coups fusionnés dans ce chiffre (1 si non regroupé)
}

local DamageNumbers = {}

local MAX_DISPLAY = 1e15 -- au-delà, on affiche ce plafond plutôt qu'un nombre illisible
local DEFAULT_MAX_VISIBLE = 12 -- nombres simultanés à l'écran
local DEFAULT_WINDOW = 0.25 -- s : fenêtre de regroupement des petits nombres
local DEFAULT_SMALL_LIMIT = 20 -- dégâts au plus égaux à cette valeur sont regroupés
local MIN_SIZE, MAX_SIZE, CRITICAL_BONUS = 16, 34, 6 -- taille de police (px)
local RISE = 2.6 -- montée totale (studs), comme les effets d'impact existants
local DRIFT = 0.8 -- dérive latérale maximale (studs)
local FADE_START = 0.6 -- fraction de la vie après laquelle le chiffre s'efface

-- Couleurs RVB (0 à 255) par type de nombre. Un type inconnu prend la couleur « physique ».
local COLORS: { [string]: { number } } = {
	physical = { 255, 250, 240 },
	magic = { 140, 200, 255 },
	critical = { 255, 196, 66 },
	heal = { 120, 240, 140 },
	taken = { 255, 90, 90 },
}

local function isFinite(value: any): boolean
	return type(value) == "number" and value == value and value > -math.huge and value < math.huge
end

local function clampNumber(value: number, low: number, high: number): number
	return math.max(low, math.min(high, value))
end

-- Texte d'un nombre : entier jusqu'à 999, puis « 1.2k », puis « 1.2M ». Les valeurs absentes, nulles
-- ou négatives s'affichent « 0 ». Le passage d'unité évite le piège « 1000.0k ».
function DamageNumbers.format(value: number): string
	if not isFinite(value) or value <= 0 then
		if value == math.huge then
			return DamageNumbers.format(MAX_DISPLAY)
		end
		return "0"
	end
	local whole = math.floor(math.min(value, MAX_DISPLAY) + 0.5)
	if whole < 1000 then
		return string.format("%d", whole)
	end
	-- Dixièmes de millier : 1 234 -> 12 -> « 1.2k ».
	local tenthsThousand = math.floor(whole / 100 + 0.5)
	if tenthsThousand < 10000 then
		return string.format("%d.%dk", math.floor(tenthsThousand / 10), tenthsThousand % 10)
	end
	-- Dixièmes de million : 1 200 000 -> 12 -> « 1.2M ».
	local tenthsMillion = math.floor(whole / 100000 + 0.5)
	if tenthsMillion < 10000 then
		return string.format("%d.%dM", math.floor(tenthsMillion / 10), tenthsMillion % 10)
	end
	return string.format("%dM", math.floor(whole / 1000000 + 0.5))
end

-- Couleur RVB d'un type de nombre (triplet 0 à 255).
function DamageNumbers.color(kind: any): { number }
	local rgb = if type(kind) == "string" then COLORS[kind] else nil
	return table.clone(rgb or COLORS.physical)
end

-- Taille de police : croît avec la part des points de vie maximum infligée (racine carrée pour que
-- les petits coups se lisent déjà), et un critique gagne un bonus. Sans points de vie fiables, la
-- taille minimale est utilisée.
function DamageNumbers.textSize(amount: number, maxHp: number, critical: boolean): number
	local ratio = 0
	if isFinite(amount) and amount > 0 and isFinite(maxHp) and maxHp > 0 then
		ratio = clampNumber(amount / maxHp, 0, 1)
	end
	local size = MIN_SIZE + (MAX_SIZE - MIN_SIZE) * math.sqrt(ratio)
	if critical then
		size += CRITICAL_BONUS
	end
	return math.floor(math.min(size, MAX_SIZE + CRITICAL_BONUS) + 0.5)
end

-- Nombre pseudo-aléatoire dans [0, 1), déterministe pour une graine donnée (générateur de Park-Miller,
-- en arithmétique exacte sur des flottants). Graine absente ou invalide : on part de 0.
function DamageNumbers.unit(seed: any): number
	local MODULUS = 2147483647
	local base = if isFinite(seed) then math.floor(seed) % (MODULUS - 1) else 0
	local state = base + 1
	state = (state * 16807) % MODULUS
	state = (state * 16807) % MODULUS
	return state / MODULUS
end

-- Position du chiffre à la fraction `progress` de sa vie (0 au départ, 1 à la fin) : décalage
-- latéral (studs), montée (studs) et opacité. La montée ralentit ; la dérive est propre à la graine.
function DamageNumbers.offset(progress: number, seed: any): (number, number, number)
	local p = if isFinite(progress) then clampNumber(progress, 0, 1) else 0
	local rise = RISE * (1 - (1 - p) * (1 - p))
	local drift = (DamageNumbers.unit(seed) * 2 - 1) * DRIFT * p
	local alpha = if p <= FADE_START then 1 else (1 - p) / (1 - FADE_START)
	return drift, rise, clampNumber(alpha, 0, 1)
end

-- Fusionne les petits nombres du même type apparus dans `window` secondes : un seul chiffre plus
-- lisible au lieu de dix petits. Les gros nombres passent tels quels. Renvoie une nouvelle liste ;
-- la liste d'entrée n'est jamais modifiée.
function DamageNumbers.group(entries: { Entry }, window: number?, smallLimit: number?): { Entry }
	local span = if window ~= nil
			and isFinite(window)
			and window >= 0
		then window
		else DEFAULT_WINDOW
	local small = if smallLimit ~= nil and isFinite(smallLimit)
		then smallLimit
		else DEFAULT_SMALL_LIMIT
	local grouped: { Entry } = {}
	local open: { [string]: Entry } = {}
	for _, entry in entries do
		if not isFinite(entry.amount) or entry.amount <= 0 then
			continue
		end
		local current = open[entry.kind]
		if
			entry.amount <= small
			and current ~= nil
			and entry.at >= current.at
			and entry.at - current.at <= span
		then
			current.amount += entry.amount
			current.count = (current.count or 1) + 1
			continue
		end
		local fresh: Entry = {
			amount = entry.amount,
			kind = entry.kind,
			at = entry.at,
			seed = entry.seed,
			count = 1,
		}
		table.insert(grouped, fresh)
		if entry.amount <= small then
			open[entry.kind] = fresh
		end
	end
	return grouped
end

-- Ne garde que les `maxVisible` plus gros nombres (les égalités gardent le premier arrivé), dans
-- leur ordre d'origine. Une limite absente vaut 12 ; une limite inférieure à 1 ne garde rien.
function DamageNumbers.cap(entries: { Entry }, maxVisible: number?): { Entry }
	local limit = if maxVisible ~= nil then maxVisible else DEFAULT_MAX_VISIBLE
	if not isFinite(limit) or limit < 1 then
		return {}
	end
	if #entries <= limit then
		local copy: { Entry } = {}
		for _, entry in entries do
			table.insert(copy, entry)
		end
		return copy
	end
	local function weight(index: number): number
		local amount = entries[index].amount
		return if isFinite(amount) then amount else 0
	end
	local order = {}
	for index = 1, #entries do
		table.insert(order, index)
	end
	table.sort(order, function(a: number, b: number): boolean
		local wa, wb = weight(a), weight(b)
		if wa ~= wb then
			return wa > wb
		end
		return a < b
	end)
	local keep: { [number]: boolean } = {}
	for rank = 1, limit do
		keep[order[rank]] = true
	end
	local result: { Entry } = {}
	for index, entry in entries do
		if keep[index] then
			table.insert(result, entry)
		end
	end
	return result
end

DamageNumbers.MAX_VISIBLE = DEFAULT_MAX_VISIBLE

return DamageNumbers
