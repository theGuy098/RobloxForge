--!strict
-- Où poser les repères des postes du Val d'Aube. Logique pure : la hauteur du sol, les bâtiments réellement posés et
-- les vrais postes sont donnés par l'appelant.

export type Pose = { x: number, y: number, z: number, lacet: number }
export type Point = { x: number, y: number, z: number }
export type Lot = {
	x: number,
	z: number,
	lacet: number,
	emprise: { x0: number, x1: number, z0: number, z1: number },
}

local PostesValDAube = {}

-- Passe un point du repère d'un bâtiment au monde (lacet positif : +z tourne vers +x).
function PostesValDAube.monde(pose: Pose, point: Point): Point
	local angle = math.rad(pose.lacet)
	local c, s = math.cos(angle), math.sin(angle)
	return {
		x = pose.x + point.x * c + point.z * s,
		y = pose.y + point.y,
		z = pose.z - point.x * s + point.z * c,
	}
end

-- Hauteur à laquelle le bâtiment est assis : médiane de 25 mesures sous son emprise, la règle de l'outil de pose.
function PostesValDAube.sol(lot: Lot, debord: number, hauteur: (number, number) -> number): number
	local e = lot.emprise
	local a, b, c, d = e.x0 + debord, e.x1 - debord, e.z0 + debord, e.z1 - debord
	local repere = { x = lot.x, y = 0, z = lot.z, lacet = lot.lacet }
	local mesures = {}
	for i = 0, 4 do
		for j = 0, 4 do
			local p = PostesValDAube.monde(
				repere,
				{ x = a + (b - a) * i / 4, y = 0, z = c + (d - c) * j / 4 }
			)
			table.insert(mesures, hauteur(p.x, p.z))
		end
	end
	table.sort(mesures)
	return mesures[13]
end

-- Vrai si un des points est à `rayon` studs ou moins, mesuré à plat.
function PostesValDAube.occupe(position: Point, existants: { Point }, rayon: number): boolean
	for _, autre in existants do
		if (autre.x - position.x) ^ 2 + (autre.z - position.z) ^ 2 <= rayon * rayon then
			return true
		end
	end
	return false
end

-- Les repères à poser. `poses` : bâtiments trouvés dans la place (ils priment sur le plan). `existants` : vrais postes
-- par étiquette. Une étiquette déjà servie tout près n'est pas reposée ; un poste sans étiquette à poser est omis.
function PostesValDAube.plan(
	data: any,
	hauteur: (number, number) -> number,
	poses: { [string]: Pose }?,
	existants: { [string]: { Point } }?
): { any }
	local connues: { [string]: Pose } = {}
	local reperes = {}
	for _, poste in data.postes do
		local pose = connues[poste.lot]
		if pose == nil then
			local lot = data.lots[poste.lot]
			pose = (poses and poses[poste.lot])
				or {
					x = lot.x,
					y = PostesValDAube.sol(lot, data.debord, hauteur),
					z = lot.z,
					lacet = lot.lacet,
				}
			connues[poste.lot] = pose
		end
		local position = PostesValDAube.monde(pose, poste.point)
		local etiquettes = {}
		for _, etiquette in poste.etiquettes do
			local deja = existants and existants[etiquette]
			if not (deja and PostesValDAube.occupe(position, deja, data.rayonDoublon)) then
				table.insert(etiquettes, etiquette)
			end
		end
		if #etiquettes > 0 then
			table.insert(reperes, { poste = poste, position = position, etiquettes = etiquettes })
		end
	end
	return reperes
end

return PostesValDAube
