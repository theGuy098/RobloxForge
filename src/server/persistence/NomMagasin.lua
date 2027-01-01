--!strict
-- Nom d'un magasin (DataStore, OrderedDataStore, MemoryStore, sujet MessagingService) selon le profil de démarrage.
-- Un profil qui a sa propre sauvegarde (`storeName`, comme `tranche`) n'écrit dans aucun magasin du vrai jeu : le nom
-- reçoit « _<profil> ». Les autres profils gardent les noms tels quels. Tout magasin s'ouvre à travers cette fonction
-- (vérifié par tests/NomMagasin.spec) ; seul ProfileStore prend déjà ServerConfig.storeName.

-- Hors Roblox (essais Lune qui chargent un service), `game` n'existe pas : chemin relatif.
local ServerConfig = (require :: any)(
	if game ~= nil
		then game:GetService("ReplicatedStorage"):WaitForChild("Shared").data.ServerConfig
		else "../../shared/data/ServerConfig"
)

local function nomMagasin(nom: string): string
	local profil = ServerConfig.profiles[ServerConfig.profile]
	if profil == nil or profil.storeName == nil then
		return nom
	end
	return nom .. "_" .. ServerConfig.profile
end

return nomMagasin
