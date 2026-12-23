--!strict
-- Lot 10 : repères visibles de loin sur les trajets entre villes (cycle 2, lot B).
--  1. Colonnade du Passeur (Mareval -> Anse) : ruine à colonne haute, campement de voyageur.
--  2. Tour des Guetteurs (Anse -> Brèchemoulin) : tour de guet, restes d'une embuscade.
--  3. Arbre des Veilleurs (Anse -> Brèchemoulin) : arbre remarquable et stèles pour les voyageurs disparus.
-- Chaque repère est posé sur le point le plus haut d'un secteur de route, avec une petite scène.
-- Graine fixe 100101. Dossier World.DecorReperes remplacé à chaque lancement.
-- Prérequis : 00_lib_decor.luau installé.
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")
local Lib = require(ServerStorage:WaitForChild("_CarteLib")) :: any

local FOLDER = "DecorReperes"
local SEED = 100101
local SITE_RADIUS = 18 -- emprise plate demandée autour du repère (studs)
local SITE_FLAT = 5 -- écart de sol toléré sur cette emprise (studs)
local SITE_STEP_S = 12 -- pas de recherche le long de la route
local SITE_STEP_OFF = 10 -- pas de recherche en travers
local CAMP_RADIUS = 60
local HARVEST_RADIUS = 10
local MIN_GAP = 150 -- studs entre deux repères : chacun doit se lire seul à l'horizon
local CLEAR_RADIUS_TREE = 60 -- l'arbre remarquable dégage une plus grande clairière
local ITEM_FLOAT = 0.48 -- flottement toléré (contrôle 12 : 0,5)
local ITEM_BURY = 0.19 -- enterrement toléré en part de la hauteur (contrôle 12 : 20 %)
local CLEAR_RADIUS = 34 -- studs dégagés de nature autour d'un repère (le repère passe avant les bosquets)

Lib.addTris({
	colonnade_ruinee = 8904,
	colonne_cannelee_haute = 2238,
	arc_brise = 6492,
	colonne_brisee_couchee = 2356,
	statue_sans_tete = 1654,
	dalle_gravee = 1934,
	rempart_tour = 5860,
	rempart_droit = 4736,
	palissade_droite = 4782,
	banniere_dechiree = 2390,
	chariot_renverse = 8174,
	tranchee_effondree = 8410,
	cairn_tombe_epee = 9433,
	Repere_CimeHerons = 22872,
	tombe_stele = 462,
	tombe_croix = 872,
	escalier_ruine = 3972,
})

local world = Workspace:WaitForChild("World")
local reserved: { { number | string } } = {}
for _, folderName in { "Camps", "Ressources" } do
	local f = world:FindFirstChild(folderName)
	if f then
		for _, c in f:GetChildren() do
			local p = if c:IsA("BasePart")
				then c.Position
				elseif c:IsA("Model") then c:GetPivot().Position
				else nil
			if p then
				table.insert(reserved, {
					p.X,
					p.Z,
					if folderName == "Camps" then CAMP_RADIUS else HARVEST_RADIUS,
					folderName .. " " .. c.Name,
				})
			end
		end
	end
end
for _, t in { { 0, 260, 100 }, { -620, 630, 110 }, { 410, -700, 100 } } do
	table.insert(reserved, { t[1], t[2], t[3], "ville" })
end
local ctx = Lib.begin(FOLDER, SEED, reserved)

local terrainParams = RaycastParams.new()
terrainParams.FilterType = Enum.RaycastFilterType.Include
terrainParams.FilterDescendantsInstances = { Workspace.Terrain }
terrainParams.IgnoreWater = true
local function grass(x: number, z: number): (number?, boolean)
	local hit = Workspace:Raycast(Vector3.new(x, 600, z), Vector3.new(0, -800, 0), terrainParams)
	if not hit then
		return nil, false
	end
	local m = hit.Material
	return hit.Position.Y,
		m == Enum.Material.Grass
			or m == Enum.Material.LeafyGrass
			or m == Enum.Material.Ground
			or m == Enum.Material.Rock
end

local placedSites: { Vector3 } = {}
local skipLog: { string } = {}
-- Plus haut terrain plat d'un secteur de route : renvoie centre, direction avant (vers la route), hauteur.
type Site = { site: Vector3, front: Vector3, ground: number }
local function findSite(sMin: number, sMax: number, offMin: number, offMax: number): Site?
	local best: Vector3? = nil
	local bestFront = Vector3.new(0, 0, -1)
	local bestH = -math.huge
	local s = sMin
	while s <= sMax do
		local c, n = Lib.roadAt(s)
		for _, side in { -1, 1 } do
			local off = offMin
			while off <= offMax do
				local p = c + n * (side * off)
				local g, ok = grass(p.X, p.Z)
				if g and ok then
					local lo, hi = g, g
					local flat = true
					for a = 0, 7 do
						local q = Vector3.new(
							p.X + math.cos(a * math.pi / 4) * SITE_RADIUS,
							0,
							p.Z + math.sin(a * math.pi / 4) * SITE_RADIUS
						)
						local gq, okq = grass(q.X, q.Z)
						if not gq or not okq then
							flat = false
							break
						end
						lo, hi = math.min(lo, gq), math.max(hi, gq)
					end
					local blockedBy = false
					for _, r in reserved do
						local dx, dz = p.X - (r[1] :: number), p.Z - (r[2] :: number)
						local rr = (r[3] :: number) + SITE_RADIUS
						if dx * dx + dz * dz < rr * rr then
							blockedBy = true
						end
					end
					for _, q in placedSites do
						if
							(Vector3.new(p.X, 0, p.Z) - Vector3.new(q.X, 0, q.Z)).Magnitude
							< MIN_GAP
						then
							blockedBy = true
						end
					end
					if flat and hi - lo <= SITE_FLAT and not blockedBy and g > bestH then
						bestH = g
						best = Vector3.new(p.X, g, p.Z)
						bestFront = -n * side
					end
				end
				off += SITE_STEP_OFF
			end
		end
		s += SITE_STEP_S
	end
	if best then
		return { site = best, front = bestFront, ground = bestH }
	end
	return nil
end

local function bboxOf(name: string): Vector3
	local _, sz = (Lib.template(name) :: Model):GetBoundingBox()
	return sz
end
local function scaleForHeight(name: string, h: number): number
	return h / bboxOf(name).Y
end
local function halfOf(name: string, scale: number): number
	local sz = bboxOf(name)
	return math.max(sz.X, sz.Z) * scale / 2
end

-- Le repère est prioritaire sur la nature de 09 : on retire les modèles DecorNature voisins et on renvoie
-- à leur place d'origine les arbres relocalisés (attribut OrigCF).
local function clearNature(center: Vector3, radius: number)
	local near = function(p: Vector3): boolean
		return (Vector3.new(p.X, 0, p.Z) - Vector3.new(center.X, 0, center.Z)).Magnitude < radius
	end
	local nature = world:FindFirstChild("DecorNature")
	if nature then
		for _, m in nature:GetChildren() do
			if
				m:IsA("Model")
				and near((m:GetAttribute("DecorCenter") :: Vector3?) or m:GetPivot().Position)
			then
				m:Destroy()
			end
		end
	end
	local veg = world:FindFirstChild("Vegetation")
	if veg then
		for _, m in veg:GetChildren() do
			local orig = m:GetAttribute("OrigCF") :: CFrame?
			if
				m:IsA("Model")
				and orig
				and near(m:GetPivot().Position)
				and not near(orig.Position)
			then
				m:PivotTo(orig)
			end
		end
	end
end

local landmarks: { string } = {}
local function scene(
	title: string,
	story: string,
	sMin: number,
	sMax: number,
	mainName: string,
	mainHeight: number,
	items: { { any } },
	mainFootprint: number?
)
	local found = findSite(sMin, sMax, 35, 110)
	if not found then
		table.insert(ctx.failures, title .. " : aucun site plat entre s=" .. sMin .. " et " .. sMax)
		return
	end
	local site, front, ground = found.site, found.front, found.ground
	local right = Vector3.new(-front.Z, 0, front.X)
	local mainScale = scaleForHeight(mainName, mainHeight)
	clearNature(site, if mainFootprint then CLEAR_RADIUS_TREE else CLEAR_RADIUS)
	local lookRoad = site + front * 100
	local main = Lib.place(ctx, mainName, site.X, site.Z, lookRoad, {
		scale = mainScale,
		maxSlope = 5,
		buryMax = 0.35,
		sink = 0.6,
		roadClear = 14,
		footprint = mainFootprint,
		lot = "reperes",
	})
	if not main then
		table.insert(
			ctx.failures,
			title .. " : repère principal refusé : " .. (ctx.lastWhy :: string)
		)
		return
	end
	table.insert(placedSites, site)
	main:SetAttribute("Repere", title)
	main:SetAttribute("DecorFoot", mainFootprint) -- emprise réellement testée (tronc seul pour l'arbre) : le contrôle 12 la relit
	main:SetAttribute("Histoire", story)
	local mainHalf = if mainFootprint then mainFootprint else halfOf(mainName, mainScale)
	local mainYaw = main:GetAttribute("DecorYaw") :: number
	-- items : { nom, angle (0 = vers la route, + vers la droite), écart, hauteur ou échelle, mode }
	-- hauteur > 3 : cible en studs ; sinon échelle directe. mode : "face" regarde le centre, "road" regarde la route, "same" garde le lacet du repère, "out" tourne le dos
	for _, it in items do
		local name, angle, gap, hs, mode =
			it[1] :: string, it[2] :: number, it[3] :: number, it[4] :: number, it[5] :: string
		local sc = if hs > 3 then scaleForHeight(name, hs) else hs
		local dist = mainHalf + halfOf(name, sc) + gap
		local a = math.rad(angle)
		local p = site + front * (math.cos(a) * dist) + right * (math.sin(a) * dist)
		local look: number | Vector3
		if mode == "face" then
			look = site
		elseif mode == "out" then
			look = p + (p - site) * 2
		elseif mode == "same" then
			look = mainYaw
		else
			look = p + front * 50
		end
		local placed = Lib.placeFirst(
			ctx,
			name,
			{
				{ p.X, p.Z },
				{ p.X + right.X * 2, p.Z + right.Z * 2 },
				{ p.X - right.X * 2, p.Z - right.Z * 2 },
				{ p.X + front.X * 2.5, p.Z + front.Z * 2.5 },
			},
			look,
			{
				scale = sc,
				jitter = 0.04,
				maxSlope = ITEM_FLOAT,
				buryMax = ITEM_BURY,
				sink = ITEM_BURY * 0.95 * bboxOf(name).Y * sc, -- enterrement proportionnel à la taille, sous la limite du contrôle 12
				roadClear = 8,
				lot = "reperes",
			},
			true
		)
		if not placed then
			table.insert(skipLog, title .. " / " .. name .. " : " .. (ctx.lastWhy :: string))
		end
	end
	table.insert(
		landmarks,
		string.format(
			"%s : (%.0f, %.0f) sol %.1f, haut %.0f, vers la route (%.2f, %.2f) : %s",
			title,
			site.X,
			site.Z,
			ground,
			mainHeight,
			front.X,
			front.Z,
			story
		)
	)
end

-- 1. Colonnade du Passeur : ruine à colonne haute et campement du voyageur --------------------------------
scene(
	"Colonnade du Passeur",
	"Un voyageur campe entre les colonnes d'un ancien péage ; son feu brûle encore.",
	250,
	470,
	"colonnade_ruinee",
	13,
	{
		{ "colonne_cannelee_haute", 200, 2, 30, "same" },
		{ "arc_brise", 145, 3, 14, "same" },
		{ "statue_sans_tete", -35, 5, 6, "road" },
		{ "colonne_brisee_couchee", 40, 3, 3.5, "road" },
		{ "dalle_gravee", 0, 4, 0.25, "same" },
		{ "brasero", 12, 12, 0.62, "road" },
		{ "tonneau", -12, 13, 0.62, "face" },
		{ "caisse", 28, 13, 0.62, "face" },
		{ "charrette", -45, 16, 0.62, "face" },
		{ "banc_bois", 3, 17, 0.8, "face" },
	}
)

-- 2. Tour des Guetteurs : embuscade abandonnée au pied d'une tour -------------------------------------------
scene(
	"Tour des Guetteurs",
	"La garnison a été surprise : chariot renversé, bannière déchirée, tranchée effondrée au pied de la tour.",
	1080,
	1250,
	"rempart_tour",
	34,
	{
		{ "rempart_droit", 90, 0, 9, "same" },
		{ "rempart_droit", -90, 0, 9, "same" },
		{ "palissade_droite", 160, 3, 5, "same" },
		{ "palissade_droite", 205, 3, 5, "same" },
		{ "banniere_dechiree", 14, 5, 8, "road" },
		{ "banniere_dechiree", -16, 6, 7, "road" },
		{ "brasero", 0, 9, 0.62, "road" },
		{ "chariot_renverse", 35, 12, 5, "face" },
		{ "tranchee_effondree", -38, 10, 3.5, "same" },
		{ "cairn_tombe_epee", -75, 14, 7, "face" },
	}
)

-- 3. Veilleurs (route Anse -> Brèchemoulin) : arbre remarquable, mémorial -------------------------------------------------------------
scene(
	"Arbre des Veilleurs",
	"Les voyageurs plantent une stèle au pied du grand arbre pour ceux qui ne sont jamais arrivés ; une lanterne reste allumée pour eux.",
	1330,
	1480,
	"Repere_CimeHerons",
	80,
	{
		{ "tombe_stele", 20, 5, 0.62, "road" },
		{ "tombe_stele", 70, 5, 0.62, "road" },
		{ "tombe_stele", -45, 6, 0.62, "road" },
		{ "tombe_croix", -15, 7, 0.62, "road" },
		{ "tombe_croix", 45, 8, 0.62, "road" },
		{ "cairn_tombe_epee", 0, 12, 6, "face" },
		{ "lanterne_pierre", 33, 9, 0.62, "face" },
		{ "lanterne_pierre", -32, 9, 0.62, "face" },
		{ "banc_bois", 8, 18, 0.8, "face" },
	},
	6 -- le tronc seul compte : la couronne (76 studs) surplombe la route
)

return Lib.report(ctx, "DecorReperes")
	.. "\n"
	.. table.concat(landmarks, "\n")
	.. "\nignorés : "
	.. table.concat(skipLog, " ; ")
