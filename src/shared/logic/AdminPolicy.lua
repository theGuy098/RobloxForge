--!strict
-- Droit d'administration fondé uniquement sur les UserId. Logique pure, sans service Roblox.
-- Un nom de compte peut être choisi ou changé par le joueur : il ne sert jamais à décider des droits.
-- Les remotes de test (préfixe « Debug ») ne sont autorisés qu'à Studio ou à un administrateur.

export type Config = {
	userIds: { number },
	studioOnlyDebug: boolean,
}

export type Migration = {
	config: Config,
	-- Noms qu'il faut convertir en UserId à la main : une conversion automatique serait un risque.
	unmappedNames: { string },
}

local AdminPolicy = {}

-- Un UserId Roblox est un entier strictement positif.
local function isUserId(value: any): boolean
	return type(value) == "number" and value == value and value > 0 and math.floor(value) == value
end

AdminPolicy.isUserId = isUserId

-- Configuration sans administrateur, Studio seul pour les remotes de test.
AdminPolicy.EMPTY = { userIds = {}, studioOnlyDebug = true } :: Config

-- Vrai si le UserId figure dans la liste des administrateurs. Toute valeur non numérique (un nom,
-- par exemple) donne false, et une configuration absente aussi.
function AdminPolicy.isAdmin(userId: any, config: Config?): boolean
	if config == nil or not isUserId(userId) then
		return false
	end
	for _, adminId in config.userIds do
		if adminId == userId then
			return true
		end
	end
	return false
end

-- Autorisation d'un remote de test : Studio, ou administrateur même en jeu publié.
function AdminPolicy.canUseDebug(userId: any, config: Config?, isStudio: boolean): boolean
	return isStudio == true or AdminPolicy.isAdmin(userId, config)
end

-- Le remote de test doit-il exister sur ce serveur ? Hors Studio, il n'existe pas si `studioOnlyDebug`.
function AdminPolicy.debugRemotesCreated(config: Config?, isStudio: boolean): boolean
	if isStudio == true then
		return true
	end
	return config ~= nil and config.studioOnlyDebug ~= true
end

-- Migration depuis l'ancienne liste de noms. Les UserId, quand ils sont fournis, sont seuls retenus :
-- les noms sont alors ignorés et signalés. Sans UserId, les noms restent à convertir à la main.
function AdminPolicy.fromLegacy(names: { string }?, userIds: { number }?): Migration
	local kept: { number } = {}
	local seen: { [number]: boolean } = {}
	local givenIds: { number } = userIds or {}
	for _, value in givenIds do
		if isUserId(value) and not seen[value] then
			seen[value] = true
			table.insert(kept, value)
		end
	end
	local unmapped: { string } = {}
	local givenNames: { string } = names or {}
	for _, name in givenNames do
		if type(name) == "string" and name ~= "" then
			table.insert(unmapped, name)
		end
	end
	return {
		config = { userIds = kept, studioOnlyDebug = true },
		unmappedNames = unmapped,
	}
end

-- Identifiants administrateurs valides de la configuration (src/shared/data/AdminConfig.lua), sans
-- doublon et dans l'ordre de la liste. Une entrée non valide (nom, décimal, zéro, négatif) est écartée
-- sans erreur : une liste mal saisie ne peut donc jamais donner plus de droits qu'elle n'en contient.
function AdminPolicy.adminIdsFrom(adminConfig: any): { number }
	local ids: { number } = {}
	if type(adminConfig) ~= "table" or type(adminConfig.adminUserIds) ~= "table" then
		return ids
	end
	local seen: { [number]: boolean } = {}
	for _, value in adminConfig.adminUserIds do
		if isUserId(value) and not seen[value] then
			seen[value] = true
			table.insert(ids, value)
		end
	end
	return ids
end

-- Vrai seulement si au moins un administrateur valide est configuré. Sans administrateur, aucune
-- commande d'administration n'est activée : c'est l'état livré, la liste d'AdminConfig étant vide.
function AdminPolicy.commandsEnabled(adminConfig: any): boolean
	return #AdminPolicy.adminIdsFrom(adminConfig) > 0
end

-- Politique (Config) construite depuis AdminConfig, à passer à isAdmin, canUseDebug ou
-- AdminCommands.authorize. Les remotes de test restent réservés à Studio, plus les administrateurs.
function AdminPolicy.fromAdminConfig(adminConfig: any): Config
	return { userIds = AdminPolicy.adminIdsFrom(adminConfig), studioOnlyDebug = true }
end

return AdminPolicy
