--!strict
-- Gabarits de poses clés : anticipation lente, frappe en 2 à 3 images, dépassement, retour.

local Keys = {}

export type Key = any

-- from → wind (anticipation) → strike (impact) → through (dépassement) → rest.
function Keys.swing(
	duration: number,
	hit: number,
	from: string,
	wind: string,
	strike: string,
	through: string,
	rest: string
): { Key }
	local windAt = math.max(0.03, hit - 0.075)
	return {
		{ t = 0, pose = from },
		{ t = windAt, pose = wind, ease = { "Sine", "Out" } },
		{ t = hit, pose = strike, ease = { "Quad", "In" } },
		{ t = math.min(duration - 0.05, hit + 0.075), pose = through, ease = { "Quad", "Out" } },
		{ t = duration, pose = rest, ease = { "Sine", "InOut" } },
	}
end

return Keys
