--!strict
--!native
--!optimize 2
-- Fabrique les tableaux d'un morceau de terrain, une rangée à la fois, pour tenir le budget d'une image.
-- Même formule que tools/monde_gen/40_zone_terrain.luau : les morceaux se raccordent au terrain déjà sculpté.
-- Logique pure : la lecture de la carte, les sols et les matières (Enum) sont injectés.

export type Rect = { x0: number, x1: number, z0: number, z1: number }
export type Lecteur = {
	sample: (
		x: number,
		z: number
	) -> (number, number?, any, number, number, number, number, any),
	biome: (x: number, z: number) -> string?,
}
export type Sols = {
	pick: (
		biome: string?,
		x: number,
		z: number,
		dx: number,
		dz: number,
		shore: number,
		wet: boolean,
		axis: number?,
		half: number?,
		way: string?
	) -> any,
}
export type Outils = {
	lecteur: Lecteur,
	sols: Sols,
	matieres: any, -- nom de sol vers la valeur du canal (Enum.Material, ou numéro d'emplacement)
	air: any,
	voxel: number,
	epaisseur: number,
	vides: { any }, -- TerrainContinentData.Vide
}
export type Resultat = {
	x0: number,
	y0: number,
	z0: number,
	largeur: number, -- cases
	hauteur: number,
	profondeur: number,
	matieres: { any },
	solides: { any },
	liquides: { any },
}
export type Chantier = {
	outils: Outils,
	resultat: Resultat,
	rangee: number,
	pret: boolean,
	hauteurs: { { number } },
	niveaux: { { number | false } },
	rives: { { any } },
	bas: number,
	haut: number,
	vides: { any },
}

local PLANCHER_VIDE = 12 -- roche laissée sous un vide (studs)
local VIDE_MARGE = 8 -- la roche autour d'un vide déborde d'autant (studs)
local SEUIL = 0.004 -- en deçà, une case est vide

local TerrainContinentMorceau = {}

-- Boîte englobante d'un vide.
local function bornes(v: any): (number, number, number, number, number, number)
	if v.type == "sphere" then
		return v.x - v.r, v.x + v.r, v.y - v.r, v.y + v.r, v.z - v.r, v.z + v.r
	elseif v.type == "capsule" then
		return math.min(v.x, v.x2) - v.r,
			math.max(v.x, v.x2) + v.r,
			math.min(v.y, v.y2) - v.r,
			math.max(v.y, v.y2) + v.r,
			math.min(v.z, v.z2) - v.r,
			math.max(v.z, v.z2) + v.r
	end
	return v.x - v.dx / 2,
		v.x + v.dx / 2,
		v.y - v.dy / 2,
		v.y + v.dy / 2,
		v.z - v.dz / 2,
		v.z + v.dz / 2
end

-- Distance à la paroi : négative dans le vide.
local function distance(v: any, x: number, y: number, z: number): number
	if v.type == "boite" then
		local qx = math.abs(x - v.x) - v.dx / 2
		local qy = math.abs(y - v.y) - v.dy / 2
		local qz = math.abs(z - v.z) - v.dz / 2
		local ox, oy, oz = math.max(qx, 0), math.max(qy, 0), math.max(qz, 0)
		return math.sqrt(ox * ox + oy * oy + oz * oz) + math.min(math.max(qx, qy, qz), 0)
	end
	local px, py, pz = x - v.x, y - v.y, z - v.z
	if v.type == "capsule" then
		local ax, ay, az = v.x2 - v.x, v.y2 - v.y, v.z2 - v.z
		local carre = ax * ax + ay * ay + az * az
		local t = if carre > 0 then math.clamp((px * ax + py * ay + pz * az) / carre, 0, 1) else 0
		px, py, pz = px - ax * t, py - ay * t, pz - az * t
	end
	return math.sqrt(px * px + py * py + pz * pz) - v.r
end

function TerrainContinentMorceau.ouvrir(outils: Outils, rect: Rect): Chantier
	local voxel = outils.voxel
	local proches = {}
	for _, v in outils.vides do
		local x0, x1, _, _, z0, z1 = bornes(v)
		if
			x1 + VIDE_MARGE > rect.x0
			and x0 - VIDE_MARGE < rect.x1
			and z1 + VIDE_MARGE > rect.z0
			and z0 - VIDE_MARGE < rect.z1
		then
			table.insert(proches, v)
		end
	end
	local largeur = math.round((rect.x1 - rect.x0) / voxel)
	return {
		outils = outils,
		resultat = {
			x0 = rect.x0,
			y0 = 0,
			z0 = rect.z0,
			largeur = largeur,
			hauteur = 0,
			profondeur = math.round((rect.z1 - rect.z0) / voxel),
			matieres = table.create(largeur),
			solides = table.create(largeur),
			liquides = table.create(largeur),
		},
		rangee = 0,
		pret = false,
		hauteurs = table.create(largeur + 2),
		niveaux = table.create(largeur + 2),
		rives = table.create(largeur + 2),
		bas = math.huge,
		haut = -math.huge,
		vides = proches,
	}
end

-- Une rangée de lecture, avec une colonne de marge de chaque côté pour la pente réelle.
local function lire(c: Chantier, a: number)
	local r, voxel, sample = c.resultat, c.outils.voxel, c.outils.lecteur.sample
	local d = r.profondeur
	local hauteurs, niveaux, rives =
		table.create(d + 2, 0) :: { number },
		table.create(d + 2, false) :: { any },
		table.create(d + 2) :: { any }
	local x = r.x0 + (a - 0.5) * voxel
	local bas, haut = c.bas, c.haut
	for b = 0, d + 1 do
		local h, niveau, _, _, rive, axe, demi, route = sample(x, r.z0 + (b - 0.5) * voxel)
		hauteurs[b + 1], niveaux[b + 1] = h, niveau or false
		rives[b + 1] = { rive, axe, demi, route }
		bas, haut = math.min(bas, h), math.max(haut, h, niveau or h)
	end
	c.bas, c.haut = bas, haut
	c.hauteurs[a + 1], c.niveaux[a + 1], c.rives[a + 1] = hauteurs, niveaux, rives
end

local function cadrer(c: Chantier)
	local r, voxel = c.resultat, c.outils.voxel
	local base = math.floor(c.bas / voxel) - c.outils.epaisseur
	for _, v in c.vides do
		local _, _, y0 = bornes(v)
		base = math.min(base, math.floor((y0 - PLANCHER_VIDE) / voxel))
	end
	r.y0 = base * voxel
	r.hauteur = math.ceil(c.haut / voxel) + 2 - base
end

-- Une tranche de cases : matière, plein et eau.
local function remplir(c: Chantier, a: number)
	local r, outils = c.resultat, c.outils
	local voxel, epaisseur, air = outils.voxel, outils.epaisseur, outils.air
	local d, tall, base = r.profondeur, r.hauteur, r.y0 // voxel
	local lift = voxel / 2 -- Roblox dessine la surface une demi-case plus haut que l'occupation ; pas l'eau
	local matieres, solides, liquides = table.create(tall), table.create(tall), table.create(tall)
	for y = 1, tall do
		matieres[y], solides[y], liquides[y] =
			table.create(d, air), table.create(d, 0), table.create(d, 0)
	end
	local avant, ici, apres = c.hauteurs[a], c.hauteurs[a + 1], c.hauteurs[a + 2]
	local niveaux, rives = c.niveaux[a + 1], c.rives[a + 1]
	local x = r.x0 + (a - 0.5) * voxel
	for b = 1, d do
		local h, niveau = ici[b + 1], niveaux[b + 1]
		local z = r.z0 + (b - 0.5) * voxel
		local dx = (apres[b + 1] - avant[b + 1]) / (2 * voxel)
		local dz = (ici[b + 2] - ici[b]) / (2 * voxel)
		local rive = rives[b + 1]
		local matiere = outils.matieres[outils.sols.pick(
			outils.lecteur.biome(x, z),
			x,
			z,
			dx,
			dz,
			rive[1],
			niveau ~= false and niveau > h,
			rive[2],
			rive[3],
			rive[4]
		)]
		local surface = math.floor(h / voxel) - base + 1
		local depuis = surface - epaisseur
		local creux = false
		for _, v in c.vides do
			local x0, x1, y0, _, z0, z1 = bornes(v)
			if
				x > x0 - VIDE_MARGE
				and x < x1 + VIDE_MARGE
				and z > z0 - VIDE_MARGE
				and z < z1 + VIDE_MARGE
			then
				creux = true
				depuis = math.min(depuis, math.floor((y0 - PLANCHER_VIDE) / voxel) - base + 1)
			end
		end
		for y = math.max(1, depuis), tall do
			local centre = (base + y - 0.5) * voxel
			local plein = math.clamp(0.5 + (h - lift - centre) / voxel, 0, 1)
			local dedans = false
			if creux then
				for _, v in c.vides do
					local e = distance(v, x, centre, z)
					dedans = dedans or e < voxel / 2
					plein = math.min(plein, math.clamp(0.5 + e / voxel, 0, 1))
				end
			end
			if plein > SEUIL then
				matieres[y][b] = matiere
				solides[y][b] = plein
			end
			if type(niveau) == "number" and plein < 1 then
				if not dedans then
					local eau = math.clamp(0.5 + (niveau - centre) / voxel, 0, 1)
					if eau > SEUIL then
						liquides[y][b] = eau
					end
				end
			elseif plein <= SEUIL and not dedans then
				break
			end
		end
	end
	r.matieres[a], r.solides[a], r.liquides[a] = matieres, solides, liquides
end

-- Avance d'une rangée ; vrai quand le morceau est prêt à écrire.
function TerrainContinentMorceau.avancer(c: Chantier): boolean
	if c.pret then
		return true
	end
	local largeur = c.resultat.largeur
	if c.rangee <= largeur + 1 then
		lire(c, c.rangee)
		if c.rangee == largeur + 1 then
			cadrer(c)
		end
	else
		remplir(c, c.rangee - largeur - 1)
		c.pret = c.rangee == 2 * largeur + 1
	end
	c.rangee += 1
	return c.pret
end

return TerrainContinentMorceau
