--!strict
-- Pieds posés pour de vrai : plie chaque patte pour que le pied aille au point demandé par la pose, avec les longueurs
-- réelles du modèle. Une pose « vivante » porte des entrées « Sol<patte> » (Outils.sol) ; les autres poses n'en ont
-- pas et passent sans changement. Calcul pur, sans API Roblox : ModelAnimator et l'outil d'aperçu s'en servent.
-- Rotations : comme CFrame.fromOrientation (ry, puis rx, puis rz). Matrices : 9 nombres, ligne par ligne.

local Types = require("../../../data/monstres/types")

type Pose = Types.Pose
type Transform = Types.Transform
type Mat = { number }

export type Pied = { avant: number, arriere: number, bas: number } -- boîte du pied autour de sa cheville
export type Geometrie = {
	hauteur: number,
	pivots: { [string]: { number } }, -- repos, repère du modèle, studs
	parents: { [string]: string },
	pieds: { [string]: Pied },
}

type Membre = {
	sol: string,
	parent: string,
	haut: string,
	milieu: string,
	bas: string,
	hanche: { number }, -- décalage hanche dans le parent
	a: { number }, -- hanche -> genou
	b: { number }, -- genou -> cheville
	cheville: { number },
	longueur: number,
	sens: number, -- côté où plie le genou
	pied: Pied?,
}
export type Appuis = { hauteur: number, chaine: { string }, parents: { [string]: string }, pivots: { [string]: { number } }, membres: { Membre } }

local Appuis = {}

local MEMBRES = {
	{ "AvG", "EpauleAvG", "CoudeAvG", "PatteAvG", -1 },
	{ "AvD", "EpauleAvD", "CoudeAvD", "PatteAvD", -1 },
	{ "ArG", "HancheArG", "GenouArG", "PatteArG", 1 },
	{ "ArD", "HancheArD", "GenouArD", "PatteArD", 1 },
	{ "G", "HancheG", "GenouG", "PiedG", 1 },
	{ "D", "HancheD", "GenouD", "PiedD", 1 },
}
-- En dessous de cet angle au repos, la patte est droite : le genou plie du côté anatomique donné par MEMBRES.
local PLI_NET = 0.12
-- Une patte n'est jamais tendue à fond : le genou garderait un claquement.
local TENDUE = 0.992
-- Le corps peut s'abaisser d'autant (part de la longueur de patte) pour que le pied atteigne son appui.
local BAISSE_MAX = 0.55
-- Une patte ne se replie pas plus que cela (part de sa longueur) : au-delà la hanche se retourne d'une image à l'autre.
local PLIEE = 0.5

local function rotation(rx: number, ry: number, rz: number): Mat
	local cx, sx, cy, sy, cz, sz =
		math.cos(rx), math.sin(rx), math.cos(ry), math.sin(ry), math.cos(rz), math.sin(rz)
	return {
		cy * cz + sy * sx * sz,
		sy * sx * cz - cy * sz,
		sy * cx,
		cx * sz,
		cx * cz,
		-sx,
		cy * sx * sz - sy * cz,
		sy * sz + cy * sx * cz,
		cy * cx,
	}
end
Appuis.rotation = rotation

local function produit(a: Mat, b: Mat): Mat
	return {
		a[1] * b[1] + a[2] * b[4] + a[3] * b[7],
		a[1] * b[2] + a[2] * b[5] + a[3] * b[8],
		a[1] * b[3] + a[2] * b[6] + a[3] * b[9],
		a[4] * b[1] + a[5] * b[4] + a[6] * b[7],
		a[4] * b[2] + a[5] * b[5] + a[6] * b[8],
		a[4] * b[3] + a[5] * b[6] + a[6] * b[9],
		a[7] * b[1] + a[8] * b[4] + a[9] * b[7],
		a[7] * b[2] + a[8] * b[5] + a[9] * b[8],
		a[7] * b[3] + a[8] * b[6] + a[9] * b[9],
	}
end
Appuis.produit = produit

local function applique(m: Mat, x: number, y: number, z: number): (number, number, number)
	return m[1] * x + m[2] * y + m[3] * z,
		m[4] * x + m[5] * y + m[6] * z,
		m[7] * x + m[8] * y + m[9] * z
end
Appuis.applique = applique

-- Produit par la transposée de m (rotation inverse).
local function inverse(m: Mat, x: number, y: number, z: number): (number, number, number)
	return m[1] * x + m[4] * y + m[7] * z,
		m[2] * x + m[5] * y + m[8] * z,
		m[3] * x + m[6] * y + m[9] * z
end

local function transposee(m: Mat): Mat
	return { m[1], m[4], m[7], m[2], m[5], m[8], m[3], m[6], m[9] }
end

-- Prépare un modèle : nil s'il n'a aucune patte à trois segments. `exclure` : pattes à ne pas toucher.
function Appuis.preparer(geo: Geometrie, exclure: { [string]: boolean }?): Appuis?
	local membres: { Membre } = {}
	local voulus: { [string]: boolean } = {}
	for _, m in MEMBRES do
		local sol, haut, milieu, bas = m[1] :: string, m[2] :: string, m[3] :: string, m[4] :: string
		local h, g, c = geo.pivots[haut], geo.pivots[milieu], geo.pivots[bas]
		local parent = geo.parents[haut]
		local p = if parent then geo.pivots[parent] else nil
		if
			h
			and g
			and c
			and p
			and geo.parents[milieu] == haut
			and geo.parents[bas] == milieu
			and not (exclure and exclure[sol])
		then
			local a = { g[1] - h[1], g[2] - h[2], g[3] - h[3] }
			local b = { c[1] - g[1], c[2] - g[2], c[3] - g[3] }
			local longueur = math.sqrt(a[1] ^ 2 + a[2] ^ 2 + a[3] ^ 2)
				+ math.sqrt(b[1] ^ 2 + b[2] ^ 2 + b[3] ^ 2)
			local phi = math.atan2(a[3] * b[2] - a[2] * b[3], a[2] * b[2] + a[3] * b[3])
			table.insert(membres, {
				sol = "Sol" .. sol,
				parent = parent,
				haut = haut,
				milieu = milieu,
				bas = bas,
				hanche = { h[1] - p[1], h[2] - p[2], h[3] - p[3] },
				a = a,
				b = b,
				cheville = c,
				longueur = longueur,
				sens = if math.abs(phi) >= PLI_NET then math.sign(phi) else m[5] :: number,
				pied = geo.pieds[bas],
			})
			local nom: string? = parent
			while nom do
				voulus[nom] = true
				nom = geo.parents[nom]
			end
		end
	end
	if #membres == 0 then
		return nil
	end
	-- Ancêtres des pattes, du parent à l'enfant.
	local chaine: { string } = {}
	local faits: { [string]: boolean } = {}
	local function range(nom: string)
		if faits[nom] then
			return
		end
		faits[nom] = true
		local parent = geo.parents[nom]
		if parent then
			range(parent)
		end
		table.insert(chaine, nom)
	end
	for nom in voulus do
		range(nom)
	end
	return {
		hauteur = geo.hauteur,
		chaine = chaine,
		parents = geo.parents,
		pivots = geo.pivots,
		membres = membres,
	}
end

-- Place de la cheville quand le pied, incliné, garde son point de contact (pointe ou talon) là où il est.
local function cheville(m: Membre, tangage: number): (number, number)
	local pied = m.pied
	if pied == nil or tangage == 0 then
		return 0, 0
	end
	local c, s = math.cos(tangage), math.sin(tangage)
	-- Pointe en l'air : le talon porte ; talon en l'air : la pointe porte.
	local coin = if tangage > 0 then pied.arriere else pied.avant
	local y = pied.bas * c - coin * s
	local z = pied.bas * s + coin * c
	return pied.bas - y, coin - z
end

-- Pièces mesurées par ModelAnimator.colle. Pieds posés par calcul : seul le tronc peut encore relever le corps.
local TRONC: { [string]: boolean } =
	{ Bassin = true, Colonne = true, Poitrine = true, Corps = true, Cou = true, Tete = true, Machoire = true }
function Appuis.estTronc(articulation: string): boolean
	return TRONC[articulation] == true
end

-- Mort : un chapeau, une lance ou une cape s'enfonce un peu dans l'herbe au lieu de tenir le corps en l'air.
local MEMBRE = { "^Epaule", "^Coude", "^Main", "^Poing", "^Patte", "^Hanche", "^Genou", "^Pied", "^S%d$", "^Cuisse", "^Tarse" }
function Appuis.compteMort(articulation: string): boolean
	if TRONC[articulation] then
		return true
	end
	for _, motif in MEMBRE do
		if string.find(articulation, motif) then
			return true
		end
	end
	return false
end

-- Vrai si la pose fait porter au moins un pied (poids de plus de la moitié).
function Appuis.portent(app: Appuis, pose: Pose): boolean
	for _, m in app.membres do
		local s = pose[m.sol]
		if s and (s.ry or 0) > 0.5 then
			return true
		end
	end
	return false
end

-- Renvoie la pose avec les angles des pattes qui posent les pieds. Sans entrée « Sol », la pose est rendue telle quelle.
function Appuis.resoudre(app: Appuis, pose: Pose): Pose
	local utile = false
	for _, m in app.membres do
		local s = pose[m.sol]
		if s and (s.ry or 0) > 1e-3 then
			utile = true
			break
		end
	end
	if not utile then
		return pose
	end
	local H = app.hauteur
	local rot: { [string]: Mat } = {}
	local pos: { [string]: { number } } = {}
	for _, nom in app.chaine do
		local t: Transform = pose[nom] or {}
		local r = rotation(t.rx or 0, t.ry or 0, t.rz or 0)
		local parent = app.parents[nom]
		local x, y, z = (t.x or 0) * H, (t.y or 0) * H, (t.z or 0) * H
		if parent then
			local pr, pp = rot[parent], pos[parent]
			local a, b = app.pivots[nom], app.pivots[parent]
			local dx, dy, dz = applique(pr, a[1] - b[1] + x, a[2] - b[2] + y, a[3] - b[3] + z)
			rot[nom] = produit(pr, r)
			pos[nom] = { pp[1] + dx, pp[2] + dy, pp[3] + dz }
		else
			rot[nom] = r
			pos[nom] = { x, y, z }
		end
	end

	-- Vecteur hanche -> cheville voulu, et abaissement du corps nécessaire pour l'atteindre.
	local cibles: { { number } } = {}
	local baisse = 0
	for i, m in app.membres do
		local s: Transform = pose[m.sol] or {}
		local poids = s.ry or 0
		local dy, dz = cheville(m, s.rx or 0)
		local pr, pp = rot[m.parent], pos[m.parent]
		local hx, hy, hz = applique(pr, m.hanche[1], m.hanche[2], m.hanche[3])
		local x = m.cheville[1] + (s.x or 0) * H - pp[1] - hx
		local y = m.cheville[2] + (s.y or 0) * H + dy - pp[2] - hy
		local z = m.cheville[3] + (s.z or 0) * H + dz - pp[3] - hz
		cibles[i] = { x, y, z, poids }
		local portee = m.longueur * TENDUE
		local plat = x * x + z * z
		local haut = math.sqrt(math.max(0, portee * portee - plat))
		baisse = math.max(baisse, math.min(-y - haut, BAISSE_MAX * m.longueur) * poids)
	end

	local sortie: Pose = table.clone(pose)
	if baisse > 0 then
		local r: Transform = table.clone(pose.Racine or {})
		r.y = (r.y or 0) - baisse / H
		sortie.Racine = r
	end
	for i, m in app.membres do
		local cible = cibles[i]
		local poids = cible[4]
		if poids > 1e-3 then
			local pr = rot[m.parent]
			local gx, gy, gz = inverse(pr, cible[1], cible[2] + baisse, cible[3])
			-- Trop près de la hanche : le pied descend le long de la verticale jusqu'à la distance permise.
			local mini = m.longueur * PLIEE
			local lateral = gx * gx + gz * gz
			if lateral + gy * gy < mini * mini then
				gy = -math.sqrt(math.max(0, mini * mini - lateral))
			end
			local a, b = m.a, m.b
			-- Genou : le seul angle (autour de X) qui donne la bonne distance hanche-cheville.
			local A = a[2] * b[2] + a[3] * b[3]
			local B = a[3] * b[2] - a[2] * b[3]
			local d2 = math.min(gx * gx + gy * gy + gz * gz, (m.longueur * TENDUE) ^ 2)
			local C = (
				d2
				- (a[1] ^ 2 + a[2] ^ 2 + a[3] ^ 2)
				- (b[1] ^ 2 + b[2] ^ 2 + b[3] ^ 2)
			)
					/ 2
				- a[1] * b[1]
			local R = math.sqrt(A * A + B * B)
			local genou = math.atan2(B, A) - m.sens * math.acos(math.clamp(C / R, -1, 1))
			genou = math.atan2(math.sin(genou), math.cos(genou))
			local cg, sg = math.cos(genou), math.sin(genou)
			local vx, vy, vz = a[1] + b[1], a[2] + b[2] * cg - b[3] * sg, a[3] + b[2] * sg + b[3] * cg
			-- Hanche : roulis pour l'écart latéral, puis tangage vers la cible.
			local plan = math.max(1e-6, math.sqrt(vx * vx + vy * vy))
			local roulis = -math.acos(math.clamp(gx / plan, -1, 1)) - math.atan2(vy, vx)
			roulis = math.atan2(math.sin(roulis), math.cos(roulis))
			local wy = vx * math.sin(roulis) + vy * math.cos(roulis)
			local tangage = math.atan2(gz, gy) - math.atan2(vz, wy)
			tangage = math.atan2(math.sin(tangage), math.cos(tangage))
			-- Pied : garde l'inclinaison voulue par rapport au sol.
			local s: Transform = pose[m.sol] or {}
			local jambe = produit(pr, produit(rotation(tangage, 0, roulis), rotation(genou, 0, 0)))
			local f = produit(transposee(jambe), rotation(s.rx or 0, 0, 0))
			local px = math.asin(math.clamp(-f[6], -1, 1))
			local py = math.atan2(f[3], f[9])
			local pz = math.atan2(f[4], f[5])
			local function melange(nom: string, rx: number, ry: number, rz: number)
				local t: Transform = pose[nom] or {}
				local k = 1 - poids
				sortie[nom] = {
					x = (t.x or 0) * k,
					y = (t.y or 0) * k,
					z = (t.z or 0) * k,
					rx = (t.rx or 0) * k + rx * poids,
					ry = (t.ry or 0) * k + ry * poids,
					rz = (t.rz or 0) * k + rz * poids,
				}
			end
			melange(m.haut, tangage, 0, roulis)
			melange(m.milieu, genou, 0, 0)
			melange(m.bas, px, py, pz)
		end
	end
	return sortie
end

-- Chaînes accrochées par la tête (serpents : Racine > Tete > S1 ... S7) : remet l'anneau `nom` là où il était au repos
-- en déplaçant toute la chaîne. Le corps reste ainsi au sol et c'est la tête qui bouge. Le décalage de Racine voulu
-- par la pose s'applique ensuite au monstre entier. Lu dans l'entrée « Ancre<nom> » de la pose (ry : poids).
function Appuis.ancrer(geo: Geometrie, pose: Pose, nom: string): Pose
	local ancre = pose["Ancre" .. nom]
	local poids = if ancre then ancre.ry or 0 else 0
	if poids <= 1e-3 or geo.pivots[nom] == nil then
		return pose
	end
	local H = geo.hauteur
	local lignee: { string } = {}
	local os: string? = nom
	while os and geo.parents[os] do
		table.insert(lignee, 1, os)
		os = geo.parents[os]
	end
	local r: Mat = rotation(0, 0, 0)
	local x, y, z = 0, 0, 0
	for _, o in lignee do
		local t: Transform = pose[o] or {}
		local a, b = geo.pivots[o], geo.pivots[geo.parents[o]]
		local dx, dy, dz = applique(
			r,
			a[1] - b[1] + (t.x or 0) * H,
			a[2] - b[2] + (t.y or 0) * H,
			a[3] - b[3] + (t.z or 0) * H
		)
		x, y, z = x + dx, y + dy, z + dz
		r = produit(r, rotation(t.rx or 0, t.ry or 0, t.rz or 0))
	end
	-- Racine' = Racine voulue x (repos de l'anneau) x inverse(place de l'anneau).
	local inv = transposee(r)
	local ix, iy, iz = applique(inv, -x, -y, -z)
	local p = geo.pivots[nom]
	local racine: Transform = pose.Racine or {}
	local m = rotation(racine.rx or 0, racine.ry or 0, racine.rz or 0)
	local tx, ty, tz = applique(m, p[1] + ix, p[2] + iy, p[3] + iz)
	local f = produit(m, inv)
	local sortie: Pose = table.clone(pose)
	local k = 1 - poids
	local function melange(avant: number?, apres: number): number
		return (avant or 0) * k + apres * poids
	end
	sortie.Racine = {
		x = melange(racine.x, (racine.x or 0) + tx / H),
		y = melange(racine.y, (racine.y or 0) + ty / H),
		z = melange(racine.z, (racine.z or 0) + tz / H),
		rx = melange(racine.rx, math.asin(math.clamp(-f[6], -1, 1))),
		ry = melange(racine.ry, math.atan2(f[3], f[9])),
		rz = melange(racine.rz, math.atan2(f[4], f[5])),
	}
	return sortie
end

return Appuis
