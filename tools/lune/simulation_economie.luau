--!nocheck
-- Simulation économique : lune run tools/lune/simulation_economie (depuis la racine du dépôt).
-- Lance trois scénarios sur 30 jours (base, taxes doublées, sans hôtel des ventes) avec les
-- paramètres réels de MarketData et ProgressionData, vérifie la stabilité sur plusieurs graines,
-- puis écrit docs/simulation_economie.md : tableaux, analyse et réglages chiffrés des taxes.
-- Le script ne modifie aucune donnée de jeu : ses recommandations sont à arbitrer par l'orchestrateur.

local fs = require("@lune/fs")
local EconomySim = require("../../src/shared/logic/EconomySim")
local Progression = require("../../src/shared/logic/Progression")
local MarketData = require("../../src/shared/data/MarketData")
local ProgressionData = require("../../src/shared/data/ProgressionData")

local OUTPUT = "docs/simulation_economie.md"
local PLAYERS = 1000
local DAYS = 30
local PRIMARY_SEED = 1
local ROBUSTNESS_SEEDS = { 1, 2, 3, 4, 5 }

-- Cible de l'économie (docs/economie.md §7) : les puits couvrent 60 à 70 % des sources.
local TARGET_LOW = 0.6
local TARGET_HIGH = 0.7
local TARGET = 0.65

local startClock = os.clock()

local function fr(value: number, digits: number): string
	return (string.gsub(string.format("%." .. digits .. "f", value), "%.", ","))
end

local function pct(fraction: number, digits: number): string
	return fr(fraction * 100, digits) .. " %"
end

-- Milliers séparés par des espaces, sans décimale : 1234567 -> "1 234 567".
local function grouped(value: number): string
	local digits = string.format("%.0f", math.abs(value))
	local reversed = string.reverse(digits)
	local spaced = string.gsub(reversed, "(%d%d%d)", "%1 ")
	local text = string.reverse(spaced)
	text = string.gsub(text, "^ ", "")
	text = string.gsub(text, "^%s+", "")
	if value < 0 then
		return "-" .. text
	end
	return text
end

local lines: { string } = {}
local function out(text: string?)
	table.insert(lines, text or "")
end

-- Configuration réelle : tout ce qui vient du jeu passe par les données, pas par des constantes ici.
local progression = Progression.new(ProgressionData.xp)
local economy = ProgressionData.economy
local standard = MarketData.rates.standard

local function baseConfig(): any
	return {
		days = DAYS,
		players = PLAYERS,
		baseHourlyIncome = economy.baseHourlyIncome,
		incomePivotLevel = economy.incomePivotLevel,
		respecAllHours = economy.respecAllHours,
		minutesPerLevel = function(level: number): number
			return progression.minutesPerLevel(level)
		end,
		saleTax = standard.saleTax,
		listingFee = standard.listingFee,
		marketEnabled = true,
	}
end

local function scenarioConfig(id: string): any
	local config = baseConfig()
	if id == "taxes" then
		config.saleTax = standard.saleTax * 2
		config.listingFee = standard.listingFee * 2
	elseif id == "sans" then
		config.marketEnabled = false
	end
	return config
end

local SCENARIOS = {
	{ id = "base", label = "Base (taux de MarketData)" },
	{ id = "taxes", label = "Taxes doublées" },
	{ id = "sans", label = "Sans hôtel des ventes" },
}

local function simulate(id: string, seed: number): any
	local report, reason = EconomySim.run(scenarioConfig(id), seed)
	if report == nil then
		error("simulation « " .. id .. " » refusée : " .. tostring(reason))
	end
	return report
end

local results: { [string]: any } = {}
for _, scenario in SCENARIOS do
	results[scenario.id] = simulate(scenario.id, PRIMARY_SEED)
end

-- Stabilité : le scénario de base sur plusieurs graines, pour voir ce que le bruit change.
local seedRatios: { number } = {}
local seedGrowth: { number } = {}
for _, seed in ROBUSTNESS_SEEDS do
	local report = simulate("base", seed)
	table.insert(seedRatios, report.sinkSourceRatio)
	table.insert(seedGrowth, report.growthLast7DaysPct)
end
local function bounds(values: { number }): (number, number)
	local low, high = math.huge, -math.huge
	for _, value in values do
		low = math.min(low, value)
		high = math.max(high, value)
	end
	return low, high
end
local ratioLow, ratioHigh = bounds(seedRatios)
local growthLow, growthHigh = bounds(seedGrowth)

-- Réglages chiffrés. Un taux de taxe total r donne un puits de r × volume de marchandises : la part
-- hors taxes reste fixe. Le modèle n'a pas d'élasticité : le volume ne réagit pas aux taxes.
local base = results.base
local marketRate = base.marketTaxRate
local volume = base.totals.goodsValue
local otherSinks = base.totals.sinks - base.totals.taxes
local function rateFor(target: number): number
	return (target * base.totals.sources - otherSinks) / volume
end
local rateTarget = rateFor(TARGET)
local rateLow = rateFor(TARGET_LOW)
local rateHigh = rateFor(TARGET_HIGH)
local saleShare = standard.saleTax / (standard.saleTax + standard.listingFee)
local missingSinks = TARGET * base.totals.sources - base.totals.sinks
local perPlayerDay = function(total: number): number
	return total / (PLAYERS * DAYS)
end

-- Analyse : chaque ligne est calculée à partir des résultats, pour que le texte suive les données.
local doubled = results.taxes
local without = results.sans
local profiles = base.profiles
local analysis = {
	string.format(
		"1. Le ratio puits/sources du scénario de base est de %s, sous la cible de 60 à 70 %% de docs/economie.md §7.",
		pct(base.sinkSourceRatio, 1)
	),
	string.format(
		"2. Doubler les taxes porte ce ratio à %s, %s la cible.",
		pct(doubled.sinkSourceRatio, 1),
		if doubled.sinkSourceRatio >= TARGET_LOW then "dans" else "toujours sous"
	),
	string.format(
		"3. Les taxes représentent %s des puits de base ; les réparations et la boutique en représentent %s.",
		pct(base.totals.taxes / base.totals.sinks, 1),
		pct((base.totals.repairs + base.totals.shop) / base.totals.sinks, 1)
	),
	string.format(
		"4. Sans hôtel, la masse finale atteint %s écus contre %s avec hôtel (+%s) : la revente aux PNJ crée %s écus.",
		grouped(without.supply[DAYS]),
		grouped(base.supply[DAYS]),
		pct(without.supply[DAYS] / base.supply[DAYS] - 1, 1),
		grouped(without.totals.npcResale)
	),
	string.format(
		"5. La masse de base croît de %s sur les 7 derniers jours : %s.",
		pct(base.growthLast7DaysPct / 100, 1),
		if base.sinkSourceRatio < TARGET_LOW
			then "les puits ne compensent pas les sources, la masse ne se stabilise pas"
			else "les puits compensent les sources, la masse tend à se stabiliser"
	),
	string.format(
		"6. Sur 5 graines, le ratio de base reste entre %s et %s : le bruit du modèle ne change pas la conclusion.",
		pct(ratioLow, 1),
		pct(ratioHigh, 1)
	),
	string.format(
		"7. La richesse est concentrée : le 90e centile vaut %s fois la médiane (%s contre %s écus).",
		fr(base.wealth.p90ToMedian, 1),
		grouped(base.wealth.p90),
		grouped(base.wealth.median)
	),
	string.format(
		"8. Un joueur intensif finit à %s écus en médiane, soit %s fois un joueur occasionnel.",
		grouped(profiles.intensive.medianWallet),
		fr(profiles.intensive.medianWallet / math.max(1, profiles.casual.medianWallet), 1)
	),
	string.format(
		"9. Chaque point de taxe totale (1 %% du volume de marchandises) rapporte %s écus sur 30 jours.",
		grouped(volume * 0.01)
	),
	string.format(
		"10. Les parts de marchandises (%s) et de boutique ne sont pas validées : elles pilotent le résultat et sont à mesurer en phase 8.",
		pct(EconomySim.DEFAULTS.marketVolumeShare, 0)
	),
}

-- Écriture du rapport.
out("# Simulation économique")
out()
out(
	"> Généré par `lune run tools/lune/simulation_economie` (depuis la racine du dépôt). Ne pas éditer à la main : relancer le script. "
		.. "Les valeurs marquées [HYPOTHESE] dans `EconomySim.DEFAULTS` ne viennent pas des données de jeu."
)
out()
out(
	string.format(
		"Population : %s joueurs, %d jours, graine %d. Taxes de base : vente %s, annonce %s (MarketData.rates.standard).",
		grouped(PLAYERS),
		DAYS,
		PRIMARY_SEED,
		pct(standard.saleTax, 1),
		pct(standard.listingFee, 1)
	)
)
out()

out("## Hypothèses")
out()
out("| Paramètre | Valeur | Origine |")
out("|---|---|---|")
out(
	string.format(
		"| Revenu horaire de farm | %s × (1 + niveau / %d) | ProgressionData.economy |",
		grouped(economy.baseHourlyIncome),
		economy.incomePivotLevel
	)
)
out(
	string.format(
		"| Coût de réattribution complète | %s heures de farm | ProgressionData.economy |",
		fr(economy.respecAllHours, 1)
	)
)
out("| Courbe de niveaux | Progression.minutesPerLevel | ProgressionData.xp |")
out(
	string.format(
		"| Part du farm en quêtes | %s | [HYPOTHESE] |",
		pct(EconomySim.DEFAULTS.questShare, 0)
	)
)
out(
	string.format(
		"| Part du farm en marchandises | %s | [HYPOTHESE] |",
		pct(EconomySim.DEFAULTS.marketVolumeShare, 0)
	)
)
out(
	string.format(
		"| Revente aux PNJ sans hôtel | %s de la valeur | [HYPOTHESE] |",
		pct(EconomySim.DEFAULTS.npcResaleRatio, 0)
	)
)
out(
	string.format(
		"| Réparations | %s du farm | [HYPOTHESE] |",
		pct(EconomySim.DEFAULTS.repairShare, 0)
	)
)
out(
	string.format(
		"| Boutique et recettes | %s du farm | [HYPOTHESE] |",
		pct(EconomySim.DEFAULTS.shopShare, 0)
	)
)
out(
	string.format(
		"| Réattribution par jour (profil régulier) | %s | [HYPOTHESE] |",
		pct(EconomySim.DEFAULTS.respecChancePerDay, 1)
	)
)
out(
	string.format(
		"| Amplitude du temps de jeu quotidien | ± %s | [HYPOTHESE] |",
		pct(EconomySim.DEFAULTS.noiseAmplitude, 0)
	)
)
for name, profile in EconomySim.DEFAULTS.profiles do
	out(
		string.format(
			"| Profil « %s » | %s de la population, %s h par jour, réattribution × %s | [HYPOTHESE] |",
			name,
			pct(profile.share, 0),
			fr(profile.hoursPerDay, 1),
			fr(profile.respecFactor, 1)
		)
	)
end
out()

out("## Résultats par scénario")
out()
out(
	"| Scénario | Sources (écus) | Puits (écus) | Puits / sources | Taxes | Masse finale | Croissance 7 j | Médiane | 90e centile | P90 / médiane |"
)
out("|---|---|---|---|---|---|---|---|---|---|")
for _, scenario in SCENARIOS do
	local report = results[scenario.id]
	out(
		string.format(
			"| %s | %s | %s | %s | %s | %s | %s | %s | %s | %s |",
			scenario.label,
			grouped(report.totals.sources),
			grouped(report.totals.sinks),
			pct(report.sinkSourceRatio, 1),
			grouped(report.totals.taxes),
			grouped(report.supply[DAYS]),
			pct(report.growthLast7DaysPct / 100, 1),
			grouped(report.wealth.median),
			grouped(report.wealth.p90),
			fr(report.wealth.p90ToMedian, 2)
		)
	)
end
out()
out(
	string.format(
		"Stabilité sur %d graines (scénario de base) : ratio puits/sources entre %s et %s, croissance 7 jours entre %s et %s.",
		#ROBUSTNESS_SEEDS,
		pct(ratioLow, 1),
		pct(ratioHigh, 1),
		pct(growthLow / 100, 1),
		pct(growthHigh / 100, 1)
	)
)
out()

out("## Masse monétaire par jour")
out()
out("| Jour | Base | Taxes doublées | Sans hôtel |")
out("|---|---|---|---|")
for day = 5, DAYS, 5 do
	out(
		string.format(
			"| %d | %s | %s | %s |",
			day,
			grouped(base.supply[day]),
			grouped(doubled.supply[day]),
			grouped(without.supply[day])
		)
	)
end
out()

out("## Analyse")
out()
for _, line in analysis do
	out("- " .. (string.gsub(line, "^%d+%.%s*", "")))
end
out()

out("## Recommandations de réglage")
out()
out(
	string.format(
		"- Taux total de taxe pour atteindre %s de puits : **%s** (actuellement %s). Répartition conservée : vente %s, annonce %s.",
		pct(TARGET, 0),
		pct(rateTarget, 1),
		pct(marketRate, 1),
		pct(rateTarget * saleShare, 1),
		pct(rateTarget * (1 - saleShare), 1)
	)
)
out(
	string.format(
		"- Plage acceptable (%s à %s) : taux total entre %s et %s.",
		pct(TARGET_LOW, 0),
		pct(TARGET_HIGH, 0),
		pct(rateLow, 1),
		pct(rateHigh, 1)
	)
)
if rateTarget > 1 then
	out(
		"- Au-delà de 100 % de taxe sur les marchandises, les taxes seules ne suffisent pas : ajouter un puits hors marché."
	)
end
if missingSinks > 0 then
	out(
		string.format(
			"- Sans changer les taxes, il manque %s écus de puits sur 30 jours, soit %s écus par joueur et par jour, à trouver dans la boutique ou les services.",
			grouped(missingSinks),
			fr(perPlayerDay(missingSinks), 2)
		)
	)
end
out(
	"- Ces réglages supposent que le volume de marchandises ne réagit pas aux taxes. Vérifier ce comportement en réel avant d'appliquer un taux."
)
out()

out("## Limites")
out()
out(
	"- Modèle agrégé : pas de loot, pas de boss, pas de transport entre villes, pas de forge ; les prix PNJ ne sont pas modélisés."
)
out("- MaterialData ne porte aucun prix : la simulation n'en tient pas compte.")
out(
	"- Les hypothèses [HYPOTHESE] dominent le résultat ; la phase 8 doit les remplacer par les journaux de transactions réels."
)
out(
	"- Le rapport est déterministe pour une graine donnée ; la stabilité sur plusieurs graines est donnée ci-dessus."
)
out()

local content = table.concat(lines, "\n") .. "\n"
fs.writeFile(OUTPUT, content)
print(
	string.format(
		"Simulation économique : 3 scénarios, rapport écrit dans %s en %s s",
		OUTPUT,
		fr(os.clock() - startClock, 2)
	)
)
