--!strict
-- Sommeil des monstres : une grille de cases range les monstres par position d'attache. À chaque pas, on ne
-- regarde que les cases proches d'un joueur ; un monstre endormi loin de tous n'est jamais visité.
-- Le coût du pas est proportionnel au nombre de joueurs et aux monstres de leur voisinage, pas au monde.
-- Logique pure.

export type Point = { x: number, z: number }
export type Item = { x: number, z: number, key: any }
export type Index = {
	cell: number,
	cells: { [number]: { Item } },
	count: number,
	-- Éléments examinés par la dernière recherche (sert aux mesures et aux tests).
	visites: number,
}

local Veille = {}

local OFFSET = 32768

local function cle(cx: number, cz: number): number
	return (cx + OFFSET) * 65536 + (cz + OFFSET)
end

function Veille.new(cell: number): Index
	return { cell = cell, cells = {}, count = 0, visites = 0 }
end

-- Range à nouveau tous les éléments. À appeler quand la liste change ou de temps en temps.
function Veille.reconstruire(index: Index, items: { Item })
	table.clear(index.cells)
	index.count = #items
	for _, item in items do
		local k = cle(math.floor(item.x / index.cell), math.floor(item.z / index.cell))
		local liste = index.cells[k]
		if liste == nil then
			liste = {}
			index.cells[k] = liste
		end
		table.insert(liste, item)
	end
end

-- Clés des éléments situés à moins de `rayon` d'au moins un des points (sans doublon).
function Veille.proches(index: Index, points: { Point }, rayon: number): { any }
	local vus: { [any]: boolean } = {}
	local trouves: { any } = {}
	local visites = 0
	local limite = rayon * rayon
	for _, p in points do
		local c0x = math.floor((p.x - rayon) / index.cell)
		local c1x = math.floor((p.x + rayon) / index.cell)
		local c0z = math.floor((p.z - rayon) / index.cell)
		local c1z = math.floor((p.z + rayon) / index.cell)
		for cx = c0x, c1x do
			for cz = c0z, c1z do
				local liste = index.cells[cle(cx, cz)]
				if liste then
					for _, item in liste do
						visites += 1
						if
							not vus[item.key] and (item.x - p.x) ^ 2 + (item.z - p.z) ^ 2 <= limite
						then
							vus[item.key] = true
							table.insert(trouves, item.key)
						end
					end
				end
			end
		end
	end
	index.visites = visites
	return trouves
end

return Veille
