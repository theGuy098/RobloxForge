--!strict
-- Équilibrage pur du panneau du destin : pour une spécialisation donnée, calcule les bonus
-- à partir des points d'activité et des pièces portées. Tout est borné : paliers à rendement
-- décroissant, plafond par branche, plafond par type de bonus. Aucun appel Roblox : les réglages
-- sont injectés par `new` (DestinyTuning en production, valeurs de test dans les specs).

local DestinyBalance = {}

export type Tier = { size: number, factor: number }

export type Specialization = {
	activity: { string },
	slots: { string },
	weights: { [string]: number },
}

export type Tuning = {
	activityTiers: { Tier },
	perEffectivePoint: number,
	trackCap: number,
	activityKind: { [string]: string },
	equipmentSlots: { [string]: { kind: string, value: number } },
	qualityMultiplier: { [string]: number },
	bonusCaps: { [string]: number },
	specializations: { [string]: Specialization },
}

-- Vrai pour un nombre fini et positif ou nul. Refuse NaN, l'infini et les valeurs non numériques.
local function isFiniteNumber(value: any): boolean
	return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

function DestinyBalance.new(tuning: Tuning)
	local self = {}

	-- Points d'activité effectifs : chaque palier rapporte moins que le précédent, et les points
	-- au-delà du dernier palier ne rapportent rien. Renvoie toujours une valeur bornée.
	function self.effectivePoints(points: number): number
		if not isFiniteNumber(points) or points <= 0 then
			return 0
		end
		local remaining = points
		local total = 0
		for _, tier in tuning.activityTiers do
			if remaining <= 0 then
				break
			end
			local used = math.min(remaining, tier.size)
			total += used * tier.factor
			remaining -= used
		end
		return total
	end

	-- Bonus d'une seule branche d'activité, plafonné par `trackCap`.
	function self.trackBonus(points: number): number
		return math.min(tuning.trackCap, self.effectivePoints(points) * tuning.perEffectivePoint)
	end

	function self.hasSpecialization(specId: string): boolean
		return tuning.specializations[specId] ~= nil
	end

	-- Identifiants des spécialisations, triés (ordre stable pour l'interface et les tests).
	function self.specializationIds(): { string }
		local ids = {}
		for id in tuning.specializations do
			table.insert(ids, id)
		end
		table.sort(ids)
		return ids
	end

	-- Vérifie une table de points : chaque valeur doit être un nombre fini, et non négatif.
	-- Renvoie nil si tout est correct, sinon la raison du refus.
	local function checkPoints(activity: { [string]: any }): string?
		for _, value in activity do
			if not isFiniteNumber(value) then
				return "invalid_input"
			end
			if value < 0 then
				return "negative_points"
			end
		end
		return nil
	end

	-- Vérifie les pièces portées : une rareté inconnue d'un emplacement connu est refusée,
	-- un emplacement inconnu est simplement ignoré (il ne compte pour aucune spécialisation).
	local function checkEquipment(equipment: { [string]: any }): string?
		for slot, quality in equipment do
			if tuning.equipmentSlots[slot] ~= nil and tuning.qualityMultiplier[quality] == nil then
				return "unknown_quality"
			end
		end
		return nil
	end

	-- Bonus d'une spécialisation. `activity` : points par branche d'activité ; `equipment` : rareté
	-- par emplacement porté (absent = rien porté). Renvoie une table {type de bonus -> valeur} bornée,
	-- ou nil et la raison du refus. Les entrées ne sont jamais modifiées.
	function self.compute(
		specId: string,
		activity: { [string]: number }?,
		equipment: { [string]: string }?
	): ({ [string]: number }?, string?)
		local spec = tuning.specializations[specId]
		if spec == nil then
			return nil, "unknown_specialization"
		end
		local points = activity or {}
		local worn = equipment or {}
		local pointsError = checkPoints(points)
		if pointsError ~= nil then
			return nil, pointsError
		end
		local equipmentError = checkEquipment(worn)
		if equipmentError ~= nil then
			return nil, equipmentError
		end

		-- Totaux bruts par type, avant pondération et plafond. Seules les branches et pièces
		-- de la spécialisation comptent : le reste est ignoré sans erreur.
		local totals: { [string]: number } = {}
		for _, trackId in spec.activity do
			local kind = tuning.activityKind[trackId]
			if kind ~= nil then
				totals[kind] = (totals[kind] or 0) + self.trackBonus(points[trackId] or 0)
			end
		end
		for _, slot in spec.slots do
			local quality = worn[slot]
			local def = tuning.equipmentSlots[slot]
			if quality ~= nil and def ~= nil then
				local multiplier = tuning.qualityMultiplier[quality]
				totals[def.kind] = (totals[def.kind] or 0) + def.value * multiplier
			end
		end

		-- Pondération de la spécialisation, puis plafond par type. Un type absent de `weights`
		-- n'est pas compté, et chaque type connu figure dans le résultat, même à zéro.
		local bonuses: { [string]: number } = {}
		for kind, cap in tuning.bonusCaps do
			local weighted = (totals[kind] or 0) * (spec.weights[kind] or 0)
			bonuses[kind] = math.min(weighted, cap)
		end
		return bonuses, nil
	end

	return self
end

return DestinyBalance
