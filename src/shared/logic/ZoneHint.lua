--!strict
-- Guidage sans marqueur (plan §18.2) : la carte entoure une zone au lieu de montrer un point, et la flèche
-- n'existe que pendant la première heure ou avec l'option d'aide. Logique pure.

local ZoneHint = {}

-- Rayon du cercle en studs : une petite marche de recherche, jamais « sous tes pieds ».
ZoneHint.RADIUS = 140
-- Décalage du centre par rapport à la cible, en part du rayon : la cible est dedans, jamais au milieu.
local OFFSET_MIN = 0.3
local OFFSET_MAX = 0.7
-- Première heure de jeu (s). Sans durée connue, le niveau en tient lieu : le niveau 10 se gagne en une heure
-- (plan §11.1).
ZoneHint.FIRST_HOUR = 3600
ZoneHint.FIRST_HOUR_LEVEL = 10

-- Attribut du joueur pour l'option d'aide.
ZoneHint.HELP_ATTRIBUTE = "Aide_guidage"

export type Circle = { x: number, z: number, radius: number }

-- Nombre stable entre 0 et 1 tiré des coordonnées : le cercle ne bouge pas d'une ouverture à l'autre.
local function stable(x: number, z: number, salt: number): number
	local value = math.sin(x * 12.9898 + z * 78.233 + salt * 37.719) * 43758.5453
	return value - math.floor(value)
end

local function finite(value: any): boolean
	return type(value) == "number" and value == value and math.abs(value) < math.huge
end

-- Cercle qui entoure la cible, ou nil pour une cible invalide.
function ZoneHint.circle(target: any, radius: number?): Circle?
	if type(target) ~= "table" or not finite(target.x) or not finite(target.z) then
		return nil
	end
	local size = radius or ZoneHint.RADIUS
	local x, z = math.floor(target.x + 0.5), math.floor(target.z + 0.5)
	local angle = stable(x, z, 1) * math.pi * 2
	local shift = (OFFSET_MIN + (OFFSET_MAX - OFFSET_MIN) * stable(x, z, 2)) * size
	return {
		x = target.x + math.cos(angle) * shift,
		z = target.z + math.sin(angle) * shift,
		radius = size,
	}
end

-- Vrai si le point est dans la zone.
function ZoneHint.inside(circle: Circle, x: number, z: number): boolean
	return (x - circle.x) ^ 2 + (z - circle.z) ^ 2 <= circle.radius ^ 2
end

-- La flèche et le repère du monde sont-ils permis ?
function ZoneHint.arrowAllowed(help: any, playSeconds: any, level: any): boolean
	if help == true then
		return true
	end
	if finite(playSeconds) then
		return playSeconds < ZoneHint.FIRST_HOUR
	end
	return finite(level) and level < ZoneHint.FIRST_HOUR_LEVEL
end

return ZoneHint
