--!strict
-- Langue de l'interface côté client. Le choix est fait une fois, au démarrage, dans cet ordre :
--   1. l'attribut « Language » du joueur (« fr » ou « en ») s'il est valide : réglage explicite ;
--   2. sinon la locale Roblox du client (LocalizationService.RobloxLocaleId), via Locale.resolve ;
--   3. sinon le français, langue de référence du jeu.
-- Le choix est appliqué à Strings (Strings.setLanguage) : tout texte lu ensuite par Strings.get
-- s'affiche dans cette langue.
--
-- Règles de cohabitation :
--   - aucune dépendance vers un autre contrôleur : ce module ne fait que lire la langue et la poser ;
--   - aucune erreur ne doit remonter : chaque lecture de service est protégée par pcall, et une
--     valeur absente ou invalide retombe sur le français ;
--   - hors Studio ou côté serveur (pas de joueur local), le module démarre quand même en français.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Locale = require(Shared.logic.Locale)
local Strings = require(Shared.data.Strings)

local LanguageController = {}

-- Nom de l'attribut joueur qui porte le réglage explicite de langue.
local PREFERENCE_ATTRIBUTE = "Language"

local started = false

-- Préférence explicite du joueur (attribut « Language »), ou nil si elle est absente ou illisible.
local function readPlayerPreference(): string?
	local ok, value = pcall(function()
		local player = Players.LocalPlayer
		if player == nil then
			return nil
		end
		return player:GetAttribute(PREFERENCE_ATTRIBUTE)
	end)
	if ok and type(value) == "string" then
		return value
	end
	return nil
end

-- Locale Roblox du client (ex. « fr_fr »), ou nil si le service ne répond pas.
-- Le service peut être indisponible hors d'un client Roblox normal : on ne doit pas planter pour autant.
local function readRobloxLocale(): string?
	local ok, value = pcall(function()
		return game:GetService("LocalizationService").RobloxLocaleId
	end)
	if ok and type(value) == "string" then
		return value
	end
	return nil
end

-- Choisit la langue à partir des trois sources, sans jamais lever d'erreur.
local function chooseLanguage(): string
	local ok, chosen = pcall(function()
		return Locale.resolve(readPlayerPreference(), Locale.SUPPORTED, readRobloxLocale())
	end)
	if ok and type(chosen) == "string" then
		return chosen
	end
	return Locale.DEFAULT
end

-- Langue actuellement affichée (« fr » ou « en »).
function LanguageController.getLanguage(): string
	return Strings.getLanguage()
end

-- Change la langue affichée. Renvoie false, sans rien changer, pour une langue non prise en charge.
function LanguageController.setLanguage(code: string): boolean
	local ok, applied = pcall(Strings.setLanguage, code)
	return ok and applied == true
end

-- Applique la langue choisie au démarrage. Sans effet si déjà démarré : un second appel ne doit pas
-- écraser un choix fait entre-temps avec setLanguage.
function LanguageController.start()
	if started then
		return
	end
	started = true

	local language = chooseLanguage()
	Strings.setLanguage(language)
	print("[RobloxForge] Langue de l'interface : " .. language)
end

return LanguageController
