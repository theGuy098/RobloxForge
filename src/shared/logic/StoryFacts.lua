--!strict
-- Traduit les faits de jeu (GameEvents) en faits d'histoire (StoryFlow), et retient ce que le joueur aime faire.
-- Logique pure. Un fait inconnu ou mal formé ne donne rien : ce n'est pas une erreur, l'histoire ne s'intéresse
-- pas à tout.

export type Event = {
	type: string,
	target: string?,
	also: { string }?,
	amount: number?,
	level: number?,
}

local StoryFacts = {}

local MAX_ID_LENGTH = 64

local function id(value: any): string?
	return if type(value) == "string"
			and value ~= ""
			and #value <= MAX_ID_LENGTH
		then value
		else nil
end

-- Fait de jeu -> type d'objectif, quand seule la cible (et parfois la quantité) compte.
local SIMPLE: { [string]: string } = {
	npcConversation = "talk",
	placeReached = "reach",
	resourceGathered = "gather",
	itemCrafted = "craft",
	deliveryDone = "deliver",
	escortDone = "escort",
	dungeonCleared = "dungeon",
	projectGiven = "project",
	secretFound = "clue",
}

-- Nom d'une arme sortie de la forge, quelle qu'elle soit.
StoryFacts.ANY_WEAPON = "arme"

-- Espèce d'une créature : donnée par l'appelant, sinon lue sur son camp (« monster_gelatin »).
local function speciesOf(payload: any): string?
	local species = id(payload.species)
	if species ~= nil then
		return species
	end
	local camp = id(payload.camp)
	return if camp ~= nil then string.match(camp, "^monster_([%w_]+)$") else nil
end

function StoryFacts.eventOf(name: string, payload: any): Event?
	local fields = if type(payload) == "table" then payload else {}
	if name == "monsterKilled" or name == "bossKilled" then
		local species = if name == "bossKilled" then id(fields.target) else speciesOf(fields)
		local zone = if name == "monsterKilled" then id(fields.target) else nil
		if species == nil and zone == nil then
			return nil
		end
		return { type = "kill", target = species or zone, also = if zone then { zone } else nil }
	elseif name == "weaponForged" then
		return { type = "craft", target = StoryFacts.ANY_WEAPON }
	elseif name == "levelGained" or name == "levelReached" then
		return { type = "level" }
	end
	local kind = SIMPLE[name]
	local target = id(fields.target)
	if kind == nil or target == nil then
		return nil
	end
	return { type = kind, target = target, amount = fields.amount }
end

-- Goûts du joueur, observés pendant le prologue : ils servent à lui proposer des livres qui lui ressemblent.
-- Une activité vaut d'autant plus qu'elle est rare et volontaire.
local TASTE: { [string]: { taste: string, weight: number } } = {
	monsterKilled = { taste = "combat", weight = 2 },
	bossKilled = { taste = "combat", weight = 8 },
	resourceGathered = { taste = "recolte", weight = 2 },
	itemCrafted = { taste = "atelier", weight = 5 },
	weaponForged = { taste = "atelier", weight = 6 },
	shopPurchase = { taste = "commerce", weight = 5 },
	deliveryDone = { taste = "commerce", weight = 5 },
	chestOpened = { taste = "chemins", weight = 5 },
	townVisited = { taste = "chemins", weight = 6 },
	secretFound = { taste = "chemins", weight = 8 },
}
StoryFacts.TASTES = { "combat", "atelier", "recolte", "commerce", "chemins" }
-- Au-delà, le compte n'apprend plus rien (et la sauvegarde reste courte).
local MAX_TASTE = 999

-- Compte codé « combat,atelier,recolte,commerce,chemins ».
local function decode(text: any): { number }
	local values: { number } = {}
	local parts = if type(text) == "string" then string.split(text, ",") else {}
	for i = 1, #StoryFacts.TASTES do
		values[i] = math.clamp(math.floor(tonumber(parts[i]) or 0), 0, MAX_TASTE)
	end
	return values
end

-- Nouveau compte après ce fait, ou nil s'il ne dit rien des goûts.
function StoryFacts.addTaste(text: any, name: string): string?
	local entry = TASTE[name]
	if entry == nil then
		return nil
	end
	local values = decode(text)
	for i, taste in StoryFacts.TASTES do
		if taste == entry.taste then
			values[i] = math.min(MAX_TASTE, values[i] + entry.weight)
		end
	end
	local parts: { string } = {}
	for i, value in values do
		parts[i] = tostring(value)
	end
	return table.concat(parts, ",")
end

-- Goût dominant ; « chemins » si rien ne ressort (on a surtout marché et regardé).
function StoryFacts.favourite(text: any): string
	local best, bestValue = "chemins", 0
	for i, value in decode(text) do
		if value > bestValue then
			best, bestValue = StoryFacts.TASTES[i], value
		end
	end
	return best
end

return StoryFacts
