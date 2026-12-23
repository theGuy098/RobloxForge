--!strict
-- Contrôles d'un plan de ville : chevauchements, portes, passage d'un personnage, pentes, budget d'affichage.
-- Logique pure ; utilisée par les tests et par tools/monde_gen/villes_plan.luau.

local VilleGeo = require("./VilleGeo")
local VillePlan = require("./VillePlan")

local VilleControle = {}

local PORTE_RUE = 13 -- studs : distance maximale entre une porte et le bord de la chaussée
local JOINT = 0.1 -- studs : recouvrement toléré entre mitoyens (arrondi, invisible)
local CASE = 2 -- studs : maille du contrôle de passage
local CORPS = 2 -- studs : demi-largeur gardée autour d'un personnage
local ENCEINTE_DEMI = 4 -- studs : demi-épaisseur du rempart

local dist = VilleGeo.dist

type Echantillon = { x: number, z: number, demi: number, rang: number, nom: string }

-- Rend la liste des défauts (vide si le plan est bon) et les mesures.
function VilleControle.controler(
	plan: VillePlan.Plan,
	lieu: any,
	hauteur: (number, number) -> number
): ({ string }, { [string]: number })
	local defauts: { string } = {}
	local fixes = VilleGeo.rects(lieu.fixes)
	local bats = VilleGeo.index(40) :: VilleGeo.Index<number>
	for i, b in plan.batiments do
		bats.ajouter(b.x, b.z, i)
	end
	local rues = VilleGeo.index(24) :: VilleGeo.Index<Echantillon>
	local longueurRues, penteMax = 0, 0
	for _, rue in plan.rues do
		longueurRues += VilleGeo.longueur(rue.points)
		for i, p in rue.points do
			rues.ajouter(
				p.x,
				p.z,
				{ x = p.x, z = p.z, demi = rue.largeur / 2, rang = rue.rang, nom = rue.nom }
			)
			local q = rue.points[i + 2]
			if q ~= nil and hauteur(p.x, p.z) > VillePlan.EAU then
				local ecart = math.abs(hauteur(p.x, p.z) - hauteur(q.x, q.z))
				penteMax = math.max(penteMax, ecart / math.max(dist(p.x, p.z, q.x, q.z), 4))
			end
		end
	end

	local doublon, deniveleMax = math.huge, 0
	for i, b in plan.batiments do
		local r = b :: any
		local ou = `{math.round(b.x)},{math.round(b.z)}`
		deniveleMax = math.max(deniveleMax, b.denivele)
		bats.pres(b.x, b.z, 60, function(k)
			if k > i and VilleGeo.chevauche(r, plan.batiments[k] :: any, -JOINT) then
				table.insert(
					defauts,
					`chevauchement {b.modele} / {plan.batiments[k].modele} en {ou}`
				)
			end
			return nil
		end)
		for k = i + 1, #plan.batiments do
			local autre = plan.batiments[k]
			if autre.modele == b.modele then
				doublon = math.min(doublon, dist(b.x, b.z, autre.x, autre.z))
			end
		end
		rues.pres(b.x, b.z, 60, function(s)
			if VilleGeo.distance(r, s.x, s.z) < s.demi then
				table.insert(defauts, `{b.modele} empiète sur {s.nom} en {ou}`)
				return true
			end
			return nil
		end)
		if b.rue > 0 then
			local px, pz = VilleGeo.versMonde(r, b.porte, -b.d / 2)
			local desservie = rues.pres(px, pz, 40, function(s)
				return dist(px, pz, s.x, s.z) < s.demi + PORTE_RUE
			end)
			if not desservie then
				table.insert(defauts, `porte sans rue : {b.modele} en {ou}`)
			end
		end
		for _, camp in lieu.camps do
			if VilleGeo.distance(r, camp.x, camp.z) < camp.r then
				table.insert(defauts, `{b.modele} dans le repaire {camp.nom}`)
			end
		end
		for _, p in plan.parvis do
			if VilleGeo.chevauche(r, p, 0) then
				table.insert(defauts, `{b.modele} empiète sur un parvis en {ou}`)
			end
		end
		for k, f in fixes do
			if VilleGeo.chevauche(r, f, 0) then
				table.insert(defauts, `{b.modele} recouvre {lieu.fixes[k].nom}`)
			end
		end
	end

	-- Passage d'un personnage : remplissage depuis la place.
	local R = lieu.rayon * 1.3 -- le contour ondule jusqu'à 17 % au-delà du rayon
	local n = math.ceil(2 * R / CASE)
	local x0, z0 = lieu.centre.x - R, lieu.centre.z - R
	local e = lieu.enceinte
	local libre: { boolean } = table.create(n * n, false)
	local depart, mieux = 1, math.huge
	local ouvertes = 0
	for i = 0, n - 1 do
		for k = 0, n - 1 do
			local x, z = x0 + (i + 0.5) * CASE, z0 + (k + 0.5) * CASE
			local bloque = hauteur(x, z) < 0
				or bats.pres(x, z, 36, function(j)
					return VilleGeo.distance(plan.batiments[j] :: any, x, z) < CORPS
				end)
			for _, f in fixes do
				bloque = bloque or VilleGeo.distance(f, x, z) < 1
			end
			if not bloque and e ~= nil and math.abs(dist(x, z, e.x, e.z) - e.r) < ENCEINTE_DEMI then
				-- L'enceinte ne s'ouvre qu'au droit des rues principales : ce sont ses portes.
				bloque = not rues.pres(x, z, 16, function(s)
					return s.rang == 1 and dist(x, z, s.x, s.z) < s.demi - 1
				end)
			end
			if not bloque then
				local cle = i * n + k + 1
				libre[cle] = true
				ouvertes += 1
				local d = dist(x, z, lieu.place.x, lieu.place.z)
				if d < mieux then
					depart, mieux = cle, d
				end
			end
		end
	end
	local vu: { boolean } = table.create(n * n, false)
	vu[depart] = true
	local atteintes = 1
	VilleGeo.inonder(n, depart, function(cle)
		if vu[cle] or not libre[cle] then
			return false
		end
		vu[cle] = true
		atteintes += 1
		return true
	end)
	local function atteint(x: number, z: number, portee: number): boolean
		for i = math.floor((x - portee - x0) / CASE), math.floor((x + portee - x0) / CASE) do
			for k = math.floor((z - portee - z0) / CASE), math.floor((z + portee - z0) / CASE) do
				if i >= 0 and k >= 0 and i < n and k < n and vu[i * n + k + 1] then
					return true
				end
			end
		end
		return false
	end
	local impasses = 0
	for _, rue in plan.rues do
		impasses += if rue.nom == "Impasse" then 1 else 0
	end
	local boutiques, bati, publics = 0, 0, 0
	for _, b in plan.batiments do
		boutiques += if b.role == "boutique" then 1 else 0
		publics += if b.role == "public" then 1 else 0
		bati += b.w * b.d
		local px, pz = VilleGeo.versMonde(b :: any, b.porte, -b.d / 2 - CORPS - 1)
		if b.rue > 0 and not atteint(px, pz, 2) then
			table.insert(
				defauts,
				`porte inaccessible : {b.modele} en {math.round(b.x)},{math.round(b.z)}`
			)
		end
	end
	for _, p in plan.parvis do
		if not atteint(p.x, p.z, 4) then
			table.insert(defauts, `parvis inaccessible en {p.x},{p.z}`)
		end
	end
	for _, p in lieu.points do
		if dist(p.x, p.z, lieu.centre.x, lieu.centre.z) < R - 4 and not atteint(p.x, p.z, 3) then
			table.insert(defauts, `poste inaccessible en {p.x},{p.z}`)
		end
	end

	return defauts,
		{
			batiments = #plan.batiments,
			boutiques = boutiques,
			publics = publics,
			rues = #plan.rues,
			impasses = impasses,
			longueurRues = longueurRues,
			penteRueMax = penteMax,
			deniveleMax = deniveleMax,
			parcs = #plan.parcs,
			parvis = #plan.parvis,
			champs = #plan.champs,
			arbres = #plan.arbres,
			ilots = #plan.ilots,
			doublonMin = doublon,
			densiteBatie = bati / (math.pi * lieu.rayon ^ 2 * lieu.aplati),
			accessible = atteintes / ouvertes,
		}
end

-- Triangles et pièces de bâtiments affichés depuis un point : îlots proches complets (3 pièces par bâtiment), autres
-- en version lointaine (1 pièce). `demiAngle` : demi-champ horizontal ; le pire de 12 regards est rendu.
function VilleControle.charge(
	plan: VillePlan.Plan,
	x: number,
	z: number,
	proche: number,
	portee: number,
	demiAngle: number
): (number, number)
	local pire, objets = 0, 0
	for regard = 0, 11 do
		local cap = regard / 12 * 2 * math.pi
		local tris, n = 0, 0
		for _, b in plan.batiments do
			local d = dist(b.x, b.z, x, z)
			local ecart =
				math.abs((math.atan2(b.z - z, b.x - x) - cap + math.pi) % (2 * math.pi) - math.pi)
			if d < portee and (d < 40 or ecart < demiAngle) then
				local ilot = plan.ilots[b.ilot]
				if dist(ilot.x, ilot.z, x, z) < proche + VillePlan.ILOT_MAX / 2 then
					tris += b.tris
					n += 3
				else
					tris += b.loin
					n += 1
				end
			end
		end
		if tris > pire then
			pire, objets = tris, n
		end
	end
	return pire, objets
end

return VilleControle
