--!strict
-- Application des multiplicateurs de correction d'équilibrage aux statistiques d'une espèce ou d'un boss.
-- Logique pure : les multiplicateurs viennent de shared/data/BalanceTuning (généré par
-- tools/lune/gen_balance_tuning). Une espèce ou un boss absent de la table garde ses statistiques.
-- Les multiplicateurs sont bornés à [1 ; 1,25] même si la table contenait une valeur hors plage :
-- la correction ne doit jamais être plus forte que le plafond prudent décidé dans docs/equilibrage_correction.md.

local BalanceTuningData = require("../data/BalanceTuning")

export type BaseStats = {
	hp: number,
	damage: number,
}

export type Multiplier = {
	hp: number,
	damage: number,
}

export type Tuning = {
	speciesMultipliers: { [string]: Multiplier },
	bossMultipliers: { [string]: Multiplier },
}

local BalanceTuningApply = {}

-- Bornes de correction : 1 = aucune correction, 1,25 = plafond prudent (correction à la marge seulement).
BalanceTuningApply.MIN_MULTIPLIER = 1
BalanceTuningApply.MAX_MULTIPLIER = 1.25

-- Erreur explicite, réservée aux appels avec des entrées invalides (jamais aux espèces simplement absentes).
local function fail(message: string)
	error("BalanceTuningApply : " .. message, 3)
end

local function isPositiveFinite(value: any): boolean
	return type(value) == "number" and value == value and value > 0 and value ~= math.huge
end

-- Un multiplicateur absent ou illisible ne corrige rien plutôt que d'inventer une valeur.
local function boundedMultiplier(value: any): number
	if type(value) ~= "number" or value ~= value then
		return BalanceTuningApply.MIN_MULTIPLIER
	end
	return math.clamp(value, BalanceTuningApply.MIN_MULTIPLIER, BalanceTuningApply.MAX_MULTIPLIER)
end

-- Renvoie les statistiques corrigées d'une espèce ou d'un boss, sans modifier `baseStats`.
-- Les espèces (speciesMultipliers) sont cherchées d'abord, puis les boss (bossMultipliers).
-- La vie est arrondie à l'entier le plus proche, car un nombre de PV fractionnaire n'a pas de sens en jeu.
-- `tuning` permet de tester avec une autre table ; par défaut, la table générée du jeu.
function BalanceTuningApply.scaledStats(
	name: string,
	baseStats: BaseStats,
	tuning: Tuning?
): BaseStats
	if type(name) ~= "string" or name == "" then
		fail("le nom de l'espèce doit être une chaîne non vide (reçu " .. tostring(name) .. ")")
	end
	if type(baseStats) ~= "table" then
		fail("les statistiques de base doivent être une table")
	end
	if not isPositiveFinite(baseStats.hp) then
		fail("les PV de base doivent être un nombre fini et strictement positif")
	end
	if not isPositiveFinite(baseStats.damage) then
		fail("les dégâts de base doivent être un nombre fini et strictement positif")
	end

	local source: Tuning = tuning or (BalanceTuningData :: any)
	local entry = if source.speciesMultipliers[name] ~= nil
		then source.speciesMultipliers[name]
		else source.bossMultipliers[name]

	if entry == nil then
		-- Espèce absente de la table : identité, mais sans partager la table d'entrée.
		return { hp = baseStats.hp, damage = baseStats.damage }
	end

	local hpMultiplier = boundedMultiplier(entry.hp)
	local damageMultiplier = boundedMultiplier(entry.damage)
	return {
		hp = math.floor(baseStats.hp * hpMultiplier + 0.5),
		damage = baseStats.damage * damageMultiplier,
	}
end

return BalanceTuningApply
