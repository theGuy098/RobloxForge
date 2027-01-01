--!strict
-- Remotes des réglages sauvés (langue, volumes, accessibilité, qualité). La forme et la taille sont bornées ici ;
-- le serveur repasse ensuite tout dans SettingsModel.deserialize (ReglagesService).

type Validator = (value: any) -> (boolean, string?)
type Definition = {
	name: string,
	kind: string,
	args: { Validator },
	rate: { capacity: number, refill: number },
}

-- Bornes d'une enveloppe : bien au-dessus des 5 options et 6 volumes actuels, loin d'un envoi abusif.
local MAX_ENTRIES = 16
local MAX_TEXT = 32

local function isShortText(value: any): boolean
	return type(value) == "string" and #value <= MAX_TEXT
end

local function isPrimitive(value: any): boolean
	if type(value) == "number" then
		return value == value and math.abs(value) < math.huge
	end
	return type(value) == "boolean" or isShortText(value)
end

local function isSmallMap(value: any): boolean
	if type(value) ~= "table" then
		return false
	end
	local count = 0
	for key, entry in value :: { [any]: any } do
		count += 1
		if count > MAX_ENTRIES or not isShortText(key) or not isPrimitive(entry) then
			return false
		end
	end
	return true
end

-- Les cinq champs de SettingsModel.serialize, tous présents, et rien d'autre.
local FIELDS: { [string]: (value: any) -> boolean } = {
	version = function(value: any): boolean
		return value == 1
	end,
	accessibility = isSmallMap,
	volumes = isSmallMap,
	quality = isShortText,
	language = isShortText,
}

local function envelope(value: any): (boolean, string?)
	if type(value) ~= "table" then
		return false, "expected table"
	end
	local found = 0
	for key, entry in value :: { [any]: any } do
		local check = FIELDS[key]
		if check == nil or not check(entry) then
			return false, "bad settings"
		end
		found += 1
	end
	if found ~= 5 then
		return false, "missing field"
	end
	return true, nil
end

return function(_: any): { Definition }
	return {
		-- () -> { pret = false } (profil pas encore là) | { pret = true, saved = false }
		-- | { pret = true, saved = true, settings = <SettingsModel.serialize> }
		{
			name = "ReglagesLire",
			kind = "function",
			args = {},
			rate = { capacity = 5, refill = 0.5 },
		},
		-- (SettingsModel.serialize) : à la fermeture de l'écran et quelques secondes après un changement.
		{
			name = "ReglagesEnvoyer",
			kind = "event",
			args = { envelope },
			rate = { capacity = 5, refill = 0.5 },
		},
	}
end
