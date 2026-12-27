--!nocheck
-- Mobilier d'un quartier d'Auréval, déduit de son plan : lampadaires au bord des grandes rues, fontaine, étals, bancs,
-- charrettes. Rend une liste { nom, x, z, yaw (degrés, façade -Z) }. Déterministe. Rien sur la chaussée ni devant une porte.
local VilleGeo = require("../../../src/shared/logic/VilleGeo")

local ETALS =
	{ "etal_fruits", "etal_tissus", "etal_poisson", "etal_herbes", "etal_boulanger", "etal_armes" }
local PAS_LAMPE = { 60, 84 } -- studs entre deux lampadaires, par rang de rue
-- Centre de place et compositions propres à chaque quartier : { nom, x, z, yaw }.
local PROPRES = {
	portes = {
		{ "abreuvoir", -1040, 1456, 15 },
		{ "charrette_foin", -1062, 1510, 60 },
		{ "charrette", -724, 1452, -40 },
		{ "puits_couvert", -590, 1420, 0 },
		{ "panneau_route", -800, 1452, 30 },
	},
	grand_marche = { { "kiosque", -575, -350, 0 }, { "fontaine_bassin_jets", -885, -600, 20 } },
	enclumes = {
		{ "fontaine_bassin_jets", -2860, -745, 0 },
		{ "caisses_pile", -3104, -846, 20 },
		{ "tonneaux_pile", -3078, -828, 80 },
		{ "charrette", -2836, -930, 35 },
		{ "caisses_pile", -2820, -944, -30 },
	},
	faubourg_sud = { { "abreuvoir", -738, 838, 60 }, { "charrette_foin", -792, 866, 25 } },
	faubourg_nord = { { "puits_couvert", -752, 356, 0 } },
}
local CENTRE = {
	portes = "statue_cavalier",
	grand_marche = "fontaine_vasque",
	enclumes = "statue_heros",
	faubourg_sud = "fontaine_statue",
	faubourg_nord = "statue_lion",
}
local NOMBRE_ETALS =
	{ portes = 6, grand_marche = 22, enclumes = 6, faubourg_sud = 4, faubourg_nord = 0 }

return function(lieu, plan, tailles)
	local sortie, poses = {}, {}
	local rues, batis = VilleGeo.index(24), VilleGeo.index(40)
	for n, rue in plan.rues do
		for _, p in rue.points do
			rues.ajouter(p.x, p.z, { x = p.x, z = p.z, demi = rue.largeur / 2, rue = n })
		end
	end
	for _, b in plan.batiments do
		batis.ajouter(b.x, b.z, b)
	end
	local place = lieu.place
	-- Place un objet s'il ne gêne ni bâtiment, ni porte, ni voisin. `chaussee` : rue tolérée (ou nil).
	local function poser(nom, x, z, yaw, chaussee, surPlace)
		local t = tailles[nom]
		local r = { x = x, z = z, w = t[1], d = t[2], yaw = math.rad(yaw) }
		for _, f in lieu.fixes do
			if
				VilleGeo.chevauche(
					r,
					{ x = f.x, z = f.z, w = f.w, d = f.d, yaw = math.rad(f.yaw) },
					6
				)
			then
				return false
			end
		end
		for _, o in poses do
			if VilleGeo.chevauche(r, o, 2.5) then
				return false
			end
		end
		local gene = batis.pres(x, z, 60, function(b)
			local px, pz = VilleGeo.versMonde(b, b.porte, -b.d / 2 - 3)
			return VilleGeo.chevauche(r, b, 0.8) or VilleGeo.distance(r, px, pz) < 3
		end) or (not surPlace and rues.pres(x, z, 30, function(s)
			return s.rue ~= chaussee and VilleGeo.distance(r, s.x, s.z) < s.demi + 0.5
		end))
		if gene then
			return false
		end
		table.insert(poses, r)
		table.insert(sortie, { nom = nom, x = x, z = z, yaw = yaw })
		return true
	end

	-- 1. Place : au centre une fontaine ou une statue, un anneau d'étals ouvert au droit des rues, des bancs.
	local cz = place.z
	if lieu.id == "grand_marche" then
		cz = place.z + 14 -- la halle réservée occupe le nord de la place
	end
	if lieu.id ~= "enclumes" then
		poser(CENTRE[lieu.id], place.x, cz, 180, nil, true)
	else
		poser(CENTRE[lieu.id], place.x + 14, cz + 8, 180, nil, true)
	end
	local function vers(x, z)
		return math.deg(VilleGeo.yawVers(place.x - x, cz - z))
	end
	local function surAxe(x, z, marge)
		-- Vrai devant l'arrivée d'une rue : ce couloir reste libre.
		return rues.pres(x, z, place.r, function(s)
			local d = VilleGeo.dist(s.x, s.z, place.x, place.z)
			if plan.rues[s.rue].boucle or d < place.r - 4 or d > place.r + 14 then
				return false
			end
			local a = math.atan2(s.z - place.z, s.x - place.x)
				- math.atan2(z - place.z, x - place.x)
			a = math.abs((a + math.pi) % (2 * math.pi) - math.pi)
			return a * VilleGeo.dist(x, z, place.x, place.z) < s.demi * 0.7 + marge
		end)
	end
	local voulus = NOMBRE_ETALS[lieu.id]
	local n = 0
	for _, anneau in { 0.72, 0.47 } do
		local r = place.r * anneau
		local pas = 23 / r
		for k = 0, math.floor(2 * math.pi / pas) - 1 do
			local a = k * pas + 0.13
			local x, z = place.x + r * math.cos(a), place.z + r * math.sin(a)
			if n < voulus and not surAxe(x, z, 8) then
				-- Léger désordre : un marché n'est pas une couronne parfaite.
				local jeu = 9 * math.noise(x / 13, z / 13, 3.3)
				if poser(ETALS[n % #ETALS + 1], x, z, vers(x, z) + jeu * 2, nil, true) then
					n += 1
				end
			end
		end
	end
	for k = 0, 11 do
		local a = k / 12 * 2 * math.pi + 0.3
		local x, z = place.x + (place.r - 5) * math.cos(a), place.z + (place.r - 5) * math.sin(a)
		if not surAxe(x, z, 5) then
			poser(
				if k % 3 == 0 then "banc_pierre" elseif k % 3 == 1 then "arbre_pot" else "jardiniere",
				x,
				z,
				vers(x, z),
				nil,
				true
			)
		end
	end
	for _, o in PROPRES[lieu.id] do
		poser(o[1], o[2], o[3], o[4], nil, true)
	end

	-- 2. Rues : lampadaires en quinconce contre le bord de la chaussée, de temps en temps un banc ou une jardinière.
	for numero, rue in plan.rues do
		local pas = PAS_LAMPE[rue.rang]
		if pas == nil then
			continue
		end
		local s, prochain, cote, rang = 0, pas * 0.4, 1, 0
		for i = 2, #rue.points do
			local p, o = rue.points[i], rue.points[i - 1]
			s += VilleGeo.dist(p.x, p.z, o.x, o.z)
			if s < prochain or VilleGeo.dist(p.x, p.z, place.x, place.z) < place.r + 6 then
				continue
			end
			local tx, tz = VilleGeo.tangente(rue.points, i)
			local e = cote * (rue.largeur / 2 - 1.9)
			local nx, nz = -tz, tx
			local yaw = math.deg(VilleGeo.yawVers(-nx * cote, -nz * cote))
			if poser("lampadaire_fer", p.x + nx * e, p.z + nz * e, yaw, numero) then
				rang += 1
				if rang % 3 == 0 then
					local q = rue.points[math.min(i + 3, #rue.points)]
					poser(
						if rang % 2 == 0 then "banc_fer" else "jardiniere",
						q.x + nx * e,
						q.z + nz * e,
						yaw,
						numero
					)
				end
				cote, prochain = -cote, s + pas
			end
		end
	end
	return sortie
end
