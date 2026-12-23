--!strict
-- Budgets de Parts visuelles par préréglage et par type de zone, et rapport des dépassements.
-- Logique pure : les contrôleurs demandent un budget avant de créer des décors, et `report`
-- explique en français ce qui dépasse quand on mesure la carte.

local QualityPresets = (require :: any)(
	if game ~= nil
		then game:GetService("ReplicatedStorage")
			:WaitForChild("Shared")
			:WaitForChild("data")
			:WaitForChild("QualityPresets")
		else "../data/QualityPresets"
)

export type Count = { name: string, used: number, budget: number }

local PerfBudget = {}

-- Part du plafond du préréglage accordée à une zone du plateau, prise isolément (les zones ne sont
-- pas chargées ensemble, donc leurs parts ne s'additionnent pas). Une zone inconnue reçoit la plus
-- petite part, pour rester prudent.
local ZONE_SHARE: { [string]: number } = {
	foret_dense = 0.4,
	foret_claire = 0.25,
	prairie = 0.2,
	champs = 0.1,
	capitale = 0.2,
}
local DEFAULT_SHARE = 0.1

local function finite(value: any): boolean
	return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

-- Préréglage inconnu : on prend le plus léger, pour ne jamais surcharger l'appareil par erreur.
local function presetOf(presetId: string): any
	local preset = QualityPresets.byId[presetId]
	return preset or QualityPresets.byId[QualityPresets.order[1]]
end

-- Nombre de Parts visuelles autorisées pour une zone, sous le préréglage donné (entier positif).
function PerfBudget.partBudget(presetId: string, zoneKind: string): number
	local share = ZONE_SHARE[zoneKind] or DEFAULT_SHARE
	return math.floor(presetOf(presetId).plateauPartCap * share)
end

-- Limite un nombre voulu au budget disponible. Les valeurs non finies ou négatives valent 0 :
-- un budget absurde ne doit jamais laisser passer une création.
function PerfBudget.clampCount(wanted: number, budget: number): number
	if not finite(wanted) or not finite(budget) then
		return 0
	end
	local allowed = math.max(0, math.floor(budget))
	return math.min(math.max(0, math.floor(wanted)), allowed)
end

-- Liste lisible des dépassements, dans l'ordre reçu. Les entrées mal formées sont ignorées.
function PerfBudget.report(counts: { Count }): { string }
	local lines: { string } = {}
	for _, entry in counts do
		if
			type(entry.name) == "string"
			and finite(entry.used)
			and finite(entry.budget)
			and entry.used > entry.budget
		then
			local excess = math.floor(entry.used - entry.budget)
			table.insert(
				lines,
				`{entry.name} : {math.floor(entry.used)} pièces pour un budget de {math.floor(
					entry.budget
				)} (+{excess})`
			)
		end
	end
	return lines
end

-- Plafonds par modèle de créature (docs/performance_mobile.md, « Budget des créatures sur téléphone »).
-- Les manifestes d'art/export (faune, monstres_v2) sont vérifiés contre ces valeurs par tests/BudgetCreatures.spec.lua.
export type CreatureLimit = {
	maxTriangles: number, -- triangles par modèle
	maxPieces: number, -- pièces (MeshParts) par modèle
	maxVisibleLow: number, -- modèles affichés en même temps sur téléphone d'entrée de gamme
	maxVisibleHigh: number, -- idem sur PC
}

PerfBudget.creatureLimits = {
	-- Moyenne mesurée par « population » : 6 594 triangles et 39 MeshParts. Le plafond laisse 25 % de marge ; au-delà de
	-- maxVisibleLow, un PNJ n'est pas assemblé (il reste en retrait sous sa forme simple, NpcOutfit).
	npc = { maxTriangles = 8300, maxPieces = 48, maxVisibleLow = 8, maxVisibleHigh = 20 },
	-- Mesure faune : 579 à 1 556 triangles, 17 à 37 pièces.
	animal = { maxTriangles = 1800, maxPieces = 40, maxVisibleLow = 12, maxVisibleHigh = 30 },
	-- Mesure monstres_v2 (hors boss) : 2 908 à 3 464 triangles, 24 à 38 pièces.
	monster = { maxTriangles = 6000, maxPieces = 64, maxVisibleLow = 6, maxVisibleHigh = 16 },
	-- Boss : mesure 3 979 à 4 582 triangles ; règle générale des modèles : moins de 10 000.
	boss = { maxTriangles = 10000, maxPieces = 64, maxVisibleLow = 1, maxVisibleHigh = 2 },
} :: { [string]: CreatureLimit }

return PerfBudget
