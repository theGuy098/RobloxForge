--!strict
-- Les barres vivantes (guide des interfaces, §2) : un ruban courbe à côté de la cible. Logique pure : arcs de boss,
-- coupe de la courbe, couleurs, visibilité, choix des cibles, animation. Le temps est passé en paramètre.

local BarresVivantes = {}

BarresVivantes.MAX_CIBLES = 12
BarresVivantes.ANGLE = 60 -- degrés
BarresVivantes.EPAISSEUR_VIE = 0.45
BarresVivantes.EPAISSEUR_ENERGIE = 0.2
BarresVivantes.SEUIL_HAUT = 0.6
BarresVivantes.SEUIL_BAS = 0.3
BarresVivantes.PROCHE = 35 -- un monstre intact se montre sous cette distance
BarresVivantes.PORTEE = 60
BarresVivantes.PORTEE_BOSS = 150
BarresVivantes.PORTEE_JOUEUR = 60
BarresVivantes.CHUTE = 0.08
BarresVivantes.TRACE = 0.45
BarresVivantes.SOIN = 0.3

----------------------------------------------------------------------------------------------------
-- Arcs : le nombre se lit dans les phases du boss, jamais un second réglage.

-- Seuils de début d'arc, décroissants, à partir des phases ({ from = 1 }, { from = 0.66 }, ...).
-- Sans phases : un seul arc, deux pour un monstre rare.
function BarresVivantes.seuils(phases: any, rare: boolean?): { number }
	local seuils: { number } = {}
	if type(phases) == "table" then
		for _, phase in phases do
			local from = type(phase) == "table" and phase.from
			local precedent = seuils[#seuils]
			if type(from) == "number" and from > 0 and (precedent == nil or from < precedent) then
				table.insert(seuils, from)
			end
		end
	end
	if #seuils == 0 then
		return if rare then { 1, 0.5 } else { 1 }
	end
	seuils[1] = 1
	return seuils
end

export type Arcs = {
	index: number, -- arc en cours, 1 au début du combat
	total: number,
	restants: number, -- arcs pleins encore en réserve sous celui en cours
	rempli: number, -- part de l'arc en cours, 0 à 1
}

-- À un seuil exact, on est déjà dans l'arc suivant (même règle que BossPhases.onHealth).
-- `plancher` : part de vie où le combat s'arrête (boss qui se rendort) ; le dernier arc se vide jusque-là.
function BarresVivantes.arcs(seuils: { number }, ratio: number, plancher: number?): Arcs
	local r = if ratio == ratio then math.clamp(ratio, 0, 1) else 0
	local index = 1
	for i = 2, #seuils do
		if r <= seuils[i] then
			index = i
		end
	end
	local haut, bas = seuils[index], seuils[index + 1] or plancher or 0
	return {
		index = index,
		total = #seuils,
		restants = #seuils - index,
		rempli = math.clamp((r - bas) / (haut - bas), 0, 1),
	}
end

----------------------------------------------------------------------------------------------------
-- Géométrie.

-- Les quatre points de Bézier d'un arc de cercle, dans le repère de l'ancre : -X est la gauche de la caméra,
-- +Z va vers elle. Le premier point est près de l'épaule.
function BarresVivantes.arc(rayon: number, angle: number?): { { x: number, z: number } }
	local ouverture = math.rad(angle or BarresVivantes.ANGLE)
	local k = 4 / 3 * math.tan(ouverture / 4) * rayon
	local c, s = math.cos(ouverture), math.sin(ouverture)
	local p3 = { x = -rayon * c, z = rayon * s }
	return {
		{ x = -rayon, z = 0 },
		{ x = -rayon, z = k },
		{ x = p3.x - k * s, z = p3.z - k * c },
		p3,
	}
end

-- Part 0..r de la courbe (annexe B) : la courbure reste celle de l'arc entier. Points : tout objet avec :Lerp.
function BarresVivantes.couper(p0: any, p1: any, p2: any, p3: any, r: number): (any, any, any, any)
	local a, b, c = p0:Lerp(p1, r), p1:Lerp(p2, r), p2:Lerp(p3, r)
	local d, e = a:Lerp(b, r), b:Lerp(c, r)
	return p0, a, d, d:Lerp(e, r)
end

-- Morceau de la courbe entre les parts `de` et `a` (éclats d'un arc qui se brise).
function BarresVivantes.morceau(
	p0: any,
	p1: any,
	p2: any,
	p3: any,
	de: number,
	a: number
): (any, any, any, any)
	local q0, q1, q2, q3 = BarresVivantes.couper(p0, p1, p2, p3, a)
	local t = if a > 0 then de / a else 0
	-- Fin de la courbe coupée : la même construction, lue depuis l'autre bout.
	local r0, r1, r2, r3 = BarresVivantes.couper(q3, q2, q1, q0, 1 - t)
	return r3, r2, r1, r0
end

-- Facteur de taille d'un monstre : largeur du modèle / 4, entre 0,8 et 6.
function BarresVivantes.echelle(largeur: number): number
	return math.clamp(largeur / 4, 0.8, 6)
end

----------------------------------------------------------------------------------------------------
-- États : la couleur n'est jamais seule, chaque palier a aussi un signe.

export type Etat = { nom: string, couleur: { number }, signe: string }

local ETATS = {
	haut = { nom = "haut", couleur = { 92, 196, 96 }, signe = "lisse" },
	moyen = { nom = "moyen", couleur = { 214, 134, 56 }, signe = "cran" },
	bas = { nom = "bas", couleur = { 214, 62, 52 }, signe = "felure" },
}
BarresVivantes.ENERGIE = { 80, 148, 232 }
BarresVivantes.IVOIRE = { 238, 230, 208 }
BarresVivantes.FOND = { 18, 16, 22 }

function BarresVivantes.etat(ratio: number): Etat
	if ratio < BarresVivantes.SEUIL_BAS then
		return ETATS.bas
	elseif ratio <= BarresVivantes.SEUIL_HAUT then
		return ETATS.moyen
	end
	return ETATS.haut
end

----------------------------------------------------------------------------------------------------
-- Visibilité.

export type Cible = {
	genre: string, -- "soi", "monstre", "boss", "allie", "joueur"
	distance: number,
	vie: number, -- 0 à 1
	energie: number?,
	enCombat: boolean?,
	vise: boolean?,
	passif: boolean?, -- faune paisible : pas de ruban tant qu'elle est intacte
	recent: boolean?, -- soi : quelque chose a changé il y a peu
	affiche: boolean?, -- déjà affiché à la dernière passe (hystérésis 35 / 60)
}

function BarresVivantes.visible(c: Cible): boolean
	if not (c.vie > 0) then
		return false
	end
	local blesse = c.vie < 0.999
	if c.genre == "soi" then
		return c.enCombat == true or blesse or (c.energie or 1) < 0.999 or c.recent == true
	elseif c.genre == "boss" then
		return c.distance <= BarresVivantes.PORTEE_BOSS
			and (
				blesse
				or c.vise == true
				or c.enCombat == true
				or c.distance < BarresVivantes.PROCHE
			)
	elseif c.genre == "monstre" then
		if c.distance > BarresVivantes.PORTEE then
			return false
		end
		if blesse or c.vise == true then
			return true
		end
		if c.passif then
			return false
		end
		return c.affiche == true or c.distance < BarresVivantes.PROCHE
	end
	if c.distance > BarresVivantes.PORTEE_JOUEUR then
		return false
	end
	if c.genre == "allie" then
		return blesse
	end
	return c.enCombat == true
end

-- Les `max` cibles les plus proches ont un ruban, les autres un simple point. La liste donnée n'est pas modifiée.
function BarresVivantes.choisir(liste: { any }, max: number?): ({ any }, { any })
	local triee = table.clone(liste)
	table.sort(triee, function(a, b)
		return a.distance < b.distance
	end)
	local rubans, points = {}, {}
	for i, cible in triee do
		table.insert(if i <= (max or BarresVivantes.MAX_CIBLES) then rubans else points, cible)
	end
	return rubans, points
end

----------------------------------------------------------------------------------------------------
-- Animation : la vie tombe vite et laisse une trace claire qui se vide ensuite ; le soin monte doucement.

export type Jauge = {
	cible: number,
	montre: number,
	trace: number,
	vitesse: number,
	vitesseTrace: number,
}

function BarresVivantes.jauge(ratio: number): Jauge
	return { cible = ratio, montre = ratio, trace = ratio, vitesse = 0, vitesseTrace = 0 }
end

-- Avance de `dt` secondes vers `cible`. Renvoie true si la cible vient de baisser (un coup).
function BarresVivantes.suivre(j: Jauge, cible: number, dt: number): boolean
	local coup = cible < j.cible - 1e-4
	if math.abs(cible - j.cible) > 1e-4 then
		j.cible = cible
		local duree = if cible < j.montre then BarresVivantes.CHUTE else BarresVivantes.SOIN
		j.vitesse = math.abs(cible - j.montre) / duree
		j.vitesseTrace = math.max(0, j.trace - cible) / BarresVivantes.TRACE
	end
	local reste = dt
	if j.montre > j.cible then
		local besoin = (j.montre - j.cible) / j.vitesse
		j.montre = math.max(j.cible, j.montre - j.vitesse * dt)
		reste = math.max(0, dt - besoin) -- la trace attend la fin de la chute
	else
		j.montre = math.min(j.cible, j.montre + j.vitesse * dt)
	end
	if j.trace > j.cible then
		j.trace = math.max(j.cible, j.trace - j.vitesseTrace * reste)
	end
	j.trace = math.max(j.trace, j.montre)
	return coup
end

return BarresVivantes
