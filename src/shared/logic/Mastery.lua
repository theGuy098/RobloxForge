--!strict
-- Maîtrise de forge et de métier : niveaux 1 à 100, XP requise, bonus par niveau (qualité, économie
-- de matériaux, vitesse) et rendements décroissants pour les actions trop faciles.
-- Logique pure : aucune horloge ni hasard ici.
-- La courbe d'XP reprend exactement celle de Forge.lua (xpBase, xpExponent de EquipmentData.forge) :
-- le test tests/Mastery.spec.lua vérifie que les deux restent identiques.

local CraftingData = (require :: any)(
	if game ~= nil
		then game:GetService("ReplicatedStorage")
			:WaitForChild("Shared")
			:WaitForChild("data")
			:WaitForChild("CraftingData")
		else "../data/CraftingData"
)

export type Progress = { level: number, xp: number }

local Mastery = {}

Mastery.MAX_LEVEL = CraftingData.maxLevel
-- Au-delà de cet écart (niveau du joueur moins niveau de l'action), l'XP est divisée par 10.
Mastery.TRIVIAL_GAP = 10
Mastery.TRIVIAL_DIVISOR = 10
-- Chaque niveau de pièce (1 à 8) ajoute 10 % d'XP.
Mastery.TIER_MAX = 8
Mastery.TIER_STEP = 0.1
-- Bonus à l'échelle de 1 (niveau 1) à 100 (niveau maximum).
Mastery.QUALITY_BONUS_MAX = 0.2
Mastery.MATERIAL_SAVING_MAX = 0.25
Mastery.SPEED_GAIN_MAX = 0.4

local function clampLevel(level: number): number
	if level ~= level then
		return 1
	end
	return math.clamp(math.floor(level), 1, Mastery.MAX_LEVEL)
end

-- Avancement de 0 (niveau 1) à 1 (niveau maximum), linéaire.
local function progressOf(level: number): number
	return (clampLevel(level) - 1) / (Mastery.MAX_LEVEL - 1)
end

-- XP à gagner pour passer du niveau `level` au suivant : courbe douce, identique à la forge
-- (xpBase x (niveau + 1) ^ xpExponent). Renvoie 0 au niveau maximum.
function Mastery.xpFor(level: number): number
	if level ~= level or level >= Mastery.MAX_LEVEL then
		return 0
	end
	local current = clampLevel(level)
	return math.floor(CraftingData.xpBase * (current + 1) ^ CraftingData.xpExponent + 0.5)
end

-- XP cumulée pour atteindre `level` depuis le niveau 1.
function Mastery.totalXpFor(level: number): number
	local total = 0
	for current = 1, clampLevel(level) - 1 do
		total += Mastery.xpFor(current)
	end
	return total
end

-- XP effective d'une action de niveau `action`, réalisée par un joueur de niveau `level`, pour une
-- pièce de palier `itemTier` (1 à 8). Une action 10 niveaux ou plus sous le joueur rapporte 1/10.
-- Une valeur invalide (NaN, négative, action absente) donne 0.
function Mastery.gain(level: number, baseXp: number, action: number, itemTier: number): number
	if baseXp ~= baseXp or baseXp <= 0 or action ~= action or itemTier ~= itemTier then
		return 0
	end
	local tier = math.clamp(math.floor(itemTier), 1, Mastery.TIER_MAX)
	local tierFactor = 1 + Mastery.TIER_STEP * (tier - 1)
	local current = clampLevel(level)
	local trivialFactor = 1
	if current - action > Mastery.TRIVIAL_GAP then
		trivialFactor = 1 / Mastery.TRIVIAL_DIVISOR
	end
	return math.floor(baseXp * tierFactor * trivialFactor + 0.5)
end

-- Ajoute de l'XP à un progrès (niveau, XP dans le niveau). Renvoie (niveau, XP restante, niveaux gagnés).
-- Au niveau maximum, l'XP est ignorée (la progression s'arrête).
function Mastery.advance(level: number, xp: number, amount: number): (number, number, number)
	local current = clampLevel(level)
	local progress = if xp ~= xp or xp < 0 then 0 else xp
	if amount ~= amount or amount <= 0 or current >= Mastery.MAX_LEVEL then
		return current, if current >= Mastery.MAX_LEVEL then 0 else progress, 0
	end
	progress += amount
	local gained = 0
	while current < Mastery.MAX_LEVEL and progress >= Mastery.xpFor(current) do
		progress -= Mastery.xpFor(current)
		current += 1
		gained += 1
	end
	if current >= Mastery.MAX_LEVEL then
		progress = 0
	end
	return current, progress, gained
end

-- Bonus d'un niveau de maîtrise :
--   qualityChance : hausse de la probabilité de qualité supérieure (en points de probabilité),
--   materialSaving : part de matériaux économisée (au plus 25 %),
--   speedFactor : multiplicateur de durée de fabrication (1 = normal, 0,6 au maximum).
function Mastery.bonuses(
	level: number
): { qualityChance: number, materialSaving: number, speedFactor: number }
	local t = progressOf(level)
	return {
		qualityChance = Mastery.QUALITY_BONUS_MAX * t,
		materialSaving = Mastery.MATERIAL_SAVING_MAX * t,
		speedFactor = 1 - Mastery.SPEED_GAIN_MAX * t,
	}
end

-- Quantité de matériau réellement consommée pour une recette demandant `count` exemplaires.
-- Toujours au moins 1 si la recette en demande au moins un ; jamais plus que `count`.
function Mastery.materialCount(count: number, level: number): number
	if count ~= count or count < 1 then
		return 0
	end
	local saving = Mastery.bonuses(level).materialSaving
	return math.max(1, math.ceil(count * (1 - saving)))
end

return Mastery
