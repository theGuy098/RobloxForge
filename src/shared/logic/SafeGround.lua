--!strict
-- Vérification d'un point d'arrivée avant tout déplacement de joueur : sol présent, hors de l'eau, pente
-- praticable, hors d'un mur, place pour un personnage de 5 studs. Logique pure : l'appelant fournit `cast`,
-- qui lance un rayon (origine, direction) et renvoie la première surface solide touchée, ou nil.
-- Le serveur (SafeTeleport) et le script d'audit de Studio (tools/studio/verifier_destinations.luau) utilisent
-- cette même règle.

export type Hit = { y: number, material: string, normalY: number }
-- cast(ox, oy, oz, dx, dy, dz) -> première surface touchée sur le segment, ou nil.
export type Cast = (number, number, number, number, number, number) -> Hit?
export type Point = { x: number, y: number, z: number }

local SafeGround = {}

SafeGround.CONFIG = {
	-- Hauteur de départ du rayon vers le bas et sa longueur (studs) : couvre le relief du monde local.
	castTop = 900,
	castLength = 1100,
	-- Hauteur d'un personnage (studs) : l'espace libre au-dessus du sol doit au moins la valoir.
	clearanceHeight = 5,
	-- Rayon du corps (studs) : distance libre exigée autour du point, à deux hauteurs.
	bodyRadius = 1.5,
	wallHeights = { 2, 4.5 },
	-- Pente maximale : composante verticale de la normale (0,7 = environ 45 degrés).
	minNormalY = 0.7,
	-- Toit : si une autre surface existe plus de `minRoofGap` studs sous le sol trouvé (sur `roofDepth` studs),
	-- ce « sol » est un toit, un pont ou un plancher en hauteur, pas le terrain.
	roofDepth = 60,
	minRoofGap = 8,
	-- Décalages essayés autour du point demandé (studs) et nombre de directions par anneau.
	searchRadii = { 0, 4, 8, 12, 16, 24 },
	directions = 8,
}

local WATER = "Water"

-- Raisons de refus, stables pour les journaux et les tests.
SafeGround.NO_GROUND = "no_ground"
SafeGround.WATER = "water"
SafeGround.TOO_STEEP = "too_steep"
SafeGround.WALL = "wall"
SafeGround.LOW_CEILING = "low_ceiling"
SafeGround.ELEVATED = "elevated"

local function isFinite(value: any): boolean
	return type(value) == "number" and value == value and math.abs(value) < math.huge
end

-- Vérifie un point précis. Renvoie (hauteur du sol, nil) si le point est sûr, sinon (nil, raison).
function SafeGround.check(cast: Cast, x: number, z: number): (number?, string?)
	if not isFinite(x) or not isFinite(z) then
		return nil, SafeGround.NO_GROUND
	end
	local config = SafeGround.CONFIG
	local ground = cast(x, config.castTop, z, 0, -config.castLength, 0)
	if ground == nil then
		return nil, SafeGround.NO_GROUND
	end
	if ground.material == WATER then
		return nil, SafeGround.WATER
	end
	if ground.normalY < config.minNormalY then
		return nil, SafeGround.TOO_STEEP
	end
	local y = ground.y
	local below = cast(x, y - 0.3, z, 0, -config.roofDepth, 0)
	if below ~= nil and below.y < y - config.minRoofGap then
		return nil, SafeGround.ELEVATED
	end
	-- Plafond : le départ est légèrement au-dessus du sol pour ne pas toucher la surface elle-même.
	if cast(x, y + 0.1, z, 0, config.clearanceHeight, 0) ~= nil then
		return nil, SafeGround.LOW_CEILING
	end
	for index = 0, config.directions - 1 do
		local angle = index / config.directions * 2 * math.pi
		local dx, dz = math.cos(angle) * config.bodyRadius, math.sin(angle) * config.bodyRadius
		for _, height in config.wallHeights do
			if cast(x, y + height, z, dx, 0, dz) ~= nil then
				return nil, SafeGround.WALL
			end
		end
	end
	return y, nil
end

-- Cherche un point sûr au plus près de (x, z) : le point lui-même, puis des anneaux de plus en plus larges.
-- Renvoie (point, nil) ou (nil, raison du refus au point demandé).
function SafeGround.find(cast: Cast, x: number, z: number): (Point?, string?)
	local config = SafeGround.CONFIG
	local firstReason: string? = nil
	for _, radius in config.searchRadii do
		local count = if radius == 0 then 1 else config.directions
		for index = 0, count - 1 do
			local angle = index / count * 2 * math.pi
			local px, pz = x + math.cos(angle) * radius, z + math.sin(angle) * radius
			local y, reason = SafeGround.check(cast, px, pz)
			if y ~= nil then
				return { x = px, y = y, z = pz }, nil
			end
			if firstReason == nil then
				firstReason = reason
			end
		end
	end
	return nil, firstReason
end

return SafeGround
