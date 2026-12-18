--!strict
-- Application de la correction du butin (logique pure) : multiplicateur de quantité de matériaux par
-- tranche de niveau de monstre, et configuration de pitié des boss. Les valeurs viennent de
-- shared/data/LootTuning (généré par tools/lune/gen_loot_tuning). Rien ici ne modifie une donnée de butin.

local LootTuningData = require("../data/LootTuning")
local LootPity = require("./LootPity")

export type Tuning = {
	tierMultipliers: { [number]: number },
	pity: { [string]: { soft: number, hard: number } },
}

local LootTuningApply = {}

-- Tranche = ceil(niveau / 25), comme LootService.monsterDrop : les niveaux 1 à 25 sont la tranche 1.
LootTuningApply.TIER_SIZE = 25
LootTuningApply.MIN_TIER = 1
LootTuningApply.MAX_TIER = 8
-- Bornes de la correction : 1 = aucune correction ; 15 = plafond explicite. Il est relevé de 4 à 15 car
-- les tranches 150+ n'ont plus que le canal essence (voir docs/butin_correction.md) : au-delà de 15, la
-- correction fabriquerait trop de butin pour l'économie. Aucune valeur infinie n'est possible.
LootTuningApply.MIN_MULTIPLIER = 1
LootTuningApply.MAX_MULTIPLIER = 15

-- Erreur explicite, réservée aux entrées invalides (jamais à une tranche simplement absente de la table).
local function fail(message: string)
	error("LootTuningApply : " .. message, 3)
end

local function isFiniteNumber(value: any): boolean
	return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

-- Tranche d'un niveau de monstre, bornée à [MIN_TIER ; MAX_TIER] : un niveau 0 ou négatif est traité comme 1.
function LootTuningApply.tierOf(level: number): number
	if not isFiniteNumber(level) then
		fail("niveau de monstre invalide (" .. tostring(level) .. ")")
	end
	return math.clamp(
		math.ceil(level / LootTuningApply.TIER_SIZE),
		LootTuningApply.MIN_TIER,
		LootTuningApply.MAX_TIER
	)
end

-- Multiplicateur de la tranche de `level`. Une tranche absente ou illisible ne corrige rien plutôt
-- que d'inventer une valeur. `tuning` permet de tester avec une autre table ; par défaut, la table générée.
function LootTuningApply.multiplierFor(level: number, tuning: Tuning?): number
	local source: Tuning = tuning or (LootTuningData :: any)
	local raw = source.tierMultipliers[LootTuningApply.tierOf(level)]
	if not isFiniteNumber(raw) then
		return LootTuningApply.MIN_MULTIPLIER
	end
	return math.clamp(raw, LootTuningApply.MIN_MULTIPLIER, LootTuningApply.MAX_MULTIPLIER)
end

-- Quantité d'un matériau donné par un monstre de `level` : `count` multiplié par le multiplicateur de
-- sa tranche, arrondi à l'entier le plus proche (demi vers le haut). Une quantité nulle reste nulle :
-- la correction augmente un butin existant, elle n'en crée pas depuis rien.
function LootTuningApply.scaleCount(count: number, level: number, tuning: Tuning?): number
	if not isFiniteNumber(count) or count < 0 then
		fail("quantité invalide (" .. tostring(count) .. ")")
	end
	if count == 0 then
		return 0
	end
	return math.floor(count * LootTuningApply.multiplierFor(level, tuning) + 0.5)
end

-- Configuration de pitié des raretés d'équipement, validée par LootPity avant usage : une erreur de
-- données doit se voir tout de suite, pas fausser silencieusement la garantie d'un boss.
-- Renvoie une NOUVELLE table : l'appelant ne peut pas modifier les données générées.
function LootTuningApply.pityConfig(tuning: Tuning?): { [string]: { soft: number, hard: number } }
	local source: Tuning = tuning or (LootTuningData :: any)
	local config = {}
	for rarity, spec in source.pity do
		config[rarity] = { soft = spec.soft, hard = spec.hard }
	end
	LootPity.validate(config)
	return config
end

return LootTuningApply
