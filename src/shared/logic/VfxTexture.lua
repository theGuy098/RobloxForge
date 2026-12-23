--!strict
-- Choix de la texture d'un effet (logique pure, aucune API Roblox). Une texture dessinée n'est
-- utilisée que si son identifiant est rempli ET bien formé ; sinon l'appelant garde la texture du
-- moteur qu'il utilisait déjà (le repli qu'il passe) : le rendu est alors strictement celui
-- d'avant, et aucun carré blanc n'est possible. Données : data/VfxTextures.lua.

local Data = require("../data/VfxTextures")

export type Table = { [string]: Data.Entry }

local VfxTexture = {}

-- Un identifiant valable : « rbxassetid:// » suivi de chiffres, sans autre caractère.
local ID_PATTERN = "^rbxassetid://%d+$"
local MIN_DIGITS = 5 -- un identifiant d'image Roblox a bien plus de chiffres ; en dessous : une faute de frappe
local MAX_LENGTH = 40

function VfxTexture.isValidId(id: any): boolean
	if type(id) ~= "string" or #id > MAX_LENGTH or string.match(id, ID_PATTERN) == nil then
		return false
	end
	return #id - #"rbxassetid://" >= MIN_DIGITS
end

-- Texture dessinée d'une entrée, ou nil si absente / vide / mal formée.
function VfxTexture.custom(key: string?, entries: Table?): string?
	local list = entries or Data.entries
	local entry = if key ~= nil then list[key] else nil
	if entry ~= nil and VfxTexture.isValidId(entry.id) then
		return entry.id
	end
	return nil
end

-- La texture à poser : l'identifiant rempli de `key`, sinon `fallback` tel quel.
function VfxTexture.resolve(key: string?, fallback: string, entries: Table?): string
	return VfxTexture.custom(key, entries) or fallback
end

-- Clé de texture d'un emplacement (`uses[site][slot]`), ou nil.
function VfxTexture.keyFor(site: string, slot: string): string?
	local group = (Data.uses :: any)[site]
	local key = if type(group) == "table" then group[slot] else nil
	return if type(key) == "string" then key else nil
end

-- Raccourci du code de rendu : texture d'un emplacement avec repli.
function VfxTexture.forSlot(site: string, slot: string, fallback: string, entries: Table?): string
	return VfxTexture.resolve(VfxTexture.keyFor(site, slot), fallback, entries)
end

-- Vrai si l'emplacement a une texture dessinée prête (utile aux effets qui n'existent qu'avec elle).
function VfxTexture.hasCustom(site: string, slot: string, entries: Table?): boolean
	return VfxTexture.custom(VfxTexture.keyFor(site, slot), entries) ~= nil
end

-- Côté de la grille d'une planche animée posée à cet emplacement (nil : texture fixe ou repli).
function VfxTexture.flipbookGrid(site: string, slot: string, entries: Table?): number?
	local key = VfxTexture.keyFor(site, slot)
	local list = entries or Data.entries
	local entry = if key ~= nil then list[key] else nil
	if entry ~= nil and entry.flipbook and VfxTexture.custom(key, entries) ~= nil then
		return entry.grid or Data.FLIPBOOK_GRID
	end
	return nil
end

-- Éclair de la liste `bolt`, choisi par un nombre aléatoire (0 à 1) fourni par l'appelant.
function VfxTexture.boltTexture(random: number, entries: Table?): string?
	local list = (Data.uses :: any).bolt :: { string }
	local ready = {}
	for _, key in list do
		local id = VfxTexture.custom(key, entries)
		if id ~= nil then
			table.insert(ready, id)
		end
	end
	if #ready == 0 then
		return nil
	end
	local index = math.clamp(math.floor(random * #ready) + 1, 1, #ready)
	return ready[index]
end

return VfxTexture
