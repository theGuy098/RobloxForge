--!strict
-- Tableau de bord du personnage : agrège les stats de base, l'équipement, les tenues, les statuts et les
-- bonus du destin en cinq sections prêtes à afficher (Attributs, Offense, Défense, Résistances, Utilitaire).
-- Aucune formule n'est inventée : chaque valeur vient d'un module existant (Stats, Classes, ItemStats,
-- ItemCompare, StatusEffects, ArmorData). Ce qui ne peut pas se calculer proprement est omis et listé
-- dans le second retour, pour que l'interface ne montre jamais un chiffre faux.
-- Logique pure : les instances de Stats et de Classes, ainsi que les valeurs dérivées (vie de référence,
-- cadence, critique, statuts), sont injectées par l'appelant.

local ItemStats = require("./ItemStats")
local StatsAuto = require("./StatsAuto")
local ItemCompare = require("./ItemCompare")
local StatusEffects = require("./StatusEffects")
local ArmorData = require("../data/ArmorData")
local ProgressionData = require("../data/ProgressionData")
local Strings = require("../data/Strings")

export type Profile = {
	level: number,
	classId: string?,
	stats: { [string]: number }, -- points réellement répartis par stat
	unspentPoints: number?,
	ecus: number?,
}

-- Descripteurs d'objets (voir ItemCompare.resolve) ; `armor` est indexé par emplacement.
export type Equipment = {
	weapon: any?,
	armor: { [string]: any }?,
}

export type Derived = {
	stats: any, -- instance de Stats.new (effectiveValue)
	classes: any, -- instance de Classes.new (statBonus, affinity)
	destin: { degats: number?, defense: number?, xp: number?, ecus: number? }?,
	damageTakenMul: number?, -- StatusEffects.modifiers().damageTakenMul ; 1 si absent
	speedMul: number?, -- StatusEffects.modifiers().speedMul ; 1 si absent
	resistances: { [string]: number }?,
	referenceHp: number?, -- vie de référence, sans défense (comme BalanceSim)
	cooldown: number?, -- cadence de l'arme, en secondes
	criticalChance: number?,
	criticalMultiplier: number?,
}

export type Line = {
	label: string,
	value: string,
	tooltip: string,
}

export type Section = {
	title: string,
	lines: { Line },
}

local CharacterSheet = {}

CharacterSheet.SECTION_TITLES = { "Attributs", "Offense", "Défense", "Résistances", "Utilitaire" }

local function isNumber(value: any): boolean
	return type(value) == "number" and value == value and math.abs(value) < math.huge
end

-- Pourcentage affiché à partir d'une fraction (0.05 -> "5 %").
local function percent(fraction: number): string
	return ItemCompare.formatNumber(fraction * 100) .. " %"
end

local function classNameOf(classId: string?): string
	if classId == nil then
		return "aucune"
	end
	local key = `class_{classId}`
	return if Strings.has(key) then Strings.get(key) else classId
end

-- Tableau de bord complet. Renvoie (sections, omis) : `omis` liste les lignes qui n'ont pas pu être
-- calculées, avec la raison. Un profil invalide ou un module manquant donne ({}, { raison }).
function CharacterSheet.build(
	profile: Profile,
	equipment: Equipment,
	derived: Derived
): ({ Section }, { string })
	if type(profile) ~= "table" or not isNumber(profile.level) or profile.level < 1 then
		return {}, { "profil invalide" }
	end
	if type(derived) ~= "table" or derived.stats == nil or derived.classes == nil then
		return {}, { "stats ou classes non fournis" }
	end

	local level = profile.level
	local classId = profile.classId
	local statsModule = derived.stats
	local classes = derived.classes
	local destin: { degats: number?, defense: number?, xp: number?, ecus: number? } = derived.destin
		or {}
	local omitted: { string } = {}
	local sections: { Section } = {}

	-- Attributs : valeur de chaque stat = valeur effective (Stats) x bonus de classe, comme dans BalanceSim.
	local attributes: { Line } = {}
	local values: { [string]: number } = {}
	-- Profil converti : les points viennent du niveau et de l'arbre, pas de la base.
	local repartis = StatsAuto.stats(profile)
	for _, stat in ProgressionData.stats.names do
		local points = repartis[stat] or 0
		local bonus = classes.statBonus(classId, stat)
		local value = statsModule.effectiveValue(level, stat, points) * (1 + bonus)
		values[stat] = value
		table.insert(attributes, {
			label = Strings.get(`stat_{stat}`),
			value = ItemCompare.formatNumber(value, 0),
			tooltip = `{ItemCompare.formatNumber(points, 2)} point(s) réparti(s), bonus de classe +{ItemCompare.formatNumber(
				bonus * 100
			)} %`,
		})
	end
	if isNumber(profile.unspentPoints) then
		table.insert(attributes, {
			label = "Points non dépensés",
			value = ItemCompare.formatNumber(profile.unspentPoints :: number, 0),
			tooltip = "Points gagnés et pas encore répartis",
		})
	end
	table.insert(sections, { title = "Attributs", lines = attributes })

	-- Offense : dégâts de base = Force x facteur d'arme, puis DPS théorique (formule de BalanceSim).
	local offense: { Line } = {}
	local weapon = nil
	if equipment.weapon ~= nil then
		local item = ItemCompare.resolve(equipment.weapon)
		if item ~= nil and item.kind == "weapon" then
			weapon = item
		end
	end
	if weapon ~= nil then
		local factor =
			ItemStats.damageFactor(weapon.itemLevel, weapon.rarity, weapon.variant, level)
		local baseDamage = values["Force"] * factor
		table.insert(offense, {
			label = "Dégâts de base",
			value = ItemCompare.formatNumber(baseDamage, 1),
			tooltip = "Force x facteur d'arme (ItemStats.damageFactor)",
		})
		local cooldown = derived.cooldown
		local chance = derived.criticalChance
		local multiplier = derived.criticalMultiplier
		if
			isNumber(cooldown)
			and (cooldown :: number) > 0
			and isNumber(chance)
			and isNumber(multiplier)
		then
			-- Espérance du multiplicateur de critique, puis division par la cadence.
			local criticalFactor = 1 + (chance :: number) * ((multiplier :: number) - 1)
			local dps = baseDamage * criticalFactor / (cooldown :: number)
			table.insert(offense, {
				label = "DPS théorique",
				value = ItemCompare.formatNumber(dps, 1),
				tooltip = "Dégâts de base x critique moyen / cadence (formule de BalanceSim)",
			})
		else
			table.insert(omitted, "DPS théorique : cadence ou critique absente")
		end
	else
		table.insert(omitted, "dégâts et DPS : aucune arme équipée")
	end
	if isNumber(destin.degats) then
		table.insert(offense, {
			label = "Bonus de dégâts (destin)",
			value = percent(destin.degats :: number),
			tooltip = "Bonus cumulé des branches du destin, plafonné par Destiny",
		})
	end
	table.insert(sections, { title = "Offense", lines = offense })

	-- Défense : la vie effective divise la vie de référence par le multiplicateur de dégâts reçus.
	-- Les données n'ont aucune réduction chiffrée pour l'armure : elle n'entre donc pas dans le calcul.
	local defense: { Line } = {}
	local armorCount = 0
	local armorSets: { [string]: number } = {}
	local armor = equipment.armor or {}
	for _, slot in ArmorData.slots do
		local descriptor = armor[slot]
		if descriptor ~= nil then
			local piece = ItemCompare.resolve(descriptor)
			if piece ~= nil and piece.kind == "armor" then
				armorCount += 1
				if piece.setId ~= nil then
					armorSets[piece.setId :: string] = (armorSets[piece.setId :: string] or 0) + 1
				end
			end
		end
	end
	table.insert(defense, {
		label = "Pièces d'armure",
		value = `{armorCount} / {#ArmorData.slots}`,
		tooltip = "Emplacements occupés : casque, plastron, bottes",
	})
	local damageTakenMul = derived.damageTakenMul or 1
	if isNumber(derived.referenceHp) and damageTakenMul > 0 then
		local reference = derived.referenceHp :: number
		table.insert(defense, {
			label = "Vie de référence",
			value = ItemCompare.formatNumber(reference, 0),
			tooltip = "Vie du personnage avant tout effet de défense",
		})
		table.insert(defense, {
			label = "Multiplicateur de dégâts reçus",
			value = `x{ItemCompare.formatNumber(damageTakenMul, 2)}`,
			tooltip = "Produit des effets actifs (statuts, bouclier). Inférieur à 1 : moins de dégâts",
		})
		table.insert(defense, {
			label = "Vie effective",
			value = ItemCompare.formatNumber(reference / damageTakenMul, 0),
			tooltip = "Vie de référence divisée par le multiplicateur de dégâts reçus",
		})
	else
		table.insert(
			omitted,
			"vie effective : vie de référence absente ou multiplicateur invalide"
		)
	end
	if isNumber(destin.defense) then
		table.insert(defense, {
			label = "Bonus de défense (destin)",
			value = percent(destin.defense :: number),
			tooltip = "Affiché tel quel : il n'entre pas dans la vie effective, faute de formule chiffrée",
		})
	end
	table.insert(sections, { title = "Défense", lines = defense })

	-- Résistances : valeurs des statuts, plafonnées à la même limite que StatusEffects.
	local resistances: { Line } = {}
	local resistanceMap: { [string]: number } = derived.resistances or {}
	local names: { string } = {}
	for name in resistanceMap do
		table.insert(names, name)
	end
	table.sort(names)
	for _, name in names do
		local raw = resistanceMap[name]
		local capped = math.min(raw, StatusEffects.RESISTANCE_CAP)
		table.insert(resistances, {
			label = `Résistance {name}`,
			value = percent(capped),
			tooltip = `Plafonnée à {percent(StatusEffects.RESISTANCE_CAP)}`,
		})
	end
	table.insert(sections, { title = "Résistances", lines = resistances })

	-- Utilitaire : repères de jeu, tenues complètes ou partielles, bonus du destin restants.
	local utility: { Line } = {}
	table.insert(utility, {
		label = "Classe",
		value = classNameOf(classId),
		tooltip = "Classe de départ ou obtenue",
	})
	table.insert(utility, {
		label = "Niveau",
		value = ItemCompare.formatNumber(level, 0),
		tooltip = "Niveau du personnage",
	})
	table.insert(utility, {
		label = "Affinité de combat",
		value = percent(classes.affinity(classId, "combat")),
		tooltip = "Part de l'effet des stats appliquée en combat selon la classe",
	})
	local setIds: { string } = {}
	for setId in armorSets do
		table.insert(setIds, setId)
	end
	table.sort(setIds)
	for _, setId in setIds do
		local slots = ArmorData.sets[setId]
		local total = 0
		local pieceId: string? = nil
		for _, id in slots do
			total += 1
			pieceId = pieceId or id
		end
		local setName = if pieceId then ArmorData.byId[pieceId].setName else setId
		table.insert(utility, {
			label = "Tenue",
			value = `{setName} ({armorSets[setId]} / {total})`,
			tooltip = "Pièces portées de cette tenue",
		})
	end
	if isNumber(derived.speedMul) then
		table.insert(utility, {
			label = "Vitesse",
			value = percent(derived.speedMul :: number),
			tooltip = "Multiplicateur de vitesse des statuts actifs (100 % : normal)",
		})
	end
	if isNumber(profile.ecus) then
		table.insert(utility, {
			label = "Écus",
			value = ItemCompare.formatNumber(profile.ecus :: number, 0),
			tooltip = "Monnaie du personnage",
		})
	end
	if isNumber(destin.xp) then
		table.insert(utility, {
			label = "Bonus d'XP (destin)",
			value = percent(destin.xp :: number),
			tooltip = "Bonus cumulé des branches du destin",
		})
	end
	if isNumber(destin.ecus) then
		table.insert(utility, {
			label = "Bonus d'écus (destin)",
			value = percent(destin.ecus :: number),
			tooltip = "Bonus cumulé des branches du destin",
		})
	end
	table.insert(sections, { title = "Utilitaire", lines = utility })

	return sections, omitted
end

return CharacterSheet
