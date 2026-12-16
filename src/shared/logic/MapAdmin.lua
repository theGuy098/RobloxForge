--!strict
-- Droit d'administrateur de la carte (téléportation). Logique pure, sans service Roblox :
-- le serveur décide, le client n'appelle ceci que pour décider d'afficher le menu.

export type Options = { studioCreatorId: number? }

local MapAdmin = {}

-- Noms de compte en minuscules.
MapAdmin.adminNames = { "rip_azeri098" }

-- Jamais d'erreur : tout argument invalide (type, nom vide) donne false.
function MapAdmin.isAdmin(name: string, userId: number, opts: Options?): boolean
	if type(name) == "string" and name ~= "" then
		local lowered = string.lower(name)
		for _, admin in MapAdmin.adminNames do
			if lowered == admin then
				return true
			end
		end
	end
	if type(opts) == "table" then
		local creatorId = opts.studioCreatorId
		-- Un CreatorId de 0 (place non publiée) n'ouvre aucun droit.
		if type(creatorId) == "number" and creatorId > 0 and userId == creatorId then
			return true
		end
	end
	return false
end

return MapAdmin
