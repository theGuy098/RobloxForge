--!strict
-- Remotes ajoutés par les fonctions récentes. Chaque fonction déclare les siens dans son propre module
-- `data/remotes/<Fonction>.lua` (une fonction `(validators) -> { Definition }`), listé ci-dessous : ainsi
-- plusieurs chantiers peuvent ajouter des remotes sans modifier le même fichier.

type Validator = (value: any) -> (boolean, string?)
type Definition = {
	name: string,
	kind: string,
	args: { Validator },
	rate: { capacity: number, refill: number },
}
type Builder = (validators: any) -> { Definition }

local builders: { Builder } = {
	require("./remotes/Social") :: any,
	require("./remotes/BossPhases") :: any,
	require("./remotes/Rewards") :: any,
	require("./remotes/Quests") :: any,
	require("./remotes/Cinematics") :: any,
	require("./remotes/Dialogue") :: any,
	require("./remotes/Admin") :: any,
	require("./remotes/Trade") :: any,
	require("./remotes/Death") :: any,
	require("./remotes/Leaderboards") :: any,
	require("./remotes/Training") :: any,
	require("./remotes/Mounts") :: any,
	require("./remotes/House") :: any,
	require("./remotes/LiveOps") :: any,
	require("./remotes/WorldEvents") :: any,
	require("./remotes/Skins") :: any,
	require("./remotes/Atelier") :: any,
	require("./remotes/Hazard") :: any,
	require("./remotes/Chantier") :: any,
	require("./remotes/Monde") :: any,
	require("./remotes/Gestes") :: any,
	require("./remotes/Pvp") :: any,
	require("./remotes/Crime") :: any,
	require("./remotes/Story") :: any,
	require("./remotes/Donjon") :: any,
	require("./remotes/Voyage") :: any,
	require("./remotes/Cuisine") :: any,
	require("./remotes/Forge") :: any,
	require("./remotes/Recolte") :: any,
	require("./remotes/Marche") :: any,
	require("./remotes/Ouverture") :: any,
	require("./remotes/Guilde") :: any,
	require("./remotes/Reputation") :: any,
	require("./remotes/Mentor") :: any,
	require("./remotes/Arbre") :: any,
	require("./remotes/Reglages") :: any,
	require("./remotes/PresenceRecit") :: any,
	require("./remotes/QueteRare") :: any,
	require("./remotes/Boutiques") :: any,
	require("./remotes/GuildeJoueurs") :: any,
	require("./remotes/Etage") :: any,
	require("./remotes/ProjetsGuilde") :: any,
	require("./remotes/Courrier") :: any,
	require("./remotes/Eveil") :: any,
	require("./remotes/ChefsOeuvre") :: any,
	require("./remotes/Hospice") :: any,
	require("./remotes/Chroniques") :: any,
	require("./remotes/MarcheInfos") :: any,
	require("./remotes/Chambre") :: any,
	require("./remotes/ReserveGravure") :: any,
	require("./remotes/MaitriseArmes") :: any,
	require("./remotes/Carnet") :: any,
	require("./remotes/Encheres") :: any,
	require("./remotes/FactionsVilles") :: any,
	require("./remotes/ContratsJoueurs") :: any,
	require("./remotes/Boss") :: any,
}

return function(validators: any): { Definition }
	local all: { Definition } = {}
	for _, build in builders do
		for _, definition in build(validators) do
			table.insert(all, definition)
		end
	end
	return all
end
