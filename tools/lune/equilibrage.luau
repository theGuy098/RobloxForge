--!nocheck
-- Simulation d'équilibrage du combat : lune run tools/lune/equilibrage (depuis la racine du dépôt).
-- Évalue des niveaux jalons × toutes les classes contre un monstre normal et contre chaque boss réel,
-- puis écrit docs/equilibrage.md : tableaux, anomalies triées par gravité, recommandations chiffrées.
-- Le script ne modifie aucune donnée de jeu : ses recommandations sont à arbitrer par l'orchestrateur.

local fs = require("@lune/fs")
local BalanceSim = require("../../src/shared/logic/BalanceSim")
local Bestiary = require("../../src/shared/data/Bestiary")

local OUTPUT = "docs/equilibrage.md"
local REFERENCE_CLASS = "epeiste" -- classe standard : Force et une arme de départ
local WEAPON = "epe_10" -- arme commune de niveau 10 : le plus bas niveau qu'un forgeron peut produire
-- Cible des recommandations de boss : 10 % sous le seuil, pour garder une marge.
local TARGET_BOSS_RATIO = BalanceSim.BOSS_SAFETY_RATIO * 0.9
local MILESTONES = { 1, 5, 10, 20, 30, 40, 60, 80, 100, 120, 140, 160, 180, BalanceSim.MAX_LEVEL }
local SEVERITY_RANK = { grave = 1, moyenne = 2, faible = 3 }
local TOP_SPECIES = 12

local function fr(value: number, digits: number): string
	return (string.gsub(string.format("%." .. digits .. "f", value), "%.", ","))
end

local function pct(fraction: number, digits: number): string
	return fr(fraction * 100, digits) .. " %"
end

local function sorted(list: { number }): { number }
	local copy = table.clone(list)
	table.sort(copy)
	return copy
end

local function median(list: { number }): number
	local copy = sorted(list)
	return copy[math.ceil(#copy / 2)]
end

local function range(list: { number }, digits: number): string
	local copy = sorted(list)
	return fr(copy[1], digits) .. " – " .. fr(copy[#copy], digits)
end

local function countAbove(list: { number }, threshold: number): number
	local count = 0
	for _, value in list do
		if value > threshold then
			count += 1
		end
	end
	return count
end

local classes = BalanceSim.classIds()
local lines: { string } = {}
local function out(text: string?)
	table.insert(lines, text or "")
end

local startClock = os.clock()

-- 1. Grille niveaux jalons × classes : monstre normal de référence.
local normalByLevel = {}
local normalAnomalies = {}
for _, level in MILESTONES do
	local entry = { ttk = {}, die = {}, hp = 0, bossRatio = {} }
	for _, classId in classes do
		local evaluation = BalanceSim.evaluate(level, classId)
		table.insert(entry.ttk, evaluation.normal.ttk.realistic)
		table.insert(entry.die, evaluation.normal.timeToDie)
		table.insert(entry.bossRatio, evaluation.boss.ratio)
		entry.hp = evaluation.normal.monster.hp
		if evaluation.normal.ttk.realistic > BalanceSim.MAX_TTK then
			table.insert(normalAnomalies, {
				severity = "grave",
				subject = classId .. " niveau " .. level,
				message = string.format(
					"monstre normal tué en %s s (> %d s)",
					fr(evaluation.normal.ttk.realistic, 1),
					BalanceSim.MAX_TTK
				),
				level = level,
				ratio = evaluation.normal.ttk.realistic,
			})
		elseif evaluation.normal.ttk.realistic < BalanceSim.MIN_TTK then
			table.insert(normalAnomalies, {
				severity = "moyenne",
				subject = classId .. " niveau " .. level,
				message = string.format(
					"monstre normal tué en %s s (< %d s)",
					fr(evaluation.normal.ttk.realistic, 1),
					BalanceSim.MIN_TTK
				),
				level = level,
				ratio = evaluation.normal.ttk.realistic,
			})
		end
	end
	normalByLevel[level] = entry
end

-- 2. Boss réels : chaque boss au niveau de sa zone, face à toutes les classes.
local bossReports = {}
local bossAnomalies = {}
for _, zone in Bestiary.zones do
	for _, boss in zone.bosses do
		local level = zone.maxLevel + Bestiary.bossLevelOffset
		local ratios, ttks, dies = {}, {}, {}
		local worstClass, worstRatio = classes[1], -math.huge
		local hp = 0
		for _, classId in classes do
			local evaluation =
				BalanceSim.evaluate(level, classId, { bossId = boss.id, bossLevel = level })
			table.insert(ratios, evaluation.boss.ratio)
			table.insert(ttks, evaluation.boss.ttk.realistic)
			table.insert(dies, evaluation.boss.timeToDie)
			hp = evaluation.boss.monster.hp
			if evaluation.boss.ratio > worstRatio then
				worstRatio = evaluation.boss.ratio
				worstClass = classId
			end
		end
		local report = {
			zone = zone.name,
			id = boss.id,
			name = boss.name,
			level = level,
			hp = hp,
			ratios = ratios,
			ttks = ttks,
			dies = dies,
			worstClass = worstClass,
			worstRatio = worstRatio,
			flagged = countAbove(ratios, BalanceSim.BOSS_SAFETY_RATIO),
		}
		table.insert(bossReports, report)
		if report.flagged > 0 then
			-- Recommandation pour la classe médiane : vie réduite pour que le rapport tombe à la cible.
			local medianTtk = median(ttks)
			local medianDie = median(dies)
			local keep = medianDie / (TARGET_BOSS_RATIO * medianTtk)
			table.insert(bossAnomalies, {
				severity = "grave",
				subject = boss.id,
				message = string.format(
					"boss non dangereux pour %d classe(s) sur %d (pire : %s, rapport %s) ; vie à réduire de %s pour la classe médiane",
					report.flagged,
					#classes,
					worstClass,
					fr(worstRatio, 2),
					pct(math.max(0, 1 - keep), 1)
				),
				level = level,
				ratio = worstRatio,
			})
		end
	end
end

-- 3. Espèces normales plus faibles que la référence de 10 niveaux plus bas.
local speciesAnomalies = BalanceSim.speciesAnomalies()
table.sort(speciesAnomalies, function(a, b)
	return a.ratio < b.ratio
end)

-- 4. Courbes qui doivent croître (toutes les classes).
local monotony = {}
for _, classId in classes do
	for _, anomaly in BalanceSim.monotonyAnomalies(classId) do
		table.insert(monotony, anomaly)
	end
end

-- 5. Arme de départ et niveau : facteur de dégâts de l'arme au niveau de chaque jalon.
local starterRows = {}
local starterFactorAt100 = 1
for _, level in MILESTONES do
	local bare = BalanceSim.playerProfile(level, REFERENCE_CLASS)
	local armed = BalanceSim.playerProfile(level, REFERENCE_CLASS, WEAPON)
	local factor = armed.damage / bare.damage
	if level == 100 then
		starterFactorAt100 = factor
	end
	table.insert(starterRows, { level = level, factor = factor, cooldown = armed.cooldown })
end

-- 6. Santé : table de conception du bestiaire (curves.health) face à la vie réellement appliquée.
local curve = Bestiary.curves.health
local healthRows = {}
for _, level in MILESTONES do
	local designed = curve.base + curve.linear * level + curve.square * level * level
	local actual = normalByLevel[level].hp
	table.insert(healthRows, { level = level, designed = designed, actual = actual })
end

local bossMinRatio, bossMaxRatio = math.huge, -math.huge
for _, report in bossReports do
	for _, ratio in report.ratios do
		bossMinRatio = math.min(bossMinRatio, ratio)
		bossMaxRatio = math.max(bossMaxRatio, ratio)
	end
end
local healthGapMax = 0
for _, row in healthRows do
	healthGapMax = math.max(healthGapMax, math.abs(row.actual / row.designed - 1))
end

-- Rédaction ----------------------------------------------------------------

local classTotals = #classes
local anomalies = {}
for _, list in { normalAnomalies, bossAnomalies, speciesAnomalies, monotony } do
	for _, anomaly in list do
		table.insert(anomalies, anomaly)
	end
end
table.sort(anomalies, function(a, b)
	if SEVERITY_RANK[a.severity] ~= SEVERITY_RANK[b.severity] then
		return SEVERITY_RANK[a.severity] < SEVERITY_RANK[b.severity]
	end
	return a.subject < b.subject
end)

local count = { grave = 0, moyenne = 0, faible = 0 }
for _, anomaly in anomalies do
	count[anomaly.severity] = (count[anomaly.severity] or 0) + 1
end

local referenceEntry = normalByLevel[100]

out("# Équilibrage du combat : simulation")
out()
out(
	"Généré par `lune run tools/lune/equilibrage` (depuis la racine du dépôt). Ne pas éditer à la main : relancer le script."
)
out()
out(
	"Logique : `src/shared/logic/BalanceSim.lua`. Aucune donnée de jeu n'est modifiée ; les recommandations restent à arbitrer."
)
out()
out("## Méthode et hypothèses")
out()
out(
	"- Joueur : répartition équilibrée des points (comme `ProgressionService.referenceDamage`), bonus de classe sur Force, avancements inclus ; sans compétences actives, sans destinée, sans soins."
)
out(
	"- Dégâts d'un coup = Force effective × (1 + bonus de classe) × facteur d'arme ; cadence = `CombatConfig.attackCooldown` sans arme, `autoAttack[catégorie].cooldown` avec arme. Coups critiques inclus en moyenne."
)
out(
	"- PV du monstre = `referenceDamage(niveau) × killSecondsTarget / attackCooldown × facteur d'espèce` (comme `WorldService`). Boss : facteur du bestiaire."
)
out("- PV du joueur = `referenceDamage(niveau) × playerHealthInHits`.")
out(
	"- TTK idéal = PV monstre / dps joueur (100 % de réussite). TTK réaliste = TTK idéal / "
		.. fr(BalanceSim.EFFICIENCY, 1)
		.. " (efficacité réaliste)."
)
out(
	"- Temps avant mort : une attaque de référence = dégâts du monstre (`MonsterAI.damageFraction`) × "
		.. fr(BalanceSim.ATTACK_DAMAGE_MULT, 2)
		.. " (M1 de `monstres/equilibrage.lua`), une attaque toutes les "
		.. fr(BalanceSim.ATTACK_INTERVAL, 1)
		.. " s, sans esquive ni garde. Borne basse, hypothèse à valider."
)
out(
	"- Boss « dangereux » : temps avant mort ≤ "
		.. BalanceSim.BOSS_SAFETY_RATIO
		.. " × TTK réaliste. Monstre normal : TTK réaliste entre "
		.. BalanceSim.MIN_TTK
		.. " s et "
		.. BalanceSim.MAX_TTK
		.. " s."
)
out(
	"- Niveaux évalués : "
		.. table.concat(MILESTONES, ", ")
		.. " (le niveau max = "
		.. BalanceSim.MAX_LEVEL
		.. ", dernier niveau des zones de chasse). Classes : "
		.. classTotals
		.. "."
)
out(
	"- Élites : le bestiaire ne définit aucun monstre élite ; seuls les monstres normaux et les boss sont évalués."
)
out()
out("## Constats")
out()
out(
	"- Anomalies : "
		.. count.grave
		.. " graves, "
		.. count.moyenne
		.. " moyennes, "
		.. count.faible
		.. " faibles."
)
out(
	"- Boss : "
		.. #bossAnomalies
		.. " boss sur "
		.. #bossReports
		.. " dépassent le seuil de sécurité pour au moins une classe."
)
out(
	"- Espèces normales plus faibles que la référence de "
		.. BalanceSim.NEIGHBOUR_LEVEL_GAP
		.. " niveaux plus bas : "
		.. #speciesAnomalies
		.. " espèces."
)
out("- Courbes non monotones : " .. #monotony .. ".")
out(
	"- Monstre normal de référence au niveau 100 : TTK réaliste "
		.. range(referenceEntry.ttk, 1)
		.. " s selon la classe."
)
out(
	"- Arme forgée de niveau 10 au niveau 100 : facteur de dégâts "
		.. fr(starterFactorAt100, 2)
		.. " (l'arme ne suit pas le niveau du joueur)."
)
out(
	"- Boss réels (niveau de zone + "
		.. Bestiary.bossLevelOffset
		.. ") : rapport temps avant mort / TTK entre "
		.. fr(bossMinRatio, 2)
		.. " et "
		.. fr(bossMaxRatio, 2)
		.. " selon la classe, seuil "
		.. BalanceSim.BOSS_SAFETY_RATIO
		.. "."
)
out()

out("## Tableau A : joueur de référence (" .. REFERENCE_CLASS .. ") par niveau")
out()
out(
	"| Niveau | Points par stat | Dégâts par coup | Dps | PV joueur | PV monstre normal | XP requise | XP par monstre | Minutes par niveau |"
)
out("|---:|---:|---:|---:|---:|---:|---:|---:|---:|")
for _, level in MILESTONES do
	local player = BalanceSim.playerProfile(level, REFERENCE_CLASS)
	local progress = BalanceSim.progressionAt(level)
	out(
		string.format(
			"| %d | %d | %s | %s | %s | %s | %s | %s | %s |",
			level,
			player.points,
			fr(player.damage, 1),
			fr(player.dps, 1),
			fr(player.hp, 0),
			fr(normalByLevel[level].hp, 0),
			fr(progress.xpRequired, 0),
			fr(progress.xpPerMonster, 1),
			fr(progress.minutesPerLevel, 1)
		)
	)
end
out()

out("## Tableau B : arme forgée de niveau 10 (" .. WEAPON .. ") face à la nudité")
out()
out("| Niveau | Facteur de dégâts | Cadence avec arme (s) |")
out("|---:|---:|---:|")
for _, row in starterRows do
	out(string.format("| %d | %s | %s |", row.level, fr(row.factor, 2), fr(row.cooldown, 2)))
end
out()

out("## Tableau C : monstre normal, toutes les classes")
out()
out(
	"| Niveau | PV monstre | TTK réaliste (min – max, s) | TTK réaliste médian (s) | Temps avant mort (s) | Rapport du boss de référence (min – max) |"
)
out("|---:|---:|---:|---:|---:|---:|")
for _, level in MILESTONES do
	local entry = normalByLevel[level]
	out(
		string.format(
			"| %d | %s | %s | %s | %s | %s |",
			level,
			fr(entry.hp, 0),
			range(entry.ttk, 1),
			fr(median(entry.ttk), 1),
			fr(median(entry.die), 1),
			range(entry.bossRatio, 2)
		)
	)
end
out()

out("## Tableau D : boss réels (niveau de zone + " .. Bestiary.bossLevelOffset .. ")")
out()
out(
	"| Zone | Boss | Niveau | PV | TTK réaliste médian (s) | Temps avant mort (s) | Rapport min – max | Classes au-dessus du seuil |"
)
out("|---|---|---:|---:|---:|---:|---:|---:|")
for _, report in bossReports do
	out(
		string.format(
			"| %s | %s | %d | %s | %s | %s | %s | %d / %d |",
			report.zone,
			report.id,
			report.level,
			fr(report.hp, 0),
			fr(median(report.ttks), 1),
			fr(median(report.dies), 1),
			range(report.ratios, 2),
			report.flagged,
			#classes
		)
	)
end
out()

out("## Tableau E : santé selon le bestiaire et selon le serveur")
out()
out(
	"| Niveau | Table `curves.health` (conception) | PV appliqués (serveur, facteur 1) | Rapport serveur / conception |"
)
out("|---:|---:|---:|---:|")
for _, row in healthRows do
	out(
		string.format(
			"| %d | %s | %s | %s |",
			row.level,
			fr(row.designed, 0),
			fr(row.actual, 0),
			fr(row.actual / row.designed, 2)
		)
	)
end
out()
out(
	"La table `curves.health` ne sert à aucun calcul de combat (`Spawning.roll` produit `health`, que ni `WorldService` ni `PoiService` ne lisent). Elle reste proche des PV appliqués (écart maximal "
		.. fr(healthGapMax * 100, 1)
		.. " %), mais deux sources de vérité qui dérivent sont un risque : à supprimer ou à aligner."
)
out()

out("## Anomalies (triées par gravité)")
out()
if #anomalies == 0 then
	out("Aucune anomalie.")
else
	out("| Gravité | Sujet | Détail |")
	out("|---|---|---|")
	for _, anomaly in anomalies do
		out(string.format("| %s | %s | %s |", anomaly.severity, anomaly.subject, anomaly.message))
	end
end
out()

out("## Recommandations")
out()
out(
	"Chaque chiffre suit la formule du modèle : le TTK est proportionnel aux PV du monstre, le temps avant mort ne dépend que du monstre et du niveau."
)
out()
out("### Boss trop peu dangereux")
out()
local recommended = 0
for _, report in bossReports do
	if report.flagged > 0 then
		recommended += 1
		local medianTtk = median(report.ttks)
		local medianDie = median(report.dies)
		local keep = medianDie / (TARGET_BOSS_RATIO * medianTtk)
		out(
			string.format(
				"- **%s** (%s, niveau %d) : réduire la vie de %s (de %s à %s PV ; classe médiane, rapport %s à %s). Calcul : TTK médian %s s, temps avant mort %s s, cible %s ; nouveau TTK = %s × %s.",
				report.id,
				report.zone,
				report.level,
				pct(math.max(0, 1 - keep), 1),
				fr(report.hp, 0),
				fr(report.hp * keep, 0),
				fr(median(report.ratios), 2),
				fr(TARGET_BOSS_RATIO, 1),
				fr(medianTtk, 1),
				fr(medianDie, 1),
				fr(TARGET_BOSS_RATIO, 1),
				fr(medianTtk, 1),
				fr(keep, 3)
			)
		)
	end
end
if recommended == 0 then
	out("Aucun boss à corriger.")
end
out()
out(
	"### Espèces plus faibles que la référence de "
		.. BalanceSim.NEIGHBOUR_LEVEL_GAP
		.. " niveaux plus bas"
)
out()
if #speciesAnomalies == 0 then
	out("Aucune espèce concernée.")
else
	out(
		"Les "
			.. math.min(TOP_SPECIES, #speciesAnomalies)
			.. " plus faibles (sur "
			.. #speciesAnomalies
			.. ") ; augmenter la vie d'environ 1 / ratio - 1 pour rejoindre la référence :"
	)
	out()
	for index = 1, math.min(TOP_SPECIES, #speciesAnomalies) do
		local anomaly = speciesAnomalies[index]
		out(
			string.format(
				"- **%s** au niveau %d : ratio %s, soit une vie à augmenter de %s.",
				anomaly.subject,
				anomaly.level,
				fr(anomaly.ratio, 2),
				pct(1 / anomaly.ratio - 1, 1)
			)
		)
	end
end
out()

out("## Points fragiles et limites")
out()
out(
	"- Simulation sans Studio : les TTK réels dépendent de la latence, de la portée, des esquives et des gardes, non modélisées."
)
out(
	"- Compétences actives (SkillData) non prises en compte : leurs dégâts dépendent de l'exécution."
)
out(
	"- Armure : aucune réduction chiffrée dans les données ; le paramètre existe mais ne change pas le résultat."
)
out(
	"- Le boss de référence (vie du bestiaire, dégâts = médiane des boss réels : facteur "
		.. fr(BalanceSim.REFERENCE_BOSS_DAMAGE_FACTOR, 2)
		.. ") des tableaux A à C mesure la sensibilité du modèle ; les boss réels du tableau D ont leurs propres facteurs."
)
out(
	"- `referenceDamage` et la santé des monstres sont recopiés dans `BalanceSim` car leurs originaux sont dans des services Roblox."
)
out()

local content = table.concat(lines, "\n") .. "\n"
fs.writeFile(OUTPUT, content)
print(
	string.format(
		"Équilibrage : %d anomalies, rapport écrit dans %s en %s s",
		#anomalies,
		OUTPUT,
		fr(os.clock() - startClock, 2)
	)
)
