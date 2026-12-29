--!strict
-- La seule règle des monstres retirés (décision du créateur) : un monstre de la première génération ne peut ni
-- apparaître ni être chargé tant que son nouveau modèle n'est pas prêt (remplacements.lua, `prets`). Aucun
-- drapeau : la règle vaut dans tous les profils sauf l'ancien monde (`ancien`). Les fiches du bestiaire, les
-- quêtes, le butin et les sauvegardes ne changent pas. Sans API Roblox.

local ServerConfig = require("../ServerConfig")
local ModelesV2 = require("../MonsterModelIdsV2")
local PremiereGeneration = require("./premiere_generation")
local Remplacements = require("./remplacements")

local Retires = {}

local ANCIEN_MONDE = "ancien"

local signales: { [string]: boolean } = {}

-- Écrit un avertissement serveur, une seule fois par clé.
function Retires.avertir(cle: string, message: string)
	if signales[cle] then
		return
	end
	signales[cle] = true
	warn("[Monstres] " .. message)
end

-- Les fichiers de la première génération (GLB de zone et quadrupèdes découpés) ne se chargent que là.
function Retires.chargementPermis(profil: string?): boolean
	return (profil or ServerConfig.profile) == ANCIEN_MONDE
end

-- Vrai si le nouveau modèle prévu pour cette espèce est accepté et installé.
function Retires.prete(id: string): boolean
	local modele = Remplacements.modeles[id]
	return modele ~= nil and Remplacements.prets[modele] == true
end

function Retires.retiree(id: string, profil: string?): boolean
	return PremiereGeneration[id] == true
		and not Retires.prete(id)
		and not Retires.chargementPermis(profil)
end

-- Comme `retiree`, pour une espèce que le jeu demande : l'avertissement part, l'appelant ne fait rien apparaître.
function Retires.refuse(id: string, lieu: string, profil: string?): boolean
	if not Retires.retiree(id, profil) then
		return false
	end
	Retires.avertir(
		id,
		`« {id} » est retirée (première génération) : rien n'apparaît ({lieu})`
	)
	return true
end

-- Sépare les ennemis d'une vague de donjon : ceux qui peuvent apparaître, et les clés des autres.
function Retires.trier(foes: { any }, profil: string?): ({ any }, { string })
	local gardes: { any } = {}
	local refuses: { string } = {}
	for _, foe in foes do
		if Retires.refuse(foe.species, "donjon", profil) then
			table.insert(refuses, foe.key)
		else
			table.insert(gardes, foe)
		end
	end
	return gardes, refuses
end

-- Vrai si un gabarit de ReplicatedStorage.MonsterVisuals, rangé sous ce nom, date de la première génération.
-- `attribut` lit un attribut du gabarit : ModeleV2 (installer_monstres_v2), Fiche (InstallateurRigsFiches),
-- Bestiaire (InstallateurBestiaire).
function Retires.gabaritAncien(id: string, attribut: (string) -> any, profil: string?): boolean
	if Retires.chargementPermis(profil) then
		return false
	end
	if PremiereGeneration[id] then
		return attribut("Bestiaire") == nil
	end
	if ModelesV2.especes[id] == nil then
		return false
	end
	return attribut("ModeleV2") ~= true
		and attribut("Fiche") == nil
		and attribut("Bestiaire") == nil
end

return Retires
