--!strict
-- Indice de puissance caché et affectation d'un joueur à un serveur de sa catégorie (Cercle).
-- Logique pure : la configuration est injectée (voir shared/data/ServerConfig.lua).

export type Category = { id: string, minIndex: number }

export type Config = {
	categories: { Category },
	hysteresis: number,
	serverSize: number,
	weightLevel: number,
	weightEquipment: number,
	weightQuest: number,
	levelScoreScale: number,
	questGain: number,
	questLoss: number,
}

export type Listing = { jobId: string, category: string, players: number }

export type Decision = { action: "stay" | "join" | "create", jobId: string? }

local ServerAssignment = {}

local function clamp(value: number, min: number, max: number): number
	return math.max(min, math.min(max, value))
end

-- Score de niveau entre 0 et 100, croissant et sans plafond atteint (saturation douce).
function ServerAssignment.levelScore(config: Config, level: number): number
	return 100 * (1 - math.exp(-math.max(0, level) / config.levelScoreScale))
end

-- Score de quêtes : monte avec les réussites difficiles, baisse légèrement avec les échecs.
-- difficulty est dans [0, 1].
function ServerAssignment.updateQuestScore(
	config: Config,
	questScore: number,
	difficulty: number,
	success: boolean
): number
	local d = clamp(difficulty, 0, 1)
	local delta = if success then config.questGain * d else -config.questLoss * d
	return clamp(questScore + delta, 0, 100)
end

-- Score d'équipement entre 0 et 100 : somme des rangs de rareté des objets équipés (commun = 1),
-- rapportée au maximum possible (`slotCount` emplacements, tous de la rareté la plus haute).
-- Un emplacement vide ou une rareté inconnue vaut 0. `rarityOrder` va de la plus basse à la plus haute.
function ServerAssignment.equipmentScore(
	rarityOrder: { string },
	equippedRarities: { string },
	slotCount: number
): number
	if slotCount <= 0 or #rarityOrder == 0 then
		return 0
	end
	local total = 0
	for _, rarity in equippedRarities do
		total += table.find(rarityOrder, rarity) or 0
	end
	return clamp(math.floor(100 * total / (slotCount * #rarityOrder) + 0.5), 0, 100)
end

-- Indice de puissance entre 0 et 100 (valeur cachée, jamais affichée).
function ServerAssignment.powerIndex(
	config: Config,
	level: number,
	equipmentScore: number,
	questScore: number
): number
	local total = config.weightLevel * ServerAssignment.levelScore(config, level)
		+ config.weightEquipment * clamp(equipmentScore, 0, 100)
		+ config.weightQuest * clamp(questScore, 0, 100)
	return clamp(total, 0, 100)
end

local function indexOfCategory(config: Config, id: string): number?
	for i, category in config.categories do
		if category.id == id then
			return i
		end
	end
	return nil
end

-- Catégorie correspondant à un indice, avec hystérésis pour éviter les aller-retours :
-- on monte dès que le seuil est franchi, on ne redescend que si l'indice passe
-- sous le seuil de la catégorie actuelle moins la marge.
function ServerAssignment.categoryFor(config: Config, index: number, current: string?): string
	local target = config.categories[1].id
	for _, category in config.categories do
		if index >= category.minIndex then
			target = category.id
		end
	end
	if current == nil then
		return target
	end
	local currentRank = indexOfCategory(config, current)
	local targetRank = indexOfCategory(config, target)
	if currentRank == nil or targetRank == nil then
		return target
	end
	if targetRank > currentRank then
		return target
	end
	if
		targetRank < currentRank
		and index >= config.categories[currentRank].minIndex - config.hysteresis
	then
		return current
	end
	return target
end

-- Décide où doit jouer un joueur de catégorie `playerCategory`.
-- `serverCategory` est nil tant qu'aucun joueur n'a défini la catégorie du serveur.
function ServerAssignment.decide(
	config: Config,
	playerCategory: string,
	serverCategory: string?,
	listings: { Listing }
): Decision
	if serverCategory == nil or serverCategory == playerCategory then
		return { action = "stay", jobId = nil }
	end
	local best: Listing? = nil
	for _, listing in listings do
		if listing.category == playerCategory and listing.players < config.serverSize then
			-- On remplit d'abord les serveurs les plus peuplés pour éviter les serveurs vides.
			if best == nil or listing.players > best.players then
				best = listing
			end
		end
	end
	if best ~= nil then
		return { action = "join", jobId = best.jobId }
	end
	return { action = "create", jobId = nil }
end

return ServerAssignment
