--!nocheck
-- Sol d'Auréval : relief figé adouci, puis rues taillées. Trois passes, une seule fonction pour le plan et le terrain :
--   creer     : un lieu, ses axes en terrasse (pente bornée, banquette large pour une rangée de maisons), sa place à plat ;
--   composer  : tous les lieux l'un après l'autre ;
--   niveler   : une fois les plans faits, chaque rue secondaire reçoit à son tour un profil praticable.
local VilleGeo = require("../../../src/shared/logic/VilleGeo")

local PENTE_AXE = 0.115 -- montée maximale d'une rue maîtresse (12 % demandés par Atelier)
local PENTE_RUE = 0.15 -- montée visée d'une rue secondaire ; plus raide seulement si ses deux bouts l'imposent
local BANQUETTE = 36 -- studs plats de chaque côté d'un axe : façade et 28 studs de profondeur
local TALUS = 0.8 -- pente maximale derrière la banquette
local PLACE = 60 -- studs de raccord autour d'une place mise à plat
local PAS = 4

local M = {}

-- Profil le plus proche du sol, pente bornée. `fixe(p)` : altitude imposée en ce point, ou nil.
local function profil(points, hauteur, pente, fixe)
	local n = #points
	local s, y, tenus = { 0 }, {}, {}
	for i = 1, n do
		if i > 1 then
			s[i] = s[i - 1]
				+ VilleGeo.dist(points[i].x, points[i].z, points[i - 1].x, points[i - 1].z)
		end
		y[i] = hauteur(points[i].x, points[i].z)
		local f = fixe(points[i], i, n)
		if f then
			table.insert(tenus, { s = s[i], y = f })
			y[i] = f
		end
	end
	-- Deux altitudes imposées trop éloignées pour la pente : elle monte juste ce qu'il faut entre elles.
	for i = 2, #tenus do
		local a, b = tenus[i - 1], tenus[i]
		if b.s - a.s > 1 then
			pente = math.max(pente, math.abs(b.y - a.y) / (b.s - a.s))
		end
	end
	local haut, bas = table.clone(y), table.clone(y)
	for i = 2, n do
		local d = pente * (s[i] - s[i - 1])
		haut[i], bas[i] = math.max(haut[i], haut[i - 1] - d), math.min(bas[i], bas[i - 1] + d)
	end
	for i = n - 1, 1, -1 do
		local d = pente * (s[i + 1] - s[i])
		haut[i], bas[i] = math.max(haut[i], haut[i + 1] - d), math.min(bas[i], bas[i + 1] + d)
	end
	local sortie = {}
	for i = 1, n do
		sortie[i] = (haut[i] + bas[i]) / 2
	end
	for _, f in tenus do
		for i = 1, n do
			local ecart = pente * math.abs(s[i] - f.s)
			sortie[i] = math.clamp(sortie[i], f.y - ecart, f.y + ecart)
		end
	end
	return sortie, pente
end

-- Altitude des rues proches : moyenne pondérée, et distance au bord de la plus proche.
local function lire(index, x, z, portee)
	local mieux, somme, poids, banquette = math.huge, 0, 0, BANQUETTE
	index.pres(x, z, portee, function(p)
		local d = math.max(VilleGeo.dist(x, z, p.x, p.z) - p.demi, 0)
		if d < mieux then
			mieux, banquette = d, p.banquette or BANQUETTE
		end
		local w = 1 / (1 + d) ^ 4
		somme += w * p.y
		poids += w
		return nil
	end)
	return if poids > 0 then somme / poids else nil, mieux, banquette
end

function M.creer(lieu, hauteur)
	local doux = VilleGeo.terrasser(hauteur, lieu.centre.x, lieu.centre.z, lieu.rayon)
	local place = lieu.place
	local yPlace = doux(place.x, place.z)
	-- Une place au milieu d'une pente prend l'altitude moyenne de son tour.
	local somme = 0
	for k = 0, 15 do
		somme += doux(
			place.x + place.r * math.cos(k * math.pi / 8),
			place.z + place.r * math.sin(k * math.pi / 8)
		)
	end
	yPlace = (yPlace + somme / 16) / 2
	local index = VilleGeo.index(32)
	for _, nom in lieu.axes do
		for _, voie in lieu.voies do
			if voie.nom ~= nom then
				continue
			end
			local points = VilleGeo.courbe(voie.points, PAS, false)
			local depart = lieu.departs and lieu.departs[nom]
			local y, pente = profil(points, doux, PENTE_AXE, function(p, i, n)
				if VilleGeo.dist(p.x, p.z, place.x, place.z) < place.r + 3 then
					return yPlace
				elseif i == 1 and depart then
					return depart
				elseif i == n and lieu.arrivees and lieu.arrivees[nom] then
					return lieu.arrivees[nom]
				elseif i == 1 or i == n then
					-- Un axe qui part d'un autre axe, ou y arrive, prend son altitude.
					local h, d = lire(index, p.x, p.z, 40)
					return if h and d < 1 then h else nil
				end
				return nil
			end)
			if pente > PENTE_AXE + 0.005 then
				print(string.format("   axe %s : %.0f %%", nom, pente * 100))
			end
			for i, p in points do
				index.ajouter(
					p.x,
					p.z,
					{ x = p.x, z = p.z, y = y[i], demi = lieu.largeurs[voie.rang] / 2 }
				)
			end
		end
	end
	local PORTEE = BANQUETTE + 130
	local plateaux = {}
	for _, q in lieu.plateaux or {} do
		table.insert(
			plateaux,
			{ r = { x = q.x, z = q.z, w = q.w, d = q.d, yaw = math.rad(q.yaw) }, y = q.y }
		)
	end
	return function(x, z)
		local h = doux(x, z)
		local dp = VilleGeo.dist(x, z, place.x, place.z) - place.r
		if dp < PLACE then
			local t = math.clamp(dp / PLACE, 0, 1)
			h = yPlace + (h - yPlace) * t * t * (3 - 2 * t)
		end
		if dp <= 0 then
			return yPlace
		end
		-- Esplanades mises à plat à une altitude donnée, bord en talus.
		for _, q in plateaux do
			local e = VilleGeo.distance(q.r, x, z) * TALUS
			h = math.clamp(h, q.y - e, q.y + e)
		end
		local y, d, banquette = lire(index, x, z, PORTEE)
		if y and d < PORTEE then
			local jeu = math.max(0, d - banquette) * TALUS
			h = math.clamp(h, y - jeu, y + jeu)
		end
		return h
	end
end

-- Sol commun à toute la ville : chaque lieu taille le sol laissé par les précédents. Les plans sont calculés dessus.
function M.composer(lieux, hauteur)
	local sol = hauteur
	for _, lieu in lieux do
		sol = M.creer(lieu, sol)
	end
	return sol
end

-- Rues secondaires nivelées, dans l'ordre où elles sont nées : une rue fille part à l'altitude de sa mère.
-- `plans` : { { lieu, plan } }. Rend le sol final et la pente de chaque rue trop raide pour une charrette.
function M.niveler(plans, sol)
	local PLAT, RACCORD = 4, 16 -- studs : trottoir plat, puis retour au sol
	local index, raides = VilleGeo.index(24), {}
	for _, e in plans do
		for _, rue in e.plan.rues do
			local pose = table.find(e.lieu.axes, rue.nom) ~= nil or rue.nom == "Tour de place"
			local y, pente = profil(
				rue.points,
				sol,
				if pose then 9 else PENTE_RUE,
				function(p, i, n)
					if pose then
						return nil
					end
					local h, d = lire(index, p.x, p.z, 24)
					return if h and d < 0.5 and (i == 1 or i == n) then h else nil
				end
			)
			if not pose and pente > 0.25 then
				table.insert(
					raides,
					{ nom = rue.nom, x = rue.points[1].x, z = rue.points[1].z, pente = pente }
				)
			end
			for i, p in rue.points do
				index.ajouter(p.x, p.z, {
					x = p.x,
					z = p.z,
					y = y[i],
					demi = lieu.largeurs[voie.rang] / 2,
					banquette = lieu.banquettes and lieu.banquettes[nom],
				})
			end
		end
	end
	return function(x, z)
		local h = sol(x, z)
		local y, d = lire(index, x, z, 46)
		if y and d < PLAT + RACCORD then
			local t = math.clamp((d - PLAT) / RACCORD, 0, 1)
			h = y + (h - y) * t * t * (3 - 2 * t)
		end
		return h
	end,
		raides
end

return M
