-- LECTURE SEULE. Compte les pièces qui projettent une ombre dans le champ de vue, avant et après audit_corriger.luau.
-- L'état « avant » est reconstitué depuis l'attribut TechAvant (bit 1 = CastShadow était vrai) : les deux colonnes
-- viennent donc de la même passe, sans dépendre de l'état de Studio à un autre moment.
-- Points de vue et portée identiques à audit_corps.luau : 3 villes et 3 points de route, 8 directions (45 degrés),
-- portée RANGE, champ FOV_DEG. Une pièce compte si son centre est dans la portée et dans le champ.
local RANGE = 450 -- studs
local FOV_DEG = 100 -- degrés
local BIT_SHADOW = 1
local POINTS = {
	{ "Anse", 0, 250 },
	{ "Mareval", -620, 650 },
	{ "Brechemoulin", 434, -720 },
	{ "Route (-420,520)", -420, 520 },
	{ "Route (60,20)", 60, 20 },
	{ "Route (180,-460)", 180, -460 },
}
local World = workspace:FindFirstChild("World")
if not World then
	return "Workspace.World absent"
end
local parts = {}
for _, d in World:GetDescendants() do
	if d:IsA("BasePart") then
		local model = d:FindFirstAncestorOfClass("Model")
		if not (model and model:FindFirstChildOfClass("Humanoid")) then
			local mask = d:GetAttribute("TechAvant")
			local before = d.CastShadow or (type(mask) == "number" and bit32.band(mask, BIT_SHADOW) ~= 0)
			table.insert(parts, { d.Position, before, d.CastShadow })
		end
	end
end
local halfCos = math.cos(math.rad(FOV_DEG / 2))
local lines = {}
local totalBefore, totalAfter = 0, 0
for _, p in parts do
	if p[2] then totalBefore += 1 end
	if p[3] then totalAfter += 1 end
end
table.insert(lines, string.format("total pièces %d | ombres avant %d | après %d", #parts, totalBefore, totalAfter))
for _, point in POINTS do
	local name, px, pz = point[1], point[2], point[3]
	local sumB, sumA, maxB, maxA = 0, 0, 0, 0
	for yaw = 0, 7 do
		local a = math.rad(yaw * 45)
		local dx, dz = math.sin(a), math.cos(a)
		local b, af = 0, 0
		for _, p in parts do
			local ox, oz = p[1].X - px, p[1].Z - pz
			local dist = math.sqrt(ox * ox + oz * oz)
			if dist <= RANGE and dist > 0.001 and (ox * dx + oz * dz) / dist >= halfCos then
				if p[2] then b += 1 end
				if p[3] then af += 1 end
			end
		end
		sumB += b sumA += af
		maxB = math.max(maxB, b) maxA = math.max(maxA, af)
	end
	table.insert(lines, string.format("%s : ombres moy avant %.0f après %.0f (%.1f %%) | max avant %d après %d", name, sumB / 8, sumA / 8, 100 * (sumB - sumA) / math.max(sumB, 1), maxB, maxA))
end
return table.concat(lines, "\n")
