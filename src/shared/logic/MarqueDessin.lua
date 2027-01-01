--!strict
-- Dessin de la marque sur l'avant-bras gauche : une fêlure d'or qui part du poignet et gagne vers le coude. Six dessins
-- (niveaux 1, 20, 60, 100, 150, 200), chacun garde les traits du précédent.
-- Logique pure : les traits sont posés par client/controllers/MarqueBras, et par la planche de tools/apercus.

local MarqueDessin = {}

MarqueDessin.NIVEAUX = { 1, 20, 60, 100, 150, 200 }

-- Traits : { u, v, u, v, ... } ; u de -1 à 1 en travers du bras, v de 0 (poignet) à 1 (coude).
-- `e` : épaisseur, en part de la largeur du bras.
type Trait = { e: number, p: { number } }

local TRAITS: { { Trait } } = {
	-- 1 : la fêlure sort du poignet, deux petites branches.
	{
		{ e = 0.12, p = { 0.1, 0, -0.18, 0.1, 0.14, 0.2, -0.06, 0.31 } },
		{ e = 0.065, p = { -0.18, 0.1, -0.58, 0.17 } },
		{ e = 0.065, p = { 0.14, 0.2, 0.56, 0.27 } },
	},
	-- 20 : elle monte.
	{
		{ e = 0.1, p = { -0.06, 0.31, 0.18, 0.39, 0, 0.47 } },
	},
	-- 60 : un cœur en losange, au milieu du bras.
	{
		{ e = 0.085, p = { 0, 0.47, 0.36, 0.555, 0, 0.64, -0.36, 0.555, 0, 0.47 } },
	},
	-- 100 : deux bras l'entourent.
	{
		{ e = 0.065, p = { -0.58, 0.17, -0.78, 0.31, -0.62, 0.46, -0.36, 0.555 } },
		{ e = 0.065, p = { 0.56, 0.27, 0.78, 0.4, 0.36, 0.555 } },
	},
	-- 150 : elle dépasse le cœur, deux rayons s'ouvrent.
	{
		{ e = 0.085, p = { 0, 0.64, -0.16, 0.72, 0.08, 0.81 } },
		{ e = 0.065, p = { 0.36, 0.555, 0.8, 0.63, 0.7, 0.75 } },
		{ e = 0.065, p = { -0.36, 0.555, -0.8, 0.63, -0.7, 0.75 } },
	},
	-- 200 : la couronne ferme le dessin au coude ; le cœur est plein.
	{
		{ e = 0.085, p = { 0.08, 0.81, 0, 0.94 } },
		{ e = 0.065, p = { 0.7, 0.75, 0.34, 0.85, 0, 0.94 } },
		{ e = 0.065, p = { -0.7, 0.75, -0.34, 0.85, 0, 0.94 } },
		{ e = 0.26, p = { 0, 0.52, 0, 0.59 } },
	},
}

-- 1 à 6. Un niveau illisible donne le premier dessin.
function MarqueDessin.palier(niveau: any): number
	local palier = 1
	if type(niveau) == "number" and niveau == niveau then
		for index, seuil in MarqueDessin.NIVEAUX do
			if niveau >= seuil then
				palier = index
			end
		end
	end
	return palier
end

export type Piece = {
	pos: vector, -- centre, dans le repère de l'avant-bras (LeftLowerArm)
	tourne: number, -- rotation autour de z (radians) : le grand côté est y
	taille: vector,
	v: number, -- hauteur sur le bras (0 poignet, 1 coude) : l'ordre d'allumage
}

-- La marque est sur la face avant de l'avant-bras (-z) : c'est elle qui regarde les yeux quand le bras se plie.
local LARGEUR = 0.42 -- demi-largeur utile, en part de la largeur du bras
local BAS, HAUT = 0.03, 0.94 -- marges au poignet et au coude, en part de la longueur
local EPAISSEUR = 0.03 -- relief des traits (studs)
local ARRONDI = 0.05 -- le bras est un peu rond : les traits des bords reculent (part de la profondeur)

-- Point (u, v) de la surface, pour un avant-bras de taille `bras` (studs).
function MarqueDessin.point(u: number, v: number, bras: vector): vector
	return vector.create(
		u * LARGEUR * bras.x,
		(-0.5 + BAS + (HAUT - BAS) * v) * bras.y,
		-bras.z * (0.5 - ARRONDI * u * u) - EPAISSEUR * 0.3
	)
end

-- Traits du dessin `palier` (1 à 6), posés sur un avant-bras de taille `bras`.
function MarqueDessin.pieces(palier: number, bras: vector): { Piece }
	local pieces: { Piece } = {}
	for rang = 1, math.clamp(math.floor(palier), 1, #TRAITS) do
		for _, trait in TRAITS[rang] do
			local p = trait.p
			for i = 1, #p - 3, 2 do
				local a = MarqueDessin.point(p[i], p[i + 1], bras)
				local b = MarqueDessin.point(p[i + 2], p[i + 3], bras)
				local d = b - a
				local e = math.max(0.02, trait.e * bras.x)
				table.insert(pieces, {
					pos = (a + b) * 0.5,
					tourne = math.atan2(-d.x, d.y),
					-- Un rien plus long : les coudes de la ligne se touchent.
					taille = vector.create(
						e,
						math.sqrt(d.x * d.x + d.y * d.y) + e * 0.5,
						EPAISSEUR
					),
					v = (p[i + 1] + p[i + 3]) / 2,
				})
			end
		end
	end
	return pieces
end

-- Éclat (0 à 1) d'un trait quand la marque s'allume : la lumière court du poignet au coude.
local COURSE = 0.6
function MarqueDessin.eclat(v: number, k: number): number
	return math.clamp(k * (1 + COURSE) - v * COURSE, 0, 1)
end

return MarqueDessin
