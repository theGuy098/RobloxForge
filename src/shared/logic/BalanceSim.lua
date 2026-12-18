--!strict
-- Simulation d'équilibrage du combat (logique pure, déterministe).
-- Oppose un joueur à un monstre ou à un boss et en déduit le temps pour le tuer (TTK) et le temps
-- qu'il lui faut pour mourir. Les formules ne sont PAS réécrites : chaque valeur vient des modules du
-- jeu (Stats, ItemStats, Progression, Classes, MonsterAI) ou de leurs données. Deux reconstitutions
-- sont inévitables, car leurs originaux vivent dans des services Roblox (ProgressionService et
-- WorldService) : `referenceDamage` et la santé des monstres. Elles sont signalées ci-dessous.

local Stats = require("./Stats")
local ItemStats = require("./ItemStats")
local Progression = require("./Progression")
local Classes = require("./Classes")
local MonsterAI = require("./MonsterAI")
local Bestiary = require("../data/Bestiary")
local ClassData = require("../data/ClassData")
local CombatConfig = require("../data/CombatConfig")
local MonsterAIData = require("../data/MonsterAIData")
local ProgressionData = require("../data/ProgressionData")
local WeaponCatalog = require("../data/WeaponCatalog")
local Equilibrage = require("../data/monstres/equilibrage")

export type PlayerProfile = {
	level: number,
	classId: string,
	weaponId: string?,
	armorTier: string?,
	points: number, -- points par stat, répartition équilibrée
	damage: number, -- dégâts d'un coup de base, coups critiques exclus
	cooldown: number, -- secondes entre deux coups
	dps: number, -- dégâts moyens par seconde, critiques inclus, 100 % de réussite
	hp: number, -- pool de points de vie (ProgressionService.healthPool)
	defense: number, -- part des dégâts reçus (1 = aucune réduction chiffrée)
	notes: { string },
}

export type MonsterProfile = {
	level: number,
	speciesId: string?,
	boss: boolean,
	healthFactor: number,
	damageFactor: number,
	hp: number,
}

export type TimeToKill = { ideal: number, realistic: number }

export type Fight = {
	monster: MonsterProfile,
	ttk: TimeToKill,
	timeToDie: number,
	ratio: number, -- temps avant mort / TTK réaliste : au-dessus de 3, le monstre n'est pas dangereux
}

export type Anomaly = {
	severity: string, -- "grave" | "moyenne" | "faible"
	subject: string,
	message: string,
	level: number?, -- niveau où l'anomalie est la plus marquée, quand elle en a un
	ratio: number?, -- rapport mesuré (vie comparée à la référence, ou temps avant mort / TTK)
}

export type EvalOptions = {
	weaponId: string?,
	armorTier: string?,
	bossId: string?,
	bossLevel: number?,
}

export type Evaluation = {
	level: number,
	classId: string,
	player: PlayerProfile,
	normal: Fight,
	boss: Fight,
	anomalies: { Anomaly },
}

local BalanceSim = {}

-- Part de l'efficacité réelle (coups manqués, esquives, déplacements) : TTK « réaliste » = TTK / 0,6.
BalanceSim.EFFICIENCY = 0.6
-- Bornes de TTK acceptables pour un monstre normal, en secondes (au-delà : rythme cassé).
BalanceSim.MIN_TTK = 2
BalanceSim.MAX_TTK = 60
-- Un boss est « dangereux » si le joueur peut mourir en moins de 3 fois son TTK.
BalanceSim.BOSS_SAFETY_RATIO = 3
-- Un monstre doit être plus fort que la référence normale du niveau 10 niveaux plus bas.
BalanceSim.NEIGHBOUR_LEVEL_GAP = 10
BalanceSim.ARMOR_TIERS = { tissu = true, cuir = true, plaque = true }

-- Attaque de référence d'un monstre : son coup de base (MonsterAI) pondéré par le M1 de
-- shared/data/monstres/equilibrage.lua, joué à la cadence « normale ». Hypothèse de la simulation :
-- les vraies attaques (charge, cône, distance) ne sont pas modélisées.
BalanceSim.ATTACK_DAMAGE_MULT = Equilibrage.m1.degats
BalanceSim.ATTACK_INTERVAL = Equilibrage.cadences.normale

-- Niveau le plus élevé d'un monstre des zones de chasse (dernière zone du bestiaire).
local maxLevel = 1
for _, zone in Bestiary.zones do
	maxLevel = math.max(maxLevel, zone.maxLevel)
end
BalanceSim.MAX_LEVEL = maxLevel

-- Facteur de dégâts du boss de référence : la médiane des facteurs des boss réels du bestiaire.
-- Il valait 1 (dégâts d'un monstre normal) alors que les boss réels frappent à 2,2 et plus : la
-- référence encaissait donc deux fois moins de dégâts que n'importe quel vrai boss, et les classes
-- fortes étaient signalées « boss non dangereux » à tort. La médiane suit le bestiaire sans chiffre
-- figé, et sans toucher aux données de boss.
local function referenceBossDamageFactor(): number
	local factors: { number } = {}
	for _, zone in Bestiary.zones do
		for _, boss in zone.bosses do
			table.insert(factors, boss.damageFactor)
		end
	end
	if #factors == 0 then
		return 1
	end
	table.sort(factors)
	return factors[math.ceil(#factors / 2)]
end
BalanceSim.REFERENCE_BOSS_DAMAGE_FACTOR = referenceBossDamageFactor()

local stats =
	Stats.new(ProgressionData.stats, ProgressionData.advancements, ProgressionData.economy)
local progression = Progression.new(ProgressionData.xp)
local classes = Classes.new(ClassData, ProgressionData.stats.affinity)
local monsterAI = MonsterAI.new(MonsterAIData)

local weaponsById: { [string]: WeaponCatalog.Weapon } = {}
for _, weapon in WeaponCatalog.weapons do
	weaponsById[weapon.id] = weapon
end

-- Erreur explicite, réservée aux appels avec des entrées invalides.
local function fail(message: string)
	error("BalanceSim : " .. message, 3)
end

local function checkLevel(level: any)
	if
		type(level) ~= "number"
		or level ~= level
		or level == math.huge
		or level < 1
		or math.floor(level) ~= level
	then
		fail("le niveau doit être un entier >= 1 (reçu " .. tostring(level) .. ")")
	end
end

-- Miroir de ProgressionService.referenceDamage : dégâts d'un joueur qui répartit ses points à égalité.
local function referenceDamage(level: number): number
	local balanced = math.floor(stats.totalPoints(level) / #ProgressionData.stats.names)
	return stats.statValue(level, balanced)
end

-- Miroir de la santé des monstres (WorldService / GreyboxService) : tués en killSecondsTarget
-- secondes par un joueur de référence, multiplié par le facteur de l'espèce.
local function monsterHealth(level: number, healthFactor: number): number
	local hits = CombatConfig.killSecondsTarget / CombatConfig.attackCooldown
	return math.floor(referenceDamage(level) * hits * healthFactor + 0.5)
end

-- Le numéro de modèle (1 à 26) est le suffixe de l'identifiant : "epe_07" -> 7, "epees_001" -> 1.
local function modelOf(weapon: WeaponCatalog.Weapon): number
	return tonumber(string.match(weapon.id, "(%d+)$")) or 1
end

local function findSpecies(speciesId: string): (any, boolean, any)
	for _, zone in Bestiary.zones do
		for _, species in zone.species do
			if species.id == speciesId then
				return species, false, zone
			end
		end
		for _, species in zone.bosses do
			if species.id == speciesId then
				return species, true, zone
			end
		end
	end
	return nil, false, nil
end

local function makeMonster(
	level: number,
	healthFactor: number,
	damageFactor: number,
	boss: boolean,
	speciesId: string?
): MonsterProfile
	return {
		level = level,
		speciesId = speciesId,
		boss = boss,
		healthFactor = healthFactor,
		damageFactor = damageFactor,
		hp = monsterHealth(level, healthFactor),
	}
end

-- Monstre de référence sans espèce. Normal : facteurs 1. Boss : vie du bestiaire et dégâts du boss
-- de référence (médiane des boss réels), pour qu'il se comporte comme un vrai boss.
function BalanceSim.referenceMonster(level: number, boss: boolean): MonsterProfile
	checkLevel(level)
	local healthFactor = if boss then Bestiary.bossHealthFactor else 1
	local damageFactor = if boss then BalanceSim.REFERENCE_BOSS_DAMAGE_FACTOR else 1
	return makeMonster(level, healthFactor, damageFactor, boss, nil)
end

-- Profil d'une espèce réelle du bestiaire. Niveau par défaut : le bas de sa zone (espèce normale)
-- ou le niveau de boss de la zone (boss).
function BalanceSim.monsterProfile(speciesId: string, level: number?): MonsterProfile
	local species, boss, zone = findSpecies(speciesId)
	if species == nil or zone == nil then
		fail("espèce inconnue « " .. tostring(speciesId) .. " »")
	end
	local chosen: number
	if level ~= nil then
		checkLevel(level)
		chosen = level
	elseif boss then
		chosen = zone.maxLevel + Bestiary.bossLevelOffset
	else
		chosen = zone.minLevel
	end
	return makeMonster(chosen, species.healthFactor, species.damageFactor, boss, speciesId)
end

-- Dégâts d'un coup de base du joueur selon l'arme (sans arme : aucun malus, comme le serveur).
local function weaponDamageFactor(weapon: WeaponCatalog.Weapon, level: number): number
	return ItemStats.damageFactor(weapon.itemLevel, weapon.rarity, modelOf(weapon), level)
end

-- Profil d'un joueur : répartition équilibrée des points, classe, arme et armure éventuelles.
function BalanceSim.playerProfile(
	level: number,
	classId: string,
	weaponId: string?,
	armorTier: string?
): PlayerProfile
	checkLevel(level)
	if classes.get(classId) == nil then
		fail("classe inconnue « " .. tostring(classId) .. " »")
	end
	local notes: { string } = {}

	local weaponFactor = 1
	local cooldown = CombatConfig.attackCooldown
	if weaponId ~= nil then
		local weapon = weaponsById[weaponId]
		if weapon == nil then
			fail("arme inconnue « " .. weaponId .. " »")
		end
		weaponFactor = weaponDamageFactor(weapon, level)
		local attack = CombatConfig.autoAttack[weapon.category]
		if attack ~= nil then
			cooldown = attack.cooldown
		end
		if weaponFactor < 1 then
			table.insert(
				notes,
				string.format(
					"arme de niveau %d bridée : facteur %.2f",
					weapon.itemLevel,
					weaponFactor
				)
			)
		end
	end

	-- Pas de réduction chiffrée dans les données : l'armure est acceptée mais ne change rien.
	local defense = 1
	if armorTier ~= nil then
		if not BalanceSim.ARMOR_TIERS[armorTier] then
			fail("tenue d'armure inconnue « " .. armorTier .. " »")
		end
		table.insert(
			notes,
			"armure « "
				.. armorTier
				.. " » : aucune réduction chiffrée dans les données, défense inchangée"
		)
	end

	local points = math.floor(stats.totalPoints(level) / #ProgressionData.stats.names)
	local force = stats.effectiveValue(level, "Force", points)
		* (1 + classes.statBonus(classId, "Force"))
	local damage = force * weaponFactor
	local criticalFactor = 1 + CombatConfig.criticalChance * (CombatConfig.criticalMultiplier - 1)

	return {
		level = level,
		classId = classId,
		weaponId = weaponId,
		armorTier = armorTier,
		points = points,
		damage = damage,
		cooldown = cooldown,
		dps = damage * criticalFactor / cooldown,
		hp = referenceDamage(level) * CombatConfig.playerHealthInHits,
		defense = defense,
		notes = notes,
	}
end

-- Temps pour tuer `defender` (100 % de réussite, puis avec le facteur d'efficacité réaliste).
function BalanceSim.timeToKill(attacker: PlayerProfile, defender: MonsterProfile): TimeToKill
	if attacker.dps <= 0 or defender.hp <= 0 then
		fail("TTK impossible : dps ou vie nulle")
	end
	local ideal = defender.hp / attacker.dps
	return { ideal = ideal, realistic = ideal / BalanceSim.EFFICIENCY }
end

-- Fraction des PV du joueur retirée par une attaque de référence du monstre.
function BalanceSim.attackFraction(monster: MonsterProfile, playerLevel: number): number
	checkLevel(playerLevel)
	local perHit =
		monsterAI.damageFraction(monster.level, playerLevel, monster.damageFactor, monster.boss)
	return perHit * BalanceSim.ATTACK_DAMAGE_MULT
end

-- Temps (secondes) qu'il faut à `monster` pour tuer `player` si celui-ci ne pare ni n'esquive rien.
function BalanceSim.timeToDie(monster: MonsterProfile, player: PlayerProfile): number
	local fraction = BalanceSim.attackFraction(monster, player.level) * player.defense
	if fraction <= 0 then
		fail("temps avant mort infini : dégâts nuls")
	end
	local attacks = math.max(1, math.ceil(1 / fraction))
	return attacks * BalanceSim.ATTACK_INTERVAL
end

local function fight(player: PlayerProfile, monster: MonsterProfile): Fight
	local ttk = BalanceSim.timeToKill(player, monster)
	local timeToDie = BalanceSim.timeToDie(monster, player)
	return { monster = monster, ttk = ttk, timeToDie = timeToDie, ratio = timeToDie / ttk.realistic }
end

-- Évalue un niveau et une classe face à un monstre normal et à un boss.
-- options.weaponId / options.armorTier : équipement ; options.bossId / options.bossLevel : boss réel.
function BalanceSim.evaluate(level: number, classId: string, options: EvalOptions?): Evaluation
	local opts = (options or {}) :: EvalOptions
	local player = BalanceSim.playerProfile(level, classId, opts.weaponId, opts.armorTier)
	local normal = fight(player, BalanceSim.referenceMonster(level, false))
	local bossMonster = if opts.bossId ~= nil
		then BalanceSim.monsterProfile(opts.bossId, opts.bossLevel or level)
		else BalanceSim.referenceMonster(level, true)
	local boss = fight(player, bossMonster)

	local anomalies: { Anomaly } = {}
	local subject = string.format("niveau %d, %s", level, classId)
	if normal.ttk.realistic < BalanceSim.MIN_TTK then
		table.insert(anomalies, {
			severity = "moyenne",
			subject = subject,
			message = string.format(
				"monstre normal tué en %.1f s (< %d s)",
				normal.ttk.realistic,
				BalanceSim.MIN_TTK
			),
		})
	elseif normal.ttk.realistic > BalanceSim.MAX_TTK then
		table.insert(anomalies, {
			severity = "grave",
			subject = subject,
			message = string.format(
				"monstre normal tué en %.1f s (> %d s)",
				normal.ttk.realistic,
				BalanceSim.MAX_TTK
			),
		})
	end
	-- Un boss trop peu dangereux (le joueur le tue vite par rapport au temps qu'il met à le tuer) est signalé.
	if boss.ratio > BalanceSim.BOSS_SAFETY_RATIO then
		table.insert(anomalies, {
			severity = "grave",
			subject = subject,
			message = string.format(
				"boss non dangereux : mort du joueur en %.1f s pour un TTK de %.1f s (rapport %.1f > %d)",
				boss.timeToDie,
				boss.ttk.realistic,
				boss.ratio,
				BalanceSim.BOSS_SAFETY_RATIO
			),
		})
	end

	return {
		level = level,
		classId = classId,
		player = player,
		normal = normal,
		boss = boss,
		anomalies = anomalies,
	}
end

-- Espèces normales plus faibles que la référence normale du niveau 10 niveaux plus bas.
-- Une seule entrée par espèce : le pire niveau de sa zone.
function BalanceSim.speciesAnomalies(): { Anomaly }
	local list: { Anomaly } = {}
	for _, zone in Bestiary.zones do
		for _, species in zone.species do
			local worstRatio = math.huge
			local worstLevel = zone.minLevel
			for level = zone.minLevel, zone.maxLevel do
				local lower = level - BalanceSim.NEIGHBOUR_LEVEL_GAP
				if lower >= 1 then
					local monster = BalanceSim.monsterProfile(species.id, level)
					local ratio = monster.hp / BalanceSim.referenceMonster(lower, false).hp
					if ratio < worstRatio then
						worstRatio = ratio
						worstLevel = level
					end
				end
			end
			if worstRatio < 1 then
				table.insert(list, {
					severity = if worstRatio < 0.9 then "grave" else "moyenne",
					subject = species.id,
					message = string.format(
						"espèce plus faible que la référence de 10 niveaux plus bas au niveau %d : %.0f %% (ratio %.2f)",
						worstLevel,
						worstRatio * 100,
						worstRatio
					),
					level = worstLevel,
					ratio = worstRatio,
				})
			end
		end
	end
	return list
end

-- Progression d'un niveau : minutes, XP par minute, XP requise, XP par monstre normal.
function BalanceSim.progressionAt(level: number): {
	minutesPerLevel: number,
	xpRequired: number,
	xpPerMonster: number,
}
	checkLevel(level)
	return {
		minutesPerLevel = progression.minutesPerLevel(level),
		xpRequired = progression.xpRequired(level),
		xpPerMonster = progression.xpPerMonster(level),
	}
end

-- Courbes qui doivent croître avec le niveau : dps du joueur, vie de référence, XP requise, XP par monstre.
function BalanceSim.monotonyAnomalies(classId: string): { Anomaly }
	local list: { Anomaly } = {}
	local previous = { dps = 0, hp = 0, xpRequired = 0, xpPerMonster = 0 }
	local reported: { [string]: boolean } = {}
	local function report(curve: string, level: number, value: number, before: number)
		if not reported[curve] then
			reported[curve] = true
			table.insert(list, {
				severity = "grave",
				subject = curve .. " (" .. classId .. ")",
				message = string.format(
					"courbe non monotone au niveau %d : %.4g < %.4g",
					level,
					value,
					before
				),
			})
		end
	end
	for level = 1, BalanceSim.MAX_LEVEL do
		local player = BalanceSim.playerProfile(level, classId)
		local progress = BalanceSim.progressionAt(level)
		local hp = referenceDamage(level)
		if player.dps < previous.dps then
			report("dps joueur", level, player.dps, previous.dps)
		end
		if hp < previous.hp then
			report("vie de référence", level, hp, previous.hp)
		end
		if progress.xpRequired < previous.xpRequired then
			report("XP requise", level, progress.xpRequired, previous.xpRequired)
		end
		if progress.xpPerMonster < previous.xpPerMonster then
			report("XP par monstre", level, progress.xpPerMonster, previous.xpPerMonster)
		end
		previous = {
			dps = player.dps,
			hp = hp,
			xpRequired = progress.xpRequired,
			xpPerMonster = progress.xpPerMonster,
		}
	end
	return list
end

-- Identifiants de toutes les classes, dans l'ordre du fichier de données.
function BalanceSim.classIds(): { string }
	local ids: { string } = {}
	for _, def in ClassData.classes do
		table.insert(ids, def.id)
	end
	return ids
end

return BalanceSim
