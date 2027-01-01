--!strict
-- Rythme des coups refaits (drapeau gestesArmes) : élan, frappe, dépassement tenu, retour.
-- L'instant d'impact et la durée viennent du coup d'origine : rien ici ne change la cadence.

local Temps = {}

export type Key = any

local FRAPPE = 0.06 -- de l'élan à l'impact pour une arme vive (s) : quatre images
local CHUTE = 0.08 -- de la suspension à l'impact pour une arme lourde (s)
local SUITE = 0.05 -- de l'impact au bout du geste (s)
local TENUE = 0.62 -- part du coup où la pose de fin est tenue (juste après la fenêtre d'annulation)

local ETAPE = 0.03 -- écart visé entre deux poses résolues d'un même trajet (s)
local ETAPES_MAX = 4

-- Le retour en garde reste direct : sa pose finale est recalée sur l'attente (Moveset.settle).
-- Demande à Choreo de résoudre les trajets en route, pas seulement leurs deux bouts.
function Temps.trajets(keys: { Key }): { Key }
	for i = 2, #keys do
		local key = keys[i]
		if not key.tenir and not key.direct and key.pose ~= "guard" then
			key.pas = math.clamp(math.round((key.t - keys[i - 1].t) / ETAPE), 1, ETAPES_MAX)
		end
	end
	return keys
end

local function fin(keys: { Key }, duration: number, hit: number, through: string, rest: string)
	table.insert(keys, { t = hit + SUITE, pose = through, ease = { "Quad", "Out" } })
	local held = duration * TENUE
	if held > hit + SUITE + 0.01 then
		table.insert(keys, { t = held, pose = through, ease = { "Linear", "InOut" }, tenir = true })
	end
	table.insert(keys, { t = duration, pose = rest, ease = { "Sine", "InOut" } })
	return Temps.trajets(keys)
end

-- Arme vive : l'élan se prend d'un trait, la frappe suit sans attendre.
function Temps.vif(
	duration: number,
	hit: number,
	from: string,
	wind: string,
	strike: string,
	through: string,
	rest: string
): { Key }
	return fin({
		{ t = 0, pose = from },
		{ t = math.max(0.03, hit - FRAPPE), pose = wind, ease = { "Sine", "Out" } },
		{ t = hit, pose = strike, ease = { "Quad", "In" } },
	}, duration, hit, through, rest)
end

-- Arme lourde : l'élan monte, se suspend un instant (le poids), puis tombe d'un coup.
function Temps.lourd(
	duration: number,
	hit: number,
	from: string,
	wind: string,
	hang: string,
	strike: string,
	through: string,
	rest: string
): { Key }
	return fin({
		{ t = 0, pose = from },
		{ t = hit * 0.5, pose = wind, ease = { "Sine", "Out" } },
		{ t = hit - CHUTE, pose = hang, ease = { "Sine", "InOut" } },
		{ t = hit, pose = strike, ease = { "Cubic", "In" } },
	}, duration, hit, through, rest)
end

return Temps
