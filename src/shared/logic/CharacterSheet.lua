--!strict
-- Tableau de bord du personnage : agrège les stats de base, l'équipement, les tenues, les statuts et les
-- bonus du destin en cinq sections prêtes à afficher (Attributs, Offense, Défense, Résistances, Utilitaire).
-- Aucune formule n'est inventée : chaque valeur vient du module que le serveur applique au combat
-- (ProgressionService.damageOf et weaponFactor, CombatService.hitPlayer et healthPool, ArmorDefense).
-- tests/FicheVerite.spec.lua compare la fiche aux vrais services. Ce qui ne peut pas se calculer est omis et listé
-- dans le second retour, pour que l'interface ne montre jamais un chiffre faux.
-- Logique pure : les instances de Stats et de Classes, ainsi que les valeurs dérivées (vie de référence,
-- cadence, critique, statuts), sont injectées par l'appelant.

local ItemStats = require("./ItemStats")
local StatsAuto = require("./StatsAuto")
local ItemCompare = require("./ItemCompare")
local StatusEffects = require("./StatusEffects")
local ArmorDefense = require("./ArmorDefense")
local Durability = require("./Durability")
local ForgeGestes = require("./ForgeGestes")
local ArmorData = require("../data/ArmorData")
local ProgressionData = require("../data/ProgressionData")
local CombatConfig = require("../data/CombatConfig")
local CombatBalance = require("../data/combat/Balance")
local DestinyData = require("../data/DestinyData")
local ServerConfig = require("../data/ServerConfig")
local Strings = require("../data/Strings")

export type Profile = {
	level: number,
	classId: string?,
	stats: { [string]: number }, -- points réellement répartis par stat
	unspentPoints: number?,
	ecus: number?,
}

-- Descripteurs d'objets (voir ItemCompare.resolve) ; `armor` est indexé par emplacement. Pour que les chiffres
-- soient vrais, chaque descripteur porte aussi ce que le serveur lit sur l'objet : `upgrade`, `quality`,
-- `smithName`, `durability` (et `lame`, la fiche d'une arme forgée en cinq gestes).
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
	-- Branches du destin telles que les envoie DestinyService (`State.destiny.branches`).
	branches: { [string]: { level: number } }?,
	-- Attributs que le serveur pose sur le joueur : RepasForce, RepasEndurance, ArbreDegats,
	-- ArbreEndurance, ArbreSubis.
	attributs: { [string]: any }?,
	forgeGestes: boolean?, -- à défaut : le drapeau de ServerConfig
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

-- Vie de référence : la barre de vie entière, comme CombatService.healthPool (à passer en `referenceHp`).
function CharacterSheet.healthPool(statsModule: any, level: number): number
	local lv = math.max(1, level)
	local balanced = math.floor(statsModule.totalPoints(lv) / #ProgressionData.stats.names)
	return statsModule.statValue(lv, balanced) * CombatConfig.playerHealthInHits
end

-- Bonus de dégâts des branches du destin réservées à une catégorie d'arme (comme Destiny.bonus).
local function categoryBonus(branches: any, category: string?): number
	if type(branches) ~= "table" or category == nil then
		return 0
	end
	local total = 0
	for _, track in DestinyData.tracks do
		local branch = branches[track.id]
		if track.bonus == "degats" and track.category == category and type(branch) == "table" then
			total += (tonumber(branch.level) or 0) * track.perLevel
		end
	end
	return math.min(total, DestinyData.bonusCap)
end

-- Ce que l'objet porté donne en plus ou en moins : artisan, amélioration, qualité et usure.
local function stateOf(descriptor: any): string
	local parts: { string } = {}
	if descriptor.smithName ~= nil then
		table.insert(parts, "signé")
	end
	local upgrade =
		math.clamp(math.floor(tonumber(descriptor.upgrade) or 0), 0, ItemStats.UPGRADE_MAX)
	table.insert(parts, `+{upgrade}`)
	if type(descriptor.quality) == "number" then
		table.insert(parts, `qualité {ItemCompare.formatNumber(descriptor.quality, 0)}`)
	end
	table.insert(parts, `état {Durability.itemPct(descriptor)} %`)
	return table.concat(parts, ", ")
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
	local attributs: { [string]: any } = derived.attributs or {}
	local function attribut(name: string): number
		return tonumber(attributs[name]) or 0
	end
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
	local specialised =
		categoryBonus(derived.branches, if weapon ~= nil then weapon.category else nil)
	-- Tout ce qui multiplie la Force dans un coup, hors arme (ProgressionService.damageOf et CombatActionService).
	local hitBonus = (1 + (destin.degats or 0))
		* (1 + attribut("RepasForce"))
		* (1 + attribut("ArbreDegats"))
		* (1 + specialised)
	if weapon ~= nil then
		local worn: any = equipment.weapon
		local forgeGestes = derived.forgeGestes
		if forgeGestes == nil then
			forgeGestes = (ServerConfig.features :: any).forgeGestes == true
		end
		local blade = ForgeGestes.effets(
			if forgeGestes and type(worn.lame) == "table" then worn.lame.points or {} else {}
		)
		-- Comme ProgressionService.weaponFactor.
		local factor = ItemStats.damageFactor(
			weapon.itemLevel,
			weapon.rarity,
			weapon.variant,
			level
		) * ItemStats.itemBonus(worn) * Durability.itemEfficiency(worn) * blade.degats
		local baseDamage = values["Force"] * hitBonus * factor
		table.insert(offense, {
			label = "Dégâts de base",
			value = ItemCompare.formatNumber(baseDamage, 1),
			tooltip = "Force, destin, repas et arbre, puis l'arme : niveau, rareté, forge, qualité et usure",
		})
		table.insert(offense, {
			label = "Arme portée",
			value = stateOf(worn),
			tooltip = `Objet de niveau {weapon.itemLevel}. L'arme donne x{ItemCompare.formatNumber(
				factor,
				2
			)}`,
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
			-- Espérance du multiplicateur de critique, puis division par la cadence. À distance, le serveur
			-- ajoute `rangedBonus` aux attaques normales.
			local criticalFactor = 1
				+ ((chance :: number) + blade.critique) * ((multiplier :: number) - 1)
			local moves = CombatBalance.categories[weapon.category or ""]
			local ranged = if moves and moves.steps[1].kind == "Target"
				then CombatBalance.rangedBonus
				else 1
			local dps = baseDamage * criticalFactor * ranged / (cooldown :: number)
			table.insert(offense, {
				label = "DPS théorique",
				value = ItemCompare.formatNumber(dps, 1),
				tooltip = "Attaques normales enchaînées sur une seule cible, critiques compris",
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
			value = percent((1 + (destin.degats :: number)) * (1 + specialised) - 1),
			tooltip = "Branches générales et branche de l'arme portée, déjà comptées dans les dégâts",
		})
	end
	table.insert(sections, { title = "Offense", lines = offense })

	-- Défense : mêmes facteurs que CombatService.hitPlayer. La vie effective divise la vie de référence par eux.
	local defense: { Line } = {}
	local armorCount = 0
	local armorSets: { [string]: number } = {}
	local armor = equipment.armor or {}
	-- Le petit profil que lit ArmorDefense : les objets portés tels quels.
	local worn =
		{ level = level, equipment = {} :: { [string]: string }, items = {} :: { [string]: any } }
	local wornStates: { string } = {}
	for _, slot in ArmorData.slots do
		local descriptor = armor[slot]
		if descriptor ~= nil then
			local piece = ItemCompare.resolve(descriptor)
			if piece ~= nil and piece.kind == "armor" then
				armorCount += 1
				local raw: any = descriptor
				worn.equipment[slot] = slot
				worn.items[slot] = {
					defId = piece.id,
					itemLevel = piece.itemLevel,
					rarity = piece.rarity,
					upgrade = raw.upgrade,
					quality = raw.quality,
					smithName = raw.smithName,
					durability = raw.durability,
				}
				table.insert(wornStates, `{slot} {stateOf(raw)}`)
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
	local protection = ArmorDefense.reduction(worn, ArmorData.piece)
	table.insert(defense, {
		label = "Protection de l'armure",
		value = percent(protection),
		tooltip = if armorCount > 0
			then "Matière, niveau, rareté, forge, qualité et usure : " .. table.concat(
				wornStates,
				" ; "
			)
			else "Aucune pièce portée",
	})
	local statusMul = derived.damageTakenMul or 1
	local damageTakenMul = statusMul
		* (1 - (destin.defense or 0))
		* (1 - protection)
		* (1 - attribut("RepasEndurance"))
		* (1 - attribut("ArbreEndurance"))
		* (1 + attribut("ArbreSubis"))
	if isNumber(derived.referenceHp) and damageTakenMul > 0 then
		local reference = derived.referenceHp :: number
		table.insert(defense, {
			label = "Vie de référence",
			value = ItemCompare.formatNumber(reference, 0),
			tooltip = "Barre de vie de ton niveau, avant toute défense",
		})
		table.insert(defense, {
			label = "Multiplicateur de dégâts reçus",
			value = `x{ItemCompare.formatNumber(damageTakenMul, 2)}`,
			tooltip = "Armure, destin, repas, arbre et effets actifs. Inférieur à 1 : moins de dégâts",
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
			tooltip = "Déjà compté dans la vie effective",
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
		label = "Affinité d'artisanat",
		value = percent(classes.affinity(classId, "craft")),
		tooltip = "Part de l'effet des stats appliquée à la forge selon la classe",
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
