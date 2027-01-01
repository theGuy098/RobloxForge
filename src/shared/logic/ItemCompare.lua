--!strict
-- Comparaison d'équipement : écart de stats entre l'objet porté et un candidat, verdict et texte.
-- Les valeurs viennent des fonctions réelles : ItemStats (puissance, facteur de dégâts), WeaponCatalog
-- (armes) et ArmorData (armures). Aucune formule n'est inventée ici.
-- Logique pure : le niveau du joueur est injecté. Sans lui, chaque objet est évalué à son propre niveau.

local ItemStats = require("./ItemStats")
local WeaponCatalog = require("../data/WeaponCatalog")
local ArmorData = require("../data/ArmorData")
local EquipmentData = require("../data/EquipmentData")

export type Descriptor = {
	kind: string, -- "weapon" | "armor"
	id: string,
	itemLevel: number?, -- à défaut, le niveau du catalogue
	rarity: string?, -- à défaut, la rareté du catalogue (commun pour les armures)
	damaged: boolean?,
}

export type Item = {
	kind: string,
	id: string,
	name: string,
	itemLevel: number,
	rarity: string,
	-- Numéro du modèle (1 à 26) : c'est lui que ItemStats.variantBonus transforme en bonus.
	variant: number,
	category: string?,
	setId: string?,
	setName: string?,
	damaged: boolean,
}

export type Line = {
	stat: string,
	kind: string, -- "number" (valeur comparable) | "text" (changement de tenue, sans sens de progression)
	from: any,
	to: any,
	delta: number?,
	pct: number?, -- écart relatif ; absent quand la valeur de départ est nulle (emplacement vide)
}

export type Result = {
	lines: { Line },
	verdict: string, -- "meilleur" | "équivalent" | "inférieur" | "mixte"
	score: number, -- somme pondérée des écarts relatifs (voir SCORE_WEIGHTS)
	note: string?,
}

local ItemCompare = {}

-- Ordre d'affichage fixe des stats numériques.
ItemCompare.STATS = { "Puissance", "Dégâts", "Niveau d'objet" }
-- Le niveau d'objet n'entre pas dans le score : il est déjà reflété par la puissance.
ItemCompare.SCORE_WEIGHTS = { ["Puissance"] = 1, ["Dégâts"] = 1, ["Niveau d'objet"] = 0 }
ItemCompare.EPSILON = 1e-9

-- Index des armes par identifiant, construit une fois au chargement.
local WEAPONS: { [string]: any } = {}
for _, weapon in WeaponCatalog.weapons do
	WEAPONS[weapon.id] = weapon
end

local function isLevel(value: any): boolean
	return type(value) == "number" and value == value and value >= 1 and value < math.huge
end

-- Numéro du modèle : les derniers chiffres de l'identifiant ("epe_01" -> 1, "epees_001" -> 1).
local function modelNumber(id: string): number
	return tonumber(string.match(id, "(%d+)$") or "") or 1
end

-- Résout un descripteur en objet complet. Renvoie (nil, raison) si l'objet est inconnu ou mal formé.
function ItemCompare.resolve(descriptor: any): (Item?, string?)
	if type(descriptor) ~= "table" or type(descriptor.id) ~= "string" then
		return nil, "invalid_item"
	end
	local item: Item
	if descriptor.kind == "weapon" then
		local weapon = WEAPONS[descriptor.id]
		if weapon == nil then
			return nil, "unknown_item"
		end
		item = {
			kind = "weapon",
			id = descriptor.id,
			name = weapon.name,
			itemLevel = weapon.itemLevel,
			rarity = weapon.rarity,
			variant = modelNumber(weapon.id),
			category = weapon.category,
			setId = nil,
			setName = nil,
			damaged = false,
		}
	elseif descriptor.kind == "armor" then
		local piece = ArmorData.byId[descriptor.id]
		if piece == nil then
			return nil, "unknown_item"
		end
		item = {
			kind = "armor",
			id = descriptor.id,
			name = piece.name,
			itemLevel = piece.level,
			rarity = "commun", -- les pièces d'armure n'ont pas de rareté dans les données
			variant = piece.level, -- comme ForgeService.variantOf, ItemDetail, Loot et Shop
			category = nil,
			setId = piece.setId,
			setName = piece.setName,
			damaged = false,
		}
	else
		return nil, "invalid_kind"
	end
	if descriptor.itemLevel ~= nil then
		if not isLevel(descriptor.itemLevel) then
			return nil, "invalid_level"
		end
		item.itemLevel = descriptor.itemLevel
	end
	if descriptor.rarity ~= nil then
		if table.find(EquipmentData.rarityOrder, descriptor.rarity) == nil then
			return nil, "invalid_rarity"
		end
		item.rarity = descriptor.rarity
	end
	item.damaged = descriptor.damaged == true
	return item, nil
end

-- Valeurs numériques d'un objet pour un niveau de joueur donné (le niveau de l'objet est bridé à ce niveau).
local function valuesOf(item: Item, playerLevel: number): { [string]: number }
	local values: { [string]: number } = {
		["Puissance"] = ItemStats.effectivePower(
			item.itemLevel,
			item.rarity,
			item.variant,
			playerLevel
		),
		["Niveau d'objet"] = item.itemLevel,
	}
	if item.kind == "weapon" then
		values["Dégâts"] =
			ItemStats.damageFactor(item.itemLevel, item.rarity, item.variant, playerLevel)
	end
	return values
end

-- Compare l'objet porté (ou nil : emplacement vide) au candidat (ou nil : retrait).
-- Renvoie (résultat, nil) ou (nil, raison). Le niveau du joueur, s'il est absent, vaut le plus haut
-- des deux niveaux d'objets : on compare alors les objets tels quels, sans bridage.
function ItemCompare.diff(equipped: any?, candidate: any?, playerLevel: number?): (Result?, string?)
	local left: Item? = nil
	local right: Item? = nil
	if equipped ~= nil then
		local reason: string?
		left, reason = ItemCompare.resolve(equipped)
		if left == nil then
			return nil, reason
		end
	end
	if candidate ~= nil then
		local reason: string?
		right, reason = ItemCompare.resolve(candidate)
		if right == nil then
			return nil, reason
		end
	end

	local level: number
	if playerLevel ~= nil then
		level = playerLevel
	else
		local leftLevel = if left then left.itemLevel else 1
		local rightLevel = if right then right.itemLevel else 1
		level = math.max(leftLevel, rightLevel)
	end
	if not isLevel(level) then
		return nil, "invalid_level"
	end

	local leftValues: { [string]: number } = if left then valuesOf(left, level) else {}
	local rightValues: { [string]: number } = if right then valuesOf(right, level) else {}

	local lines: { Line } = {}
	local anyUp, anyDown = false, false
	local score = 0
	for _, stat in ItemCompare.STATS do
		if leftValues[stat] ~= nil or rightValues[stat] ~= nil then
			local from = leftValues[stat] or 0
			local to = rightValues[stat] or 0
			local delta = to - from
			local pct: number? = if from > 0 then delta / from else nil
			table.insert(lines, {
				stat = stat,
				kind = "number",
				from = from,
				to = to,
				delta = delta,
				pct = pct,
			})
			if delta > ItemCompare.EPSILON then
				anyUp = true
			elseif delta < -ItemCompare.EPSILON then
				anyDown = true
			end
			if pct ~= nil then
				score += (ItemCompare.SCORE_WEIGHTS[stat] or 0) * pct
			end
		end
	end

	-- Bonus d'ensemble : une pièce d'une autre tenue change la tenue portée, on le signale sans chiffrer
	-- (les données ne donnent pas de valeur à un bonus de tenue).
	local leftSet = if left then left.setId else nil
	local rightSet = if right then right.setId else nil
	if leftSet ~= rightSet then
		table.insert(lines, {
			stat = "Tenue",
			kind = "text",
			from = (if left then left.setName else nil) or "aucune",
			to = (if right then right.setName else nil) or "aucune",
		})
	end

	local verdict = if anyUp and anyDown
		then "mixte"
		elseif anyUp then "meilleur"
		elseif anyDown then "inférieur"
		else "équivalent"

	local notes: { string } = {}
	if left and right then
		if left.kind ~= right.kind then
			table.insert(notes, "types d'objet différents")
		elseif left.kind == "weapon" and left.category ~= right.category then
			table.insert(notes, "catégories d'arme différentes")
		end
	end
	if (left and left.damaged) or (right and right.damaged) then
		table.insert(notes, "objet abîmé : son état n'entre pas dans les stats")
	end

	return {
		lines = lines,
		verdict = verdict,
		score = score,
		note = if #notes > 0 then table.concat(notes, " ; ") else nil,
	},
		nil
end

-- Nombre en français : espaces de milliers (1 000), virgule décimale, signe moins typographique
-- (U+2212). Sans `decimals`, une décimale n'apparaît que si elle est significative (12 et 12,5, pas 12,0).
function ItemCompare.formatNumber(value: number, decimals: number?): string
	local digits = decimals
	local rounded: number
	if digits ~= nil then
		local factor = 10 ^ digits
		rounded = math.floor(math.abs(value) * factor + 0.5) / factor
	else
		rounded = math.floor(math.abs(value) * 10 + 0.5) / 10
		digits = if rounded == math.floor(rounded) then 0 else 1
	end
	local sign = if value < 0 and rounded ~= 0 then "\u{2212}" else ""
	local text = string.format("%." .. tostring(digits) .. "f", rounded)
	local integer, fraction = string.match(text, "^(%d+)(.*)$")
	if integer == nil then
		return sign .. (string.gsub(text, "%.", ","))
	end
	-- Groupes de trois chiffres, découpés depuis la droite puis joints par une espace.
	local groups: { string } = {}
	local remaining = integer
	while #remaining > 3 do
		table.insert(groups, 1, string.sub(remaining, -3))
		remaining = string.sub(remaining, 1, -4)
	end
	table.insert(groups, 1, remaining)
	return sign .. table.concat(groups, " ") .. (string.gsub(fraction or "", "%.", ","))
end

-- Écart signé : "+12", "\u{2212}3", "0".
local function signedNumber(delta: number): string
	local magnitude = ItemCompare.formatNumber(math.abs(delta))
	if magnitude == "0" then
		return "0"
	end
	return (if delta > 0 then "+" else "\u{2212}") .. magnitude
end

-- Écart relatif signé en pour-cent : "+8 %", "\u{2212}12 %".
local function signedPercent(pct: number): string
	local points = math.floor(math.abs(pct) * 100 + 0.5)
	if points == 0 then
		return "0 %"
	end
	return (if pct > 0 then "+" else "\u{2212}") .. tostring(points) .. " %"
end

-- Texte d'une ligne et couleur logique ("positif", "negatif", "neutre"). Aucune dépendance à Roblox :
-- l'interface choisit les couleurs à partir de ce nom.
function ItemCompare.format(line: Line): { text: string, tone: string }
	if line.kind == "text" then
		return { text = `{line.stat} : {line.from} → {line.to}`, tone = "neutre" }
	end
	local delta = line.delta or 0
	local tone = if math.abs(delta) < ItemCompare.EPSILON
		then "neutre"
		elseif delta > 0 then "positif"
		else "negatif"
	local pctPart = if line.pct ~= nil then `, {signedPercent(line.pct)}` else ""
	local text = `{line.stat} : {ItemCompare.formatNumber(line.from)} → {ItemCompare.formatNumber(
		line.to
	)} ({signedNumber(delta)}{pctPart})`
	return { text = text, tone = tone }
end

return ItemCompare
