--!strict
-- Pitié (logique pure) : garantie progressive contre les longues séries sans objet rare.
-- Pour chaque rareté suivie (rare, épique, légendaire), un compteur par joueur et par table de butin
-- note combien de tirages consécutifs ont donné une rareté inférieure. Passé le seuil « soft », la
-- probabilité de cette rareté monte linéairement ; au seuil « hard », le tirage suivant est garanti :
-- la rareté (ou une rareté supérieure) tombe à coup sûr. Ces fonctions ne décident de rien seules :
-- le serveur doit toujours passer par `adjust` puis `update`, sinon la garantie n'existe pas.

local LootPity = {}

export type Spec = { soft: number, hard: number }
export type Config = { [string]: Spec }
export type Counters = { [string]: number }

-- Ordre des raretés, du plus commun au plus rare : sert à comparer, trier et prendre la masse.
LootPity.ORDER = { "commun", "rare", "epique", "legendaire" }

-- Réglages par défaut. Valeurs d'exemple, RÉGLABLES : `soft` est le nombre de tirages sans objet
-- après lequel la probabilité commence à monter ; `hard` est le nombre de tirages sans objet après
-- lequel le tirage suivant est garanti. Le « 1/10 » de la note de conception est le taux de base
-- d'une table d'exemple : le poids de base vient toujours de la table elle-même, pas de cette config.
LootPity.DEFAULT_CONFIG = {
	rare = { soft = 6, hard = 20 },
	epique = { soft = 25, hard = 60 },
	legendaire = { soft = 60, hard = 150 },
} :: Config

-- Rang de chaque rareté dans ORDER (commun = 1).
local rankOf: { [string]: number } = {}
for index, rarity in LootPity.ORDER do
	rankOf[rarity] = index
end

-- Refuse une configuration incohérente : une rareté suivie doit exister (sauf « commun »), et
-- soft/hard doivent être des entiers avec 1 <= soft < hard. Une erreur tôt vaut mieux qu'une garantie fausse.
function LootPity.validate(config: Config)
	for rarity, spec in config do
		if rankOf[rarity] == nil or rarity == "commun" then
			error(`pitié : rareté suivie inconnue « {rarity} »`, 0)
		end
		if math.floor(spec.soft) ~= spec.soft or math.floor(spec.hard) ~= spec.hard then
			error(`pitié : soft et hard doivent être entiers pour « {rarity} »`, 0)
		end
		if spec.soft < 1 or spec.hard <= spec.soft then
			error(`pitié : il faut 1 <= soft < hard pour « {rarity} »`, 0)
		end
	end
end

-- Poids normalisés (somme 1) sur toutes les raretés de ORDER. Refuse les poids négatifs, non finis,
-- les raretés inconnues et une somme nulle : une table de butin invalide ne doit jamais tirer.
local function normalized(weights: { [string]: number }): { [string]: number }
	for name, _ in weights do
		if rankOf[name] == nil then
			error(`pitié : rareté inconnue dans la table « {name} »`, 0)
		end
	end
	local out: { [string]: number } = {}
	local total = 0
	for _, rarity in LootPity.ORDER do
		local weight = weights[rarity] or 0
		if weight < 0 or weight ~= weight or weight == math.huge then
			error(`pitié : poids invalide pour « {rarity} »`, 0)
		end
		out[rarity] = weight
		total += weight
	end
	if total <= 0 then
		error("pitié : la somme des poids doit être strictement positive", 0)
	end
	for _, rarity in LootPity.ORDER do
		out[rarity] /= total
	end
	return out
end

-- Compteur d'une rareté : absent, non fini ou négatif => 0 ; sinon l'entier inférieur.
local function counterOf(counters: Counters, rarity: string): number
	local value = counters[rarity]
	if value == nil or value ~= value or value < 0 then
		return 0
	end
	return math.floor(value)
end

-- Probabilité de la rareté après `misses` tirages sans elle, avec son poids de base `base`.
-- Avant `soft` : inchangée. De `soft` à `hard` : rampe linéaire qui part de `base` et atteint presque 1
-- (le premier tirage de la rampe ajoute déjà une part, la rampe ne reste donc pas plate). À `hard` : 1.
function LootPity.probabilityAt(base: number, misses: number, spec: Spec): number
	if misses >= spec.hard then
		return 1
	end
	if misses < spec.soft then
		return base
	end
	local step = (misses - spec.soft + 1) / (spec.hard - spec.soft + 1)
	return base + (1 - base) * step
end

-- Prend `amount` pour financer la hausse de `rarity` : seulement sur les raretés PLUS COMMUNES, non
-- verrouillées (déjà boostées), en commençant par les plus communes. Une rareté ne finance jamais une
-- rareté plus haute, qui serait sinon vidée au profit d'une hausse qui ne la concerne pas.
-- Renvoie ce qui n'a pas pu être pris (0 si tout a été pris).
local function take(
	result: { [string]: number },
	amount: number,
	rarity: string,
	locked: { [string]: boolean }
): number
	local remaining = amount
	for index = 1, rankOf[rarity] - 1 do
		local donor = LootPity.ORDER[index]
		if remaining <= 0 then
			break
		end
		if not locked[donor] then
			local used = math.min(result[donor], remaining)
			result[donor] -= used
			remaining -= used
		end
	end
	return remaining
end

-- Poids du tirage après pitié. `weights` : table de base (rareté -> poids, sommable). `counters` : état
-- du joueur pour cette table. Renvoie une NOUVELLE table de poids (somme 1, jamais négative).
--  - une rareté à `hard` tirages sans elle est garantie : tout le poids va aux raretés >= cette rareté ;
--  - une rareté entre `soft` et `hard` gagne de la probabilité, prise d'abord sur les raretés communes ;
--  - sinon les poids sont inchangés.
function LootPity.adjust(
	weights: { [string]: number },
	counters: Counters,
	config: Config?
): { [string]: number }
	local cfg = config or LootPity.DEFAULT_CONFIG
	LootPity.validate(cfg)
	local result = normalized(weights)
	local locked: { [string]: boolean } = {}
	local floor: string? = nil
	-- Ordre croissant : une hausse ne peut être financée que par les raretés plus communes, déjà
	-- traitées ou non ; la base de chaque rareté reste donc son poids d'origine.
	for _, rarity in LootPity.ORDER do
		local spec = cfg[rarity]
		if spec ~= nil then
			local misses = counterOf(counters, rarity)
			if misses >= spec.hard then
				floor = rarity
			elseif misses >= spec.soft then
				-- Sa valeur actuelle est encore son poids d'origine : seules les raretés plus hautes la réduiraient.
				local base = result[rarity]
				local delta = LootPity.probabilityAt(base, misses, spec) - base
				if delta > 0 then
					-- La rareté boostée est verrouillée : les hausses suivantes ne la vident pas.
					locked[rarity] = true
					local leftover = take(result, delta, rarity, locked)
					-- Si les communes ne suffisent pas, la hausse est réduite : la somme reste 1.
					result[rarity] = base + delta - leftover
				end
			end
		end
	end
	if floor ~= nil then
		local total = 0
		for _, rarity in LootPity.ORDER do
			if rankOf[rarity] < rankOf[floor] then
				result[rarity] = 0
			else
				total += result[rarity]
			end
		end
		if total > 0 then
			for _, rarity in LootPity.ORDER do
				if rankOf[rarity] >= rankOf[floor] then
					result[rarity] /= total
				end
			end
		else
			-- Ne peut arriver qu'avec des poids nuls au-dessus de la garantie : celle-ci l'emporte.
			result[floor] = 1
		end
	end
	local sum = 0
	for _, rarity in LootPity.ORDER do
		sum += result[rarity]
	end
	for _, rarity in LootPity.ORDER do
		result[rarity] /= sum
	end
	return result
end

-- Compteurs après un tirage qui a donné `resultRarity` : chaque rareté suivie repart à 0 si le tirage
-- lui est égal ou supérieur, sinon augmente d'un. Plafonné à `hard` : au-delà, la garantie est déjà active.
-- Renvoie une nouvelle table (pas de mutation).
function LootPity.update(counters: Counters, resultRarity: string, config: Config?): Counters
	local cfg = config or LootPity.DEFAULT_CONFIG
	LootPity.validate(cfg)
	local resultRank = rankOf[resultRarity]
	if resultRank == nil then
		error(`pitié : rareté tirée inconnue « {resultRarity} »`, 0)
	end
	local nextCounters: Counters = {}
	for _, rarity in LootPity.ORDER do
		local spec = cfg[rarity]
		if spec ~= nil then
			if resultRank >= rankOf[rarity] then
				nextCounters[rarity] = 0
			else
				nextCounters[rarity] = math.min(spec.hard, counterOf(counters, rarity) + 1)
			end
		end
	end
	return nextCounters
end

-- Raretés suivies par la config, dans l'ordre de ORDER : c'est l'ordre des champs de la sérialisation.
local function tracked(cfg: Config): { string }
	local list = {}
	for _, rarity in LootPity.ORDER do
		if cfg[rarity] ~= nil then
			table.insert(list, rarity)
		end
	end
	return list
end

-- Sérialisation compacte : un entier par rareté suivie, séparés par des virgules (ex. « 3,12,0 »).
-- L'ordre est fixe : ajouter une rareté à la config ajoute un champ à la fin, sans casser l'existant.
function LootPity.encode(counters: Counters, config: Config?): string
	local cfg = config or LootPity.DEFAULT_CONFIG
	local parts = {}
	for _, rarity in tracked(cfg) do
		table.insert(parts, tostring(counterOf(counters, rarity)))
	end
	return table.concat(parts, ",")
end

-- Lecture tolérante de `encode` : champ absent ou invalide => 0 ; valeur plafonnée à `hard`.
-- Une sauvegarde abîmée ne peut donc ni crasher ni bloquer la garantie plus longtemps que prévu.
function LootPity.decode(text: string, config: Config?): Counters
	local cfg = config or LootPity.DEFAULT_CONFIG
	local values: { string } = {}
	for field in string.gmatch(text .. ",", "([^,]*),") do
		table.insert(values, field)
	end
	local counters: Counters = {}
	for index, rarity in tracked(cfg) do
		local value = tonumber(values[index] or "")
		if value ~= nil and value == value and value >= 0 then
			counters[rarity] = math.min(math.floor(value), cfg[rarity].hard)
		else
			counters[rarity] = 0
		end
	end
	return counters
end

return LootPity
