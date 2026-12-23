--!strict
-- Lot 12 : contrôle automatique du cycle 2 (lecture seule). Complète 07_controle_decor.luau.
-- Vérifie DecorNature, DecorReperes, DecorPort, RetouchesCarte : flottement, enterrement, chevauchement du monde existant,
-- camps / récoltes / façades PNJ / apparition / téléportations, distance aux routes, lanternes (Role = Glow),
-- apparition intacte, triangles visibles depuis chaque ville (budget), visibilité lointaine des repères.
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")
local Lib = require(ServerStorage:WaitForChild("_CarteLib")) :: any

local BUDGET = 250000 -- triangles visibles au plus depuis une ville
local MAX_DIST = 400 -- studs
local HALF_ANGLE = 50 -- degrés, cône horizontal de 100 degrés
local FLOAT_NATURE = 1.0 -- écart de sol toléré pour la nature (studs), mesuré sous l'emprise du tronc
local FLOAT_OTHER = 0.5 -- idem pour mobilier et repères
local BURY_MAX = 0.2 -- part de la hauteur enterrée (consigne) ; rochers : 0,45, voulu (posés dans la pente)
local NATURE_FOOT = 1.2 -- demi-emprise testée pour la nature (studs), comme au placement
local ROAD_NATURE = 8 -- studs entre l'axe et un décor naturel
local ROAD_TREE = 10
local TELEPORT_HALF = 8
local TELEPORT_HEIGHT = 12
local SPAWN_POS = Vector3.new(-2, 14.1, 232) -- position d'origine de SpawnLocation (inchangée)
local SPAWN_TOL = 0.2
local EYE_HEIGHT = 6 -- hauteur d'œil pour la visibilité des repères
local VIEW_DISTANCE = 220 -- distance de vue testée sur la route (studs)
local HEADINGS = { 0, 45, 90, 135, 180, 225, 270, 315 }
local TOWNS: { { any } } = {
	{ "Anse-aux-Mouettes", Vector3.new(0, 0, 250) },
	{ "Port de Mareval", Vector3.new(-620, 0, 650) },
	{ "Brèchemoulin", Vector3.new(434, 0, -720) },
}
local RESERVED: { { number | string } } = {
	{ -2, 232, 12, "apparition" },
	{ -22, 272, 10, "facade forge" },
	{ 22, 274, 9, "facade atelier" },
	{ 28, 245, 11, "facade boutique" },
	{ -34, 213, 7, "maitre de guilde" },
	{ 584, -652, 9, "PNJ meuniers + ronde" },
	{ -10, 234.5, 4, "PNJ greffier (point libre)" },
	{ -12, 247, 4, "PNJ veilleur" },
	{ -640, 859, 8, "PNJ pecheurs ponton + ronde" },
	{ -620, 848, 5, "PNJ dockers" },
}

local world = Workspace:WaitForChild("World")
for _, folderName in { "Camps", "Ressources" } do
	local f = world:FindFirstChild(folderName)
	if f then
		for _, c in f:GetChildren() do
			local p = if c:IsA("BasePart")
				then c.Position
				elseif c:IsA("Model") then c:GetPivot().Position
				else nil
			if p then
				table.insert(RESERVED, {
					p.X,
					p.Z,
					if folderName == "Camps" then 55 else 8,
					folderName .. " " .. c.Name,
				})
			end
		end
	end
end

local terrainParams = RaycastParams.new()
terrainParams.FilterType = Enum.RaycastFilterType.Include
-- Le sol de référence inclut les pavés posés par 08 (anneau et marche d'apparition) : les lanternes de pierre
-- reposent dessus, pas sur le terrain nu.
local groundFilter: { Instance } = { Workspace.Terrain }
local retouches = world:FindFirstChild("RetouchesCarte")
if retouches then
	for _, n in { "SpawnAnneau", "SpawnMarche" } do
		local p = retouches:FindFirstChild(n)
		if p then
			table.insert(groundFilter, p)
		end
	end
end
terrainParams.FilterDescendantsInstances = groundFilter
terrainParams.IgnoreWater = true
local function ground(x: number, z: number): number?
	local hit = Workspace:Raycast(Vector3.new(x, 600, z), Vector3.new(0, -800, 0), terrainParams)
	return if hit then hit.Position.Y else nil
end

local report: { string } = {}
local function section(title: string, bad: { string })
	table.insert(
		report,
		string.format("%s : %s", title, if #bad == 0 then "OK" else "ECHEC (" .. #bad .. ")")
	)
	for i = 1, math.min(#bad, 8) do
		table.insert(report, "   - " .. bad[i])
	end
end

type Item = { m: Model, lot: string, x: number, z: number, h: number, foot: number }
local items: { Item } = {}
local counts: { [string]: number } = {}
for _, lot in { "DecorNature", "DecorReperes", "DecorPort", "RetouchesCarte" } do
	local f = world:FindFirstChild(lot)
	if f then
		for _, m in f:GetChildren() do
			if m:IsA("Model") and m:GetAttribute("DecorCenter") then
				local c = m:GetAttribute("DecorCenter") :: Vector3
				local size = m:GetAttribute("DecorSize") :: Vector3
				local foot = if lot == "DecorNature"
					then NATURE_FOOT
					elseif m:GetAttribute("DecorFoot") then m:GetAttribute("DecorFoot") :: number
					else math.max(size.X, size.Z) / 2
				table.insert(items, { m = m, lot = lot, x = c.X, z = c.Z, h = size.Y, foot = foot })
				counts[lot] = (counts[lot] or 0) + 1
			end
		end
	end
end
-- arbres relocalisés (existants) : contrôlés comme la nature
local veg = world:FindFirstChild("Vegetation")
local relocated = 0
if veg then
	for _, m in veg:GetChildren() do
		if m:IsA("Model") and m:GetAttribute("OrigCF") then
			local o = (m:GetAttribute("OrigCF") :: CFrame).Position
			local p = m:GetPivot().Position
			if (Vector3.new(o.X, 0, o.Z) - Vector3.new(p.X, 0, p.Z)).Magnitude > 1 then
				relocated += 1
				table.insert(
					items,
					{ m = m, lot = "Relocalise", x = p.X, z = p.Z, h = 10, foot = NATURE_FOOT }
				)
			end
		end
	end
end

-- 1. flottement et enterrement ----------------------------------------------------------------------------
local floating, buried = {}, {}
local worstGap, worstBury = 0, 0
for _, it in items do
	if it.m:GetAttribute("DecorBaseY") or it.lot == "Relocalise" then
		local minG, maxG = math.huge, -math.huge
		-- emprise orientée comme dans la bibliothèque (rectangle tourné du lacet), tronc seul si DecorFoot
		local sz = it.m:GetAttribute("DecorSize") :: Vector3
		local yaw = (it.m:GetAttribute("DecorYaw") :: number?) or 0
		local fx = if it.m:GetAttribute("DecorFoot")
				or it.lot == "DecorNature"
				or it.lot == "Relocalise"
			then it.foot
			else sz.X / 2
		local fz = if it.m:GetAttribute("DecorFoot")
				or it.lot == "DecorNature"
				or it.lot == "Relocalise"
			then it.foot
			else sz.Z / 2
		local cy, sy = math.cos(yaw), math.sin(yaw)
		for dx = -1, 1 do
			for dz = -1, 1 do
				local lx, lz = dx * fx, dz * fz
				local g = ground(it.x + cy * lx + sy * lz, it.z - sy * lx + cy * lz)
				if g then
					minG, maxG = math.min(minG, g), math.max(maxG, g)
				end
			end
		end
		if minG < math.huge then
			local cf, size = it.m:GetBoundingBox()
			local base = cf.Y - size.Y / 2
			local gap = base - minG
			local bury = math.max(0, maxG - base) / math.max(size.Y, 0.1)
			local isRock = (it.m:GetAttribute("DecorName") :: string? or ""):find("^rocher") ~= nil
				or (it.m:GetAttribute("DecorName") :: string? or ""):find("^eboulis") ~= nil
			local tolerance = if it.lot == "DecorNature" or it.lot == "Relocalise"
				then FLOAT_NATURE
				else FLOAT_OTHER
			worstGap = math.max(worstGap, gap)
			worstBury = math.max(worstBury, bury)
			if it.lot ~= "DecorPort" and gap > tolerance then
				table.insert(
					floating,
					string.format("%s (%.0f, %.0f) écart %.2f", it.m.Name, it.x, it.z, gap)
				)
			end
			if it.lot ~= "DecorPort" and bury > (if isRock then 0.45 else BURY_MAX) then
				table.insert(
					buried,
					string.format(
						"%s (%.0f, %.0f) enterré %.0f%%",
						it.m.Name,
						it.x,
						it.z,
						bury * 100
					)
				)
			end
		end
	end
end
section(
	string.format(
		"Flottement (pire écart %.2f ; nature %.1f, autres %.1f)",
		worstGap,
		FLOAT_NATURE,
		FLOAT_OTHER
	),
	floating
)
section(
	string.format(
		"Enterrement (pire cas %.1f%% ; limite %.0f%%, rochers 45%%)",
		worstBury * 100,
		BURY_MAX * 100
	),
	buried
)

-- 2. chevauchement du monde existant (hors terrain, hors végétation et nature) -------------------------------
local ov, ovCount = {}, 0
local params = OverlapParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
local excluded: { Instance } = { Workspace.Terrain }
for _, n in { "Vegetation", "DecorNature" } do
	local f = world:FindFirstChild(n)
	if f then
		table.insert(excluded, f)
	end
end
for _, it in items do
	if it.lot ~= "Relocalise" and it.lot ~= "RetouchesCarte" then
		local base = it.m:GetAttribute("DecorBaseY") :: number
		local box = CFrame.new(it.x, base + 0.4 + math.max(it.h - 0.8, 0.5) / 2, it.z)
		local filter = table.clone(excluded)
		table.insert(filter, it.m)
		params.FilterDescendantsInstances = filter
		local hits = Workspace:GetPartBoundsInBox(
			box,
			Vector3.new(it.foot * 2, math.max(it.h - 0.8, 0.5), it.foot * 2),
			params
		)
		for _, h in hits do
			if
				not h:IsDescendantOf(world:FindFirstChild(it.lot) :: Instance)
				and h:GetAttribute("CarteMasque") == nil
			then
				ovCount += 1
				table.insert(
					ov,
					string.format(
						"%s (%.0f, %.0f) touche %s",
						it.m.Name,
						it.x,
						it.z,
						h:GetFullName()
					)
				)
				break
			end
		end
	end
end
section("Chevauchement du monde existant (maisons, props, ponts)", ov)

-- 3. zones réservées, téléportations, routes -------------------------------------------------------------------
local inRes, inTp, onRoad = {}, {}, {}
for _, it in items do
	if it.lot == "DecorNature" or it.lot == "DecorReperes" or it.lot == "Relocalise" then
		for _, r in RESERVED do
			local dx, dz = it.x - (r[1] :: number), it.z - (r[2] :: number)
			local rr = (r[3] :: number) + it.foot
			if dx * dx + dz * dz < rr * rr then
				table.insert(
					inRes,
					string.format("%s (%.0f, %.0f) dans %s", it.m.Name, it.x, it.z, r[4] :: string)
				)
			end
		end
		local need = if it.lot == "DecorNature" and not (it.m.Name:find("^Arbre_") ~= nil)
			then ROAD_NATURE
			else ROAD_TREE
		local d = Lib.distToRoad(it.x, it.z)
		if d < need then
			table.insert(
				onRoad,
				string.format("%s (%.0f, %.0f) à %.1f de la route", it.m.Name, it.x, it.z, d)
			)
		end
	end
end
for _, t in Lib.TELEPORTS do
	local gy = ground(t[1], t[2]) or 0
	local box = CFrame.new(t[1], gy + 0.5 + (TELEPORT_HEIGHT - 0.5) / 2, t[2])
	params.FilterDescendantsInstances = { Workspace.Terrain }
	for _, h in
		Workspace:GetPartBoundsInBox(
			box,
			Vector3.new(TELEPORT_HALF * 2, TELEPORT_HEIGHT - 0.5, TELEPORT_HALF * 2),
			params
		)
	do
		for _, n in { "DecorNature", "DecorReperes", "DecorPort", "RetouchesCarte", "DecorCarte" } do
			local f = world:FindFirstChild(n)
			if f and h:IsDescendantOf(f) then
				table.insert(inTp, string.format("(%.0f, %.0f) : %s", t[1], t[2], h:GetFullName()))
			end
		end
		if h:IsDescendantOf(veg :: Instance) then
			table.insert(inTp, string.format("(%.0f, %.0f) : %s", t[1], t[2], h:GetFullName()))
		end
	end
end
section("Camps de monstres, points de récolte, façades PNJ, apparition", inRes)
section("Téléportation (8 de côté, 12 de haut, ciel ouvert)", inTp)
section(string.format("Distance aux routes (arbres %d, reste %d)", ROAD_TREE, ROAD_NATURE), onRoad)

-- 4. apparition intacte, lanternes Role = Glow ------------------------------------------------------------------
local spawn = world:FindFirstChild("Spawn") :: SpawnLocation?
local spawnBad: { string } = {}
if not spawn then
	table.insert(spawnBad, "Spawn absent")
else
	if (spawn.Position - SPAWN_POS).Magnitude > SPAWN_TOL then
		table.insert(spawnBad, "Spawn déplacé : " .. tostring(spawn.Position))
	end
	if not spawn.CanCollide or not spawn.Anchored then
		table.insert(spawnBad, "Spawn modifié (CanCollide/Anchored)")
	end
end
section("Apparition (SpawnLocation inchangé)", spawnBad)
local oldLamps, newLamps, glowOk = 0, 0, 0
for _, d in world:GetDescendants() do
	if d:IsA("Model") and d.Name == "Lanterne" then
		oldLamps += 1
	elseif d:IsA("Model") and d.Name == "LanterneCarte" then
		newLamps += 1
		for _, p in d:GetDescendants() do
			if
				p:IsA("BasePart")
				and p:GetAttribute("Role") == "Glow"
				and p:FindFirstChildOfClass("PointLight")
			then
				glowOk += 1
				break
			end
		end
	end
end
section(
	string.format(
		"Lanternes : %d anciennes masquées, %d nouvelles, %d avec Role = Glow et lumière",
		oldLamps,
		newLamps,
		glowOk
	),
	if newLamps == oldLamps and glowOk == newLamps then {} else { "décompte incohérent" }
)

-- 5. budget de triangles visibles --------------------------------------------------------------------------------
local roots: { Instance } = {}
for _, n in
	{ "Vegetation", "DecorCarte", "DecorNature", "DecorReperes", "DecorPort", "RetouchesCarte" }
do
	local f = world:FindFirstChild(n)
	if f then
		table.insert(roots, f)
	end
end
local overBudget: { string } = {}
for _, t in TOWNS do
	local parts: { string } = {}
	local worst, worst600 = 0, 0
	for _, h in HEADINGS do
		local a = Lib.visibleTris(t[2], h, HALF_ANGLE, MAX_DIST, roots)
		local b = Lib.visibleTris(t[2], h, HALF_ANGLE, 600, roots)
		worst, worst600 = math.max(worst, a), math.max(worst600, b)
		table.insert(parts, string.format("%d°:%dk", h, a // 1000))
	end
	table.insert(
		report,
		string.format(
			"Triangles visibles %s : pire cap d<=%d = %d (budget %d), d<=600 = %d | %s",
			t[1] :: string,
			MAX_DIST,
			worst,
			BUDGET,
			worst600,
			table.concat(parts, " ")
		)
	)
	if worst > BUDGET then
		table.insert(overBudget, string.format("%s %d", t[1] :: string, worst))
	end
end
section("Budget de triangles visibles", overBudget)

-- 6. repères visibles de loin (rayon depuis la route, à hauteur d'œil, vers le sommet) --------------------------------
local lm = world:FindFirstChild("DecorReperes")
local hidden: { string } = {}
if lm then
	for _, m in lm:GetChildren() do
		if m:IsA("Model") and m:GetAttribute("Repere") then
			local cf, size = m:GetBoundingBox()
			local top = cf.Position + Vector3.new(0, size.Y / 2 - 1, 0)
			local seen, tried = 0, 0
			for _, ang in { 0, 60, 120, 180, 240, 300 } do
				local dir = Vector3.new(math.cos(math.rad(ang)), 0, math.sin(math.rad(ang)))
				local from = top + dir * VIEW_DISTANCE
				local g = ground(from.X, from.Z)
				if g then
					tried += 1
					local o = Vector3.new(from.X, g + EYE_HEIGHT, from.Z)
					local rp = RaycastParams.new()
					rp.FilterType = Enum.RaycastFilterType.Exclude
					rp.FilterDescendantsInstances = { m }
					local hit = Workspace:Raycast(o, top - o, rp)
					if hit == nil or hit.Instance:IsDescendantOf(m) then
						seen += 1
					end
				end
			end
			table.insert(
				report,
				string.format(
					"Repère %s : haut %.0f studs, visible depuis %d des %d caps testés à %d studs",
					tostring(m:GetAttribute("Repere")),
					size.Y,
					seen,
					tried,
					VIEW_DISTANCE
				)
			)
			if seen == 0 then
				table.insert(hidden, tostring(m:GetAttribute("Repere")))
			end
		end
	end
end
section("Repères visibles de loin", hidden)

table.insert(
	report,
	string.format(
		"Contenu : nature %d, repères %d, port %d, retouches %d modèles ; %d arbres relocalisés",
		counts.DecorNature or 0,
		counts.DecorReperes or 0,
		counts.DecorPort or 0,
		counts.RetouchesCarte or 0,
		relocated
	)
)
return table.concat(report, "\n")
