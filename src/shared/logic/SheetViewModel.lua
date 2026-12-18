--!strict
-- Présentation de la fiche de personnage : transforme les sections produites par CharacterSheet.build
-- en données prêtes à dessiner (ton de couleur logique, états vides, clés de titre), et fournit les
-- formats signés (« +12 », « −3 », « +5 % ») et le tri des statistiques.
-- Logique pure : aucun service Roblox, aucune couleur (l'interface choisit les couleurs à partir du ton),
-- aucun texte en français (les titres sont renvoyés sous forme de clés `ui_fiche_*` pour Strings.get).

local ItemCompare = require("./ItemCompare")

export type Tone = "positif" | "negatif" | "neutre"
export type Formatted = { text: string, tone: Tone }
export type LineView = { label: string, value: string, tooltip: string, tone: Tone }
export type SectionView = { title: string, titleKey: string?, lines: { LineView }, empty: boolean }
export type SheetView = {
	valid: boolean,
	reason: string?,
	sections: { SectionView },
	notes: { string },
}
export type StatValue = { name: string, value: number }
export type EquipmentState = {
	filled: number,
	total: number,
	empty: boolean,
	hasWeapon: boolean,
	missingSlots: { string },
}

local SheetViewModel = {}

-- Emplacement de l'arme dans l'équipement (même nom que la poupée d'inventaire).
SheetViewModel.WEAPON_SLOT = "arme"

-- Clé de traduction de chaque section produite par CharacterSheet.SECTION_TITLES.
SheetViewModel.SECTION_KEYS = {
	["Attributs"] = "ui_fiche_section_attributs",
	["Offense"] = "ui_fiche_section_offense",
	["Défense"] = "ui_fiche_section_defense",
	["Résistances"] = "ui_fiche_section_resistances",
	["Utilitaire"] = "ui_fiche_section_utilitaire",
}

-- Le signe moins est le caractère typographique U+2212, comme dans ItemCompare.
local MINUS = "\u{2212}"

local MAX_DECIMALS = 6

local function isFiniteNumber(value: any): boolean
	return type(value) == "number" and value == value and math.abs(value) < math.huge
end

-- Nombre de décimales demandé, borné ; sans demande ou invalide : entier.
local function digitsOf(decimals: any): number
	if type(decimals) ~= "number" or decimals ~= decimals or decimals < 0 then
		return 0
	end
	return math.min(math.floor(decimals), MAX_DECIMALS)
end

-- Arrondi à `digits` décimales, moitié vers le haut en valeur absolue (comme ItemCompare.formatNumber).
local function roundTo(value: number, digits: number): number
	local factor = 10 ^ digits
	return math.floor(math.abs(value) * factor + 0.5) / factor
end

-- Texte signé et ton. Une valeur qui s'arrondit à zéro s'affiche « 0 » sans signe, ton neutre :
-- « −0,4 » ne doit pas apparaître comme une baisse à l'écran.
local function signed(value: number, digits: number, suffix: string): Formatted
	local magnitude = roundTo(value, digits)
	if magnitude == 0 then
		return { text = "0" .. suffix, tone = "neutre" }
	end
	if value > 0 then
		return {
			text = "+" .. ItemCompare.formatNumber(magnitude, digits) .. suffix,
			tone = "positif",
		}
	end
	return {
		text = MINUS .. ItemCompare.formatNumber(magnitude, digits) .. suffix,
		tone = "negatif",
	}
end

-- Ton d'un texte déjà formaté : « + » positif, « − » négatif, sinon neutre.
local function toneOfText(text: string): Tone
	if string.sub(text, 1, 1) == "+" then
		return "positif"
	end
	if string.sub(text, 1, #MINUS) == MINUS then
		return "negatif"
	end
	return "neutre"
end

-- Écart signé d'une valeur ("+12", "−3", "0"). Renvoie nil si la valeur n'est pas un nombre fini.
function SheetViewModel.formatSigned(value: any, decimals: any?): Formatted?
	if not isFiniteNumber(value) then
		return nil
	end
	return signed(value, digitsOf(decimals), "")
end

-- Pourcentage signé à partir d'une fraction (0.05 -> "+5 %", -0.03 -> "−3 %"). nil si non fini.
function SheetViewModel.formatPercent(fraction: any, decimals: any?): Formatted?
	if not isFiniteNumber(fraction) then
		return nil
	end
	return signed((fraction :: number) * 100, digitsOf(decimals), " %")
end

-- Statistiques triées : d'abord dans l'ordre canonique `order` (ordre de ProgressionData), puis les
-- inconnues par ordre alphabétique. Ignore les noms non textuels, les doublons de `order`, et les valeurs
-- qui ne sont pas des nombres finis (une valeur absente ne doit pas apparaître comme 0).
function SheetViewModel.sortStats(values: any, order: any): { StatValue }
	local result: { StatValue } = {}
	if type(values) ~= "table" then
		return result
	end
	local rank: { [string]: number } = {}
	local count = 0
	if type(order) == "table" then
		for _, name in order do
			if type(name) == "string" and rank[name] == nil then
				count += 1
				rank[name] = count
			end
		end
	end
	for name, value in values do
		if type(name) == "string" and isFiniteNumber(value) then
			table.insert(result, { name = name, value = value })
		end
	end
	table.sort(result, function(a: StatValue, b: StatValue): boolean
		local rankA = rank[a.name] or math.huge
		local rankB = rank[b.name] or math.huge
		if rankA ~= rankB then
			return rankA < rankB
		end
		return a.name < b.name
	end)
	return result
end

-- État de l'équipement sur l'arme et les emplacements d'armure `slots`. Un équipement absent ou non
-- tabulaire compte comme vide. Un emplacement compte comme occupé si son descripteur est une table.
function SheetViewModel.equipmentState(equipment: any, slots: any): EquipmentState
	local armor: { [string]: any } = {}
	local weapon: any = nil
	if type(equipment) == "table" then
		weapon = equipment.weapon
		if type(equipment.armor) == "table" then
			armor = equipment.armor
		end
	end
	local slotList: { string } = {}
	if type(slots) == "table" then
		for _, slot in slots do
			if type(slot) == "string" then
				table.insert(slotList, slot)
			end
		end
	end

	local hasWeapon = type(weapon) == "table"
	local filled = if hasWeapon then 1 else 0
	local missing: { string } = {}
	if not hasWeapon then
		table.insert(missing, SheetViewModel.WEAPON_SLOT)
	end
	for _, slot in slotList do
		if type(armor[slot]) == "table" then
			filled += 1
		else
			table.insert(missing, slot)
		end
	end
	return {
		filled = filled,
		total = 1 + #slotList,
		empty = filled == 0,
		hasWeapon = hasWeapon,
		missingSlots = missing,
	}
end

-- Vue complète : `sections` est la première valeur de CharacterSheet.build, `omitted` la seconde.
-- Une section ou une ligne mal formée est écartée ; une entrée non tabulaire donne valid = false.
function SheetViewModel.build(sections: any, omitted: any): SheetView
	if type(sections) ~= "table" then
		return { valid = false, reason = "invalid_sheet", sections = {}, notes = {} }
	end

	local views: { SectionView } = {}
	for _, section in sections do
		if type(section) == "table" and type(section.title) == "string" then
			local lines: { LineView } = {}
			if type(section.lines) == "table" then
				for _, line in section.lines do
					if
						type(line) == "table"
						and type(line.label) == "string"
						and type(line.value) == "string"
					then
						table.insert(lines, {
							label = line.label,
							value = line.value,
							tooltip = if type(line.tooltip) == "string" then line.tooltip else "",
							tone = toneOfText(line.value),
						})
					end
				end
			end
			table.insert(views, {
				title = section.title,
				titleKey = SheetViewModel.SECTION_KEYS[section.title],
				lines = lines,
				empty = #lines == 0,
			})
		end
	end

	local notes: { string } = {}
	if type(omitted) == "table" then
		for _, note in omitted do
			if type(note) == "string" and note ~= "" then
				table.insert(notes, note)
			end
		end
	end

	if #views == 0 then
		return { valid = false, reason = "no_section", sections = {}, notes = notes }
	end
	return { valid = true, sections = views, notes = notes }
end

return SheetViewModel
