--!nocheck
-- inventaire.luau : inventaire chiffré des monstres (mode Edit, à coller dans execute_luau, lecture seule).
-- Pour chaque espèce du bestiaire, boss et faune : gabarit présent dans ReplicatedStorage.MonsterVisuals ?
-- articulé (Motor6D) ou statique ? échelle (hauteur du modèle / size du bestiaire) ? couleur dominante
-- (pondérée par le volume des pièces) : NEON = saturation > 0,8 et valeur > 0,9 ; ROSE_MAUVE_sur_pierre =
-- créature de pierre (silhouette golem) à dominante rose ou mauve ; teinte_ecart = teinte dominante éloignée
-- de la couleur 1 du bestiaire (surtout un artefact : une arme en bois peut dominer en volume).
local RS = game:GetService("ReplicatedStorage")
local Bestiary = require(RS.Shared.data.Bestiary)
local Wild = require(RS.Shared.data.WildlifeData)
local mv = RS.MonsterVisuals

local SAT_NEON, VAL_NEON = 0.8, 0.9
local ECART_TEINTE = 25 -- degrés
local ECHELLE_MIN, ECHELLE_MAX = 0.6, 1.6

local function info(m)
	local rigged, acc, tot = false, {}, 0
	for _, d in m:GetDescendants() do
		if d:IsA("Motor6D") then rigged = true end
		if d:IsA("BasePart") and d.Transparency < 1 then
			local v = d.Size.X * d.Size.Y * d.Size.Z
			local c = d.Color
			local key = string.format("%d,%d,%d", c.R * 255 + .5, c.G * 255 + .5, c.B * 255 + .5)
			acc[key] = (acc[key] or 0) + v
			tot += v
		end
	end
	local best, bv = nil, -1
	for k, v in acc do if v > bv then best, bv = k, v end end
	return rigged, best, m:GetExtentsSize().Y
end
local function hsv(r, g, b) local h, s, v = Color3.fromRGB(r, g, b):ToHSV() return h * 360, s, v end

local lignes, n = {}, { total = 0, absent = 0, rig = 0, stat = 0 }
local function check(e, zone, boss)
	n.total += 1
	local m = mv:FindFirstChild(e.id)
	if not m then n.absent += 1 table.insert(lignes, "ABSENT " .. e.id .. " " .. zone) return end
	local rigged, dom, h = info(m)
	if rigged then n.rig += 1 else n.stat += 1 end
	local flags = {}
	local dr, dg, db = string.match(dom or "0,0,0", "(%d+),(%d+),(%d+)")
	local h1, s1, v1 = hsv(tonumber(dr), tonumber(dg), tonumber(db))
	local c1 = e.colors[1]
	local hb, sb = hsv(c1[1], c1[2], c1[3])
	local dh = math.abs(h1 - hb) if dh > 180 then dh = 360 - dh end
	if not rigged and dh > ECART_TEINTE and sb > 0.2 and s1 > 0.2 then table.insert(flags, "teinte_ecart" .. math.floor(dh)) end
	if s1 > SAT_NEON and v1 > VAL_NEON then table.insert(flags, "NEON") end
	if h1 > 285 and h1 < 345 and s1 > 0.35 and e.silhouette == "golem" then table.insert(flags, "ROSE_MAUVE_sur_pierre") end
	local ratio = h / (e.size or h)
	if ratio < ECHELLE_MIN or ratio > ECHELLE_MAX then table.insert(flags, string.format("echelle%.2f", ratio)) end
	if #flags > 0 then
		table.insert(lignes, string.format("%s %s%s dom=%s sil=%s h=%.1f/%.1f %s", rigged and "RIG" or "STA", e.id, boss and " BOSS" or "", dom or "?", e.silhouette or "?", h, e.size or 0, table.concat(flags, ",")))
	end
end
for _, z in Bestiary.zones do
	for _, e in z.species do check(e, z.id, false) end
	for _, e in z.bosses do check(e, z.id, true) end
end
for _, e in Wild.species do check(e, "faune", false) end
return string.format("total=%d absent=%d riggés=%d statiques=%d\n", n.total, n.absent, n.rig, n.stat) .. table.concat(lignes, "\n")
