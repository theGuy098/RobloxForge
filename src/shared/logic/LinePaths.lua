--!strict
-- Dessins au trait de l'interface : icônes, fêlure et marque. Aucune image à charger : chaque dessin est une
-- liste de traits, posés par client/ui/LineArt (Path2D). Logique pure.
--
-- Un trait : `points` = { x1, y1, x2, y2, ... } dans la grille du dessin ; `smooth` arrondit le passage aux
-- points ; `closed` referme ; `weight` multiplie l'épaisseur demandée.

export type Stroke = {
	points: { number },
	smooth: boolean?,
	closed: boolean?,
	weight: number?,
}

local LinePaths = {}

-- Côté de la grille des icônes, de la marque et de la fêlure.
LinePaths.ICON_GRID = 24
LinePaths.MARK_GRID = 120
LinePaths.CRACK_GRID = 100
-- Limite de Path2D : points par trait.
LinePaths.MAX_POINTS = 100

local function line(points: { number }, closed: boolean?): Stroke
	return { points = points, closed = closed }
end
local function curve(points: { number }, closed: boolean?): Stroke
	return { points = points, smooth = true, closed = closed }
end

LinePaths.icons = {
	-- Sac : poche, rabat et boucle.
	bag = {
		curve({ 6, 9, 4, 15, 5.5, 20, 12, 21, 18.5, 20, 20, 15, 18, 9 }),
		line({ 5, 9, 19, 9 }),
		curve({ 8.5, 9, 9, 4.5, 12, 3, 15, 4.5, 15.5, 9 }),
		line({ 12, 9, 12, 14 }),
	},
	-- Carte pliée en trois.
	map = {
		line({ 3, 6, 9, 3.5, 15, 6, 21, 3.5, 21, 18, 15, 20.5, 9, 18, 3, 20.5 }, true),
		line({ 9, 3.5, 9, 18 }),
		line({ 15, 6, 15, 20.5 }),
	},
	-- Carnet et ses lignes.
	journal = {
		line({ 5, 3, 19, 3, 19, 21, 5, 21 }, true),
		line({ 8.5, 3, 8.5, 21 }),
		line({ 11.5, 8, 16, 8 }),
		line({ 11.5, 12, 16, 12 }),
	},
	-- Éclat fêlé.
	mark = {
		line({ 12, 2, 19.5, 12, 12, 22, 4.5, 12 }, true),
		line({ 12, 2, 10.6, 8, 13.6, 11.5, 11, 15.5, 12, 22 }),
	},
	-- Livre ouvert.
	book = {
		curve({ 12, 6.5, 8, 4.6, 3, 5 }),
		curve({ 12, 6.5, 16, 4.6, 21, 5 }),
		line({ 3, 5, 3, 18.5 }),
		line({ 21, 5, 21, 18.5 }),
		curve({ 3, 18.5, 8, 18.1, 12, 20.2, 16, 18.1, 21, 18.5 }),
		line({ 12, 6.5, 12, 20 }),
	},
	-- Personnage.
	person = {
		curve({ 12, 3, 15.6, 6.8, 12, 10.6, 8.4, 6.8 }, true),
		curve({ 4.5, 21, 5.8, 15.6, 12, 13.4, 18.2, 15.6, 19.5, 21 }),
	},
	-- Réglages : trois curseurs.
	settings = {
		line({ 3, 6, 21, 6 }),
		line({ 3, 12, 21, 12 }),
		line({ 3, 18, 21, 18 }),
		{ points = { 15, 3.6, 15, 8.4 }, weight = 1.8 },
		{ points = { 8, 9.6, 8, 14.4 }, weight = 1.8 },
		{ points = { 17, 15.6, 17, 20.4 }, weight = 1.8 },
	},
	-- Couronne de laurier réduite à une étoile.
	star = {
		line({
			12,
			2.5,
			14.8,
			8.8,
			21.5,
			9.5,
			16.5,
			14,
			17.9,
			20.8,
			12,
			17.3,
			6.1,
			20.8,
			7.5,
			14,
			2.5,
			9.5,
			9.2,
			8.8,
		}, true),
	},
	-- Fiche : portrait et lignes.
	sheet = {
		line({ 3, 5, 21, 5, 21, 19, 3, 19 }, true),
		curve({ 8, 8, 9.8, 9.9, 8, 11.8, 6.2, 9.9 }, true),
		curve({ 5, 16, 6, 13.9, 8, 13.4, 10, 13.9, 11, 16 }),
		line({ 14, 9.5, 18, 9.5 }),
		line({ 14, 14, 18, 14 }),
	},
	sword = {
		line({ 20.5, 3.5, 9.5, 14.5 }),
		line({ 6, 11.5, 12.5, 18 }),
		{ points = { 9, 15, 4, 20 }, weight = 1.6 },
	},
	flask = {
		line({ 9, 3, 15, 3 }),
		curve({ 10, 3, 10, 9.5, 5, 18.5, 7, 21, 17, 21, 19, 18.5, 14, 9.5, 14, 3 }),
		line({ 7.5, 15, 16.5, 15 }),
	},
	close = { line({ 6, 6, 18, 18 }), line({ 18, 6, 6, 18 }) },
	back = { line({ 15, 5, 8, 12, 15, 19 }) },
} :: { [string]: { Stroke } }

-- La fêlure (plan §20.1) : un tronc qui s'amincit et trois branches. Grille 100 x 100, du coin haut gauche
-- vers le bas droit. Une seule par écran (voir client/ui/Crack).
LinePaths.crack = {
	{ points = { 0, 0, 15, 9, 21, 26, 38, 33 }, weight = 1.5 },
	{ points = { 38, 33, 45, 51, 62, 58 }, weight = 1.1 },
	{ points = { 62, 58, 69, 77, 84, 84, 100, 100 }, weight = 0.7 },
	{ points = { 21, 26, 14, 40, 18, 52 }, weight = 0.8 },
	{ points = { 38, 33, 55, 30, 66, 20 }, weight = 0.8 },
	{ points = { 62, 58, 80, 56, 92, 63 }, weight = 0.6 },
} :: { Stroke }

-- La marque : une paume. Contour pour le Nom, doigts pour la Main, cœur pour le Corps (§10.1). Grille 120.
LinePaths.mark = {
	outline = {
		curve({
			40,
			118,
			36,
			98,
			26,
			80,
			19,
			60,
			15.5,
			48,
			19.5,
			42,
			25,
			46,
			31,
			62,
			32,
			60,
			30,
			42,
			29.5,
			24,
			35,
			18.5,
			40.5,
			24,
			43,
			44,
			45,
			56,
			46.5,
			38,
			47,
			15,
			52.5,
			9,
			58,
			15,
			58.5,
			38,
			60,
			56,
			63.5,
			42,
			66,
			22,
			71.5,
			17,
			76.5,
			22.5,
			75,
			44,
			72.5,
			64,
			75,
			73,
			84,
			66,
			94,
			53.5,
			101,
			52,
			104,
			58.5,
			97,
			73,
			86,
			87,
			78,
			100,
			74,
			118,
		}),
	},
	fingers = {
		line({ 21, 50, 29, 71 }),
		line({ 35, 27, 39, 66 }),
		line({ 52.5, 18, 52.5, 64 }),
		line({ 70, 25, 66, 66 }),
		line({ 97, 60, 80, 83 }),
	},
	heart = {
		line({ 54, 74, 65, 88, 54, 102, 43, 88 }, true),
		line({ 54, 74, 51.5, 83, 57, 88, 52, 94, 54, 102 }),
	},
	-- Éclats gagnés aux niveaux 20, 60, 100, 150 et 200 : ils rayonnent du cœur.
	shards = {
		{ line({ 65, 88, 71, 85, 73, 79 }) },
		{ line({ 43, 88, 37, 85, 34, 79 }) },
		{ line({ 54, 102, 57, 109, 53, 116 }) },
		{ line({ 65, 88, 71, 93, 70, 101 }) },
		{ line({ 43, 88, 39, 95, 43, 103 }) },
	},
}

-- Niveaux où la marque change de dessin (§10.1).
LinePaths.MARK_LEVELS = { 1, 20, 60, 100, 150, 200 }

-- Dessin de la marque (1 à 6) pour un niveau.
function LinePaths.markStage(level: any): number
	local stage = 1
	if type(level) ~= "number" or level ~= level then
		return stage
	end
	for index, minimum in LinePaths.MARK_LEVELS do
		if level >= minimum then
			stage = index
		end
	end
	return stage
end

-- Tangentes (dx, dy) d'un trait souple, au passage de chaque point (Catmull-Rom ; un sixième de la corde).
function LinePaths.tangents(stroke: Stroke): { number }
	local points = stroke.points
	local count = #points // 2
	local out: { number } = {}
	for index = 1, count do
		local before, after = index - 1, index + 1
		if stroke.closed then
			before = if before < 1 then count else before
			after = if after > count then 1 else after
		else
			before = math.max(before, 1)
			after = math.min(after, count)
		end
		local factor = if stroke.smooth then 1 / 6 else 0
		out[index * 2 - 1] = (points[after * 2 - 1] - points[before * 2 - 1]) * factor
		out[index * 2] = (points[after * 2] - points[before * 2]) * factor
	end
	return out
end

return LinePaths
