--!strict
-- Aides d'écriture des gestes de la vie (récolte, cuisine, repos, travail). Rien de neuf dans le format : une main reste
-- { x, y, z, f = doigts, p = paume } ou { world = ... }, comme dans GestureData. Ces fonctions calculent seulement la
-- paume à partir de la direction de l'outil, plus facile à imaginer qu'une paume.

local Base = {}

export type Point = { number }
export type Geste = {
	id: string,
	duree: number, -- durée de l'entrée et d'un tour (s)
	boucle: number?, -- la boucle repart de cet instant ; 0 : tout le geste est la boucle ; absent : joué une fois
	impact: number?, -- instant utile (choc, prise) depuis le début de la boucle, ou du geste s'il n'y en a pas (s)
	autres: { number }?, -- autres chocs du même tour, même repère
	depuis: string?, -- première pose = dernière pose de ce geste (sinon : debout, au repos)
	vers: string?, -- la dernière pose est la première de ce geste (sinon : retour au repos)
	tenu: boolean?, -- la dernière pose se garde (couché) : pas de retour au repos
	entier: boolean?, -- la version courte garde tout le corps (assis, couché) au lieu des bras seuls
	assise: boolean?, -- sur un vrai siège (Humanoid.Sit), ne jouer que le haut du corps
	objets: { string },
	decor: { string }?, -- meuble supposé devant soi : dessiné dans la planche, jamais en jeu
	keys: { any },
}

local function unit(a: Point): Point
	local n = math.sqrt(a[1] * a[1] + a[2] * a[2] + a[3] * a[3])
	return { a[1] / n, a[2] / n, a[3] / n }
end

local function cross(a: Point, b: Point): Point
	return { a[2] * b[3] - a[3] * b[2], a[3] * b[1] - a[1] * b[3], a[1] * b[2] - a[2] * b[1] }
end

-- Doigts perpendiculaires à l'outil, au plus près de la direction voulue.
local function autour(f: Point, d: Point): Point
	local k = f[1] * d[1] + f[2] * d[2] + f[3] * d[3]
	return unit({ f[1] - d[1] * k, f[2] - d[2] * k, f[3] - d[3] * k })
end

-- Main fermée sur un outil qui sort du côté du pouce dans la direction `d`. `cote` : 1 à droite, -1 à gauche.
-- `sol` : la position est { x, hauteur au-dessus du sol, z } au lieu d'être mesurée depuis les épaules.
function Base.outil(cote: number, at: Point, f: Point, d: Point, sol: boolean?): any
	local axe = unit(d)
	local doigts = autour(f, axe)
	local paume = if cote > 0 then cross(axe, doigts) else cross(doigts, axe)
	local main: any = { f = doigts, p = paume }
	if sol then
		main.world = at
	else
		main[1], main[2], main[3] = at[1], at[2], at[3]
	end
	return main
end

-- Deux mains sur un même manche, la droite du côté de la tête de l'outil. `fd`, `fg` : direction des doigts.
-- `pend` : l'outil pend vers le sol (balai, bêche) ; les pouces regardent alors le haut du manche, pas le fer.
function Base.manche(
	droite: Point,
	gauche: Point,
	sol: boolean?,
	fd: Point?,
	fg: Point?,
	pend: boolean?
): (any, any)
	local s = if pend then -1 else 1
	local d =
		{ (droite[1] - gauche[1]) * s, (droite[2] - gauche[2]) * s, (droite[3] - gauche[3]) * s }
	return Base.outil(1, droite, fd or { -0.35, -0.3, -0.9 }, d, sol),
		Base.outil(-1, gauche, fg or { 0.35, -0.3, -0.9 }, d, sol)
end

-- Debout, détendu : la même pose que GestureTimeline.rest (vérifié par AnimVie.spec).
function Base.repos(t: number, ease: { string }?): any
	return {
		t = t,
		ease = ease or { "Sine", "InOut" },
		hips = { yaw = 0, lean = 0, roll = 0, x = 0, y = -0.05, z = 0 },
		chest = { yaw = 0, lean = 2, tilt = 0 },
		head = { yaw = 0, lean = 0, tilt = 0 },
		R = { 0.95, -1.94, -0.12, f = { 0.05, -1, -0.12 }, p = { -1, 0, 0.1 } },
		L = { -0.95, -1.94, -0.12, f = { -0.05, -1, -0.12 }, p = { 1, 0, 0.1 } },
		feet = { R = { 0.5, 0.05, -8, 0, 0 }, L = { -0.5, -0.12, 8, 0, 0 } },
	}
end

-- Recopie une pose à un autre instant, avec quelques changements : fermer une boucle, partir de la pose d'un autre geste.
function Base.pose(source: any, t: number, change: any?): any
	local key = table.clone(source)
	key.t = t
	for nom, valeur in change or {} do
		key[nom] = valeur
	end
	return key
end

Base.SORTIE = { "Quad", "Out" }
Base.CHUTE = { "Quad", "In" }
Base.DOUX = { "Sine", "InOut" }
Base.RESSORT = { "Back", "Out" }

return Base
