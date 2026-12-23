--!strict
-- Le vent vu par les plantes : une seule direction pour tout le monde, une vague et des rafales qui avancent avec elle.
-- La source est Wind.lua ; ici, on en tire chaque image un « souffle » partagé, puis le déplacement d'une touffe ou
-- l'angle d'une branche à un endroit donné. Logique pure, sans mémoire par plante.
-- Les distances sont comptées depuis la caméra : loin de l'origine du monde, un léger changement de direction ferait
-- sinon défiler toute la prairie. Le glissement de la caméra est rendu à la vague, qui ne saute donc jamais.

local Wind = (require :: any)(if game ~= nil then script.Parent.Wind else "./Wind")

export type Souffle = {
	t: number, -- secondes
	dx: number, -- direction du vent, vecteur unité au sol
	dz: number,
	angle: number,
	force: number, -- 0,15 à 1
	rafale: number, -- 0 à 1, à la caméra
	x: number, -- point de référence (caméra)
	z: number,
	vague: number, -- studs parcourus par la vague
	rafales: { number }, -- rafale à AVANT + (i - 1) × PAS studs sous le vent de la caméra
}

local LONGUEUR = 34 -- studs entre deux crêtes de la vague
local VITESSE = { calme = 7, fort = 21 } -- studs par seconde de la vague
local TRAVERS = 0.045 -- radians par stud en travers du vent : les crêtes serpentent
local AVANT = -160 -- studs : début de la table des rafales, au vent de la caméra
local PAS = 8 -- studs
local CASES = 41 -- jusqu'à 160 studs sous le vent
local TAU = 2 * math.pi

local VentVegetation = {}
VentVegetation.LONGUEUR = LONGUEUR

function VentVegetation.nouveau(): Souffle
	return {
		t = 0,
		dx = 1,
		dz = 0,
		angle = 0,
		force = 0.5,
		rafale = 0,
		x = 0,
		z = 0,
		vague = 0,
		rafales = table.create(CASES, 0),
	}
end

-- Avance le souffle à l'instant `now` ; (x, z) : caméra. À appeler une fois par image, avant tout le reste.
function VentVegetation.avancer(s: Souffle, now: number, x: number, z: number)
	local angle, force, rafale = Wind.breath(now)
	local dt = math.clamp(now - s.t, 0, 0.25)
	s.t, s.angle, s.force, s.rafale = now, angle, force, rafale
	s.dx, s.dz = math.cos(angle), math.sin(angle)
	local vitesse = VITESSE.calme + (VITESSE.fort - VITESSE.calme) * force
	-- La vague avance ; le déplacement de la caméra est compensé pour que l'herbe ne bouge pas avec elle.
	s.vague = (s.vague + vitesse * dt - (x - s.x) * s.dx - (z - s.z) * s.dz) % (LONGUEUR * 60)
	s.x, s.z = x, z
	for i = 1, CASES do
		s.rafales[i] = Wind.gust(now - (AVANT + (i - 1) * PAS) / Wind.GUST_SPEED)
	end
end

-- Rafale (0 à 1) à `aval` studs sous le vent de la caméra.
local function rafaleA(s: Souffle, aval: number): number
	local u = math.clamp((aval - AVANT) / PAS, 0, CASES - 1.001)
	local i = math.floor(u)
	local a = s.rafales[i + 1]
	return a + (s.rafales[i + 2] - a) * (u - i)
end

-- Inclinaison dans le sens du vent (0 : droit ; environ 1 : couché par une rafale) et tremblement (-1 à 1).
-- `graine` (0 à 1) décale un peu chaque plante de ses voisines.
function VentVegetation.pousse(s: Souffle, x: number, z: number, graine: number): (number, number)
	local rx, rz = x - s.x, z - s.z
	local aval = rx * s.dx + rz * s.dz
	local travers = rz * s.dx - rx * s.dz
	local serpent = 0.7 * math.sin(travers * TRAVERS + graine)
	local phase = (aval - s.vague) / LONGUEUR * TAU + serpent + graine * 0.9
	local r = rafaleA(s, aval)
	-- Deux vagues de longueurs sans rapport simple : le dessin ne se répète pas à l'oeil.
	local vague = 0.62 * math.sin(phase) + 0.38 * math.sin(phase * 0.41 + 1.7)
	local incline = s.force * (0.34 + 0.2 * vague) + r * (0.42 + 0.1 * vague)
	local tremble = math.sin(s.t * (5.1 + graine * 2.3) + graine * 40) * (0.35 + 0.65 * r) * s.force
	return incline, tremble
end

-- Déplacement (studs) de la pointe des brins d'une touffe haute de `hauteur` studs. `souplesse` : 1 pour l'herbe.
-- La pointe descend en se couchant : un brin garde sa longueur.
function VentVegetation.herbe(
	s: Souffle,
	x: number,
	z: number,
	graine: number,
	hauteur: number,
	souplesse: number
): (number, number, number)
	local incline, tremble = VentVegetation.pousse(s, x, z, graine)
	local a = math.clamp(incline * souplesse, 0, 0.85)
	local b = tremble * 0.07 * souplesse
	return (a * s.dx - b * s.dz) * hauteur,
		(math.sqrt(1 - a * a) - 1) * hauteur,
		(a * s.dz + b * s.dx) * hauteur
end

-- Angle (radians) d'une branche autour de l'axe horizontal perpendiculaire au vent, positif quand elle plie sous le vent.
-- `periode` : secondes d'un balancement ; `phase` : 0 à 1, propre à la branche ; `raideur` : 1 maîtresse, 0 rameau.
function VentVegetation.branche(
	s: Souffle,
	incline: number,
	phase: number,
	periode: number,
	amplitude: number
): number
	local w = s.t / periode * TAU + phase * TAU
	local balance = 0.7 * math.sin(w) + 0.3 * math.sin(w * 1.73 + phase * 9)
	return amplitude * (0.45 * incline + balance * (0.18 + 0.42 * incline))
end

return VentVegetation
