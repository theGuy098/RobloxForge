--!strict
-- Indices ressentis par la marque : chaque joueur a le sien, et seule la chaleur le guide, jamais une distance ni
-- une flèche (PD §10.1). Logique pure.

local StoryClue = {}

-- Rayons, en studs : de « tiède » à « brûlante ».
StoryClue.WARM = 220
StoryClue.HOT = 90
StoryClue.BURNING = 18

-- Variante propre à ce joueur : toujours la même pour lui, répartie également entre tous.
function StoryClue.variantOf(userId: number, count: number, salt: number?): number
	-- Mélange simple (Knuth) : deux comptes voisins ne tombent pas toujours sur la même suite.
	local mixed = (math.abs(math.floor(userId)) % 2 ^ 31) * 2654435761 % 2 ^ 32
	mixed = (math.floor(mixed / 65536) + (salt or 0)) % 65536
	return mixed % math.max(1, count) + 1
end

-- "froide", "tiede", "chaude" ou "brulante". Position inconnue : froide.
function StoryClue.heat(distance: number?): string
	if distance == nil or distance ~= distance or distance > StoryClue.WARM then
		return "froide"
	elseif distance > StoryClue.HOT then
		return "tiede"
	elseif distance > StoryClue.BURNING then
		return "chaude"
	end
	return "brulante"
end

return StoryClue
