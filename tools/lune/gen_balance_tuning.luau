--!nocheck
-- Génère src/shared/data/BalanceTuning.lua à partir de la simulation : lune run tools/lune/gen_balance_tuning
-- (depuis la racine du dépôt). Lecture seule sur BalanceSim et sur les données de monstres : aucun
-- fichier de jeu existant n'est modifié, seule la table de correction est (ré)écrite.
-- Les multiplicateurs sont plafonnés à 1,25 (correction prudente) et écrits à deux décimales.

local fs = require("@lune/fs")
local BalanceSim = require("../../src/shared/logic/BalanceSim")
local Bestiary = require("../../src/shared/data/Bestiary")

local OUTPUT = "src/shared/data/BalanceTuning.lua"
-- Plafond prudent : au-delà, la correction changerait trop le rythme des combats.
local MAX_MULTIPLIER = 1.25
local MIN_MULTIPLIER = 1
-- Cible des boss : 10 % sous le seuil de sécurité, pour garder une marge (même choix qu'equilibrage.luau).
local BOSS_TARGET_RATIO = BalanceSim.BOSS_SAFETY_RATIO * 0.9

local function fr(value: number, digits: number): string
	return (string.gsub(string.format("%." .. digits .. "f", value), "%.", ","))
end

-- Arrondi au centième supérieur : un arrondi vers le bas laisserait la vie sous la référence.
-- Le 1e-9 évite qu'une erreur de virgule flottante (1,08 * 100 = 108,00000000000001) ajoute un centième.
local function ceilHundredth(value: number): number
	return math.ceil(value * 100 - 1e-9) / 100
end

local function clampMultiplier(value: number): number
	return math.clamp(ceilHundredth(value), MIN_MULTIPLIER, MAX_MULTIPLIER)
end

-- Vie d'une espèce après correction : même arrondi que BalanceTuningApply.scaledStats.
local function scaledHp(hp: number, multiplier: number): number
	return math.floor(hp * multiplier + 0.5)
end

-- Espèces normales : multiplicateur de vie = 1 / ratio, plafonné. Les espèces sans anomalie n'ont pas d'entrée.
local speciesMultipliers = {}
local speciesBefore = BalanceSim.speciesAnomalies()
for _, anomaly in speciesBefore do
	speciesMultipliers[anomaly.subject] = { hp = clampMultiplier(1 / anomaly.ratio), damage = 1 }
end

-- Recalcule le nombre d'espèces qui restent sous la référence avec les multiplicateurs ci-dessus.
local function speciesStillBelow(): number
	local count = 0
	for _, zone in Bestiary.zones do
		for _, species in zone.species do
			local tuning = speciesMultipliers[species.id]
			local multiplier = if tuning then tuning.hp else 1
			local worstRatio = math.huge
			for level = zone.minLevel, zone.maxLevel do
				local lower = level - BalanceSim.NEIGHBOUR_LEVEL_GAP
				if lower >= 1 then
					local monster = BalanceSim.monsterProfile(species.id, level)
					local hp = scaledHp(monster.hp, multiplier)
					local ratio = hp / BalanceSim.referenceMonster(lower, false).hp
					worstRatio = math.min(worstRatio, ratio)
				end
			end
			if worstRatio < 1 then
				count += 1
				print(
					string.format(
						"  reste sous la référence : %s (ratio %s)",
						species.id,
						fr(worstRatio, 2)
					)
				)
			end
		end
	end
	return count
end

-- Boss : multiplicateur de dégâts (et non de vie : allonger le combat ferait dépasser les bornes de TTK).
-- Le temps avant mort est recalculé exactement, car il est discret (nombre entier de coups).
local classIds = BalanceSim.classIds()
local bossMultipliers = {}
local bossReports = {}
for _, zone in Bestiary.zones do
	for _, boss in zone.bosses do
		local level = zone.maxLevel + Bestiary.bossLevelOffset
		local evaluations = {}
		for _, classId in classIds do
			table.insert(
				evaluations,
				BalanceSim.evaluate(level, classId, { bossId = boss.id, bossLevel = level })
			)
		end

		-- Ratio temps avant mort / TTK de chaque classe, avec un multiplicateur de dégâts donné.
		local function ratiosWith(multiplier: number): { number }
			local ratios = {}
			for _, evaluation in evaluations do
				local monster = table.clone(evaluation.boss.monster)
				monster.damageFactor = monster.damageFactor * multiplier
				local timeToDie = BalanceSim.timeToDie(monster, evaluation.player)
				table.insert(ratios, timeToDie / evaluation.boss.ttk.realistic)
			end
			return ratios
		end

		local function countAbove(ratios: { number }, threshold: number): number
			local count = 0
			for _, ratio in ratios do
				if ratio > threshold then
					count += 1
				end
			end
			return count
		end

		local ratiosBefore = ratiosWith(1)
		local flaggedBefore = countAbove(ratiosBefore, BalanceSim.BOSS_SAFETY_RATIO)

		if flaggedBefore > 0 then
			-- Plus petit multiplicateur (au centième) pour que toutes les classes passent sous la cible
			-- (classe la plus forte comprise) ; si aucun n'y suffit, le plafond. Le boss reste alors signalé.
			local chosen = MAX_MULTIPLIER
			for step = 0, 25 do
				local candidate = (100 + step) / 100
				if countAbove(ratiosWith(candidate), BOSS_TARGET_RATIO) == 0 then
					chosen = candidate
					break
				end
			end
			bossMultipliers[boss.id] = { hp = 1, damage = chosen }
			local ratiosAfter = ratiosWith(chosen)
			table.insert(bossReports, {
				id = boss.id,
				level = level,
				worstBefore = math.max(table.unpack(ratiosBefore)),
				worstAfter = math.max(table.unpack(ratiosAfter)),
				multiplier = chosen,
				flaggedBefore = flaggedBefore,
				flaggedAfter = countAbove(ratiosAfter, BalanceSim.BOSS_SAFETY_RATIO),
				classes = #classIds,
			})
		end
	end
end

-- Écriture du fichier de données, clés triées pour un résultat déterministe.
local function sortedKeys(map: { [string]: any }): { string }
	local keys = {}
	for key in map do
		table.insert(keys, key)
	end
	table.sort(keys)
	return keys
end

local lines: { string } = {
	"--!strict",
	"-- Multiplicateurs de correction d'équilibrage (GÉNÉRÉ par tools/lune/gen_balance_tuning : ne pas éditer à la main).",
	"-- speciesMultipliers : multiplicateur de PV des espèces normales plus faibles que la référence de 10 niveaux plus bas.",
	"-- bossMultipliers : multiplicateur de dégâts des boss dont une classe au moins a un temps avant mort trop court.",
	"-- Chaque valeur est dans [1 ; 1,25] (plafond prudent), à deux décimales. Données pures, aucune logique.",
	"local BalanceTuning = {",
	"\tspeciesMultipliers = {",
}
for _, key in sortedKeys(speciesMultipliers) do
	local entry = speciesMultipliers[key]
	table.insert(
		lines,
		string.format('\t\t["%s"] = { hp = %.2f, damage = %.2f },', key, entry.hp, entry.damage)
	)
end
table.insert(lines, "\t},")
-- Table vide écrite sur une ligne : c'est la forme que stylua produit, le fichier reste donc stable.
if next(bossMultipliers) == nil then
	table.insert(lines, "\tbossMultipliers = {},")
else
	table.insert(lines, "\tbossMultipliers = {")
	for _, key in sortedKeys(bossMultipliers) do
		local entry = bossMultipliers[key]
		table.insert(
			lines,
			string.format('\t\t["%s"] = { hp = %.2f, damage = %.2f },', key, entry.hp, entry.damage)
		)
	end
	table.insert(lines, "\t},")
end
table.insert(lines, "}")
table.insert(lines, "")
table.insert(lines, "return BalanceTuning")
table.insert(lines, "")

fs.writeFile(OUTPUT, table.concat(lines, "\n"))

-- Bilan imprimé pour le rapport (avant / après).
local speciesAfter = speciesStillBelow()
print(
	string.format(
		"Espèces sous la référence : %d avant, %d après (%d multiplicateurs écrits)",
		#speciesBefore,
		speciesAfter,
		#sortedKeys(speciesMultipliers)
	)
)
for _, report in bossReports do
	print(
		string.format(
			"Boss %s (niveau %d) : pire ratio %s -> %s ; classes signalées %d/%d -> %d/%d ; dégâts x%s",
			report.id,
			report.level,
			fr(report.worstBefore, 2),
			fr(report.worstAfter, 2),
			report.flaggedBefore,
			report.classes,
			report.flaggedAfter,
			report.classes,
			fr(report.multiplier, 2)
		)
	)
end

-- Bug 2 : boss de référence (sans identifiant, donc hors de BalanceTuning) face à chaque classe.
-- Bilan seulement : ce boss n'a pas de multiplicateur, son signalement relève de BalanceSim.
for _, level in { 10, 30, 60, 100, BalanceSim.MAX_LEVEL } do
	local flagged, worst, strongest = 0, 0, ""
	for _, classId in classIds do
		local ratio = BalanceSim.evaluate(level, classId).boss.ratio
		if ratio > BalanceSim.BOSS_SAFETY_RATIO then
			flagged += 1
		end
		if ratio > worst then
			worst = ratio
			strongest = classId
		end
	end
	print(
		string.format(
			"Boss de référence niveau %d : %d/%d classes au-dessus de %d, pire %s (ratio %s)",
			level,
			flagged,
			#classIds,
			BalanceSim.BOSS_SAFETY_RATIO,
			strongest,
			fr(worst, 2)
		)
	)
end
