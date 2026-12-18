--!strict
-- Simulation économique déterministe d'un serveur sur plusieurs jours (30 par défaut) : N joueurs
-- répartis en trois profils (occasionnel, régulier, intensif), écus gagnés (farm, quêtes) et dépensés
-- (taxes d'hôtel, réparations, boutique, réattribution de stats). Logique pure : les valeurs de jeu
-- viennent de la configuration (l'outil les lit dans shared/data) et le hasard d'un générateur à
-- graine écrit ici (LCG), jamais de math.random : le même (config, graine) donne toujours le même rapport.
--
-- Modèle. Tout ce qui n'est pas tiré des données de jeu est marqué [HYPOTHESE] dans DEFAULTS.
--   * Revenu horaire de farm H(n) = baseHourlyIncome × (1 + n / incomePivotLevel)  (ProgressionData).
--   * Une heure de jeu vaut 60 minutes de farm, qui font progresser le niveau via minutesPerLevel.
--   * Quêtes : une part questShare du revenu de farm.
--   * Marchandises : une part marketVolumeShare du revenu de farm circule entre joueurs.
--       - avec hôtel : la vente est à somme nulle entre joueurs ; seules les taxes sortent de l'économie ;
--       - sans hôtel : les marchandises partent chez les PNJ à npcResaleRatio de leur valeur, ce qui
--         crée des écus sans aucun puits de marché.
--   * Dépenses : réparations, boutique (fractions du revenu de farm) et réattribution de stats
--     (tirage par jour). Une dépense ne dépasse jamais le portefeuille : la part non payée n'est pas comptée.
--
-- Identité de conservation vérifiée par les tests : masse finale = départ + sources − puits.

export type Profile = { share: number, hoursPerDay: number, respecFactor: number }

export type Report = {
	seed: number,
	days: number,
	players: number,
	marketEnabled: boolean,
	marketTaxRate: number,
	totals: { [string]: number }, -- farm, quests, npcResale, goodsValue, taxes, repairs, shop, respec, sources, sinks
	sinkSourceRatio: number,
	supply: { number }, -- masse monétaire totale à la fin de chaque jour
	sources: { number }, -- écus créés pendant chaque jour
	sinks: { number }, -- écus détruits pendant chaque jour
	growthLast7DaysPct: number,
	wealth: { median: number, p90: number, mean: number, p90ToMedian: number },
	profiles: { [string]: { count: number, medianWallet: number, meanLevel: number } },
	meanLevel: number,
}

local EconomySim = {}

-- Générateur linéaire congruentiel (Numerical Recipes) : état sur 32 bits, produit exact en flottant.
local MODULUS = 4294967296
local MULTIPLIER = 1664525
local INCREMENT = 1013904223
local MAX_LEVELS_PER_DAY = 50

EconomySim.DEFAULTS = {
	days = 30,
	startLevel = 1,
	startingEcus = 0,
	-- [HYPOTHESE] Trois profils de joueurs. Les parts somment à 1 ; les heures par jour sont des
	-- ordres de grandeur à confronter aux journaux réels (phase 8).
	profiles = {
		casual = { share = 0.5, hoursPerDay = 0.5, respecFactor = 0.5 },
		regular = { share = 0.35, hoursPerDay = 1.5, respecFactor = 1 },
		intensive = { share = 0.15, hoursPerDay = 3.5, respecFactor = 1.5 },
	},
	noiseAmplitude = 0.3, -- [HYPOTHESE] ±30 % de variation quotidienne du temps de jeu
	questShare = 0.15, -- [HYPOTHESE] quêtes de combat, en part du revenu de farm
	marketVolumeShare = 0.3, -- [HYPOTHESE] part du revenu de farm transformée en marchandises
	npcResaleRatio = 0.1, -- [HYPOTHESE] revente aux PNJ sans hôtel, en part de la valeur
	repairShare = 0.1, -- [HYPOTHESE] réparations, en part du revenu de farm
	shopShare = 0.2, -- [HYPOTHESE] boutique et recettes, en part du revenu de farm
	respecChancePerDay = 0.01, -- [HYPOTHESE] probabilité quotidienne de réattribution, profil 1
}

-- Un entier fini compris entre min et max inclus.
local function isWhole(value: any, min: number, max: number): boolean
	return type(value) == "number"
		and value == value
		and value >= min
		and value <= max
		and math.floor(value) == value
end

local function isRate(value: any): boolean
	return type(value) == "number" and value == value and value >= 0 and value <= 1
end

local function isNonNegative(value: any): boolean
	return type(value) == "number" and value == value and value >= 0 and value < math.huge
end

local function step(state: number): number
	return (MULTIPLIER * state + INCREMENT) % MODULUS
end

-- Suite de `count` nombres dans [0 ; 1[, déterministe pour une graine donnée.
function EconomySim.uniforms(seed: number, count: number): { number }
	local values: { number } = {}
	local state = seed % MODULUS
	for index = 1, count do
		state = step(state)
		values[index] = state / MODULUS
	end
	return values
end

local function median(values: { number }): number
	local sorted = table.clone(values)
	table.sort(sorted)
	local count = #sorted
	if count == 0 then
		return 0
	end
	if count % 2 == 1 then
		return sorted[(count + 1) // 2]
	end
	return (sorted[count // 2] + sorted[count // 2 + 1]) / 2
end

-- Rang le plus proche : le 90e centile de 10 valeurs est la 9e, pas une interpolation.
local function percentile(values: { number }, fraction: number): number
	local sorted = table.clone(values)
	table.sort(sorted)
	if #sorted == 0 then
		return 0
	end
	local rank = math.max(1, math.ceil(fraction * #sorted))
	return sorted[rank]
end

local function mean(values: { number }): number
	if #values == 0 then
		return 0
	end
	local total = 0
	for _, value in values do
		total += value
	end
	return total / #values
end

-- Renvoie le nom du profil situé à la position `position` dans [0 ; 1[ (profils triés par nom).
local function profileAt(names: { string }, profiles: any, position: number): string
	local cumulative = 0
	for _, name in names do
		cumulative += profiles[name].share
		if position <= cumulative then
			return name
		end
	end
	return names[#names]
end

-- Fusionne la configuration fournie avec les valeurs par défaut. Un profil fourni remplace
-- entièrement la liste par défaut, pour ne pas mélanger deux répartitions.
local function merge(config: any): any
	local result: any = table.clone(EconomySim.DEFAULTS)
	for key, value in config do
		result[key] = value
	end
	return result
end

-- Renvoie la première raison pour laquelle la configuration est inutilisable, ou nil.
local function validate(cfg: any): string?
	if not isWhole(cfg.days, 1, 3650) then
		return "nombre de jours invalide"
	end
	if not isWhole(cfg.players, 1, 100000) then
		return "nombre de joueurs invalide"
	end
	if not isWhole(cfg.startLevel, 1, 1000) then
		return "niveau de départ invalide"
	end
	if not isNonNegative(cfg.startingEcus) then
		return "écus de départ invalides"
	end
	if
		type(cfg.baseHourlyIncome) ~= "number"
		or cfg.baseHourlyIncome <= 0
		or cfg.baseHourlyIncome == math.huge
	then
		return "revenu horaire invalide"
	end
	if type(cfg.incomePivotLevel) ~= "number" or cfg.incomePivotLevel <= 0 then
		return "niveau pivot invalide"
	end
	if not isNonNegative(cfg.respecAllHours) then
		return "coût de réattribution invalide"
	end
	if type(cfg.minutesPerLevel) ~= "function" then
		return "courbe de niveaux manquante"
	end
	local probe = cfg.minutesPerLevel(cfg.startLevel)
	if type(probe) ~= "number" or probe <= 0 then
		return "courbe de niveaux non positive au niveau de départ"
	end
	if not isRate(cfg.saleTax) or not isRate(cfg.listingFee) then
		return "taux de taxe hors de [0 ; 1]"
	end
	if type(cfg.marketEnabled) ~= "boolean" then
		return "marketEnabled doit être un booléen"
	end
	for _, key in
		{
			"marketVolumeShare",
			"questShare",
			"repairShare",
			"shopShare",
			"npcResaleRatio",
			"respecChancePerDay",
		}
	do
		if not isRate(cfg[key]) then
			return key .. " hors de [0 ; 1]"
		end
	end
	if not isRate(cfg.noiseAmplitude) then
		return "amplitude de bruit hors de [0 ; 1]"
	end

	if type(cfg.profiles) ~= "table" or next(cfg.profiles) == nil then
		return "aucun profil de joueur"
	end
	local total = 0
	for name, profile in cfg.profiles do
		if type(profile) ~= "table" or not isRate(profile.share) then
			return "part invalide pour le profil " .. tostring(name)
		end
		if
			type(profile.hoursPerDay) ~= "number"
			or profile.hoursPerDay < 0
			or profile.hoursPerDay > 24
		then
			return "heures par jour invalides pour le profil " .. tostring(name)
		end
		if not isNonNegative(profile.respecFactor) then
			return "facteur de réattribution invalide pour le profil " .. tostring(name)
		end
		total += profile.share
	end
	if math.abs(total - 1) > 1e-9 then
		return "les parts des profils doivent totaliser 1"
	end
	return nil
end

-- Simule `days` jours pour `players` joueurs. Renvoie (rapport, nil) ou (nil, raison).
function EconomySim.run(config: any, seed: number): (Report?, string?)
	if not isWhole(seed, 0, MODULUS - 1) then
		return nil, "graine invalide"
	end
	if type(config) ~= "table" then
		return nil, "configuration invalide"
	end
	local cfg = merge(config)
	local reason = validate(cfg)
	if reason ~= nil then
		return nil, reason
	end

	local names: { string } = {}
	for name in cfg.profiles do
		table.insert(names, name)
	end
	table.sort(names)

	local count = cfg.players
	local profileOf: { string } = {}
	local levels: { number } = {}
	local minutes: { number } = {}
	local wallets: { number } = {}
	for index = 1, count do
		-- Affectation sans tirage : chaque joueur occupe une position fixe dans [0 ; 1[.
		profileOf[index] = profileAt(names, cfg.profiles, (index - 0.5) / count)
		levels[index] = cfg.startLevel
		minutes[index] = 0
		wallets[index] = cfg.startingEcus
	end

	local rng = { state = seed % MODULUS }
	local function nextUnit(): number
		rng.state = step(rng.state)
		return rng.state / MODULUS
	end

	local totals: { [string]: number } = {
		farm = 0,
		quests = 0,
		npcResale = 0,
		goodsValue = 0,
		taxes = 0,
		repairs = 0,
		shop = 0,
		respec = 0,
	}
	local marketTaxRate = cfg.saleTax + cfg.listingFee

	-- Débite le portefeuille à hauteur de ce qu'il contient et comptabilise le montant réellement payé.
	local function spend(index: number, amount: number, category: string)
		if amount <= 0 then
			return
		end
		local paid = math.min(wallets[index], amount)
		wallets[index] -= paid
		totals[category] += paid
	end

	local function hourlyIncome(level: number): number
		return cfg.baseHourlyIncome * (1 + level / cfg.incomePivotLevel)
	end

	local function sourcesSoFar(): number
		return totals.farm + totals.quests + totals.npcResale
	end
	local function sinksSoFar(): number
		return totals.taxes + totals.repairs + totals.shop + totals.respec
	end

	local supply: { number } = {}
	local dailySources: { number } = {}
	local dailySinks: { number } = {}

	for _ = 1, cfg.days do
		local sourcesAtStart = sourcesSoFar()
		local sinksAtStart = sinksSoFar()

		for index = 1, count do
			local profile = cfg.profiles[profileOf[index]]
			local hours = profile.hoursPerDay * (1 + cfg.noiseAmplitude * (2 * nextUnit() - 1))
			hours = math.max(0, hours)
			local hourly = hourlyIncome(levels[index])

			local farm = hours * hourly
			local quests = farm * cfg.questShare
			wallets[index] += farm + quests
			totals.farm += farm
			totals.quests += quests

			local goodsValue = farm * cfg.marketVolumeShare
			totals.goodsValue += goodsValue
			if cfg.marketEnabled then
				spend(index, goodsValue * marketTaxRate, "taxes")
			else
				local resale = goodsValue * cfg.npcResaleRatio
				wallets[index] += resale
				totals.npcResale += resale
			end

			spend(index, farm * cfg.repairShare, "repairs")
			spend(index, farm * cfg.shopShare, "shop")

			-- Le tirage a lieu pour chaque joueur chaque jour, réattribution ou non : la suite
			-- pseudo-aléatoire reste donc alignée d'un jour à l'autre quel que soit le résultat.
			local roll = nextUnit()
			if roll < cfg.respecChancePerDay * profile.respecFactor then
				spend(index, cfg.respecAllHours * hourly, "respec")
			end

			minutes[index] += hours * 60
			local guard = 0
			while guard < MAX_LEVELS_PER_DAY do
				local need = cfg.minutesPerLevel(levels[index])
				if minutes[index] < need then
					break
				end
				minutes[index] -= need
				levels[index] += 1
				guard += 1
			end
		end

		local daySupply = 0
		for index = 1, count do
			daySupply += wallets[index]
		end
		table.insert(supply, daySupply)
		table.insert(dailySources, sourcesSoFar() - sourcesAtStart)
		table.insert(dailySinks, sinksSoFar() - sinksAtStart)
	end

	local sources = sourcesSoFar()
	local sinks = sinksSoFar()
	totals.sources = sources
	totals.sinks = sinks

	-- Croissance de la masse sur les 7 derniers jours (ou depuis le jour 1 si la simulation est plus courte).
	local windowStart = math.max(1, cfg.days - 7)
	local growth = 0
	if supply[windowStart] > 0 then
		growth = (supply[cfg.days] / supply[windowStart] - 1) * 100
	end

	local levelValues: { number } = {}
	local profileWallets: { [string]: { number } } = {}
	local profileLevels: { [string]: { number } } = {}
	for _, name in names do
		profileWallets[name] = {}
		profileLevels[name] = {}
	end
	for index = 1, count do
		table.insert(levelValues, levels[index])
		table.insert(profileWallets[profileOf[index]], wallets[index])
		table.insert(profileLevels[profileOf[index]], levels[index])
	end

	local profiles: { [string]: { count: number, medianWallet: number, meanLevel: number } } = {}
	for _, name in names do
		profiles[name] = {
			count = #profileWallets[name],
			medianWallet = median(profileWallets[name]),
			meanLevel = mean(profileLevels[name]),
		}
	end

	local medianWealth = median(wallets)
	local p90 = percentile(wallets, 0.9)

	local report: Report = {
		seed = seed,
		days = cfg.days,
		players = count,
		marketEnabled = cfg.marketEnabled,
		marketTaxRate = marketTaxRate,
		totals = totals,
		sinkSourceRatio = if sources > 0 then sinks / sources else 0,
		supply = supply,
		sources = dailySources,
		sinks = dailySinks,
		growthLast7DaysPct = growth,
		wealth = {
			median = medianWealth,
			p90 = p90,
			mean = mean(wallets),
			p90ToMedian = if medianWealth > 0 then p90 / medianWealth else 0,
		},
		profiles = profiles,
		meanLevel = mean(levelValues),
	}
	return report, nil
end

return EconomySim
