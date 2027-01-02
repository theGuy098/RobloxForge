--!strict
-- Itinéraire par les routes : un graphe tiré des tracés (data/carte/Routes), le plus court chemin, les points à suivre
-- et à montrer, les durées. Logique pure, sans service Roblox. Repère du monde : x vers l'est, z vers le sud.

export type Point = { x: number, z: number }
export type Route = { id: string, points: string }
type Lien = { vers: number, long: number }
export type Graphe = { noeuds: { Point }, liens: { { Lien } } }
export type Chemin = { points: { Point }, longueur: number, route: boolean }
export type Monture = {
	maxSpeedStudsPerSecond: number,
	enduranceSeconds: number,
	rechargePerSecond: number,
}

local Itineraire = {}

Itineraire.MARCHE = 16 -- studs/s (MovementController)
local PAS = 100 -- écart maximal entre deux nœuds d'un tracé
local TOLERANCE = 6 -- écart toléré au tracé quand on retire des points (la route fait 12 studs au moins)
local JONCTION = 60 -- deux tracés plus proches que cela se rejoignent
local BOUT = 400 -- un bout de tracé rejoint le plus proche des autres sous cette distance
local TOUT_DROIT = 200 -- plus près que cela, on y va sans chercher la route
local SOUFFLE = 0.3 -- part d'endurance reprise avant de repartir au galop (MountFlow)

local function distance(a: Point, b: Point): number
	return math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2)
end
Itineraire.distance = distance

-- Distance d'un point au segment [a, b].
function Itineraire.ecart(p: Point, a: Point, b: Point): number
	local dx, dz = b.x - a.x, b.z - a.z
	local carre = dx * dx + dz * dz
	local t = if carre > 0
		then math.clamp(((p.x - a.x) * dx + (p.z - a.z) * dz) / carre, 0, 1)
		else 0
	return distance(p, { x = a.x + dx * t, z = a.z + dz * t })
end

-- « x,z,altitude,largeur;… » -> points.
function Itineraire.lire(texte: string): { Point }
	local points: { Point } = {}
	for x, z in string.gmatch(texte, "([%-%d%.]+),([%-%d%.]+),[%-%d%.]+,[%-%d%.]+") do
		table.insert(points, { x = tonumber(x) :: number, z = tonumber(z) :: number })
	end
	return points
end

-- Douglas-Peucker puis découpe en pas d'au plus PAS : la forme reste, le nombre de nœuds tombe.
local function alleger(points: { Point }): { Point }
	local n = #points
	if n < 2 then
		return points
	end
	local garde = { [1] = true, [n] = true }
	local pile = { { 1, n } }
	while #pile > 0 do
		local bornes = table.remove(pile) :: { number }
		local i, j = bornes[1], bornes[2]
		local loin, rang = TOLERANCE, 0
		for k = i + 1, j - 1 do
			local e = Itineraire.ecart(points[k], points[i], points[j])
			if e > loin then
				loin, rang = e, k
			end
		end
		if rang > 0 then
			garde[rang] = true
			table.insert(pile, { i, rang })
			table.insert(pile, { rang, j })
		end
	end
	local sortie: { Point } = { points[1] }
	local avant = points[1]
	for k = 2, n do
		if garde[k] then
			local ici = points[k]
			local parts = math.max(1, math.ceil(distance(avant, ici) / PAS))
			for m = 1, parts do
				local t = m / parts
				table.insert(
					sortie,
					{ x = avant.x + (ici.x - avant.x) * t, z = avant.z + (ici.z - avant.z) * t }
				)
			end
			avant = ici
		end
	end
	return sortie
end

local function relier(graphe: Graphe, a: number, b: number)
	if a == b then
		return
	end
	for _, lien in graphe.liens[a] do
		if lien.vers == b then
			return
		end
	end
	local long = distance(graphe.noeuds[a], graphe.noeuds[b])
	table.insert(graphe.liens[a], { vers = b, long = long })
	table.insert(graphe.liens[b], { vers = a, long = long })
end

-- Numéro de groupe de chaque nœud (deux nœuds du même groupe sont joignables).
function Itineraire.groupes(graphe: Graphe): ({ number }, number)
	local groupe: { number } = table.create(#graphe.noeuds, 0)
	local total = 0
	for depart = 1, #graphe.noeuds do
		if groupe[depart] == 0 then
			total += 1
			groupe[depart] = total
			local pile = { depart }
			while #pile > 0 do
				local ici = table.remove(pile) :: number
				for _, lien in graphe.liens[ici] do
					if groupe[lien.vers] == 0 then
						groupe[lien.vers] = total
						table.insert(pile, lien.vers)
					end
				end
			end
		end
	end
	return groupe, total
end

function Itineraire.graphe(routes: { Route }): Graphe
	local graphe: Graphe = { noeuds = {}, liens = {} }
	local trace: { number } = {} -- numéro du tracé de chaque nœud
	local bouts: { number } = {}
	local finDe: { [string]: number } = {}
	for rang, route in routes do
		local points = alleger(Itineraire.lire(route.points))
		if #points == 0 then
			continue
		end
		local premier = #graphe.noeuds + 1
		for _, p in points do
			table.insert(graphe.noeuds, p)
			table.insert(graphe.liens, {})
			table.insert(trace, rang)
		end
		for k = premier + 1, #graphe.noeuds do
			relier(graphe, k - 1, k)
		end
		table.insert(bouts, premier)
		table.insert(bouts, #graphe.noeuds)
		-- Les morceaux d'une même route se suivent (pont, traversée d'une ville).
		local avant = finDe[route.id]
		if avant then
			relier(graphe, avant, premier)
		end
		finDe[route.id] = #graphe.noeuds
	end

	local cases: { [string]: { number } } = {}
	for k, p in graphe.noeuds do
		local cx, cz = math.floor(p.x / JONCTION), math.floor(p.z / JONCTION)
		for i = cx - 1, cx + 1 do
			for j = cz - 1, cz + 1 do
				local voisins: { number } = cases[i .. ":" .. j] or {}
				for _, autre in voisins do
					if
						trace[autre] ~= trace[k]
						and distance(p, graphe.noeuds[autre]) <= JONCTION
					then
						relier(graphe, k, autre)
					end
				end
			end
		end
		local cle = cx .. ":" .. cz
		cases[cle] = cases[cle] or {}
		table.insert(cases[cle], k)
	end
	for _, bout in bouts do
		local meilleur, proche = 0, BOUT
		for k, p in graphe.noeuds do
			if trace[k] ~= trace[bout] then
				local d = distance(p, graphe.noeuds[bout])
				if d <= proche then
					meilleur, proche = k, d
				end
			end
		end
		if meilleur > 0 then
			relier(graphe, bout, meilleur)
		end
	end

	-- Ce qui reste isolé est rattaché par son bout le plus proche du groupe principal.
	while true do
		local groupe, total = Itineraire.groupes(graphe)
		if total <= 1 then
			break
		end
		local a, b, proche = 0, 0, math.huge
		for _, bout in bouts do
			if groupe[bout] ~= 1 then
				for k, p in graphe.noeuds do
					if groupe[k] == 1 then
						local d = distance(p, graphe.noeuds[bout])
						if d < proche then
							a, b, proche = bout, k, d
						end
					end
				end
			end
		end
		relier(graphe, a, b)
	end
	return graphe
end

function Itineraire.proche(graphe: Graphe, p: Point): (number, number)
	local meilleur, proche = 0, math.huge
	for k, noeud in graphe.noeuds do
		local d = distance(p, noeud)
		if d < proche then
			meilleur, proche = k, d
		end
	end
	return meilleur, proche
end

-- Dijkstra avec tas binaire.
local function plusCourt(graphe: Graphe, depart: number, arrivee: number): { number }?
	local cout: { [number]: number } = { [depart] = 0 }
	local avant: { [number]: number } = {}
	local tas: { { number } } = { { 0, depart } }
	local function pousser(valeur: number, noeud: number)
		table.insert(tas, { valeur, noeud })
		local i = #tas
		while i > 1 and tas[i // 2][1] > tas[i][1] do
			tas[i // 2], tas[i] = tas[i], tas[i // 2]
			i //= 2
		end
	end
	local function tirer(): { number }
		local tete = tas[1]
		local dernier = table.remove(tas) :: { number }
		if #tas > 0 then
			tas[1] = dernier
			local i = 1
			while true do
				local petit = i
				for _, f in { 2 * i, 2 * i + 1 } do
					if tas[f] and tas[f][1] < tas[petit][1] then
						petit = f
					end
				end
				if petit == i then
					break
				end
				tas[i], tas[petit] = tas[petit], tas[i]
				i = petit
			end
		end
		return tete
	end
	while #tas > 0 do
		local tete = tirer()
		local valeur, ici = tete[1], tete[2]
		if ici == arrivee then
			local suite = { ici }
			while avant[ici] do
				ici = avant[ici]
				table.insert(suite, 1, ici)
			end
			return suite
		end
		if valeur <= cout[ici] then
			for _, lien in graphe.liens[ici] do
				local total = valeur + lien.long
				if total < (cout[lien.vers] or math.huge) then
					cout[lien.vers] = total
					avant[lien.vers] = ici
					pousser(total, lien.vers)
				end
			end
		end
	end
	return nil
end

function Itineraire.longueur(points: { Point }, depuis: number?): number
	local total = 0
	for k = (depuis or 1) + 1, #points do
		total += distance(points[k - 1], points[k])
	end
	return total
end

-- De `de` à `vers` : par la route, ou tout droit quand la route n'avance à rien.
function Itineraire.chemin(graphe: Graphe, de: Point, vers: Point): Chemin
	local droit = distance(de, vers)
	local a, da = Itineraire.proche(graphe, de)
	local b, db = Itineraire.proche(graphe, vers)
	local utile = droit > math.max(da + db, TOUT_DROIT) and a > 0 and b > 0
	local suite = if utile then plusCourt(graphe, a, b) else nil
	if not suite then
		return { points = { de, vers }, longueur = droit, route = false }
	end
	local points: { Point } = { de }
	for _, k in suite do
		table.insert(points, graphe.noeuds[k])
	end
	table.insert(points, vers)
	-- Pas de demi-tour pour aller toucher le nœud le plus proche.
	if #points > 3 and distance(de, points[3]) < distance(points[2], points[3]) then
		table.remove(points, 2)
	end
	local n = #points
	if n > 3 and distance(vers, points[n - 2]) < distance(points[n - 1], points[n - 2]) then
		table.remove(points, n - 1)
	end
	return { points = points, longueur = Itineraire.longueur(points), route = true }
end

-- Rang du prochain point à viser depuis `p` : ceux qui sont atteints ou dépassés sont sautés.
function Itineraire.avancer(points: { Point }, rang: number, p: Point, atteint: number): number
	while rang < #points do
		local ici, suivant = points[rang], points[rang + 1]
		if distance(p, ici) <= atteint or distance(p, suivant) < distance(ici, suivant) then
			rang += 1
		else
			break
		end
	end
	return rang
end

-- `nombre` points du chemin, devant `p`, tous les `pas` studs, avec la direction de marche en chacun.
function Itineraire.devant(
	points: { Point },
	rang: number,
	p: Point,
	pas: number,
	nombre: number
): { { x: number, z: number, dx: number, dz: number } }
	local sortie = {}
	local depart, reste = p, pas
	local k = rang
	while #sortie < nombre and k <= #points do
		local but = points[k]
		local long = distance(depart, but)
		if long >= reste then
			local t = reste / long
			local dx, dz = (but.x - depart.x) / long, (but.z - depart.z) / long
			depart = { x = depart.x + dx * reste, z = depart.z + dz * reste }
			if t >= 0 then
				table.insert(sortie, { x = depart.x, z = depart.z, dx = dx, dz = dz })
			end
			reste = pas
		else
			reste -= long
			depart = but
			k += 1
		end
	end
	return sortie
end

function Itineraire.aPied(studs: number): number
	return studs / Itineraire.MARCHE
end

-- Secondes en selle : galop tant qu'il reste du souffle, trot le temps d'en reprendre (règle de MountFlow).
function Itineraire.aMonture(studs: number, monture: Monture): number
	local galop = monture.maxSpeedStudsPerSecond
	local reste, temps = studs, 0
	local souffle = monture.enduranceSeconds
	while reste > 0 do
		local parcouru = math.min(reste, souffle * galop)
		temps += parcouru / galop
		reste -= parcouru
		if reste <= 0 then
			break
		end
		souffle = monture.enduranceSeconds * SOUFFLE
		local repos = souffle / monture.rechargePerSecond
		local trot = math.min(reste, repos * Itineraire.MARCHE)
		temps += trot / Itineraire.MARCHE
		reste -= trot
	end
	return temps
end

return Itineraire
