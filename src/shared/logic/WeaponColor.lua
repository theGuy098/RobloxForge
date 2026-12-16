--!strict
-- Couleur moyenne d'une arme. La teinte est moyennée sur le cercle des couleurs (on passe par le contour,
-- pas par le centre du disque) : rouge + bleu donne du violet, pas du gris. Si les teintes sont trop dispersées
-- (le résultat tomberait dans le gris ou le marron), on garde la teinte dominante.
local WeaponColor = {}

export type Sample = { color: Color3, weight: number }

local BINS = 12
local SCATTER_LIMIT = 0.6

function WeaponColor.average(samples: { Sample }): Color3
	local totalWeight = 0
	local satSum = 0
	local valSum = 0
	local cx = 0
	local cy = 0
	local r, g, b = 0, 0, 0
	local bins: { number } = table.create(BINS, 0)
	for _, s in samples do
		local w = math.max(s.weight, 0)
		if w > 0 then
			local h, sa, v = s.color:ToHSV()
			totalWeight += w
			valSum += w * v
			r += w * s.color.R
			g += w * s.color.G
			b += w * s.color.B
			local ws = w * sa
			satSum += ws
			local angle = h * 2 * math.pi
			cx += ws * math.cos(angle)
			cy += ws * math.sin(angle)
			local bin = (math.floor(h * BINS) % BINS) + 1
			bins[bin] += ws
		end
	end
	if totalWeight <= 0 then
		return Color3.new(0.5, 0.5, 0.5)
	end
	-- Arme sans couleur vive : moyenne RGB simple.
	if satSum < 1e-3 then
		return Color3.new(r / totalWeight, g / totalWeight, b / totalWeight)
	end
	local hue
	local resultant = math.sqrt(cx * cx + cy * cy) / satSum
	if resultant >= SCATTER_LIMIT then
		hue = (math.atan2(cy, cx) / (2 * math.pi)) % 1
	else
		local best = 1
		for i = 2, BINS do
			if bins[i] > bins[best] then
				best = i
			end
		end
		hue = (best - 0.5) / BINS
	end
	local sat = math.clamp(satSum / totalWeight, 0, 1)
	local val = math.clamp(valSum / totalWeight, 0, 1)
	return Color3.fromHSV(hue, sat, val)
end

return WeaponColor
