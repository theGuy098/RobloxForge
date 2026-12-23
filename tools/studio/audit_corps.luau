-- AUDIT DU RENDU, LECTURE SEULE. Ne modifie rien dans la place.
-- Assemblé avec la table de triangles par tools/studio/audit_gen.py -> tools/studio/audit_rendu.luau,
-- à lancer en Edit avec execute_luau. Relançable à volonté : mêmes entrées, mêmes chiffres.
--
-- Unité de compte : « entité » = le Model le plus proche d'une pièce ; une pièce posée directement dans un
-- Model qui contient d'autres Models (une ville) compte seule. Les triangles des MeshParts viennent de la table
-- TRIS (manifestes art/export/carte, par nom de modèle) ; les pièces simples sont estimées (bloc 12, cale 8,
-- cylindre 64, sphère 224). Un MeshPart dont le modèle est absent de la table est compté dans « maillages inconnus »
-- (avatars des PNJ, essentiellement) : ses triangles ne sont PAS dans les totaux.
-- Visibilité : pas d'occlusion. Un modèle est « dans le champ » s'il est à moins de RANGE studs et dans un cône
-- horizontal de FOV_DEG degrés ; 8 orientations espacées de 45 degrés, on rapporte la moyenne et le maximum.

local RANGE = 450 -- studs : portée de rendu retenue pour l'audit
local FOV_DEG = 100 -- champ horizontal d'un téléphone en paysage (vertical 70, rapport 2,1 environ)
local EYE = 6 -- hauteur de l'oeil au-dessus du sol, en studs
local TOP = 20 -- longueur des classements
local SMALL = 1.2 -- studs : une pièce plus petite ne projette pas d'ombre lisible, ni de collision utile
local PRIM_TRIS = { Block = 12, Wedge = 8, CornerWedge = 6, Cylinder = 64, Ball = 224 }
local FOLIAGE = { Foliage_A = true, Foliage_B = true, Accent = true, Moss = true }
-- Budget par ville, depuis son point d'apparition, dans le pire des 8 sens de regard (cycle 2, demande du pilote).
local BUDGET_TRIANGLES = 250000 -- triangles visibles au plus
local BUDGET_SHADOWS = 200 -- pièces visibles qui projettent une ombre, au plus

local VIEWPOINTS = {
	{ "Anse (apparition)", 0, 250, true },
	{ "Mareval (apparition)", -620, 650, true },
	{ "Brechemoulin (apparition)", 434, -720, true },
	{ "Route a (-420,520)", -420, 520 },
	{ "Route b (60,20)", 60, 20 },
	{ "Route c (180,-460)", 180, -460 },
}

local World = workspace:FindFirstChild("World")
if not World then
	return "Workspace.World absent"
end

local function baseName(name: string): string
	return (name:gsub("%.%d+$", ""))
end

-- ---------- Entités ----------
type Entity = {
	name: string,
	root: Instance,
	parts: number,
	meshes: number,
	unknown: number,
	tris: number,
	shadows: number,
	pos: Vector3,
	radius: number,
	known: boolean,
}
local entities: { [Instance]: Entity } = {}
local list: { Entity } = {}

local function entityOf(part: BasePart): Instance
	local model = part:FindFirstAncestorOfClass("Model")
	if model == nil then
		return part
	end
	if part.Parent == model then
		for _, c in model:GetChildren() do
			if c:IsA("Model") then
				return part -- pièce libre d'un Model qui contient d'autres Models (ville)
			end
		end
	end
	return model
end

local totals = { parts = 0, meshes = 0, unknown = 0, tris = 0, shadows = 0 }
local cats = {
	collideTiny = 0, collideFoliage = 0, touch = 0, queryFoliage = 0, queryTiny = 0, shadowTiny = 0,
	precise = 0, preciseNames = {}, fidelityDefault = 0, renderPrecise = 0, renderPerf = 0, mesh = 0,
	hull = 0, box = 0,
}
local shadowLights, lights = 0, 0
local lightNames = {}

for _, d in World:GetDescendants() do
	if d:IsA("Light") then
		lights += 1
		if (d :: any).Shadows then
			shadowLights += 1
			table.insert(lightNames, d:GetFullName())
		end
	elseif d:IsA("BasePart") then
		local part = d :: BasePart
		local root = entityOf(part)
		local e = entities[root]
		if e == nil then
			e = {
				name = baseName(root.Name), root = root, parts = 0, meshes = 0, unknown = 0, tris = 0,
				shadows = 0, pos = Vector3.zero, radius = 0, known = false,
			}
			entities[root] = e
			table.insert(list, e)
		end
		e.parts += 1
		totals.parts += 1
		if part.CastShadow then
			e.shadows += 1
			totals.shadows += 1
		end
		local size = part.Size
		local maxDim = math.max(size.X, size.Y, size.Z)
		local isMesh = part:IsA("MeshPart")
		if isMesh then
			e.meshes += 1
			totals.meshes += 1
			cats.mesh += 1
			local mp = part :: MeshPart
			if mp.CollisionFidelity == Enum.CollisionFidelity.PreciseConvexDecomposition then
				cats.precise += 1
				if #cats.preciseNames < 8 then
					table.insert(cats.preciseNames, mp:GetFullName())
				end
			elseif mp.CollisionFidelity == Enum.CollisionFidelity.Default then
				cats.fidelityDefault += 1
			elseif mp.CollisionFidelity == Enum.CollisionFidelity.Hull then
				cats.hull += 1
			else
				cats.box += 1
			end
			if mp.RenderFidelity == Enum.RenderFidelity.Precise then
				cats.renderPrecise += 1
			elseif mp.RenderFidelity == Enum.RenderFidelity.Performance then
				cats.renderPerf += 1
			end
		else
			local shape = if part:IsA("WedgePart") then "Wedge"
				elseif part:IsA("CornerWedgePart") then "CornerWedge"
				elseif part:IsA("Part") then (part :: Part).Shape.Name
				else "Block"
			e.tris += PRIM_TRIS[shape] or 12
			totals.tris += PRIM_TRIS[shape] or 12
		end
		local foliage = FOLIAGE[baseName(part.Name):gsub("%d+$", "")] == true
		if part.CanCollide and (maxDim < SMALL) then
			cats.collideTiny += 1
		end
		if part.CanCollide and foliage then
			cats.collideFoliage += 1
		end
		if part.CanTouch and part.Anchored and not part:IsA("SpawnLocation") then
			cats.touch += 1
		end
		if part.CanQuery and foliage then
			cats.queryFoliage += 1
		end
		if part.CanQuery and maxDim < SMALL then
			cats.queryTiny += 1
		end
		if part.CastShadow and maxDim < SMALL then
			cats.shadowTiny += 1
		end
	end
end

-- Triangles, centre et rayon des entités
local missing: { [string]: number } = {}
for _, e in list do
	local sum = TRIS[e.name]
	local cf, size
	if e.root:IsA("Model") then
		cf, size = (e.root :: Model):GetBoundingBox()
	else
		cf, size = (e.root :: BasePart).CFrame, (e.root :: BasePart).Size
	end
	e.pos = cf.Position
	e.radius = math.min(size.Magnitude / 2, 200)
	if sum ~= nil and e.meshes > 0 then
		e.tris += sum[1]
		totals.tris += sum[1]
		e.known = true
	elseif e.meshes > 0 then
		e.unknown = e.meshes
		totals.unknown += e.meshes
		missing[e.name] = (missing[e.name] or 0) + e.meshes
	end
end

local out: { string } = {}
local function add(s: string)
	table.insert(out, s)
end

add(
	string.format(
		"== TOTAUX World : %d entités, %d pièces dont %d MeshParts, %d triangles (connus + estimés), %d maillages inconnus, %d pièces qui projettent une ombre ==",
		#list, totals.parts, totals.meshes, totals.tris, totals.unknown, totals.shadows
	)
)

-- ---------- Points de vue ----------
local rp = RaycastParams.new()
rp.FilterType = Enum.RaycastFilterType.Include
rp.FilterDescendantsInstances = { workspace.Terrain, World }
local YAWS = 8
add("== POINTS DE VUE (moyenne / maximum sur " .. YAWS .. " orientations ; portée " .. RANGE .. ", champ " .. FOV_DEG .. " deg) ==")
add("point | y | pièces | triangles | ombres | modèles")
local budgetLines = {}
for _, vp in VIEWPOINTS do
	local hit = workspace:Raycast(Vector3.new(vp[2], 500, vp[3]), Vector3.new(0, -700, 0), rp)
	local y = if hit then hit.Position.Y else 0
	local eye = Vector3.new(vp[2], y + EYE, vp[3])
	local sP, sT, sS, sE, mP, mT, mS, mE = 0, 0, 0, 0, 0, 0, 0, 0
	for k = 0, YAWS - 1 do
		local yaw = math.rad(k * 360 / YAWS)
		local dir = Vector3.new(math.sin(yaw), 0, math.cos(yaw))
		local p, t, s, n = 0, 0, 0, 0
		for _, e in list do
			local off = Vector3.new(e.pos.X - eye.X, 0, e.pos.Z - eye.Z)
			local dist = off.Magnitude
			if dist - e.radius <= RANGE then
				local inside = dist <= e.radius
				if not inside then
					local cosA = off.Unit:Dot(dir)
					local slack = math.deg(math.atan(e.radius / dist))
					inside = math.deg(math.acos(math.clamp(cosA, -1, 1))) <= FOV_DEG / 2 + slack
				end
				if inside then
					p += e.parts
					t += e.tris
					s += e.shadows
					n += 1
				end
			end
		end
		sP += p sT += t sS += s sE += n
		mP, mT, mS, mE = math.max(mP, p), math.max(mT, t), math.max(mS, s), math.max(mE, n)
	end
	add(
		string.format(
			"%s | %.1f | %d / %d | %d / %d | %d / %d | %d / %d",
			vp[1], y, sP / YAWS, mP, sT / YAWS, mT, sS / YAWS, mS, sE / YAWS, mE
		)
	)
	if vp[4] then
		table.insert(
			budgetLines,
			string.format(
				"%s : triangles max %d / %d (%s) | ombres max %d / %d (%s)",
				vp[1], mT, BUDGET_TRIANGLES, if mT <= BUDGET_TRIANGLES then "OK" else "DÉPASSÉ",
				mS, BUDGET_SHADOWS, if mS <= BUDGET_SHADOWS then "OK" else "DÉPASSÉ"
			)
		)
	end
end
add("== BUDGET PAR VILLE (pire des " .. YAWS .. " sens) ==")
for _, line in budgetLines do
	add(line)
end

-- ---------- Classement ----------
table.sort(list, function(a, b)
	return a.tris > b.tris
end)
add("== LES " .. TOP .. " ENTITÉS LES PLUS COÛTEUSES (triangles) : nom | triangles | pièces | ombres | position ==")
for i = 1, math.min(TOP, #list) do
	local e = list[i]
	add(string.format("%d. %s | %d | %d | %d | (%d, %d)", i, e.name, e.tris, e.parts, e.shadows, e.pos.X, e.pos.Z))
end

local over10k, over10kSum, treeN, treeTris = {}, 0, 0, 0
for _, e in list do
	if e.tris > 10000 then
		over10k[e.name] = (over10k[e.name] or 0) + 1
		over10kSum += e.tris
	end
	if e.name:find("^Arbre_") then
		treeN += 1
		treeTris += e.tris
	end
end
local names = {}
for n, c in over10k do
	table.insert(names, n .. " x" .. c)
end
table.sort(names)
add(string.format("== Entités > 10 000 triangles : %d triangles au total ; %d arbres (nom Arbre_*) = %d triangles ==", over10kSum, treeN, treeTris))
add(table.concat(names, ", "):sub(1, 1800))

-- ---------- Propriétés inutiles ----------
add("== PROPRIÉTÉS INUTILES (pièces de World) ==")
add(string.format("CanCollide sur pièce < %.1f stud : %d ; sur foliage/accent : %d", SMALL, cats.collideTiny, cats.collideFoliage))
add(string.format("CanTouch vrai sur pièce ancrée (aucun Touched dans src) : %d", cats.touch))
add(string.format("CanQuery vrai sur foliage : %d ; sur pièce < %.1f stud : %d", cats.queryFoliage, SMALL, cats.queryTiny))
add(string.format("CastShadow vrai sur pièce < %.1f stud : %d (sur %d au total)", SMALL, cats.shadowTiny, totals.shadows))
add(
	string.format(
		"MeshParts %d : collision Precise %d, Default %d, Hull %d, Box %d ; rendu Precise %d, Performance %d",
		cats.mesh, cats.precise, cats.fidelityDefault, cats.hull, cats.box, cats.renderPrecise, cats.renderPerf
	)
)
if #cats.preciseNames > 0 then
	add("Exemples Precise : " .. table.concat(cats.preciseNames, "; "))
end
add(string.format("Lumières : %d, dont %d avec ombres", lights, shadowLights))
if #lightNames > 0 then
	add(table.concat(lightNames, "; "):sub(1, 600))
end
local miss = {}
for n, c in missing do
	table.insert(miss, n .. "(" .. c .. ")")
end
table.sort(miss)
add("Modèles à maillages hors table : " .. #miss .. " : " .. table.concat(miss, ", "):sub(1, 700))
return table.concat(out, "\n")
