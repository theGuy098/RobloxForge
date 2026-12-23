--!strict
-- Marées de la Côte des Brisants : un cycle de 40 minutes, comme le jour. Fonctions pures de l'heure (secondes
-- depuis 1970) : tous les serveurs voient la même mer sans rien s'échanger.

local Tides = {}

Tides.PERIOD = 2400
-- En dessous de ce niveau (0 basse mer, 1 pleine mer), passages, épaves et hameau sont ouverts.
Tides.OPEN_BELOW = 0.3
-- Au-dessus de ce niveau, l'eau couvre l'estran : la jauge de marée monte.
Tides.COVER_ABOVE = 0.55
-- La cloche sonne ce nombre de secondes avant la fermeture des passages.
Tides.BELL_LEAD = 240

local function phase(now: number): number
	return if now == now and math.abs(now) < math.huge then now % Tides.PERIOD else 0
end

-- Niveau de la mer dans [0, 1]. Instant 0 du cycle = basse mer.
function Tides.level(now: number): number
	return (1 - math.cos(2 * math.pi * phase(now) / Tides.PERIOD)) / 2
end

function Tides.rising(now: number): boolean
	return phase(now) < Tides.PERIOD / 2
end

function Tides.isOpen(now: number): boolean
	return Tides.level(now) < Tides.OPEN_BELOW
end

function Tides.isCovering(now: number): boolean
	return Tides.level(now) > Tides.COVER_ABOVE
end

-- Durée (secondes) de part et d'autre de la basse mer pendant laquelle les passages sont ouverts.
local function halfOpen(): number
	return math.acos(1 - 2 * Tides.OPEN_BELOW) / (2 * math.pi) * Tides.PERIOD
end

-- Secondes avant la fermeture des passages, ou nil s'ils sont déjà fermés.
function Tides.secondsUntilClose(now: number): number?
	if not Tides.isOpen(now) then
		return nil
	end
	local t = phase(now)
	local half = halfOpen()
	return if t < half then half - t else Tides.PERIOD + half - t
end

-- Secondes avant la prochaine ouverture (0 s'ils sont ouverts).
function Tides.secondsUntilOpen(now: number): number
	if Tides.isOpen(now) then
		return 0
	end
	return Tides.PERIOD - halfOpen() - phase(now)
end

function Tides.bellRings(now: number): boolean
	local left = Tides.secondsUntilClose(now)
	return left ~= nil and left <= Tides.BELL_LEAD
end

return Tides
