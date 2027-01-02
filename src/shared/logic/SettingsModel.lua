--!strict
-- Modèle des réglages du joueur : accessibilité, volumes, qualité graphique et langue. Fonctions pures,
-- sans appel Roblox : le panneau SettingsScreen lit et écrit ce modèle, puis applique les valeurs aux
-- contrôleurs existants.
--
-- Règle commune : une valeur invalide ne modifie jamais le modèle (le réglage précédent reste en place),
-- et une lecture de données brutes ramène chaque champ invalide à sa valeur par défaut.
--
-- Format sérialisé (pour la sauvegarde, plus tard) :
--   { version = 1, accessibility = {...}, volumes = {...}, quality = "auto", language = "fr" }
-- Ce format ne contient que des nombres, des booléens et des chaînes, pour rester compatible avec un DataStore.

local AccessibilityData = (require :: any)(
	if game ~= nil then script.Parent.Parent.data.AccessibilityData else "../data/AccessibilityData"
)
local Accessibility = (require :: any)(
	if game ~= nil then script.Parent.Accessibility else "./Accessibility"
)
local AudioMix = (require :: any)(if game ~= nil then script.Parent.AudioMix else "./AudioMix")
local Locale = (require :: any)(if game ~= nil then script.Parent.Locale else "./Locale")

-- Structure des réglages. Les types sont volontairement larges : les modules purs chargés par require
-- ne donnent pas de types précis dans ce projet.
export type Model = {
	accessibility: { [string]: any },
	volumes: { [string]: number },
	quality: string,
	language: string,
}

local SettingsModel = {}

-- Version du format sérialisé. Une valeur différente n'empêche pas la lecture : elle est ignorée.
SettingsModel.VERSION = 1

-- Choix de qualité proposés au joueur. « tres_bas » n'est pas proposé : il sert seulement aux appareils
-- très modestes, détectés automatiquement par QualityProfile.
SettingsModel.QUALITY_CHOICES = { "auto", "bas", "moyen", "haut" }

-- « auto » laisse QualityProfile choisir et adapter le préréglage selon les FPS.
local DEFAULT_QUALITY = "auto"

local function isQualityChoice(value: any): boolean
	return type(value) == "string" and table.find(SettingsModel.QUALITY_CHOICES, value) ~= nil
end

-- Code de langue en minuscules si la langue est prise en charge (« EN » devient « en »), sinon nil.
local function normalizeLanguage(value: any): string?
	if type(value) == "string" and Locale.isSupported(value) then
		return string.lower(value)
	end
	return nil
end

-- Valeur normalisée d'une option d'accessibilité, ou nil si l'option est inconnue ou la valeur refusée.
-- Un nombre de taille de texte est ramené à la taille autorisée la plus proche (voir Accessibility).
local function normalizeOption(option: any, value: any): any?
	if type(option) ~= "string" then
		return nil
	end
	local default = AccessibilityData.defaults[option]
	if default == nil then
		return nil
	end
	if type(default) == "boolean" then
		if type(value) == "boolean" then
			return value
		end
		return nil
	end
	if option == "colorblind" then
		if Accessibility.isMode(value) then
			return value
		end
		return nil
	end
	if option == "textScale" then
		-- NaN ne se compare pas à lui-même : il est refusé avant d'être ramené à une taille autorisée.
		if type(value) == "number" and value == value then
			return Accessibility.textScale(value)
		end
		return nil
	end
	return nil
end

-- Modèle avec toutes les valeurs par défaut.
function SettingsModel.defaults(): Model
	return SettingsModel.deserialize(nil)
end

-- Modèle à partir de données brutes (attributs, sauvegarde). Tout ce qui est invalide revient au défaut,
-- sans jamais renvoyer nil. Une table absente donne le modèle par défaut.
function SettingsModel.deserialize(raw: any): Model
	local source: { [string]: any } = if type(raw) == "table" then raw else {}
	local quality = source.quality
	return {
		accessibility = Accessibility.sanitize(source.accessibility),
		volumes = AudioMix.sanitize(source.volumes),
		quality = if isQualityChoice(quality) then quality else DEFAULT_QUALITY,
		language = normalizeLanguage(source.language) or Locale.DEFAULT,
	}
end

-- Table simple, prête à être sauvegardée. Le modèle est d'abord validé, pour que la sauvegarde ne
-- contienne jamais une valeur que deserialize refuserait.
function SettingsModel.serialize(model: Model): { [string]: any }
	local clean = SettingsModel.deserialize(model)
	return {
		version = SettingsModel.VERSION,
		accessibility = table.clone(clean.accessibility),
		volumes = table.clone(clean.volumes),
		quality = clean.quality,
		language = clean.language,
	}
end

-- Renvoie une nouvelle table avec l'option d'accessibilité changée. Option ou valeur refusée : copie
-- inchangée. `model` n'est jamais modifié.
function SettingsModel.setAccessibility(model: Model, option: any, value: any): Model
	local copy = SettingsModel.deserialize(model)
	local normalized = normalizeOption(option, value)
	if normalized ~= nil then
		(copy.accessibility :: any)[option] = normalized
	end
	return copy
end

-- Renvoie une nouvelle table avec le volume d'un groupe changé. Groupe inconnu ou valeur non numérique :
-- copie inchangée. Un nombre hors de 0 à 1 est ramené dans l'intervalle par AudioMix.
function SettingsModel.setVolume(model: Model, group: any, value: any): Model
	local copy = SettingsModel.deserialize(model)
	if AudioMix.isGroup(group) and type(value) == "number" and value == value then
		copy.volumes = AudioMix.setVolume(copy.volumes, group, value)
	end
	return copy
end

-- Renvoie une nouvelle table avec le choix de qualité changé. Choix inconnu : copie inchangée.
function SettingsModel.setQuality(model: Model, choice: any): Model
	local copy = SettingsModel.deserialize(model)
	if isQualityChoice(choice) then
		copy.quality = choice
	end
	return copy
end

-- Renvoie une nouvelle table avec la langue changée. Langue non prise en charge : copie inchangée.
function SettingsModel.setLanguage(model: Model, code: any): Model
	local copy = SettingsModel.deserialize(model)
	local normalized = normalizeLanguage(code)
	if normalized ~= nil then
		copy.language = normalized
	end
	return copy
end

-- Vrai si les deux modèles donnent les mêmes réglages.
function SettingsModel.equals(a: Model, b: Model): boolean
	local left, right = SettingsModel.deserialize(a), SettingsModel.deserialize(b)
	for _, field in { "accessibility", "volumes" } do
		for key, value in (left :: any)[field] do
			if (right :: any)[field][key] ~= value then
				return false
			end
		end
	end
	return left.quality == right.quality and left.language == right.language
end

-- Applique des réglages sauvés sans écraser ce que le joueur a changé entre-temps : un réglage resté égal à
-- `baseline` (sa valeur à l'arrivée) prend la valeur sauvée, les autres gardent celle de `current`.
function SettingsModel.merge(current: Model, baseline: Model, saved: Model): Model
	local result = SettingsModel.deserialize(current)
	local before, loaded = SettingsModel.deserialize(baseline), SettingsModel.deserialize(saved)
	for _, field in { "accessibility", "volumes" } do
		local target: any = (result :: any)[field]
		for key, value in target do
			if value == (before :: any)[field][key] then
				target[key] = (loaded :: any)[field][key]
			end
		end
	end
	if result.quality == before.quality then
		result.quality = loaded.quality
	end
	if result.language == before.language then
		result.language = loaded.language
	end
	return result
end

return SettingsModel
