--!strict
-- Logique pure du modèle de page « liste à gauche, fiche à droite » (GUIDE_INTERFACES_ET_JEU §4.3) et de
-- l'équipement : disposition, raison d'un blocage, comparaison avec l'objet porté. Aucun texte ici : des codes.

local ItemCompare = require("./ItemCompare")
local ItemStats = require("./ItemStats")

local PageListe = {}

-- Sous cette largeur utile (px), la liste et la fiche se montrent l'une après l'autre.
PageListe.TWO_STEP_WIDTH = 700
-- Durée d'appui (s) pour ce qui détruit ou vend.
PageListe.HOLD_SECONDS = 0.6

function PageListe.twoStep(width: number): boolean
	return width < PageListe.TWO_STEP_WIDTH
end

export type Gear = {
	kind: string, -- "weapon" | "armor"
	id: string,
	itemLevel: number,
	rarity: string,
	damaged: boolean?,
	upgrade: number?,
	smithName: string?,
	quality: number?,
}

export type Comparison = {
	lines: { ItemCompare.Line },
	-- "better" | "worse" | "same" | "mixed" | "empty" (rien de porté à cet emplacement)
	verdict: string,
	score: number,
}

local BOOSTED = { ["Puissance"] = true, ["Dégâts"] = true }
-- Codes rendus à l'interface, qui choisit le texte dans sa langue.
local STAT_CODE = { ["Puissance"] = "power", ["Dégâts"] = "damage", ["Niveau d'objet"] = "level" }

-- Compare un candidat à l'objet porté. ItemCompare ignore l'amélioration et l'artisan : on les ajoute ici
-- (ItemStats.itemBonus, comme la puissance affichée par le serveur). Renvoie nil si un objet est inconnu.
function PageListe.compare(worn: Gear?, candidate: Gear, playerLevel: number): Comparison?
	local function descriptor(gear: Gear): any
		return {
			kind = gear.kind,
			id = gear.id,
			itemLevel = gear.itemLevel,
			rarity = gear.rarity,
			damaged = gear.damaged,
		}
	end
	local result =
		ItemCompare.diff(if worn then descriptor(worn) else nil, descriptor(candidate), playerLevel)
	if result == nil then
		return nil
	end
	local before = if worn then ItemStats.itemBonus(worn) else 1
	local after = ItemStats.itemBonus(candidate)
	local up, down, score = false, false, 0
	local lines: { ItemCompare.Line } = {}
	for _, line in result.lines do
		if line.kind == "number" then
			local from: number, to: number = line.from, line.to
			if BOOSTED[line.stat] then
				from *= before
				to *= after
			end
			local delta = to - from
			local pct: number? = if from > 0 then delta / from else nil
			table.insert(lines, {
				stat = STAT_CODE[line.stat] or line.stat,
				kind = "number",
				from = from,
				to = to,
				delta = delta,
				pct = pct,
			})
			-- Le niveau d'objet ne juge pas : il est déjà dans la puissance.
			if BOOSTED[line.stat] then
				up = up or delta > ItemCompare.EPSILON
				down = down or delta < -ItemCompare.EPSILON
				score += pct or 0
			end
		end
	end
	local verdict = if worn == nil
		then "empty"
		elseif up and down then "mixed"
		elseif up then "better"
		elseif down then "worse"
		else "same"
	return { lines = lines, verdict = verdict, score = score }
end

export type Equip = {
	action: string, -- "equip" | "remove"
	blocked: string?, -- "level"
	need: number?, -- niveau demandé
	missing: number?, -- niveaux qui manquent
}

-- Ce que fait l'unique bouton d'un équipement, et ce qui le bloque (mêmes règles que ForgeService).
function PageListe.equipState(itemLevel: number, playerLevel: number, worn: boolean): Equip
	if worn then
		return { action = "remove" }
	end
	if not ItemStats.canEquip(playerLevel, itemLevel) then
		local need = ItemStats.minEquipLevel(itemLevel)
		return { action = "equip", blocked = "level", need = need, missing = need - playerLevel }
	end
	return { action = "equip" }
end

export type Ranked =
	{ worn: boolean, blocked: boolean, better: boolean, score: number, key: string }

local function rank(entry: Ranked): number
	if entry.blocked then
		return 4
	elseif entry.worn then
		return 2
	end
	return if entry.better then 1 else 3
end

-- Ordre de la liste : ce qui vaut mieux que le porté (sinon un petit écran ne le montre jamais), puis ce qu'on
-- porte, puis le reste de ce qu'on peut mettre, puis le bloqué. Dans chaque groupe, le meilleur d'abord.
function PageListe.before(a: Ranked, b: Ranked): boolean
	local ra, rb = rank(a), rank(b)
	if ra ~= rb then
		return ra < rb
	end
	if a.score ~= b.score then
		return a.score > b.score
	end
	return a.key < b.key
end

return PageListe
