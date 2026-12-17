--!strict
-- Chargement des maillages d'armure uploadés (un Model Roblox par pièce) : fonctions pures, testables dans
-- Lune. Le serveur (ArmorModelService) charge chaque asset avec InsertService ; ici on décide seulement
-- quoi charger et si le modèle chargé est exploitable. Aucune API Roblox ici.

local ArmorMeshPlan = require("./ArmorMeshPlan")
local ArmorModelIds = require("../data/ArmorModelIds")

local ArmorModelLoader = {}

-- Dossier replicated où vivent les modèles-patrons (ReplicatedStorage.ArmorVisuals.<id>).
ArmorModelLoader.dossier = "ArmorVisuals"

-- Identifiants de pièces ayant un asset, triés (ordre stable pour les tests et les journaux).
function ArmorModelLoader.ids(): { string }
	local liste: { string } = {}
	for id in ArmorModelIds do
		table.insert(liste, id)
	end
	table.sort(liste)
	return liste
end

-- Numéro d'asset Roblox d'une pièce, ou nil si elle n'en a pas.
function ArmorModelLoader.assetId(id: string): number?
	return ArmorModelIds[id]
end

-- Forme « rbxassetid://<n> » d'une pièce, ou nil si elle n'en a pas.
function ArmorModelLoader.assetUrl(id: string): string?
	local numero = ArmorModelIds[id]
	if numero == nil then
		return nil
	end
	-- %d et non tostring : tostring arrondit les numéros à 15 chiffres et plus (notation scientifique).
	return string.format("rbxassetid://%d", numero)
end

-- Identifiants à charger : ceux dont le patron existe déjà (existing) sont ignorés. Ordre conservé.
function ArmorModelLoader.plan(existing: { [string]: boolean }, ids: { string }): { string }
	local aCharger: { string } = {}
	for _, id in ids do
		if not existing[id] then
			table.insert(aCharger, id)
		end
	end
	return aCharger
end

-- Vrai si au moins un nom d'enfant est un MeshPart valide « <id>__<Os>__<rôle> » de cette pièce.
function ArmorModelLoader.isValidTemplate(names: { string }, pieceId: string): boolean
	for _, name in names do
		local os = ArmorMeshPlan.parseName(pieceId, name)
		if os ~= nil then
			return true
		end
	end
	return false
end

return ArmorModelLoader
