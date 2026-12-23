--!strict
-- Niveau de détail des PNJ : qui garde ses yeux et ses accessoires. Logique pure, sans service Roblox.
-- Un PNJ est « complet » s'il est à moins de `far` studs de la caméra ET parmi les `maxFull` plus proches.
-- Les autres sont « allégés » : le client masque leurs pièces d'yeux et leurs accessoires (attribut Lod des pièces,
-- posé par NpcAssembler). Une marge (`margin`, studs) évite le clignotement autour de la limite.

local NpcDetail = {}

export type Config = { far: number, maxFull: number, margin: number }
-- "full" ou "light".
export type Level = string

NpcDetail.DEFAULT = { far = 60, maxFull = math.huge, margin = 6 } :: Config
-- Téléphone : 12 PNJ au plus en détail complet.
NpcDetail.MOBILE = { far = 60, maxFull = 12, margin = 6 } :: Config

-- Distances (studs) par clé de PNJ ; `previous` : niveaux du dernier calcul (hystérésis). Renvoie les niveaux.
function NpcDetail.plan(
	distances: { [any]: number },
	config: Config,
	previous: { [any]: Level }?
): { [any]: Level }
	local order: { any } = {}
	for key in distances do
		table.insert(order, key)
	end
	table.sort(order, function(a: any, b: any)
		return distances[a] < distances[b]
	end)
	local result: { [any]: Level } = {}
	local full = 0
	for _, key in order do
		local distance = distances[key]
		local was = previous ~= nil and previous[key] == "full"
		-- Déjà complet : il ne passe en allégé qu'au-delà de la marge ; sinon il doit être sous la limite.
		local limit = if was then config.far + config.margin else config.far
		if distance <= limit and full < config.maxFull then
			result[key] = "full"
			full += 1
		else
			result[key] = "light"
		end
	end
	return result
end

return NpcDetail
