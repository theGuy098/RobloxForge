--!strict
-- Vent, tempêtes de sable et éruptions : tout est tiré de l'heure avec une graine stable, donc identique sur
-- tous les serveurs. Logique pure.

local Seeded = (require :: any)(if game ~= nil then script.Parent.Seeded else "./Seeded")

local Wind = {}

-- La direction change environ toutes les 10 minutes (un quart de journée de jeu).
Wind.SLOT = 600
Wind.TURN = 60
-- Effet du vent sur la course : +10 % dans le dos, -10 % de face.
Wind.SPEED_EFFECT = 0.1
-- Déviation d'une flèche (studs par seconde de vol au carré) à force 1 ; un empennage la divise.
Wind.ARROW_PUSH = 8
-- Tempête de sable : une tranche de 20 minutes sur quatre, pendant 4 minutes.
Wind.STORM_SLOT = 1200
Wind.STORM_SECONDS = 240
Wind.STORM_CHANCE = 0.25
-- Les coulées de lave changent de lit après chaque éruption (une toutes les 90 minutes).
Wind.ERUPTION_PERIOD = 5400
Wind.LAVA_LAYOUTS = 3

local function finite(n: number): number
	return if n == n and math.abs(n) < math.huge then n else 0
end

local function drawSlot(usage: string, slot: number): number
	return Seeded.new(`{usage}|{slot}`)()
end

-- Direction (radians, 0 = est, sens des z positifs) et force (0,5 à 1) du vent à l'instant donné.
function Wind.at(now: number): (number, number)
	local t = finite(now)
	local slot = math.floor(t / Wind.SLOT)
	local into = t - slot * Wind.SLOT
	local angle = drawSlot("vent-angle", slot) * 2 * math.pi
	local force = 0.5 + 0.5 * drawSlot("vent-force", slot)
	if into < Wind.TURN then
		local previous = drawSlot("vent-angle", slot - 1) * 2 * math.pi
		local turn = (angle - previous + math.pi) % (2 * math.pi) - math.pi
		local alpha = into / Wind.TURN
		angle = previous + turn * alpha
		local before = 0.5 + 0.5 * drawSlot("vent-force", slot - 1)
		force = before + (force - before) * alpha
	end
	return angle % (2 * math.pi), force
end

-- Cosinus entre le déplacement (dx, dz) et le vent : 1 dans le dos, -1 de face, 0 à l'arrêt.
function Wind.alignment(angle: number, dx: number, dz: number): number
	local length = math.sqrt(finite(dx) ^ 2 + finite(dz) ^ 2)
	if length < 1e-6 then
		return 0
	end
	return math.clamp((math.cos(angle) * dx + math.sin(angle) * dz) / length, -1, 1)
end

-- Multiplicateur de vitesse : 1,1 dans le dos, 0,9 de face.
function Wind.speedFactor(angle: number, dx: number, dz: number): number
	return 1 + Wind.SPEED_EFFECT * Wind.alignment(angle, dx, dz)
end

-- Décalage d'une flèche (x, z, en studs) après `flightSeconds` de vol ; `resist` de 0 à 1 (empennage).
function Wind.arrowDrift(
	angle: number,
	force: number,
	flightSeconds: number,
	resist: number
): (number, number)
	local t = math.clamp(finite(flightSeconds), 0, 10)
	local push = Wind.ARROW_PUSH
		* math.clamp(finite(force), 0, 1)
		* (1 - math.clamp(finite(resist), 0, 1))
	local shift = 0.5 * push * t * t
	return math.cos(angle) * shift, math.sin(angle) * shift
end

-- Vrai si une bête placée en (dx, dz) par rapport au joueur sent son odeur (le vent souffle vers elle).
function Wind.carriesScent(angle: number, dx: number, dz: number): boolean
	return Wind.alignment(angle, dx, dz) > 0.7
end

-- Tempête de sable en cours ? Elle aveugle et découvre des lieux enterrés tant qu'elle dure.
function Wind.storm(now: number): boolean
	local t = finite(now)
	local slot = math.floor(t / Wind.STORM_SLOT)
	return t - slot * Wind.STORM_SLOT < Wind.STORM_SECONDS
		and drawSlot("tempete", slot) < Wind.STORM_CHANCE
end

-- Disposition des coulées (1 à LAVA_LAYOUTS) depuis la dernière éruption.
function Wind.lavaLayout(now: number): number
	local index = math.floor(finite(now) / Wind.ERUPTION_PERIOD)
	return 1 + index % Wind.LAVA_LAYOUTS
end

return Wind
