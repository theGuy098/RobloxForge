--!strict
-- Générateur de plans de ville : rues hiérarchisées et courbes, place, quartiers, îlots, parcelles, parcs et champs.
-- Déterministe : mêmes données, même relief, même catalogue = même plan (voir VillePlan.empreinte).
-- Logique pure, sans Roblox : tools/monde_gen/30_villes.luau pose le plan, tools/monde_gen/villes_plan.luau l'exporte.
--
-- Principe. Les rues principales, dessinées à la main, orientent un champ de directions. Des rues secondaires partent
-- perpendiculairement de rues existantes et suivent ce champ jusqu'à en rejoindre une autre : les îlots sont donc
-- courbes et irréguliers. Les bâtiments s'alignent ensuite sur les rues, façade vers la chaussée, du plus grand axe
-- au plus petit. Les vides restants deviennent des squares et des vergers.
-- Les contrôles du plan sont dans VilleControle.lua.

local Seeded = require("./Seeded")
local VilleGeo = require("./VilleGeo")

type Point = VilleGeo.Point
type Rect = VilleGeo.Rect
type Modele = any -- data/VilleCatalogue.Modele
type Lieu = any -- data/VillePlanData.Lieu

export type Rue = { nom: string, rang: number, largeur: number, boucle: boolean, points: { Point } }
export type Batiment = {
	modele: string,
	famille: string,
	role: string,
	x: number,
	z: number,
	y: number, -- altitude du seuil
	yaw: number, -- radians, comme CFrame.Angles(0, yaw, 0)
	w: number,
	d: number,
	h: number,
	tris: number,
	loin: number,
	porte: number, -- X local de la porte
	jardin: number, -- profondeur du jardin derrière la maison, studs
	rue: number,
	quartier: string,
	ilot: number,
	denivele: number,
}
export type Champ = { x: number, z: number, w: number, d: number, yaw: number, culture: string }
export type Parc = { nom: string, x: number, z: number, r: number, pave: boolean? } -- pave : petite place
export type Ilot = { x: number, z: number, n: number, tris: number, loin: number }
export type Plan = {
	id: string,
	genre: string,
	rues: { Rue },
	place: Parc,
	parcs: { Parc },
	parvis: { Rect },
	batiments: { Batiment },
	champs: { Champ },
	arbres: { Point },
	ilots: { Ilot },
}

local VillePlan = {}

local PAS = 4 -- studs entre deux points de rue
local EAU = 3.4 -- altitude sous laquelle on ne bâtit pas (la mer est à 0, la plage à 3)
local VIRAGE = math.rad(13) -- changement de direction maximal d'une rue par pas
local PENTE_RUE = 0.34 -- montée maximale d'une rue secondaire
local DENIVELE_MAX = 7 -- studs entre les coins d'un bâtiment, rattrapés par le soubassement
local LONGUEUR_MIN = { 0, 60, 30 } -- longueur minimale d'une rue tracée, par rang
local LONGUEUR_MAX = 420 -- studs : au-delà, une rue secondaire s'arrête
local RACCORD = 9 -- studs : une rue qui passe si près d'une autre s'y raccorde
local ECART_CARREFOUR = 0.42 -- part de la maille sous laquelle deux rues parallèles sont trop proches
local DOUBLON_SERRE = 0.55 -- part de la distance entre doublons acceptée quand le catalogue ne suffit pas
local PAR_ARBRE = 75 -- studs carrés (rayon au carré) de parc par arbre
local ILOT_MAX = 110 -- studs : côté maximal d'un groupe d'affichage
local CAMP_MARGE = 14 -- studs entre un bâtiment et un repaire de monstres
local TOUR_DE_PARVIS = "Tour de parvis"
local TOUR_DE_PLACE = "Tour de place"
local CULTURES = { "ble", "labour", "ble", "potager", "verger", "pature" }
-- Rôles posés le long des rues ; moulins, granges, puits et lavoirs ont leur propre placement.
local HABITABLES = { "maison", "boutique", "public", "ferme", "manoir" }
local ECART_ISOLE = 2.5 -- studs entre un bâtiment isolé et ses voisins
local CALAGE, CALAGE_PAS = 4, 0.4 -- studs : recherche du contact entre deux façades mitoyennes
local ECART_PUBLICS = 60 -- studs entre deux bâtiments publics
local FILE_MAX = 9 -- façades mitoyennes à la suite avant un passage vers les cours
local PASSAGE = 7 -- studs
local ANGLE = 40 -- studs : distance à une autre rue sous laquelle on préfère un immeuble d'angle
local COINS =
	{ { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 }, { 0, -1 }, { 0, 1 }, { -1, 0 }, { 1, 0 } }

VillePlan.EAU = EAU
VillePlan.DENIVELE_MAX = DENIVELE_MAX
VillePlan.ILOT_MAX = ILOT_MAX

type Echantillon = { x: number, z: number, tx: number, tz: number, rue: number, demi: number }
type Contexte = {
	lieu: Lieu,
	hauteur: (number, number) -> number,
	hasard: () -> number,
	rues: { Rue },
	voirie: VilleGeo.Index<Echantillon>,
	fixes: { Rect },
	parvis: { Rect },
	phases: { number },
}
type Pose = { rect: Rect, index: number, jointif: boolean } -- jointif : ses côtés touchent les voisins

local dist = VilleGeo.dist

-- Rayon du contour dans la direction du point (le bord ondule, jamais un cercle parfait).
local function bord(ctx: Contexte, x: number, z: number): number
	local lieu = ctx.lieu
	local a = math.atan2(z - lieu.centre.z, x - lieu.centre.x)
	local ondes = lieu.contour[1] * math.sin(2 * a + ctx.phases[1])
		+ lieu.contour[2] * math.sin(3 * a + ctx.phases[2])
	local c, s = math.cos(a), math.sin(a) / lieu.aplati
	return lieu.rayon / math.sqrt(c * c + s * s) * (1 + ondes)
end

-- Position relative au bord : moins de 1 à l'intérieur.
local function etendue(ctx: Contexte, x: number, z: number): number
	return dist(x, z, ctx.lieu.centre.x, ctx.lieu.centre.z) / bord(ctx, x, z)
end

-- Quartier le plus proche ; l'intérieur de l'enceinte est toujours le premier quartier.
local function quartierDe(lieu: Lieu, x: number, z: number): any
	local enceinte = lieu.enceinte
	if enceinte ~= nil and dist(x, z, enceinte.x, enceinte.z) < enceinte.r then
		return lieu.quartiers[1]
	end
	local choisi, mieux = lieu.quartiers[1], math.huge
	for i, q in lieu.quartiers do
		local d = dist(x, z, q.x, q.z)
		if d < mieux and not (enceinte ~= nil and i == 1) then
			choisi, mieux = q, d
		end
	end
	return choisi
end

local function ajouterRue(ctx: Contexte, rue: Rue)
	table.insert(ctx.rues, rue)
	local numero = #ctx.rues
	for i, p in rue.points do
		local tx, tz = VilleGeo.tangente(rue.points, i)
		ctx.voirie.ajouter(
			p.x,
			p.z,
			{ x = p.x, z = p.z, tx = tx, tz = tz, rue = numero, demi = rue.largeur / 2 }
		)
	end
end

-- Direction conseillée en un point, à un quart de tour près. Les rues proches dominent ; une ondulation douce
-- évite les alignements parfaits. La moyenne se fait sur le quadruple de l'angle (symétrie du quart de tour).
local function champ(ctx: Contexte, x: number, z: number): number
	local c, s = 0, 0
	ctx.voirie.pres(x, z, 90, function(e)
		if ctx.rues[e.rue].rang <= 2 then
			local poids = math.exp(-dist(x, z, e.x, e.z) / 28)
			local a = 4 * math.atan2(e.tz, e.tx)
			c += poids * math.cos(a)
			s += poids * math.sin(a)
		end
		return nil
	end)
	local radial = 4 * math.atan2(z - ctx.lieu.place.z, x - ctx.lieu.place.x)
	c += 0.12 * math.cos(radial)
	s += 0.12 * math.sin(radial)
	return math.atan2(s, c) / 4 + 0.22 * math.noise(x / 130 + 7.3, z / 130 - 2.1, 0.5)
end

local function interdit(ctx: Contexte, x: number, z: number, demi: number): boolean
	if ctx.hauteur(x, z) < EAU then
		return true
	end
	for _, parc in ctx.lieu.parcs do
		if dist(x, z, parc.x, parc.z) < parc.r + demi then
			return true
		end
	end
	for _, r in ctx.fixes do
		if VilleGeo.distance(r, x, z) < demi + 2 then
			return true
		end
	end
	for _, r in ctx.parvis do
		if VilleGeo.distance(r, x, z) < demi then
			return true
		end
	end
	for _, camp in ctx.lieu.camps do
		if dist(x, z, camp.x, camp.z) < camp.r + demi then
			return true
		end
	end
	local e = ctx.lieu.enceinte
	return e ~= nil and math.abs(dist(x, z, e.x, e.z) - e.r) < e.demi + demi
end

-- Trace une rue depuis un point d'une rue mère. Rend nil si le tracé n'est pas utile.
local function tracer(
	ctx: Contexte,
	mere: number,
	depart: Point,
	dx: number,
	dz: number,
	rang: number,
	maille: number
): Rue?
	local largeur = ctx.lieu.largeurs[rang]
	local x, z, cap = depart.x, depart.z, math.atan2(dz, dx)
	local points: { Point } = { { x = x, z = z } }
	local parcouru, fin = 0, "longueur"
	local minimum = maille * ECART_CARREFOUR
	while parcouru < LONGUEUR_MAX do
		local base = champ(ctx, x + math.cos(cap) * PAS, z + math.sin(cap) * PAS)
		local ecart = (base - cap + math.pi / 4) % (math.pi / 2) - math.pi / 4
		cap += math.clamp(ecart, -VIRAGE, VIRAGE)
		local nx, nz = x + math.cos(cap) * PAS, z + math.sin(cap) * PAS
		if etendue(ctx, nx, nz) > 1 then
			fin = "sortie"
			break
		end
		local pente = math.abs(ctx.hauteur(nx, nz) - ctx.hauteur(x, z)) / PAS
		if interdit(ctx, nx, nz, largeur / 2) or pente > PENTE_RUE then
			fin = "bloque"
			break
		end
		x, z = nx, nz
		parcouru += PAS
		table.insert(points, { x = x, z = z })
		-- Raccord à une autre rue, ou arrêt si l'on longe une rue de trop près.
		local raccord: Point? = nil
		local mieux, longe = math.huge, false
		local tx, tz = math.cos(cap), math.sin(cap)
		ctx.voirie.pres(x, z, math.max(minimum, 30), function(e)
			if e.rue ~= mere or parcouru > maille * 0.9 then
				local d = dist(x, z, e.x, e.z)
				if d < mieux and d < largeur / 2 + e.demi + RACCORD then
					raccord, mieux = { x = e.x, z = e.z }, d
				elseif d < minimum and math.abs(tx * e.tx + tz * e.tz) > 0.8 then
					longe = true
				end
			end
			return nil
		end)
		if raccord ~= nil then
			table.insert(points, raccord)
			fin = "raccord"
			break
		elseif longe then
			fin = "longe"
			break
		end
	end
	local mini = LONGUEUR_MIN[rang]
	if fin == "longe" or fin == "bloque" then
		mini *= 1.3 -- une impasse doit au moins desservir quelques maisons
	end
	if VilleGeo.longueur(points) < mini then
		return nil
	end
	local nom = if fin == "raccord" then "Rue" else "Impasse"
	return { nom = nom, rang = rang, largeur = largeur, boucle = false, points = points }
end

-- Prolonge les impasses jusqu'à la rue ou à l'impasse la plus proche devant elles, par une courbe douce.
local function relierImpasses(ctx: Contexte)
	local PORTEE, DEGAGE = 150, 38 -- studs : longueur maximale du raccord ; place d'une rangée de maisons
	for numero, rue in table.clone(ctx.rues) do
		if rue.rang == 1 or rue.boucle or rue.nom ~= "Impasse" then
			continue
		end
		local bout = rue.points[#rue.points]
		local tx, tz = VilleGeo.tangente(rue.points, #rue.points)
		local cibles: { { e: Echantillon, note: number } } = {}
		ctx.voirie.pres(bout.x, bout.z, PORTEE, function(e)
			local d = dist(bout.x, bout.z, e.x, e.z)
			if e.rue ~= numero and d > 12 and d < PORTEE then
				local face = ((e.x - bout.x) * tx + (e.z - bout.z) * tz) / d
				if face > 0.1 then
					-- On préfère continuer tout droit, puis arriver d'équerre sur l'autre rue.
					local arrivee = math.abs(((e.x - bout.x) * e.tx + (e.z - bout.z) * e.tz) / d)
					table.insert(cibles, { e = e, note = d * (1.9 - face + 0.4 * arrivee) })
				end
			end
			return nil
		end)
		table.sort(cibles, function(a, b)
			return if a.note == b.note then a.e.x < b.e.x else a.note < b.note
		end)
		for essai = 1, math.min(40, #cibles) do
			local e = cibles[essai].e
			local d = dist(bout.x, bout.z, e.x, e.z)
			local cx, cz = bout.x + tx * d * 0.45, bout.z + tz * d * 0.45
			local suite: { Point } = {}
			local pas = math.max(3, math.ceil(d / PAS))
			local bon = true
			local precedent = bout
			for k = 1, pas do
				local t = k / pas
				local p = {
					x = (1 - t) ^ 2 * bout.x + 2 * t * (1 - t) * cx + t * t * e.x,
					z = (1 - t) ^ 2 * bout.z + 2 * t * (1 - t) * cz + t * t * e.z,
				}
				local pente = math.abs(
					ctx.hauteur(p.x, p.z) - ctx.hauteur(precedent.x, precedent.z)
				) / PAS
				if
					etendue(ctx, p.x, p.z) > 1.03
					or interdit(ctx, p.x, p.z, rue.largeur / 2)
					or pente > PENTE_RUE
				then
					bon = false
					break
				end
				local pres = ctx.voirie.pres(p.x, p.z, DEGAGE, function(o)
					return o.rue ~= numero
						and dist(p.x, p.z, o.x, o.z) < DEGAGE
						and dist(o.x, o.z, e.x, e.z) > DEGAGE + 8
						and dist(o.x, o.z, bout.x, bout.z) > DEGAGE + 8
				end)
				if pres then
					bon = false
					break
				end
				table.insert(suite, p)
				precedent = p
			end
			if bon then
				rue.nom = "Rue"
				for _, p in suite do
					table.insert(rue.points, p)
					ctx.voirie.ajouter(p.x, p.z, {
						x = p.x,
						z = p.z,
						tx = tx,
						tz = tz,
						rue = numero,
						demi = rue.largeur / 2,
					})
				end
				break
			end
		end
	end
end

local function tracerRues(ctx: Contexte)
	local lieu = ctx.lieu
	for _, voie in lieu.voies do
		ajouterRue(ctx, {
			nom = voie.nom,
			rang = voie.rang,
			largeur = lieu.largeurs[voie.rang],
			boucle = voie.boucle == true,
			points = VilleGeo.courbe(voie.points, PAS, voie.boucle),
		})
	end
	-- `forme` : renflements vers l'extérieur ; un parc n'est pas un rond-point.
	local function boucle(nom: string, cx: number, cz: number, r: number, forme: number)
		local points = {}
		for i = 0, 11 do
			local a = i / 12 * 2 * math.pi
			local rr = r
				* (
					1
					+ forme * (1 + math.sin(2 * a + cx))
					+ forme * 0.4 * (1 + math.sin(3 * a + cz))
				)
			table.insert(points, { x = cx + rr * math.cos(a), z = cz + rr * math.sin(a) })
		end
		ajouterRue(ctx, {
			nom = nom,
			rang = 3,
			largeur = lieu.largeurs[3],
			boucle = true,
			points = VilleGeo.courbe(points, PAS, true),
		})
	end
	boucle(TOUR_DE_PLACE, lieu.place.x, lieu.place.z, lieu.place.r, 0.02)
	for _, parc in lieu.parcs do
		if parc.pave then
			boucle("Tour de place", parc.x, parc.z, parc.r, 0.03)
		elseif parc.r >= 30 then
			boucle(
				"Allée de " .. parc.nom,
				parc.x,
				parc.z,
				parc.r + lieu.largeurs[3] / 2 + 1,
				0.13
			)
		end
	end
	-- Chaque parvis est bordé par une rue sur trois côtés ; le quatrième est réservé au portail.
	for _, p in ctx.parvis do
		local e = p.w / 2 + lieu.largeurs[3] / 2
		local points = {}
		for _, c in
			{
				{ -1, 0.75 },
				{ -1, 0 },
				{ -1, -0.86 },
				{ -0.86, -1 },
				{ 0, -1 },
				{ 0.86, -1 },
				{ 1, -0.86 },
				{ 1, 0 },
				{ 1, 0.75 },
			}
		do
			local x, z = VilleGeo.versMonde(p, c[1] * e, c[2] * e)
			table.insert(points, { x = x, z = z })
		end
		ajouterRue(ctx, {
			nom = TOUR_DE_PARVIS,
			rang = 3,
			largeur = lieu.largeurs[3],
			boucle = false,
			points = VilleGeo.courbe(points, PAS),
		})
	end
	-- Rues secondaires : chaque rue, dans l'ordre, émet des rues perpendiculaires des deux côtés.
	local numero = 1
	while numero <= #ctx.rues and #ctx.rues < 160 do
		local rue = ctx.rues[numero]
		for _, cote in { 1, -1 } do
			local s, prochain = 0, 20 + ctx.hasard() * 30
			for i = 2, #rue.points do
				s += PAS
				if s < prochain then
					continue
				end
				local p = rue.points[i]
				local q = quartierDe(lieu, p.x, p.z)
				local maille = if rue.rang <= 2 then q.maille[1] else q.maille[2]
				local tx, tz = VilleGeo.tangente(rue.points, i)
				local dx, dz = -tz * cote, tx * cote
				-- Place libre devant, hors carrefour voisin.
				local ax, az = p.x + dx * maille * 0.4, p.z + dz * maille * 0.4
				local gene = ctx.voirie.pres(ax, az, maille * 0.5, function(e)
					return e.rue ~= numero and dist(ax, az, e.x, e.z) < maille * 0.38
				end)
				local nouvelle: Rue? = nil
				if not gene and etendue(ctx, ax, az) <= 0.97 then
					local rang = if rue.rang == 1 and ctx.hasard() < 0.4 then 2 else 3
					nouvelle = tracer(ctx, numero, p, dx, dz, rang, q.maille[2])
				end
				if nouvelle ~= nil then
					ajouterRue(ctx, nouvelle)
					prochain = s + maille * (0.85 + ctx.hasard() * 0.35)
				else
					prochain = s + 12
				end
			end
		end
		numero += 1
	end
	relierImpasses(ctx)
end

-- Le bâtiment tient-il ici ? Contrôle le sol, les rues, les voisins et tout ce qui est réservé.
-- Rend aussi le dénivelé sous l'emprise.
local function libre(
	ctx: Contexte,
	poses: VilleGeo.Index<Pose>,
	r: Rect,
	voisin: number,
	jointif: boolean,
	rue: number
): (boolean, number)
	local lieu = ctx.lieu
	local bas, haut = math.huge, -math.huge
	local e = lieu.enceinte
	local proche, loin = math.huge, 0
	for _, c in COINS do
		local x, z = VilleGeo.versMonde(r, c[1] * r.w / 2, c[2] * r.d / 2)
		local h = ctx.hauteur(x, z)
		bas, haut = math.min(bas, h), math.max(haut, h)
		if e ~= nil then
			local d = dist(x, z, e.x, e.z)
			proche, loin = math.min(proche, d), math.max(loin, d)
		end
	end
	if bas < EAU or haut - bas > DENIVELE_MAX then
		return false, 0
	end
	if e ~= nil and proche < e.r + e.demi + 2 and loin > e.r - e.demi - 2 then
		return false, 0
	end
	if VilleGeo.distance(r, lieu.place.x, lieu.place.z) < lieu.place.r then
		return false, 0
	end
	for _, parc in lieu.parcs do
		if VilleGeo.distance(r, parc.x, parc.z) < parc.r then
			return false, 0
		end
	end
	for _, f in ctx.fixes do
		if VilleGeo.chevauche(r, f, 3) then
			return false, 0
		end
	end
	for _, p in ctx.parvis do
		if VilleGeo.chevauche(r, p, 3) then
			return false, 0
		end
	end
	for _, p in lieu.points do
		if VilleGeo.distance(r, p.x, p.z) < 5 then
			return false, 0
		end
	end
	for _, camp in lieu.camps do
		if VilleGeo.distance(r, camp.x, camp.z) < camp.r + CAMP_MARGE then
			return false, 0
		end
	end
	local surRue = ctx.voirie.pres(r.x, r.z, (r.w + r.d) / 2 + 16, function(s)
		return VilleGeo.distance(r, s.x, s.z) < s.demi + (if s.rue == rue then 1 else 2)
	end)
	if surRue then
		return false, 0
	end
	-- Le devant de la façade reste ouvert jusqu'à la rue.
	local dx, dz = VilleGeo.versMonde(r, 0, -r.d / 2 - 3)
	local devant = { x = dx, z = dz, w = r.w * 0.7, d = 5, yaw = r.yaw }
	for _, f in ctx.fixes do
		if VilleGeo.chevauche(devant, f, 1) then
			return false, 0
		end
	end
	local surVoisin = poses.pres(r.x, r.z, 60, function(o)
		-- Deux mitoyens se touchent sans jour ; l'arrondi des calculs vaut moins de 0,05 stud.
		local marge = if jointif and o.jointif then -0.05 else voisin
		return VilleGeo.chevauche(r, o.rect, marge) or VilleGeo.chevauche(devant, o.rect, 0)
	end)
	return not surVoisin, haut - bas
end

local function placerBatiments(
	ctx: Contexte,
	catalogue: { Modele },
	plan: Plan
): VilleGeo.Index<Pose>
	local lieu = ctx.lieu
	local poses = VilleGeo.index(40) :: VilleGeo.Index<Pose>
	local usages: { [string]: { Point } } = {}
	local modeles: { Modele } = {}
	local publics: { Modele } = {} -- mairie, halle, temple... : un seul exemplaire, posé en premier
	for _, m in catalogue do
		local habitable = table.find(HABITABLES, m.role) ~= nil
			and table.find(lieu.exclus, m.style) == nil
		if habitable and (lieu.familles[m.famille] or 0) > 0 then
			table.insert(if m.role == "public" then publics else modeles, m)
		end
	end

	-- Modèles à essayer ici : les moins utilisés d'abord, jamais un modèle déjà posé à moins de `doublon` studs.
	local function choisir(
		q: any,
		x: number,
		z: number,
		commerce: boolean,
		doublon: number
	): { Modele }
		local proches: { [number]: boolean } = {}
		local nombre = 0
		ctx.voirie.pres(x, z, ANGLE, function(e)
			if not proches[e.rue] and dist(x, z, e.x, e.z) < ANGLE then
				proches[e.rue] = true
				nombre += 1
			end
			return nombre > 1
		end)
		local coin = nombre > 1
		local notes: { { m: Modele, note: number } } = {}
		for _, m in modeles do
			local style = #q.styles == 0 or table.find(q.styles, m.style) ~= nil
			if style and (m.role == "boutique") == commerce then
				local deja: { Point } = usages[m.id] or {}
				local pire = math.huge
				for _, p in deja do
					pire = math.min(pire, dist(x, z, p.x, p.z))
				end
				if pire > doublon then
					local note = #deja + ctx.hasard() * 1.4
					-- Immeubles d'angle aux carrefours, isolés là où les maisons ne se touchent pas.
					if m.pose == "angle" then
						note += if coin then -4 else 9
					elseif m.pose == "isole" and lieu.genre == "ville" then
						note += q.isole
					end
					table.insert(notes, { m = m, note = note })
				end
			end
		end
		table.sort(notes, function(a, b)
			return if a.note == b.note then a.m.id < b.m.id else a.note < b.note
		end)
		local sortie = {}
		for i = 1, math.min(6, #notes) do
			sortie[i] = notes[i].m
		end
		return sortie
	end

	-- Abscisse de chaque point de rue, pour poser les façades bout à bout sans dépendre de l'échantillonnage.
	local cumuls: { { number } } = {}
	for numero, rue in ctx.rues do
		local liste: { number } = { 0 }
		for i = 2, #rue.points do
			local p, o = rue.points[i], rue.points[i - 1]
			liste[i] = liste[i - 1] + dist(p.x, p.z, o.x, o.z)
		end
		cumuls[numero] = liste
	end
	local function pointA(numero: number, s: number): (number, number)
		local cumul, points = cumuls[numero], ctx.rues[numero].points
		local bas, haut = 1, #cumul
		while haut - bas > 1 do
			local milieu = (bas + haut) // 2
			if cumul[milieu] <= s then
				bas = milieu
			else
				haut = milieu
			end
		end
		local p, o = points[bas], points[haut]
		local t = math.clamp((s - cumul[bas]) / math.max(cumul[haut] - cumul[bas], 1e-6), 0, 1)
		return p.x + (o.x - p.x) * t, p.z + (o.z - p.z) * t
	end

	-- Une autre rue passe-t-elle au pied du pignon `sens` (-1 : gauche, 1 : droite) ? C'est là que va un angle.
	local function pignonSurRue(rect: Rect, sens: number, numero: number): boolean
		local x, z = VilleGeo.versMonde(rect, sens * (rect.w / 2 + 6), -rect.d / 4)
		return ctx.voirie.pres(x, z, 24, function(e)
			return e.rue ~= numero and dist(x, z, e.x, e.z) < e.demi + 7
		end)
	end

	-- Essaie de poser le modèle, façade alignée sur la corde de la rue qui part de l'abscisse `s`.
	-- Rend l'abscisse où finit la façade.
	local function poser(m: Modele, numero: number, cote: number, s: number, q: any): number?
		local rue = ctx.rues[numero]
		local cumul = cumuls[numero]
		local total = cumul[#cumul]
		local ax, az = pointA(numero, s)
		-- Fin de corde : premier point de la rue à exactement une largeur de façade.
		local fin = s + m.w
		local bx, bz = pointA(numero, fin)
		local avance = 0
		while dist(ax, az, bx, bz) < m.w - 0.02 and avance < 8 do
			fin += m.w - dist(ax, az, bx, bz)
			avance += 1
			if fin > total then
				return nil
			end
			bx, bz = pointA(numero, fin)
		end
		local l = dist(ax, az, bx, bz)
		if fin > total or l < m.w * 0.9 then
			return nil
		end
		local lx, lz = (bx - ax) / l, (bz - az) / l
		local nx, nz = -lz * cote, lx * cote -- vers l'extérieur de la rue
		local jointif = m.pose ~= "isole"
		local recul = rue.largeur / 2 + q.retrait + m.d / 2
		-- En ville, les façades restent alignées ; au village, une maison peut reculer.
		local reculs: { number } = if lieu.genre == "ville"
			then { 0 }
			else { ctx.hasard() * 2, 3.5 }
		for _, plus in reculs do
			local rect = {
				x = ax + lx * m.w / 2 + nx * (recul + plus),
				z = az + lz * m.w / 2 + nz * (recul + plus),
				w = m.w,
				d = m.d,
				yaw = VilleGeo.yawVers(-nx, -nz),
			}
			if m.pose == "angle" and not pignonSurRue(rect, m.libre, numero) then
				return nil
			end
			local ok, denivele = libre(ctx, poses, rect, ECART_ISOLE, jointif, numero)
			if ok and (rue.nom == TOUR_DE_PARVIS or etendue(ctx, rect.x, rect.z) < 1.06) then
				local fx, fz = VilleGeo.versMonde(rect, 0, -m.d / 2)
				table.insert(plan.batiments, {
					modele = m.id,
					famille = m.famille,
					role = m.role,
					x = rect.x,
					z = rect.z,
					y = ctx.hauteur(fx, fz),
					yaw = rect.yaw,
					w = m.w,
					d = m.d,
					h = m.h,
					tris = m.tris,
					loin = m.loin,
					porte = m.porte,
					jardin = 0,
					rue = numero,
					quartier = q.id,
					ilot = 0,
					denivele = denivele,
				})
				poses.ajouter(
					rect.x,
					rect.z,
					{ rect = rect, index = #plan.batiments, jointif = jointif }
				)
				local deja: { Point } = usages[m.id] or {}
				table.insert(deja, { x = rect.x, z = rect.z })
				usages[m.id] = deja
				return fin
			end
		end
		return nil
	end

	-- La place d'abord (ses façades sont les plus vues), puis les rues par rang.
	local ordre = {}
	for i, rue in ctx.rues do
		table.insert(
			ordre,
			{
				i = i,
				cle = if rue.nom == TOUR_DE_PLACE
					then 0
					elseif rue.nom == TOUR_DE_PARVIS then 1
					else rue.rang * 1000 + i,
			}
		)
	end
	table.sort(ordre, function(a, b)
		return a.cle < b.cle
	end)

	-- Tous les modèles du quartier, du plus étroit au plus large, pour combler les façades restées vides.
	local function etroits(q: any, x: number, z: number): { Modele }
		local liste = {}
		for _, commerce in { false, true } do
			for _, m in choisir(q, x, z, commerce, lieu.doublon * DOUBLON_SERRE) do
				table.insert(liste, m)
			end
		end
		table.sort(liste, function(m1, m2)
			return if m1.w == m2.w then m1.id < m2.id else m1.w < m2.w
		end)
		return liste
	end

	-- Parcourt un côté de rue. Passe 1 : choix varié et passages entre les maisons ; passe 2 : comblement.
	local function border(numero: number, cote: number, passe: number, surPlace: boolean)
		local rue = ctx.rues[numero]
		local cumul = cumuls[numero]
		local s, serie, depuis = 1, 0, math.huge -- depuis : studs vides depuis la dernière façade
		while s < cumul[#cumul] - 8 do
			local px, pz = pointA(numero, s)
			local q = quartierDe(lieu, px, pz)
			local bordure = etendue(ctx, px, pz)
			local fin: number? = nil
			if bordure < 1.02 or rue.nom == TOUR_DE_PARVIS then
				local candidats: { Modele }
				if passe == 1 then
					local centre = dist(px, pz, lieu.place.x, lieu.place.z)
					local attrait = if rue.rang == 1 or surPlace then 0.55 else 0.12
					local commerce = ctx.hasard()
						< attrait * math.clamp(1.4 - centre / lieu.rayon, 0.15, 1)
					candidats = choisir(q, px, pz, commerce, lieu.doublon)
					if #candidats < 3 then
						local autres = choisir(q, px, pz, not commerce, lieu.doublon)
						table.move(autres, 1, #autres, #candidats + 1, candidats)
					end
				else
					candidats = etroits(q, px, pz)
				end
				for _, m in candidats do
					-- Un isolé laisse un passage de chaque côté ; un mitoyen reprend au bord exact du précédent.
					local debut = if m.pose == "isole" and depuis < ECART_ISOLE
						then s + ECART_ISOLE - depuis
						else s
					if depuis == 0 and m.pose ~= "isole" and lieu.genre == "ville" then
						-- Contact avec la façade précédente : un peu avant dans une courbe extérieure, un peu après
						-- dans une courbe intérieure. Le premier essai qui ne recouvre rien est le bon.
						for decalage = -CALAGE, CALAGE, CALAGE_PAS do
							fin = poser(m, numero, cote, math.max(debut + decalage, 1), q)
							if fin ~= nil then
								break
							end
						end
					else
						fin = poser(m, numero, cote, debut, q)
					end
					if fin ~= nil then
						depuis = 0
						if m.pose == "isole" then
							local serre = if rue.rang == 1 or surPlace then lieu.frontDense else 1
							local jeu = 0.7 + ctx.hasard() * 0.9 + math.max(0, bordure - 0.5) * 1.6
							fin += ECART_ISOLE + serre * q.ecart * jeu
							serie = 0
						end
						break
					end
				end
			end
			if fin ~= nil then
				s = fin
				serie += 1
				-- Passage vers les cours dans les longues files mitoyennes.
				if serie >= FILE_MAX + math.floor(ctx.hasard() * 4) then
					s += PASSAGE
					serie, depuis = 0, PASSAGE
				end
			else
				-- Juste après une façade, on cherche au plus près : la rue reste continue dans les courbes.
				local pas = if depuis < 5 then 1 else 3
				s += pas
				depuis += pas
			end
		end
	end
	-- Bâtiments publics : sur les places d'abord, puis autour des parcs et le long des grands axes de leur quartier.
	local poses0: { Point } = {}
	for _, m in publics do
		local pose = false
		for tour = 1, 2 do
			for _, o in ordre do
				local rue = ctx.rues[o.i]
				local noble = o.cle <= 1 or rue.boucle or rue.rang == 1
				if pose or not (noble or tour == 2) then
					continue
				end
				local cumul = cumuls[o.i]
				for s = 2, cumul[#cumul] - m.w, 7 do
					local x, z = pointA(o.i, s)
					local q = quartierDe(lieu, x, z)
					local seul = table.find(q.styles, m.style) ~= nil
					for _, p in poses0 do
						seul = seul and dist(x, z, p.x, p.z) > ECART_PUBLICS
					end
					if seul and (poser(m, o.i, 1, s, q) or poser(m, o.i, -1, s, q)) then
						table.insert(poses0, { x = x, z = z })
						pose = true
						break
					end
				end
			end
		end
	end
	for passe = 1, 2 do
		for _, o in ordre do
			border(o.i, 1, passe, o.cle == 0)
			border(o.i, -1, passe, o.cle == 0)
		end
	end

	-- Jardins : la bande libre derrière chaque maison, jusqu'à 20 studs.
	for k, b in plan.batiments do
		local profondeur = 0
		for essai = 4, 20, 4 do
			local x, z = VilleGeo.versMonde(b :: any, 0, b.d / 2 + essai / 2 + 0.5)
			local r = { x = x, z = z, w = b.w, d = essai, yaw = b.yaw }
			local gene = ctx.voirie.pres(x, z, 40, function(s)
				return VilleGeo.distance(r, s.x, s.z) < s.demi + 1
			end) or poses.pres(x, z, 60, function(p)
				return p.index ~= k and VilleGeo.chevauche(r, p.rect, 0.5)
			end)
			for _, f in ctx.fixes do
				gene = gene or VilleGeo.chevauche(r, f, 1)
			end
			for _, p in lieu.points do
				gene = gene or VilleGeo.distance(r, p.x, p.z) < 4
			end
			for _, parc in lieu.parcs do
				gene = gene or VilleGeo.distance(r, parc.x, parc.z) < parc.r
			end
			if gene then
				break
			end
			profondeur = essai
		end
		if profondeur > 0 then
			b.jardin = profondeur
			local x, z = VilleGeo.versMonde(b :: any, 0, profondeur / 2)
			poses.ajouter(x, z, {
				rect = { x = x, z = z, w = b.w, d = b.d + profondeur, yaw = b.yaw },
				index = k,
				jointif = false,
			})
		end
	end
	return poses
end

-- Bâtiment isolé, posé hors des rues (moulin, grange, puits, lavoir).
local function ajouterIsole(ctx: Contexte, plan: Plan, m: Modele, x: number, z: number, yaw: number)
	table.insert(plan.batiments, {
		modele = m.id,
		famille = m.famille,
		role = m.role,
		x = x,
		z = z,
		y = ctx.hauteur(x, z),
		yaw = yaw,
		w = m.w,
		d = m.d,
		h = m.h,
		tris = m.tris,
		loin = m.loin,
		porte = m.porte,
		jardin = 0,
		rue = 0,
		quartier = "champs",
		ilot = 0,
		denivele = 0,
	})
end

-- Squares : les plus grands cercles vides, du plus grand au plus petit, puis les arbres.
local function planterParcs(ctx: Contexte, plan: Plan, poses: VilleGeo.Index<Pose>)
	local lieu = ctx.lieu
	local PLAFOND, RAYON_MIN, MAILLAGE = 34, 11, 9 -- studs
	-- Distance au premier obstacle, plafonnée.
	local function vide(x: number, z: number): number
		local d = PLAFOND
		ctx.voirie.pres(x, z, PLAFOND + 14, function(s)
			d = math.min(d, dist(x, z, s.x, s.z) - s.demi)
			return d < RAYON_MIN
		end)
		if d < RAYON_MIN then
			return 0
		end
		poses.pres(x, z, PLAFOND + 30, function(o)
			d = math.min(d, VilleGeo.distance(o.rect, x, z))
			return d < RAYON_MIN
		end)
		for _, r in ctx.fixes do
			d = math.min(d, VilleGeo.distance(r, x, z))
		end
		for _, p in plan.parcs do
			d = math.min(d, dist(x, z, p.x, p.z) - p.r)
		end
		for _, p in ctx.parvis do
			d = math.min(d, VilleGeo.distance(p, x, z))
		end
		d = math.min(d, dist(x, z, lieu.place.x, lieu.place.z) - lieu.place.r)
		for _, camp in lieu.camps do
			d = math.min(d, dist(x, z, camp.x, camp.z) - camp.r - CAMP_MARGE)
		end
		local e = lieu.enceinte
		if e ~= nil then
			d = math.min(d, math.abs(dist(x, z, e.x, e.z) - e.r) - e.demi)
		end
		return d
	end
	local R = lieu.rayon * 1.05
	local candidats: { Point } = {}
	for x = lieu.centre.x - R, lieu.centre.x + R, MAILLAGE do
		for z = lieu.centre.z - R, lieu.centre.z + R, MAILLAGE do
			if etendue(ctx, x, z) < 0.94 and ctx.hauteur(x, z) > EAU and vide(x, z) > RAYON_MIN then
				table.insert(candidats, { x = x, z = z })
			end
		end
	end
	for _ = 1, if lieu.genre == "ville" then 26 else 10 do
		local choisi: Point? = nil
		local mr = RAYON_MIN
		for _, c in candidats do
			local d = vide(c.x, c.z)
			if d > mr then
				choisi, mr = c, d
			end
		end
		if choisi == nil then
			break
		end
		local nom = if lieu.genre == "ville" then "Square" else "Clos"
		table.insert(
			plan.parcs,
			{ nom = nom, x = choisi.x, z = choisi.z, r = math.min(mr - 2, 30) }
		)
	end

	for _, parc in plan.parcs do
		if parc.pave then
			continue
		end
		local n = math.floor(parc.r * parc.r / PAR_ARBRE)
		for k = 1, n do
			local a = k * 2.39996 + parc.x -- angle d'or : semis régulier sans rangées
			local r = parc.r * 0.86 * math.sqrt(k / n)
			local x, z = parc.x + r * math.cos(a), parc.z + r * math.sin(a)
			local ok = r > 6 -- le coeur reste ouvert (banc, puits, statue)
			for _, f in ctx.fixes do
				ok = ok and VilleGeo.distance(f, x, z) > 5
			end
			for _, p in lieu.points do
				ok = ok and dist(p.x, p.z, x, z) > 5
			end
			if ok then
				table.insert(plan.arbres, { x = x, z = z })
			end
		end
	end
	-- Alignements d'arbres sur les boulevards.
	for numero, rue in ctx.rues do
		if not (rue.boucle and rue.rang == 2) then
			continue
		end
		for i = 3, #rue.points, 6 do
			local p = rue.points[i]
			local tx, tz = VilleGeo.tangente(rue.points, i)
			for _, cote in { 1, -1 } do
				local ecart = cote * (rue.largeur / 2 - 2)
				local x, z = p.x - tz * ecart, p.z + tx * ecart
				local gene = ctx.voirie.pres(x, z, 30, function(s)
					return s.rue ~= numero and dist(x, z, s.x, s.z) < s.demi + 3
				end)
				if not gene then
					table.insert(plan.arbres, { x = x, z = z })
				end
			end
		end
	end
end

-- Moulins et champs, hors du contour.
local function cultiver(
	ctx: Contexte,
	catalogue: { Modele },
	plan: Plan,
	poses: VilleGeo.Index<Pose>
)
	local lieu = ctx.lieu
	local surfaces = VilleGeo.index(60) :: VilleGeo.Index<Rect>

	-- Le rectangle tient-il en lisière, sur un sol doux et sec ?
	local function champLibre(r: Rect): boolean
		local bas, haut = math.huge, -math.huge
		for _, c in COINS do
			local x, z = VilleGeo.versMonde(r, c[1] * r.w / 2, c[2] * r.d / 2)
			local h = ctx.hauteur(x, z)
			bas, haut = math.min(bas, h), math.max(haut, h)
			if etendue(ctx, x, z) < 0.98 then
				return false
			end
			for _, camp in lieu.camps do
				if dist(x, z, camp.x, camp.z) < camp.r then
					return false
				end
			end
		end
		if bas < EAU + 1 or haut - bas > (r.w + r.d) * 0.1 then
			return false
		end
		for _, f in ctx.fixes do
			if VilleGeo.chevauche(r, f, 4) then
				return false
			end
		end
		for _, p in ctx.parvis do
			if VilleGeo.chevauche(r, p, 36) then
				return false
			end
		end
		for _, p in lieu.points do
			if VilleGeo.distance(r, p.x, p.z) < 6 then
				return false
			end
		end
		local portee = (r.w + r.d) / 2 + 16
		local surRue = ctx.voirie.pres(r.x, r.z, portee, function(s)
			return VilleGeo.distance(r, s.x, s.z) < s.demi + 2
		end)
		local surMaison = surRue
			or poses.pres(r.x, r.z, portee + 20, function(o)
				return VilleGeo.chevauche(r, o.rect, 3)
			end)
		return not (
			surMaison
			or surfaces.pres(r.x, r.z, 130, function(o)
				return VilleGeo.chevauche(r, o, 2.5)
			end)
		)
	end

	-- Moulins et granges en lisière : les moulins sur les points hauts, les granges près des sorties.
	local poses0: { Point } = {}
	local function annexe(
		role: string,
		nombre: number,
		ecart: number,
		noter: (number, number) -> number
	)
		local modeles = {}
		for _, m in catalogue do
			if m.role == role and m.famille ~= "ville" then
				table.insert(modeles, m)
			end
		end
		for k = 1, if #modeles > 0 then nombre else 0 do
			local m = modeles[(k - 1) % #modeles + 1]
			local choisi: Rect? = nil
			local mieux = -math.huge
			for tour = 0, 71 do
				local a = tour / 72 * 2 * math.pi
				local ux, uz = math.cos(a), math.sin(a)
				local r0 = bord(ctx, lieu.centre.x + ux, lieu.centre.z + uz)
				for _, plus in { 22, 38 } do
					local x, z = lieu.centre.x + ux * (r0 + plus), lieu.centre.z + uz * (r0 + plus)
					local r =
						{ x = x, z = z, w = m.w + 6, d = m.d + 6, yaw = VilleGeo.yawVers(-ux, -uz) }
					local note = noter(x, z)
					for _, p in poses0 do
						if dist(p.x, p.z, x, z) < ecart then
							note = -math.huge
						end
					end
					if note > mieux and champLibre(r) then
						choisi, mieux = r, note
					end
				end
			end
			if choisi ~= nil then
				surfaces.ajouter(choisi.x, choisi.z, choisi)
				table.insert(poses0, { x = choisi.x, z = choisi.z })
				ajouterIsole(ctx, plan, m, choisi.x, choisi.z, choisi.yaw)
			end
		end
	end
	local sorties: { Point } = {}
	for _, voie in lieu.voies do
		if not voie.boucle then
			table.insert(sorties, voie.points[#voie.points])
		end
	end
	annexe("moulin", lieu.moulins, 130, ctx.hauteur)
	annexe("grange", lieu.granges, 70, function(x, z)
		local pres = math.huge
		for _, s in sorties do
			pres = math.min(pres, dist(x, z, s.x, s.z))
		end
		return -pres
	end)

	-- Champs : des groupes de lanières parallèles, orientées par le contour, comme un vrai finage.
	local function culture(): string
		return CULTURES[1 + math.floor(ctx.hasard() * #CULTURES)]
	end
	local essais = 0
	while #plan.champs < lieu.champs and essais < 900 do
		essais += 1
		-- Le finage suit les chemins : trois groupes sur quatre bordent une sortie du village.
		local a = ctx.hasard() * 2 * math.pi
		if ctx.hasard() < 0.75 then
			local s = sorties[1 + math.floor(ctx.hasard() * #sorties)]
			a = math.atan2(s.z - lieu.centre.z, s.x - lieu.centre.x) + (ctx.hasard() - 0.5) * 0.9
		end
		local ux, uz = math.cos(a), math.sin(a)
		local profondeur = if essais > 400 then 130 else 80
		local r0 = bord(ctx, lieu.centre.x + ux, lieu.centre.z + uz)
			+ 26
			+ ctx.hasard() ^ 1.5 * profondeur
		local long, large = 44 + ctx.hasard() * 40, 18 + ctx.hasard() * 16
		local yaw = VilleGeo.yawVers(ux, uz) + (ctx.hasard() - 0.5) * 0.35
		local ax, az = VilleGeo.axes(yaw)
		for k = 0, 2 + math.floor(ctx.hasard() * 3) do
			local decale = k * (large + 3)
			local r = {
				x = lieu.centre.x + ux * r0 + ax * decale,
				z = lieu.centre.z + uz * r0 + az * decale,
				w = large,
				d = long * (0.85 + ctx.hasard() * 0.3),
				yaw = yaw,
			}
			if #plan.champs >= lieu.champs or not champLibre(r) then
				break
			end
			surfaces.ajouter(r.x, r.z, r)
			table.insert(
				plan.champs,
				{ x = r.x, z = r.z, w = r.w, d = r.d, yaw = yaw, culture = culture() }
			)
		end
	end
end

-- Îlots : les bâtiments que rien ne sépare (aucune rue entre eux) forment un groupe d'affichage, coupé en deux
-- tant qu'il dépasse ILOT_MAX studs.
local function grouper(ctx: Contexte, plan: Plan)
	local CASE, R = 4, ctx.lieu.rayon * 1.4
	local n = math.ceil(2 * R / CASE)
	local x0, z0 = ctx.lieu.centre.x - R, ctx.lieu.centre.z - R
	local grille = table.create(n * n, 0) -- 0 libre, -1 rue, > 0 numéro d'îlot
	for i = 0, n - 1 do
		for k = 0, n - 1 do
			local x, z = x0 + (i + 0.5) * CASE, z0 + (k + 0.5) * CASE
			local surRue = ctx.voirie.pres(x, z, 16, function(s)
				return dist(x, z, s.x, s.z) < s.demi
			end)
			if surRue then
				grille[i * n + k + 1] = -1
			end
		end
	end
	local groupes: { [number]: { Batiment } } = {}
	local cles: { number } = {}
	local numero = 0
	for _, b in plan.batiments do
		local i = math.clamp(math.floor((b.x - x0) / CASE), 0, n - 1)
		local k = math.clamp(math.floor((b.z - z0) / CASE), 0, n - 1)
		local depart = i * n + k + 1
		if grille[depart] <= 0 then
			numero += 1
			grille[depart] = numero
			VilleGeo.inonder(n, depart, function(cle)
				if grille[cle] ~= 0 then
					return false
				end
				grille[cle] = numero
				return true
			end)
		end
		local g = grille[depart]
		if groupes[g] == nil then
			groupes[g] = {}
			table.insert(cles, g)
		end
		table.insert(groupes[g], b)
	end
	local function clore(membres: { Batiment })
		local xa, xb, za, zb = math.huge, -math.huge, math.huge, -math.huge
		for _, b in membres do
			xa, xb = math.min(xa, b.x - b.w / 2), math.max(xb, b.x + b.w / 2)
			za, zb = math.min(za, b.z - b.d / 2), math.max(zb, b.z + b.d / 2)
		end
		if #membres > 1 and math.max(xb - xa, zb - za) > ILOT_MAX then
			local enX = xb - xa > zb - za
			table.sort(membres, function(a, b)
				return if enX then a.x < b.x else a.z < b.z
			end)
			local milieu = #membres // 2
			clore(table.move(membres, 1, milieu, 1, {}))
			clore(table.move(membres, milieu + 1, #membres, 1, {}))
			return
		end
		local tris, loin = 0, 0
		for _, b in membres do
			b.ilot = #plan.ilots + 1
			tris += b.tris
			loin += b.loin
		end
		table.insert(
			plan.ilots,
			{ x = (xa + xb) / 2, z = (za + zb) / 2, n = #membres, tris = tris, loin = loin }
		)
	end
	for _, g in cles do
		clore(groupes[g])
	end
end

function VillePlan.generer(
	lieu: Lieu,
	catalogue: { Modele },
	hauteur: (number, number) -> number
): Plan
	local hasard = Seeded.new(lieu.graine)
	local ctx: Contexte = {
		lieu = lieu,
		hauteur = hauteur,
		hasard = hasard,
		rues = {},
		voirie = VilleGeo.index(24) :: VilleGeo.Index<Echantillon>,
		fixes = VilleGeo.rects(lieu.fixes),
		parvis = {},
		phases = { hasard() * 2 * math.pi, hasard() * 2 * math.pi },
	}
	for _, p in lieu.parvis do
		table.insert(ctx.parvis, VilleGeo.rectParvis(p))
	end
	tracerRues(ctx)
	local place = lieu.place
	local plan: Plan = {
		id = lieu.id,
		genre = lieu.genre,
		rues = ctx.rues,
		place = { nom = place.nom, x = place.x, z = place.z, r = place.r },
		parcs = {},
		parvis = ctx.parvis,
		batiments = {},
		champs = {},
		arbres = {},
		ilots = {},
	}
	for _, parc in lieu.parcs do
		table.insert(
			plan.parcs,
			{ nom = parc.nom, x = parc.x, z = parc.z, r = parc.r, pave = parc.pave }
		)
	end
	local poses = placerBatiments(ctx, catalogue, plan)
	planterParcs(ctx, plan, poses)
	cultiver(ctx, catalogue, plan, poses)
	grouper(ctx, plan)
	return plan
end

-- Signature du plan : la pose dans Studio refuse un plan différent de celui qui a été relu.
function VillePlan.empreinte(plan: Plan): string
	local h = 5381
	local function mele(v: number)
		h = (h * 33 + math.round(v * 4) % 65536) % 4294967296
	end
	for _, b in plan.batiments do
		mele(b.x)
		mele(b.z)
		mele(b.yaw * 16)
		for i = 1, #b.modele do
			mele(string.byte(b.modele, i))
		end
	end
	for _, c in plan.champs do
		mele(c.x)
		mele(c.z)
	end
	return string.format("%08x", h)
end

return VillePlan
