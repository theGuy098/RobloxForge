--!nocheck
-- Sol d'un quartier d'Auréval : relief figé adouci, puis rues maîtresses taillées en terrasse. Chaque axe reçoit un
-- profil de pente bornée (autant de déblai que de remblai) et une banquette assez large pour une rangée de maisons.
-- Le plan (aureval_plan) et le terrain posé dans Studio (grille exportée) lisent cette seule fonction.
local VilleGeo = require("../../../src/shared/logic/VilleGeo")

local PENTE_AXE = 0.17 -- montée maximale d'une rue maîtresse (praticable à cheval)
local BANQUETTE = 38 -- studs plats de chaque côté de la chaussée : trottoir, façade, 28 studs de profondeur
local TALUS = 0.8 -- pente maximale du raccord derrière les maisons
local PLACE = 30 -- studs de raccord autour d'une place mise à plat
local PAS = 4

local M = {}

-- Profil le plus proche du sol qui ne dépasse pas la pente donnée, avec altitudes imposées aux bouts si besoin.
local function profil(points, hauteur, fixes)
	local n = #points
	local s, y = { 0 }, {}
	for i = 1, n do
		if i > 1 then
			s[i] = s[i - 1]
				+ VilleGeo.dist(points[i].x, points[i].z, points[i - 1].x, points[i - 1].z)
		end
		y[i] = hauteur(points[i].x, points[i].z)
	end
	local haut, bas = table.clone(y), table.clone(y)
	for i = 2, n do
		local d = PENTE_AXE * (s[i] - s[i - 1])
		haut[i], bas[i] = math.max(haut[i], haut[i - 1] - d), math.min(bas[i], bas[i - 1] + d)
	end
	for i = n - 1, 1, -1 do
		local d = PENTE_AXE * (s[i + 1] - s[i])
		haut[i], bas[i] = math.max(haut[i], haut[i + 1] - d), math.min(bas[i], bas[i + 1] + d)
	end
	local sortie = {}
	for i = 1, n do
		sortie[i] = (haut[i] + bas[i]) / 2
		for _, f in fixes do
			local ecart = PENTE_AXE * math.abs(s[i] - (if f.bout == "debut" then 0 else s[n]))
			sortie[i] = math.clamp(sortie[i], f.y - ecart, f.y + ecart)
		end
	end
	return sortie
end

function M.creer(lieu, hauteur)
	local doux = VilleGeo.terrasser(hauteur, lieu.centre.x, lieu.centre.z, lieu.rayon)
	local place = lieu.place
	local yPlace = doux(place.x, place.z)
	local index = VilleGeo.index(32)
	for _, voie in lieu.voies do
		if table.find(lieu.axes, voie.nom) then
			local points = VilleGeo.courbe(voie.points, PAS, false)
			local fixes = {}
			local a, b = points[1], points[#points]
			if VilleGeo.dist(a.x, a.z, place.x, place.z) < 8 then
				table.insert(fixes, { bout = "debut", y = yPlace })
			elseif voie.depart then
				table.insert(fixes, { bout = "debut", y = voie.depart })
			end
			if VilleGeo.dist(b.x, b.z, place.x, place.z) < 8 then
				table.insert(fixes, { bout = "fin", y = yPlace })
			end
			local y = profil(points, doux, fixes)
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
	return function(x, z)
		local h = doux(x, z)
		-- Moyenne des points d'axe proches, pondérée : deux branches d'un lacet se partagent le versant entre elles.
		local mieux, somme, poids = math.huge, 0, 0
		index.pres(x, z, PORTEE, function(p)
			local d = math.max(VilleGeo.dist(x, z, p.x, p.z) - p.demi, 0)
			if d < mieux then
				mieux = d
			end
			local w = 1 / (1 + d) ^ 4
			somme += w * p.y
			poids += w
			return nil
		end)
		if poids > 0 and mieux < PORTEE then
			local y = somme / poids
			local jeu = math.max(0, mieux - BANQUETTE) * TALUS
			h = math.clamp(h, y - jeu, y + jeu)
		end
		local d = VilleGeo.dist(x, z, place.x, place.z) - place.r
		if d < PLACE then
			local t = math.clamp(d / PLACE, 0, 1)
			t = t * t * (3 - 2 * t)
			h = yPlace + (h - yPlace) * t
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

return M
