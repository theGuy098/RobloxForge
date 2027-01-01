--!strict
-- Où poser le meuble de chaque repère de service (data/MobilierServicesData) : position au sol, orientation vers la
-- ville, teinte, comptoir du marché à côté du coffre, passage libre entre deux meubles. Logique pure.
--
-- Repère d'un meuble : avant vers +z local ; la droite est +x local. Une rotation `lacet` (radians, autour de la
-- verticale) envoie (lx, lz) sur (lx cos + lz sin, lz cos - lx sin), comme CFrame.Angles(0, lacet, 0).

export type Repere = { tag: string, nom: string, x: number, y: number, z: number }
export type Ville = { id: string, x: number, z: number }
export type Pose = {
	repere: number, -- rang dans la liste reçue
	sorte: string,
	modele: string,
	ville: string?,
	teinte: string, -- "base", "chaud" ou "froid"
	x: number,
	y: number, -- sol : un stud sous le repère
	z: number,
	lacet: number,
}
export type Coin = { x: number, z: number }

local MobilierServices = {}

function MobilierServices.villeProche(
	villes: { Ville },
	x: number,
	z: number,
	portee: number
): Ville?
	local proche: Ville? = nil
	local distance = portee * portee
	for _, ville in villes do
		local d = (ville.x - x) ^ 2 + (ville.z - z) ^ 2
		if d <= distance then
			proche, distance = ville, d
		end
	end
	return proche
end

function MobilierServices.lacet(x: number, z: number, cibleX: number, cibleZ: number): number
	return math.atan2(cibleX - x, cibleZ - z)
end

function MobilierServices.monde(
	x: number,
	z: number,
	lacet: number,
	lx: number,
	lz: number
): (number, number)
	local c, s = math.cos(lacet), math.sin(lacet)
	return x + lx * c + lz * s, z - lx * s + lz * c
end

-- Les quatre coins de l'encombrement au sol, dans l'ordre du tour.
function MobilierServices.coins(emplace: { number }, x: number, z: number, lacet: number): { Coin }
	local coins = {}
	for _, local_ in
		{
			{ emplace[1], emplace[3] },
			{ emplace[2], emplace[3] },
			{ emplace[2], emplace[4] },
			{ emplace[1], emplace[4] },
		}
	do
		local wx, wz = MobilierServices.monde(x, z, lacet, local_[1], local_[2])
		table.insert(coins, { x = wx, z = wz })
	end
	return coins
end

local function separes(a: { Coin }, b: { Coin }): boolean
	for i = 1, 4 do
		local p, q = a[i], a[i % 4 + 1]
		local nx, nz = q.z - p.z, p.x - q.x
		local function bornes(coins: { Coin }): (number, number)
			local bas, haut = math.huge, -math.huge
			for _, coin in coins do
				local v = coin.x * nx + coin.z * nz
				bas, haut = math.min(bas, v), math.max(haut, v)
			end
			return bas, haut
		end
		local a1, a2 = bornes(a)
		local b1, b2 = bornes(b)
		if a2 < b1 or b2 < a1 then
			return true
		end
	end
	return false
end

local function auSegment(p: Coin, a: Coin, b: Coin): number
	local dx, dz = b.x - a.x, b.z - a.z
	local long = dx * dx + dz * dz
	local t = if long > 0 then math.clamp(((p.x - a.x) * dx + (p.z - a.z) * dz) / long, 0, 1) else 0
	return math.sqrt((p.x - a.x - t * dx) ^ 2 + (p.z - a.z - t * dz) ^ 2)
end

-- Distance au sol entre deux encombrements (0 s'ils se chevauchent).
function MobilierServices.distance(a: { Coin }, b: { Coin }): number
	if not separes(a, b) and not separes(b, a) then
		return 0
	end
	local mini = math.huge
	for i = 1, 4 do
		for j = 1, 4 do
			mini = math.min(mini, auSegment(a[i], b[j], b[j % 4 + 1]))
			mini = math.min(mini, auSegment(b[i], a[j], a[j % 4 + 1]))
		end
	end
	return mini
end

-- `coffres` : ville -> { x, y, z } des données, pour ranger le comptoir même si le coffre n'est pas posé.
function MobilierServices.plan(
	data: any,
	reperes: { Repere },
	villes: { Ville },
	coffres: { [string]: { number } }
): { Pose }
	local poses: { Pose } = {}
	local occupes: { { Coin } } = {}

	local function libre(emplace: { number }, x: number, z: number, lacet: number): boolean
		local coins = MobilierServices.coins(emplace, x, z, lacet)
		for _, autre in occupes do
			if MobilierServices.distance(coins, autre) < data.passage then
				return false
			end
		end
		return true
	end

	for _, service in data.services do
		local rangs = {}
		for rang, repere in reperes do
			if repere.tag == service.tag then
				table.insert(rangs, rang)
			end
		end
		table.sort(rangs, function(a, b)
			local ra, rb = reperes[a], reperes[b]
			if ra.x ~= rb.x then
				return ra.x < rb.x
			end
			return ra.z < rb.z
		end)

		for _, rang in rangs do
			local repere = reperes[rang]
			local ville = MobilierServices.villeProche(villes, repere.x, repere.z, data.porteeVille)
			local id = if ville then ville.id else nil
			if id and service.sauf and service.sauf[id] then
				continue
			end
			local modele = data.modeles[service.modele]
			local x, z = repere.x, repere.z
			local lacet = 0
			local coffre = if service.sorte == "marche" and id then coffres[id] else nil
			local function regarder(px: number, pz: number): number
				if ville then
					return MobilierServices.lacet(px, pz, ville.x, ville.z)
				end
				local regard = data.regards[service.sorte]
				if regard == nil then
					return 0
				end
				local cibleX = regard.x or (px + (regard.dx or 0))
				return MobilierServices.lacet(px, pz, cibleX, pz + (regard.dz or 0))
			end

			local departX, departZ, ecart = x, z, 0
			if coffre then
				departX, departZ, ecart = coffre[1], coffre[3], data.ecartMarche
				lacet = regarder(departX, departZ)
			else
				lacet = regarder(x, z)
			end

			-- On glisse de côté, stud par stud, d'abord à droite puis à gauche, jusqu'à laisser le passage.
			local trouve = false
			for _, sens in { 1, -1 } do
				for plus = 0, 30 do
					local px, pz =
						MobilierServices.monde(departX, departZ, lacet, sens * (ecart + plus), 0)
					-- Le comptoir reste parallèle au coffre ; les autres gardent leur regard.
					if libre(modele.emplace, px, pz, lacet) then
						x, z, trouve = px, pz, true
						break
					end
				end
				if trouve then
					break
				end
			end
			if not trouve then
				continue
			end

			table.insert(occupes, MobilierServices.coins(modele.emplace, x, z, lacet))
			table.insert(poses, {
				repere = rang,
				sorte = service.sorte,
				modele = service.modele,
				ville = id,
				teinte = (id and data.teintesVilles[id]) or "base",
				x = x,
				y = repere.y - 1,
				z = z,
				lacet = lacet,
			})
		end
	end
	return poses
end

return MobilierServices
