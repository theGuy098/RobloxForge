--!strict
-- Lot 09 : nature autour d'Anse et le long des routes (cycle 2, lot A).
-- Bosquets denses, bosquets en couronne avec clairière, lisières, talus de terre, rochers groupés,
-- touffes de bord de route. Densité variable, jamais de semis uniforme.
-- Les arbres existants (Vegetation) du couloir des routes sont RELOCALISÉS dans les bosquets (coût en
-- triangles inchangé) ; seuls des buissons, rochers et quelques arbres légers sont ajoutés (DecorNature).
-- Graine fixe 90901. Relançable : les arbres reviennent d'abord à leur place d'origine (attribut OrigCF),
-- le dossier World.DecorNature est remplacé. Les talus (Terrain:FillBall, herbe) sont idempotents.
-- Prérequis : 00_lib_decor.luau installé. Pas touché : Lighting, couleurs du terrain.
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")
local Lib = require(ServerStorage:WaitForChild("_CarteLib")) :: any

local FOLDER = "DecorNature"
local SEED = 90901
local CORRIDOR = 300 -- les arbres à moins de 300 studs d'une route sont relocalisés
local TOWN_PULL = 450 -- ou à moins de 450 studs d'un centre de ville
local ROAD_CLEAR_TREE = 12 -- studs libres entre l'axe de la route et un tronc
local ROAD_CLEAR_BUSH = 9
local ROAD_EDGE_MIN = 9.5 -- touffes de bord de route : décalage minimal à l'axe
local ROAD_EDGE_MAX = 13
local CAMP_RADIUS = 60 -- aucun décor dans les camps de monstres
local HARVEST_RADIUS = 10 -- ni sur les points de récolte
local GROVE_S_STEP_MIN = 70 -- espacement des bosquets le long de la route (studs)
local GROVE_S_STEP_MAX = 135
local GROVE_OFFSET_MIN = 30 -- décalage à l'axe des bosquets de route
local GROVE_OFFSET_MAX = 120
local GROVE_R_MIN = 16 -- rayon des bosquets (studs)
local GROVE_R_MAX = 34
local RING_CHANCE = 0.3 -- part des bosquets en couronne avec clairière
local POOL_SHARE = 0.9 -- part des arbres d'un bosquet tirés des arbres relocalisés
local EDGE_SKIP = 0.35 -- probabilité de laisser un trou le long de la route (rythme irrégulier)
local TALUS_COUNT = 22
local TALUS_OFFSET_MIN = 12 -- hors de la bande de pavés (6,5) et de terre (10)
local TALUS_OFFSET_MAX = 17
local TALUS_BALL_R_MIN = 4 -- rayons des sphères d'herbe qui forment un talus (studs)
local TALUS_BALL_R_MAX = 7
local TALUS_BURY = 0.55 -- centre de la sphère sous le sol, en fraction du rayon : dôme de 0,45 r
local TREE_TRIES = 6 -- essais de position par arbre
local BUSH_SCALE_MIN = 0.9
local BUSH_SCALE_MAX = 1.5
local ROCK_SCALE_MIN = 0.9
local ROCK_SCALE_MAX = 1.6

local TOWNS: { { number | string } } = {
	{ 0, 260, 100, "Anse-aux-Mouettes" },
	{ -620, 630, 110, "Port de Mareval" },
	{ 410, -700, 100, "Brèchemoulin" },
}

local TREES_CHEAP = {
	"Arbre_pin_cembro_01",
	"Arbre_pin_cembro_02",
	"Arbre_pin_cembro_03",
	"Arbre_pin_noir_03",
	"Arbre_if_millenaire_01",
}
local BUSH_UNDER = {
	"Buisson_noisetier_01",
	"Buisson_noisetier_02",
	"Buisson_houx_01",
	"Buisson_houx_02",
	"BuissonC_troene_01",
	"BuissonC_troene_02",
	"Buisson_buis_01",
	"BuissonC_laurier_01",
	"Buisson_aubepine_01",
	"Buisson_aubepine_02",
	"Buisson_framboisier_01",
	"BuissonC_buisson_ardent_01",
}
local BUSH_EDGE = {
	"BuissonC_bruyere_01",
	"BuissonC_bruyere_02",
	"BuissonC_bruyere_03",
	"Buisson_genet_01",
	"Buisson_genet_02",
	"Buisson_genet_03",
	"BuissonC_eglantier_01",
	"BuissonC_eglantier_02",
	"Buisson_rosier_sauvage_01",
	"BuissonC_myrtilles_01",
}
local ROCKS = {
	"rocher_gros_a",
	"rocher_gros_b",
	"rocher_gros_c",
	"rocher_moyen_a",
	"rocher_moyen_b",
	"rocher_petit_a",
	"rocher_petit_b",
	"eboulis_mousse",
	"eboulis_gres",
	"dalles_empilees",
}
local ROCK_MEGA = { "menhir_grave", "menhir_incline" }

local world = Workspace:WaitForChild("World")
local vegetation = world:WaitForChild("Vegetation")

local terrainParams = RaycastParams.new()
terrainParams.FilterType = Enum.RaycastFilterType.Include
terrainParams.FilterDescendantsInstances = { Workspace.Terrain }
terrainParams.IgnoreWater = true
local GRASS: { [Enum.Material]: boolean } = {
	[Enum.Material.Grass] = true,
	[Enum.Material.LeafyGrass] = true,
	[Enum.Material.Ground] = true,
	[Enum.Material.Mud] = true,
}
local function surface(x: number, z: number): (number?, Enum.Material?)
	local hit = Workspace:Raycast(Vector3.new(x, 600, z), Vector3.new(0, -800, 0), terrainParams)
	if hit then
		return hit.Position.Y, hit.Material
	end
	return nil, nil
end

local reserved: { { number | string } } = {}
for _, t in TOWNS do
	table.insert(reserved, { t[1], t[2], t[3], "ville " .. (t[4] :: string) })
end
-- Habitants fixes (NpcHabitantsLocaux.lua) et leurs rondes (NpcMarcheData.lua) : rien à moins de 2 studs, rayon élargi à la ronde.
local NPC_SPOTS: { { number } } = {
	{ 584, -652, 9 }, -- meuniers du moulin, ronde de 8 studs vers -X
	{ -10, 234.5, 4 }, -- greffier des Halles d'Anse (point libre proposé par l'agent pnj)
	{ -12, 247, 4 }, -- veilleur de nuit d'Anse
	{ -640, 859, 8 }, -- pêcheur et pêcheuse du ponton, ronde de 8 studs vers +Z
	{ -620, 848, 5 }, -- dockers du ponton
}
for _, n in NPC_SPOTS do
	table.insert(reserved, { n[1], n[2], n[3], "PNJ" })
end
local camps = world:FindFirstChild("Camps")
if camps then
	for _, c in camps:GetChildren() do
		local p = if c:IsA("BasePart")
			then c.Position
			elseif c:IsA("Model") then c:GetPivot().Position
			else nil
		if p then
			table.insert(reserved, { p.X, p.Z, CAMP_RADIUS, "camp " .. c.Name })
		end
	end
end
local harvest = world:FindFirstChild("Ressources")
if harvest then
	for _, c in harvest:GetChildren() do
		local p = if c:IsA("BasePart")
			then c.Position
			elseif c:IsA("Model") then c:GetPivot().Position
			else nil
		if p then
			table.insert(reserved, { p.X, p.Z, HARVEST_RADIUS, "récolte " .. c.Name })
		end
	end
end
local function blocked(x: number, z: number, extra: number): boolean
	for _, r in reserved do
		local dx, dz = x - (r[1] :: number), z - (r[2] :: number)
		local rr = (r[3] :: number) + extra
		if dx * dx + dz * dz < rr * rr then
			return true
		end
	end
	for _, t in Lib.TELEPORTS do
		if math.abs(x - t[1]) < 12 and math.abs(z - t[2]) < 12 then
			return true
		end
	end
	return false
end

local ctx = Lib.begin(FOLDER, SEED, reserved)
local rng = ctx.rng :: Random
local function pick(list: { string }): string
	return list[rng:NextInteger(1, #list)]
end
local function noise(
	x: number,
	z: number
): number -- bruit lisse 0..1, déterministe, sert à varier les densités
	return (math.sin(x * 0.011 + 1.7) * math.cos(z * 0.013 - 0.6) + 1) / 2
end

-- 1. Relocalisation des arbres existants : retour à l'origine, puis liste des candidats -------------
local pool: { Model } = {}
local reset = 0
for _, m in vegetation:GetChildren() do
	if m:IsA("Model") and m.Name:find("^Arbre_") then
		local orig = m:GetAttribute("OrigCF") :: CFrame?
		if orig then
			m:PivotTo(orig)
			reset += 1
		else
			m:SetAttribute("OrigCF", m:GetPivot())
		end
		local p = (m:GetAttribute("OrigCF") :: CFrame).Position
		local near = Lib.distToRoad(p.X, p.Z) <= CORRIDOR
		for _, t in TOWNS do
			if
				(Vector3.new(p.X, 0, p.Z) - Vector3.new(t[1] :: number, 0, t[2] :: number)).Magnitude
				<= TOWN_PULL
			then
				near = true
			end
		end
		if near and not blocked(p.X, p.Z, 0) then
			table.insert(pool, m)
		end
	end
end
table.sort(pool, function(a: Model, b: Model)
	local pa, pb =
		(a:GetAttribute("OrigCF") :: CFrame).Position, (b:GetAttribute("OrigCF") :: CFrame).Position
	return pa.X * 3 + pa.Z < pb.X * 3 + pb.Z
end)
for i = #pool, 2, -1 do -- mélange déterministe
	local j = rng:NextInteger(1, i)
	pool[i], pool[j] = pool[j], pool[i]
end
local poolTotal = #pool
local relocated = 0
local overlapParams = OverlapParams.new()
overlapParams.FilterType = Enum.RaycastFilterType.Exclude
overlapParams.FilterDescendantsInstances = { Workspace.Terrain }

local function tryRelocate(x: number, z: number): boolean
	if #pool == 0 then
		return false
	end
	if blocked(x, z, 2) or Lib.distToRoad(x, z) < ROAD_CLEAR_TREE then
		return false
	end
	local g, mat = surface(x, z)
	if not g or not mat or not GRASS[mat] then
		return false
	end
	if
		#Workspace:GetPartBoundsInBox(
			CFrame.new(x, g + 2, z),
			Vector3.new(3.5, 3, 3.5),
			overlapParams
		) > 0
	then
		return false
	end
	local m = table.remove(pool) :: Model
	m:PivotTo(CFrame.new(x, g, z) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0))
	relocated += 1
	return true
end

-- 2. Talus : dômes d'herbe alignés le long des routes (Terrain:FillBall) -------------------------------
local talus = 0
local L = Lib.roadLength() :: number
for _ = 1, TALUS_COUNT do
	local s = rng:NextNumber(60, L - 60)
	local c, n = Lib.roadAt(s)
	local side = if rng:NextNumber() < 0.5 then -1 else 1
	local off = rng:NextNumber(TALUS_OFFSET_MIN, TALUS_OFFSET_MAX)
	local dir = Vector3.new(-n.Z, 0, n.X)
	local balls = rng:NextInteger(3, 5)
	local ok = true
	local list: { Vector3 } = {}
	local radii: { number } = {}
	for i = 1, balls do
		local r = rng:NextNumber(TALUS_BALL_R_MIN, TALUS_BALL_R_MAX)
		local p = c
			+ n * (side * (off + rng:NextNumber(-1.5, 1.5)))
			+ dir * ((i - (balls + 1) / 2) * r * 1.2)
		local g, mat = surface(p.X, p.Z)
		if
			not g
			or not mat
			or not GRASS[mat]
			or blocked(p.X, p.Z, r)
			or Lib.distToRoad(p.X, p.Z) < TALUS_OFFSET_MIN - 1
		then
			ok = false
			break
		end
		table.insert(list, Vector3.new(p.X, g - r * TALUS_BURY, p.Z))
		table.insert(radii, r)
	end
	if ok then
		for i, p in list do
			Workspace.Terrain:FillBall(p, radii[i], Enum.Material.Grass)
		end
		talus += 1
	end
end

-- 3. Bosquets ----------------------------------------------------------------------------------------
type Grove = { x: number, z: number, r: number, ring: boolean }
local groves: { Grove } = {}
local s = 90
while s < L - 90 do
	local c, n = Lib.roadAt(s)
	local side = if rng:NextNumber() < 0.5 then -1 else 1
	local off = GROVE_OFFSET_MIN + (GROVE_OFFSET_MAX - GROVE_OFFSET_MIN) * rng:NextNumber() ^ 1.6 -- plus de bosquets près de la route
	local p = c + n * (side * off)
	if not blocked(p.X, p.Z, 12) then
		table.insert(groves, {
			x = p.X,
			z = p.Z,
			r = rng:NextNumber(GROVE_R_MIN, GROVE_R_MAX),
			ring = rng:NextNumber() < RING_CHANCE,
		})
	end
	s += rng:NextNumber(GROVE_S_STEP_MIN, GROVE_S_STEP_MAX)
end
for _, t in TOWNS do -- couronne de bosquets autour de chaque ville
	local a0 = rng:NextNumber(0, math.pi * 2)
	local n = 5
	for i = 0, n - 1 do
		local a = a0 + i * (math.pi * 2 / n) + rng:NextNumber(-0.25, 0.25)
		local rad = (t[3] :: number) + rng:NextNumber(20, 90)
		local gx, gz = (t[1] :: number) + math.cos(a) * rad, (t[2] :: number) + math.sin(a) * rad
		if not blocked(gx, gz, 12) then
			table.insert(groves, {
				x = gx,
				z = gz,
				r = rng:NextNumber(GROVE_R_MIN, GROVE_R_MAX),
				ring = rng:NextNumber() < RING_CHANCE,
			})
		end
	end
end

local cheapTrees, bushes, rocks = 0, 0, 0
local function bush(list: { string }, x: number, z: number, scaleMin: number, scaleMax: number)
	local sc = rng:NextNumber(scaleMin, scaleMax)
	local m = Lib.place(ctx, pick(list), x, z, rng:NextNumber(0, math.pi * 2), {
		scale = sc,
		footprint = 0.9,
		roadClear = ROAD_CLEAR_BUSH,
		maxSlope = 2.5,
		buryMax = 0.35,
		sink = 0.3,
		lot = "nature",
	})
	if m then
		bushes += 1
	end
end
local function rockGroup(x: number, z: number, mega: boolean)
	local n = if mega then 1 else rng:NextInteger(2, 4)
	for i = 1, n do
		local ox, oz =
			if i == 1 then 0 else rng:NextNumber(-3.5, 3.5),
			if i == 1 then 0 else rng:NextNumber(-3.5, 3.5)
		local name = if mega then pick(ROCK_MEGA) else pick(ROCKS)
		local m = Lib.place(ctx, name, x + ox, z + oz, rng:NextNumber(0, math.pi * 2), {
			scale = rng:NextNumber(ROCK_SCALE_MIN, ROCK_SCALE_MAX),
			footprint = 1.6,
			roadClear = ROAD_CLEAR_BUSH + 2,
			maxSlope = 3.5,
			buryMax = 0.45,
			sink = 0.5,
			lot = "nature",
		})
		if m then
			rocks += 1
		end
	end
end

for _, gv in groves do
	local density = 0.5 + noise(gv.x, gv.z) -- 0,5 à 1,5 : certains bosquets sont clairsemés, d'autres épais
	local nTrees = math.floor((gv.r / 7) * density * (if gv.ring then 1.3 else 1))
	local nBush = math.floor((gv.r / 2.4) * density)
	for _ = 1, nTrees do
		for _ = 1, TREE_TRIES do
			local a = rng:NextNumber(0, math.pi * 2)
			local rad = if gv.ring
				then gv.r * rng:NextNumber(0.5, 1)
				else gv.r * math.sqrt(rng:NextNumber()) * 0.85
			local x, z = gv.x + math.cos(a) * rad, gv.z + math.sin(a) * rad
			if rng:NextNumber() < POOL_SHARE and #pool > 0 then
				if tryRelocate(x, z) then
					break
				end
			else
				local m = Lib.place(ctx, pick(TREES_CHEAP), x, z, rng:NextNumber(0, math.pi * 2), {
					scale = rng:NextNumber(0.9, 1.25),
					footprint = 1.4,
					roadClear = ROAD_CLEAR_TREE,
					maxSlope = 2.5,
					buryMax = 0.3,
					sink = 0.3,
					lot = "nature",
				})
				if m then
					cheapTrees += 1
					break
				end
			end
		end
	end
	for _ = 1, nBush do
		local a = rng:NextNumber(0, math.pi * 2)
		local rad = if gv.ring
			then gv.r * rng:NextNumber(0.45, 1.1)
			else gv.r * rng:NextNumber() ^ 0.7 * 1.1 -- les buissons débordent en lisière
		bush(
			BUSH_UNDER,
			gv.x + math.cos(a) * rad,
			gv.z + math.sin(a) * rad,
			BUSH_SCALE_MIN,
			BUSH_SCALE_MAX
		)
	end
	if gv.ring then
		rockGroup(
			gv.x + rng:NextNumber(-3, 3),
			gv.z + rng:NextNumber(-3, 3),
			rng:NextNumber() < 0.5
		) -- la clairière garde une pierre
	elseif rng:NextNumber() < 0.6 then
		local a = rng:NextNumber(0, math.pi * 2)
		rockGroup(gv.x + math.cos(a) * gv.r * 0.9, gv.z + math.sin(a) * gv.r * 0.9, false)
	end
end

-- 4. Lisières : deux rangs d'arbres décalés, avec trouées, entre 60 et 100 studs de la route ----------------
local edges = 0
for _ = 1, 6 do
	local s0 = rng:NextNumber(100, L - 300)
	local len = rng:NextNumber(110, 220)
	local side = if rng:NextNumber() < 0.5 then -1 else 1
	local off = rng:NextNumber(55, 95)
	local u = 0.0
	while u < len do
		if rng:NextNumber() > EDGE_SKIP then -- trouée
			local c, n = Lib.roadAt(s0 + u)
			for row = 0, 1 do
				local p = c
					+ n * (side * (off + row * rng:NextNumber(7, 12) + rng:NextNumber(-3, 3)))
				if not (rng:NextNumber() < 0.9 and tryRelocate(p.X, p.Z)) then
					local m = Lib.place(
						ctx,
						pick(TREES_CHEAP),
						p.X,
						p.Z,
						rng:NextNumber(0, math.pi * 2),
						{
							scale = rng:NextNumber(0.9, 1.3),
							footprint = 1.4,
							roadClear = ROAD_CLEAR_TREE,
							maxSlope = 2.5,
							buryMax = 0.3,
							sink = 0.3,
							lot = "nature",
						}
					)
					if m then
						cheapTrees += 1
					end
				end
			end
			local c2, n2 = Lib.roadAt(s0 + u)
			local pb = c2 + n2 * (side * (off - rng:NextNumber(6, 14)))
			bush(BUSH_UNDER, pb.X, pb.Z, BUSH_SCALE_MIN, BUSH_SCALE_MAX)
		end
		u += rng:NextNumber(10, 17)
	end
	edges += 1
end

-- 5. Touffes de bord de route : petits buissons bas en paquets irréguliers ---------------------------------
local tufts = 0
local se = 40.0
while se < L - 40 do
	if rng:NextNumber() > EDGE_SKIP then
		local c, n = Lib.roadAt(se)
		local side = if rng:NextNumber() < 0.5 then -1 else 1
		local k = rng:NextInteger(2, 5)
		for _ = 1, k do
			local off = rng:NextNumber(ROAD_EDGE_MIN, ROAD_EDGE_MAX)
			local dir = Vector3.new(-n.Z, 0, n.X)
			local p = c + n * (side * off) + dir * rng:NextNumber(-5, 5)
			bush(BUSH_EDGE, p.X, p.Z, 0.55, 0.95)
		end
		tufts += 1
	end
	se += rng:NextNumber(14, 48)
end

-- 6. Rochers groupés sur les talus et au bord de route ----------------------------------------------------
for _ = 1, 16 do
	local c, n = Lib.roadAt(rng:NextNumber(60, L - 60))
	local side = if rng:NextNumber() < 0.5 then -1 else 1
	local p = c + n * (side * rng:NextNumber(TALUS_OFFSET_MIN, TALUS_OFFSET_MAX + 6))
	rockGroup(p.X, p.Z, false)
end

local out = {
	Lib.report(ctx, "DecorNature") :: string,
	string.format(
		"bosquets %d (dont couronnes %d), lisières %d, touffes %d, talus %d | arbres relocalisés %d / %d du couloir (retour d'origine : %d), arbres légers ajoutés %d, buissons %d, rochers %d",
		#groves,
		(function(): number
			local k = 0
			for _, gv in groves do
				if gv.ring then
					k += 1
				end
			end
			return k
		end)(),
		edges,
		tufts,
		talus,
		relocated,
		poolTotal,
		reset,
		cheapTrees,
		bushes,
		rocks
	),
}
return table.concat(out, "\n")
