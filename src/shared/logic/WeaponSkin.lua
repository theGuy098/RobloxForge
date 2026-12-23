--!strict
-- Skins d'armes : couleur, matière et reflet de chaque pièce d'un modèle de ReplicatedStorage.WeaponVisuals.
-- Données : shared/data/WeaponSkins.lua (généré par tools/gen_weapon_skins.py). Chaque arme a 3 skins :
-- 1 Origine, 2 Thème du nom, 3 Animation (couleur des effets de coup et de compétence). La rareté de
-- l'objet tenu s'ajoute par-dessus (teinte, reflet, Neon) : discrète en commun, évidente en légendaire.
-- Le rôle d'une pièce (« cuir », « tranchant »...) vient de l'attribut WeaponRole, posé avant tout
-- renommage (l'arme tenue renomme ses pièces en Core et Piece), sinon du dernier segment du nom.

local WeaponSkins = require("../data/WeaponSkins")

export type Look = { r: number, g: number, b: number, material: string, reflectance: number }
export type Verdict = { ok: boolean, index: number, reason: string? }

local WeaponSkin = {}

WeaponSkin.COUNT = 3
-- Attributs posés sur le modèle tenu : skin affiché, clé du modèle et rareté (pour réappliquer sans rééquiper).
WeaponSkin.ROLE_ATTRIBUTE = "WeaponRole"
WeaponSkin.INDEX_ATTRIBUTE = "WeaponSkin"
WeaponSkin.KEY_ATTRIBUTE = "WeaponSkinKey"
WeaponSkin.RARITY_ATTRIBUTE = "WeaponSkinRarity"
-- Skins offerts à tous (l'Origine). Les autres demandent un droit : voir LoadoutService.setSkinEntitlement.
local FREE_INDEXES: { [number]: boolean } = { [1] = true }
local PERCENT = 100 -- le reflet est écrit en % dans les données

WeaponSkin.ROLES = { "tranchant", "metal", "orne", "gemme", "lueur", "cuir", "bois" }
local knownRoles: { [string]: boolean } = {}
for _, role in WeaponSkin.ROLES do
	knownRoles[role] = true
end

type Piece = { r: number, g: number, b: number, material: string, reflect: number }
type Skin = { name: string, pieces: { [string]: Piece } }
local cache: { [string]: { Skin } } = {}

local function parse(key: string): { Skin }?
	local known = cache[key]
	if known then
		return known
	end
	local raw = WeaponSkins.skins[key]
	if raw == nil then
		return nil
	end
	local list: { Skin } = {}
	for _, text in raw do
		local fields = string.split(text, ";")
		local pieces: { [string]: Piece } = {}
		for i = 2, #fields do
			local role, hex, code, reflect =
				string.match(fields[i], "^(%a+):(%x%x%x%x%x%x):(%a):(%d+)$")
			if role and hex and code and reflect then
				local value = tonumber(hex, 16) :: number
				pieces[role] = {
					r = value // 65536,
					g = (value // 256) % 256,
					b = value % 256,
					material = WeaponSkins.materials[code] or "Metal",
					reflect = tonumber(reflect) :: number,
				}
			end
		end
		table.insert(list, { name = fields[1], pieces = pieces })
	end
	cache[key] = list
	return list
end

-- Rôle d'une pièce : l'attribut WeaponRole d'abord, puis le dernier segment du nom (« EPE-04_cuir »).
function WeaponSkin.roleOf(name: string, attribute: any): string?
	if type(attribute) == "string" and knownRoles[attribute] then
		return attribute
	end
	local fromName = string.match(name, "_([^_]+)$")
	if fromName and knownRoles[fromName] then
		return fromName
	end
	return nil
end

-- Écrit l'attribut WeaponRole de chaque pièce d'après son nom d'origine ; à appeler avant de renommer.
-- Renvoie le nombre de pièces dont le rôle est connu.
function WeaponSkin.tagRoles(parts: { any }): number
	local count = 0
	for _, part in parts do
		local role = WeaponSkin.roleOf(part.Name, nil)
		if role then
			part:SetAttribute(WeaponSkin.ROLE_ATTRIBUTE, role)
			count += 1
		end
	end
	return count
end

function WeaponSkin.count(key: string): number
	local list = parse(key)
	return if list then #list else 0
end

function WeaponSkin.name(key: string, index: number): string?
	local list = parse(key)
	local skin = list and list[index]
	return if skin then skin.name else nil
end

-- Numéro de skin lu dans un attribut : entier de 1 à COUNT, sinon 1.
function WeaponSkin.indexOf(value: any): number
	if type(value) == "number" and value % 1 == 0 and value >= 1 and value <= WeaponSkin.COUNT then
		return value
	end
	return 1
end

function WeaponSkin.isFree(index: number): boolean
	return FREE_INDEXES[index] == true
end

-- Décision unique sur un skin demandé : l'arme existe, le numéro est valide, le droit est là (`owned`).
-- Un refus renvoie l'Origine (index 1) et la raison : « unknown_weapon », « bad_index » ou « locked ».
function WeaponSkin.validate(key: string?, requested: any, owned: (number) -> boolean): Verdict
	if key == nil or parse(key) == nil then
		return { ok = false, index = 1, reason = "unknown_weapon" }
	end
	if type(requested) ~= "number" or requested ~= WeaponSkin.indexOf(requested) then
		return { ok = false, index = 1, reason = "bad_index" }
	end
	if not owned(requested) then
		return { ok = false, index = 1, reason = "locked" }
	end
	return { ok = true, index = requested, reason = nil }
end

local function mix(a: number, b: number, share: number): number
	return math.floor(a + (b - a) * share + 0.5)
end

-- Le Neon de Roblox ajoute de la lumière à la couleur : une flamme orange (255, 140, 40) sort jaune pâle,
-- un orbe bleu sort blanc. On donne donc au Neon une couleur d'entrée plus sombre et plus saturée, de même
-- teinte, pour que le rendu retrouve la couleur voulue.
local NEON_VALUE = 0.6 -- luminosité d'entrée (part de la luminosité voulue)
local NEON_SATURATION = 1.3 -- saturation d'entrée (multiplicateur, plafonné à 1)
local BYTE = 255

-- Couleur (octets) à donner à une pièce Neon pour obtenir `r, g, b` à l'écran.
function WeaponSkin.neonInput(r: number, g: number, b: number): (number, number, number)
	local high = math.max(r, g, b)
	local low = math.min(r, g, b)
	if high <= 0 then
		return r, g, b
	end
	local saturation = math.min(1, (high - low) / high * NEON_SATURATION)
	local value = high / BYTE * NEON_VALUE
	-- Même teinte : on garde le rapport entre les canaux, on règle le plus fort sur `value` et le plus faible
	-- d'après la saturation.
	local top = value * BYTE
	local bottom = top * (1 - saturation)
	local span = high - low
	local function channel(c: number): number
		if span <= 0 then
			return math.floor(top + 0.5)
		end
		return math.floor(bottom + (top - bottom) * (c - low) / span + 0.5)
	end
	return channel(r), channel(g), channel(b)
end

-- Ce qu'on voit sur la pièce de rôle `role` : skin choisi, puis palier de rareté.
function WeaponSkin.look(key: string, index: number, rarity: string?, role: string): Look?
	local list = parse(key)
	local skin = list and list[index]
	local piece = skin and skin.pieces[role]
	if skin == nil or piece == nil then
		return nil
	end
	local tier = WeaponSkins.rarity[rarity or "commun"] or WeaponSkins.rarity.commun
	local share = tier.mel[role] or 0
	if role == "orne" and skin.pieces.gemme == nil and skin.pieces.lueur == nil then
		share = tier.nu -- ni gemme ni lueur : l'ornement porte seul la rareté
	end
	local tint = tier.teinte
	local material = piece.material
	if table.find(tier.neon, role) then
		material = "Neon"
	end
	local r = if share > 0 then mix(piece.r, tint[1], share) else piece.r
	local g = if share > 0 then mix(piece.g, tint[2], share) else piece.g
	local b = if share > 0 then mix(piece.b, tint[3], share) else piece.b
	if material == "Neon" then
		r, g, b = WeaponSkin.neonInput(r, g, b)
	end
	return {
		r = r,
		g = g,
		b = b,
		material = material,
		reflectance = math.max(piece.reflect, tier.reflet[role] or 0) / PERCENT,
	}
end

local materialItems: { [string]: Enum.Material }? = nil

local function materialOf(name: string): Enum.Material
	if materialItems == nil then
		local items: { [string]: Enum.Material } = {}
		for _, item in Enum.Material:GetEnumItems() do
			items[item.Name] = item
		end
		materialItems = items
	end
	return (materialItems :: { [string]: Enum.Material })[name] or Enum.Material.Metal
end

-- `key` : nom du modèle (« EPE-04 », « epees_001 »). Peint chaque pièce de `model` (modèle tenu ou aperçu) et
-- note skin, clé et rareté dessus pour pouvoir le repeindre. Renvoie true si un skin a été appliqué.
function WeaponSkin.apply(model: Instance, key: string, index: number?, rarity: string?): boolean
	local choice = index or 1
	if WeaponSkin.name(key, choice) == nil then
		return false
	end
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			local role = WeaponSkin.roleOf(part.Name, part:GetAttribute(WeaponSkin.ROLE_ATTRIBUTE))
			local look = if role then WeaponSkin.look(key, choice, rarity, role) else nil
			if look then
				part.Color = Color3.fromRGB(look.r, look.g, look.b)
				part.Material = materialOf(look.material)
				part.Reflectance = look.reflectance
			end
		end
	end
	model:SetAttribute(WeaponSkin.INDEX_ATTRIBUTE, choice)
	model:SetAttribute(WeaponSkin.KEY_ATTRIBUTE, key)
	model:SetAttribute(WeaponSkin.RARITY_ATTRIBUTE, rarity)
	return true
end

-- Repeint un modèle déjà habillé avec un autre skin, sans le reconstruire (clé et rareté lues dessus).
function WeaponSkin.repaint(model: Instance, index: number): boolean
	local key = model:GetAttribute(WeaponSkin.KEY_ATTRIBUTE)
	local rarity = model:GetAttribute(WeaponSkin.RARITY_ATTRIBUTE)
	if type(key) ~= "string" then
		return false
	end
	return WeaponSkin.apply(model, key, index, if type(rarity) == "string" then rarity else nil)
end

return WeaponSkin
