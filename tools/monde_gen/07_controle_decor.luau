--!strict
-- 07_controle_decor.luau : contrôle indépendant de Workspace.World.DecorCarte (lecture seule, Edit via execute_luau).
-- Vérifie : rien ne flotte, rien n'est enterré de plus de 20 %, aucun chevauchement de bâtiments, zones réservées libres
-- (points de téléportation 8 studs de côté / 12 de haut, apparition, routes, façades PNJ). Retourne un rapport texte.

local Workspace = game:GetService("Workspace")

local DECOR_NAME = "DecorCarte"
local FLOAT_TOLERANCE = 0.5 -- studs entre la base et le point le plus bas du sol
local BURY_MAX = 0.2 -- part de la hauteur enterrée (consigne : 20 %)
local GROUND_STEP = 2.5
local TELEPORT_HALF = 8 -- 8 studs de côté
local TELEPORT_HEIGHT = 12 -- 12 studs de haut
local ROAD_CLEAR_BUILDING = 9 -- demi-largeur de route + marge
local ROAD_CLEAR_PROP = 8
local SKY_CHECK_MARGIN = 0.5 -- le volume dégagé commence juste au-dessus du sol

local ROAD: { { number } } = {
	{ -620, 640 },
	{ -420, 520 },
	{ -180, 380 },
	{ 0, 250 },
	{ 60, 20 },
	{ 40, -220 },
	{ 180, -460 },
	{ 430, -720 },
}
local RESERVED: { { number | string } } = {
	{ -2, 232, 12, "apparition" },
	{ -22, 272, 10, "facade forge (PNJ forgeron)" },
	{ 22, 274, 9, "facade atelier" },
	{ 28, 245, 11, "facade boutique (etal existant)" },
	{ -34, 213, 7, "maitre de guilde" },
}
local TELEPORTS: { { number } } = { { 0, 250 }, { -620, 650 }, { 434, -720 } }
local TRIS: { [string]: number } = {
	sylvestres_maison = 11835,
	sylvestres_grande_maison = 18644,
	sylvestres_boutique = 12537,
	brisants_maison = 12832,
	brisants_grande_maison = 18994,
	couronne_chalet = 10410,
	brisants_entrepot = 17130,
	fontaine_statue = 4996,
	puits_pierre = 3870,
	puits_bois = 1930,
	puits_couvert = 5182,
	lampadaire_fer = 1582,
	lanterne_pierre = 570,
	tonneau = 1316,
	tonneaux_pile = 7816,
	caisse = 836,
	caisses_pile = 3016,
	banc_pierre = 752,
	banc_bois = 1128,
	etal_fruits = 4788,
	etal_tissus = 2908,
	etal_boulanger = 3428,
	etal_poisson = 5688,
	etal_herbes = 3452,
	etal_armes = 2340,
	charrette = 4230,
	charrette_foin = 4084,
	abreuvoir = 1072,
	jardiniere = 1724,
	arbre_pot = 1612,
	arbre_pot_topiaire = 1562,
	panneau_route = 686,
	borne_milliaire = 426,
	brasero = 946,
	enseigne_auberge = 1216,
	enseigne_boulanger = 1436,
	enseigne_apothicaire = 1196,
	sylvestres_cloture = 110,
	brisants_cloture = 138,
	couronne_cloture = 149,
}

local world = Workspace:FindFirstChild("World")
local decor = world and world:FindFirstChild(DECOR_NAME)
if not decor then
	return "DecorCarte absent"
end

local terrainParams = RaycastParams.new()
terrainParams.FilterType = Enum.RaycastFilterType.Include
terrainParams.FilterDescendantsInstances = { Workspace.Terrain }
terrainParams.IgnoreWater = true
local function ground(x: number, z: number): number?
	local hit = Workspace:Raycast(Vector3.new(x, 600, z), Vector3.new(0, -800, 0), terrainParams)
	return if hit then hit.Position.Y else nil
end

local function distToRoad(px: number, pz: number): number
	local best = math.huge
	for i = 1, #ROAD - 1 do
		local ax, az, bx, bz = ROAD[i][1], ROAD[i][2], ROAD[i + 1][1], ROAD[i + 1][2]
		local dx, dz = bx - ax, bz - az
		local t = math.clamp(((px - ax) * dx + (pz - az) * dz) / (dx * dx + dz * dz), 0, 1)
		best = math.min(best, math.sqrt((px - ax - dx * t) ^ 2 + (pz - az - dz * t) ^ 2))
	end
	return best
end

type Obb = { x: number, z: number, hx: number, hz: number, yaw: number }
local function axes(o: Obb): { Vector2 }
	local c, s = math.cos(o.yaw), math.sin(o.yaw)
	return { Vector2.new(c, -s), Vector2.new(s, c) }
end
local function project(o: Obb, axis: Vector2): (number, number)
	local ax = axes(o)
	local r = o.hx * math.abs(ax[1]:Dot(axis)) + o.hz * math.abs(ax[2]:Dot(axis))
	local c = Vector2.new(o.x, o.z):Dot(axis)
	return c - r, c + r
end
local function overlap(a: Obb, b: Obb): boolean
	local list = {}
	for _, v in axes(a) do
		table.insert(list, v)
	end
	for _, v in axes(b) do
		table.insert(list, v)
	end
	for _, axis in list do
		local a0, a1 = project(a, axis)
		local b0, b1 = project(b, axis)
		if a1 < b0 or b1 < a0 then
			return false
		end
	end
	return true
end
local function samples(o: Obb): { Vector2 }
	local nx = math.clamp(math.ceil(o.hx * 2 / GROUND_STEP), 1, 8)
	local nz = math.clamp(math.ceil(o.hz * 2 / GROUND_STEP), 1, 8)
	local c, s = math.cos(o.yaw), math.sin(o.yaw)
	local out = {}
	for i = 0, nx do
		for j = 0, nz do
			local lx = -o.hx + i * (2 * o.hx / nx)
			local lz = -o.hz + j * (2 * o.hz / nz)
			table.insert(out, Vector2.new(o.x + c * lx + s * lz, o.z - s * lx + c * lz))
		end
	end
	return out
end

type Item = { model: Model, obb: Obb, kind: string, baseY: number, height: number }
local items: { Item } = {}
local parts, meshParts, tris = 0, 0, 0
for _, m in decor:GetChildren() do
	if m:IsA("Model") then
		local c = m:GetAttribute("DecorCenter") :: Vector3
		local size = m:GetAttribute("DecorSize") :: Vector3
		local yaw = m:GetAttribute("DecorYaw") :: number
		table.insert(items, {
			model = m,
			obb = { x = c.X, z = c.Z, hx = size.X / 2, hz = size.Z / 2, yaw = yaw },
			kind = m:GetAttribute("DecorKind") :: string,
			baseY = c.Y,
			height = size.Y,
		})
		tris += TRIS[m:GetAttribute("DecorName") :: string] or 0
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") then
				parts += 1
				if d:IsA("MeshPart") then
					meshParts += 1
				end
			end
		end
	end
end

local report: { string } = {}
local function section(title: string, bad: { string })
	table.insert(
		report,
		string.format("%s : %s", title, if #bad == 0 then "OK" else "ECHEC (" .. #bad .. ")")
	)
	for i = 1, math.min(#bad, 12) do
		table.insert(report, "   - " .. bad[i])
	end
end

-- 1. flotte / enterré (sol sous l'empreinte ; base réelle lue sur la géométrie)
local floating, buried = {}, {}
local worstBury = 0
for _, it in items do
	local minG, maxG = math.huge, -math.huge
	for _, p in samples(it.obb) do
		local g = ground(p.X, p.Y)
		if g then
			minG, maxG = math.min(minG, g), math.max(maxG, g)
		end
	end
	local cf, size = it.model:GetBoundingBox()
	local realBase = cf.Y - size.Y / 2
	local gap = realBase - minG
	local bury = math.max(0, maxG - realBase) / it.height
	worstBury = math.max(worstBury, bury)
	if gap > FLOAT_TOLERANCE then
		table.insert(
			floating,
			string.format("%s (%.0f, %.0f) écart %.2f", it.model.Name, it.obb.x, it.obb.z, gap)
		)
	end
	if bury > BURY_MAX then
		table.insert(
			buried,
			string.format(
				"%s (%.0f, %.0f) enterré %.0f%%",
				it.model.Name,
				it.obb.x,
				it.obb.z,
				bury * 100
			)
		)
	end
end
section("Flottement (écart max " .. FLOAT_TOLERANCE .. ")", floating)
section(
	string.format(
		"Enterrement (max %.0f%%, pire cas mesuré %.1f%%)",
		BURY_MAX * 100,
		worstBury * 100
	),
	buried
)

-- 2. chevauchements
local ovBuildings, ovOld, ovProps = {}, {}, {}
for i, a in items do
	for j = i + 1, #items do
		local b = items[j]
		if overlap(a.obb, b.obb) then
			if a.kind == "batiment" and b.kind == "batiment" then
				table.insert(ovBuildings, a.model.Name .. " / " .. b.model.Name)
			elseif a.kind == "prop" and b.kind == "prop" then
				table.insert(ovProps, string.format("%s / %s", a.model.Name, b.model.Name))
			end
		end
	end
end
local params = OverlapParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
for _, it in items do
	params.FilterDescendantsInstances = { Workspace.Terrain, decor }
	local box = CFrame.new(it.obb.x, it.baseY + 0.4 + it.height / 2, it.obb.z)
		* CFrame.Angles(0, it.obb.yaw, 0)
	local hits = Workspace:GetPartBoundsInBox(
		box,
		Vector3.new(it.obb.hx * 2, it.height - 0.8, it.obb.hz * 2),
		params
	)
	if #hits > 0 then
		table.insert(
			ovOld,
			string.format(
				"%s (%.0f, %.0f) touche %s",
				it.model.Name,
				it.obb.x,
				it.obb.z,
				hits[1]:GetFullName()
			)
		)
	end
end
section("Bâtiments qui se chevauchent", ovBuildings)
section("Éléments qui chevauchent le monde existant", ovOld)
section("Accessoires qui se chevauchent (information)", ovProps)

-- 3. zones à garder libres
local inReserved, inTeleport, onRoad = {}, {}, {}
for _, it in items do
	for _, r in RESERVED do
		local rx, rz, rr = r[1] :: number, r[2] :: number, r[3] :: number
		local c, s = math.cos(it.obb.yaw), math.sin(it.obb.yaw)
		local dx, dz = rx - it.obb.x, rz - it.obb.z
		local lx, lz = c * dx - s * dz, s * dx + c * dz
		local cx, cz = math.clamp(lx, -it.obb.hx, it.obb.hx), math.clamp(lz, -it.obb.hz, it.obb.hz)
		if (lx - cx) ^ 2 + (lz - cz) ^ 2 < rr * rr then
			table.insert(inReserved, it.model.Name .. " dans " .. (r[4] :: string))
		end
	end
	local minRoad = math.huge
	for _, p in samples(it.obb) do
		minRoad = math.min(minRoad, distToRoad(p.X, p.Y))
	end
	local need = if it.kind == "batiment" then ROAD_CLEAR_BUILDING else ROAD_CLEAR_PROP
	if minRoad < need then
		table.insert(
			onRoad,
			string.format(
				"%s (%.0f, %.0f) à %.1f de la route",
				it.model.Name,
				it.obb.x,
				it.obb.z,
				minRoad
			)
		)
	end
end
for _, t in TELEPORTS do
	local gy = ground(t[1], t[2]) or 0
	local box =
		CFrame.new(t[1], gy + SKY_CHECK_MARGIN + (TELEPORT_HEIGHT - SKY_CHECK_MARGIN) / 2, t[2])
	params.FilterDescendantsInstances = { Workspace.Terrain }
	local hits = Workspace:GetPartBoundsInBox(
		box,
		Vector3.new(TELEPORT_HALF * 2, TELEPORT_HEIGHT - SKY_CHECK_MARGIN, TELEPORT_HALF * 2),
		params
	)
	for _, h in hits do
		if h:IsDescendantOf(decor) then
			table.insert(
				inTeleport,
				string.format("(%.0f, %.0f) : %s", t[1], t[2], h:GetFullName())
			)
		end
	end
end
section("Zones réservées (apparition, façades PNJ)", inReserved)
section("Points d'arrivée de téléportation (8 de côté, 12 de haut)", inTeleport)
section("Distance aux routes (bâtiment 9, accessoire 8)", onRoad)

local nb = 0
for _, it in items do
	if it.kind == "batiment" then
		nb += 1
	end
end
table.insert(
	report,
	string.format(
		"Contenu : %d modèles (%d bâtiments), %d parts dont %d MeshPart, %d triangles (modèles complets)",
		#items,
		nb,
		parts,
		meshParts,
		tris
	)
)
return table.concat(report, "\n")
