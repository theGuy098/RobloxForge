--!strict
-- Bibliothèque commune des lots de décor « carte » (08 à 12).
-- Installation : coller ce fichier dans execute_luau (Edit) ; il crée ServerStorage._CarteLib (ModuleScript).
-- Les lots font : local Lib = require(game.ServerStorage._CarteLib). Détruire le module en fin de cycle.
local MODULE_NAME = "_CarteLib"
local SOURCE = [==[
--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Lib = {}

local BATCH = 12 -- instances posées entre deux task.wait()
local ROAD_CLEAR_DEFAULT = 8 -- studs libres de chaque côté de l'axe de la route
local FLOAT_TOLERANCE = 0.5 -- écart de sol toléré sous l'emprise (studs)
local SINK_DEFAULT = 0.2 -- enfoncement dans le sol (studs)
local BURY_MAX_DEFAULT = 0.2 -- part de la hauteur enterrée au plus
local GROUND_STEP = 2.5 -- pas d'échantillonnage du sol (studs)
local SHADOW_MIN_SIZE = 6 -- sous cette diagonale, CastShadow coupé (budget mobile)
local OVERLAP_MARGIN_DEFAULT = 0.3 -- studs
local TELEPORT_HALF = 10 -- 8 studs de consigne + 2 de marge
local RAY_TOP = 600 -- départ des rayons vers le sol
local RAY_LENGTH = 800

Lib.ROAD = {
	{ -620, 640 }, { -420, 520 }, { -180, 380 }, { 0, 250 }, { 60, 20 }, { 40, -220 }, { 180, -460 }, { 430, -720 },
} :: { { number } }
Lib.TELEPORTS = { { 0, 250 }, { -620, 650 }, { 434, -720 } } :: { { number } }

-- Triangles par modèle (manifestes art/export/carte). Les lots ajoutent les leurs avec Lib.addTris.
Lib.TRIS = {
	Arbre_frene_01=14620,Arbre_pin_cembro_01=4270,Arbre_epicea_tempete_v2_02=12258,BuissonC_laurier_02=1969,Buisson_noisetier_03=1492,Arbre_pin_noir_v2_01=13214,BuissonC_eglantier_01=1978,Arbre_aulne_02=13354,BuissonC_laurier_01=1975,BuissonC_bruyere_02=1973,Arbre_epicea_tempete_v2_01=13155,rocher_gros_b=1693,Arbre_cedre_etage_03=10206,rocher_petit_b=1773,BuissonC_eglantier_02=1978,Arbre_noisetier_arbre_02=13435,Arbre_noyer_02=14394,BuissonC_bruyere_01=1973,Arbre_pin_noir_01=11460,Arbre_pin_cembro_03=5360,Arbre_orme_03=13870,Arbre_orme_01=13861,eboulis_mousse=3029,BuissonC_bruyere_03=1971,Buisson_lilas_03=1494,Buisson_genet_03=1496,rocher_moyen_b=1686,Buisson_houx_01=1492,Arbre_if_millenaire_01=8133,Arbre_frene_02=14601,BuissonC_rhododendron_02=1975,Arbre_marronnier_03=13431,eboulis_gres=1285,rocher_petit_a=1314,Buisson_rosier_sauvage_03=1494,Buisson_rosier_sauvage_01=1495,BuissonC_buisson_ardent_02=1971,BuissonC_the_01=1970,BuissonC_myrtilles_03=1971,Buisson_genet_02=1495,Arbre_erable_lobes_01=13096,Arbre_erable_lobes_03=13461,dalles_empilees=3254,Buisson_framboisier_02=1493,BuissonC_rhododendron_01=1966,Arbre_pin_noir_02=10931,Arbre_cedre_etage_02=11978,Arbre_chataignier_01=13228,Arbre_erable_lobes_02=13286,Arbre_marronnier_01=13424,Buisson_buis_02=1496,Arbre_orme_02=13863,BuissonC_troene_02=1973,Buisson_aubepine_01=1494,Buisson_lilas_02=1496,menhir_incline=2971,menhir_grave=2341,Buisson_lilas_01=1496,BuissonC_myrtilles_01=1972,Buisson_noisetier_01=1492,Buisson_houx_03=1492,rocher_gros_c=1963,Arbre_saule_tetard_02=13123,eboulis_neige=2327,Arbre_charme_02=12790,rocher_gros_a=1846,Buisson_buis_01=1496,Buisson_aubepine_03=1491,Arbre_marronnier_02=13425,BuissonC_eglantier_03=1964,Arbre_charme_01=12553,BuissonC_the_03=1971,Buisson_aubepine_02=1492,BuissonC_buisson_ardent_01=1974,Arbre_frene_03=14616,Arbre_noyer_01=14388,Arbre_pin_noir_v2_02=13238,Arbre_if_millenaire_02=9772,BuissonC_troene_03=1974,Buisson_framboisier_01=1495,Buisson_houx_02=1492,Buisson_genet_01=1496,rocher_moyen_a=1756,BuissonC_the_02=1966,BuissonC_rhododendron_03=1972,Arbre_pin_noir_03=5216,Arbre_noyer_03=14398,Arbre_if_millenaire_03=11291,Arbre_aulne_01=13443,Arbre_noisetier_arbre_01=13324,Buisson_buis_03=1496,Buisson_framboisier_03=1493,Arbre_pin_cembro_02=6685,Arbre_saule_tetard_01=13134,BuissonC_buisson_ardent_03=1974,Buisson_rosier_sauvage_02=1492,Arbre_chataignier_02=13359,Buisson_noisetier_02=1492,Arbre_saule_tetard_03=13132,BuissonC_laurier_03=1971,BuissonC_troene_01=1974,BuissonC_myrtilles_02=1974,Arbre_cedre_etage_01=10176,
	sylvestres_maison=11835,sylvestres_grande_maison=18644,sylvestres_boutique=12537,brisants_maison=12832,couronne_chalet=10410,fontaine_statue=4996,puits_pierre=3870,puits_bois=1930,puits_couvert=5182,lampadaire_fer=1582,lanterne_pierre=570,tonneau=1316,tonneaux_pile=7816,caisse=836,caisses_pile=3016,banc_pierre=752,banc_bois=1128,etal_fruits=4788,etal_tissus=2908,etal_boulanger=3428,etal_poisson=5688,etal_herbes=3452,etal_armes=2340,charrette=4230,charrette_foin=4084,abreuvoir=1072,jardiniere=1724,arbre_pot=1612,arbre_pot_topiaire=1562,panneau_route=686,borne_milliaire=426,brasero=946,enseigne_auberge=1216,enseigne_boulanger=1436,enseigne_apothicaire=1196,sylvestres_cloture=110,brisants_cloture=138,couronne_cloture=149,
} :: { [string]: number }

function Lib.addTris(t: { [string]: number })
	for k, v in t do
		Lib.TRIS[k] = v
	end
end

export type Opts = {
	ignore: { Instance }?, -- instances exclues du test de chevauchement
	scale: number?, -- échelle de base
	jitter: number?, -- ± fraction aléatoire sur l'échelle
	solid: boolean?, -- collisions (défaut true)
	building: boolean?, -- ModelStreamingMode Atomic
	roadClear: number?, -- studs libres autour de la route (0 = ignorer)
	margin: number?, -- marge du test de chevauchement
	overlap: boolean?, -- tester le monde existant (défaut true)
	sink: number?, -- enfoncement dans le sol
	maxSlope: number?, -- écart de sol toléré sous l'emprise
	buryMax: number?, -- part de la hauteur enterrée au plus
	footprint: number?, -- demi-côté d'emprise testée (arbres : le tronc seul)
	free: boolean?, -- ignorer zones réservées / route (éléments voulus par le plan)
	fixedY: number?, -- hauteur de base imposée (quais, bateaux sur l'eau) : pas de test de sol
	lot: string?, -- attribut DecorLot
}

export type Ctx = {
	folder: Folder,
	rng: Random,
	count: number,
	triangles: number,
	failures: { string },
	skipped: number,
	lastWhy: string,
	reserved: { { number | string } },
	frames: { [Model]: { cf: CFrame, size: Vector3 } },
	buildings: { { x: number, z: number, hx: number, hz: number, yaw: number } },
}

local templates: { [string]: Model }? = nil
local function index(): { [string]: Model }
	if templates then
		return templates
	end
	local out: { [string]: Model } = {}
	local carte = ReplicatedStorage:FindFirstChild("CarteVisuals")
	assert(carte, "ReplicatedStorage.CarteVisuals absent")
	for _, dom in carte:GetChildren() do
		for _, m in dom:GetChildren() do
			if m:IsA("Model") then
				out[m.Name] = m
			end
		end
	end
	templates = out
	return out
end
function Lib.template(name: string): Model?
	return index()[name]
end

local terrainParams = RaycastParams.new()
terrainParams.FilterType = Enum.RaycastFilterType.Include
terrainParams.FilterDescendantsInstances = { Workspace.Terrain }
terrainParams.IgnoreWater = true

function Lib.ground(x: number, z: number): number?
	local hit = Workspace:Raycast(Vector3.new(x, RAY_TOP, z), Vector3.new(0, -RAY_LENGTH, 0), terrainParams)
	return if hit then hit.Position.Y else nil
end

function Lib.distToRoad(px: number, pz: number): number
	local best = math.huge
	local road = Lib.ROAD
	for i = 1, #road - 1 do
		local ax, az, bx, bz = road[i][1], road[i][2], road[i + 1][1], road[i + 1][2]
		local dx, dz = bx - ax, bz - az
		local t = math.clamp(((px - ax) * dx + (pz - az) * dz) / (dx * dx + dz * dz), 0, 1)
		best = math.min(best, math.sqrt((px - ax - dx * t) ^ 2 + (pz - az - dz * t) ^ 2))
	end
	return best
end

-- Point de la route à l'abscisse curviligne s (studs depuis Mareval) et normale unitaire.
function Lib.roadLength(): number
	local total = 0
	local road = Lib.ROAD
	for i = 1, #road - 1 do
		total += math.sqrt((road[i + 1][1] - road[i][1]) ^ 2 + (road[i + 1][2] - road[i][2]) ^ 2)
	end
	return total
end
function Lib.roadAt(s: number): (Vector3, Vector3)
	local road = Lib.ROAD
	local acc = 0
	for i = 1, #road - 1 do
		local dx, dz = road[i + 1][1] - road[i][1], road[i + 1][2] - road[i][2]
		local len = math.sqrt(dx * dx + dz * dz)
		if s <= acc + len or i == #road - 1 then
			local t = math.clamp((s - acc) / len, 0, 1)
			return Vector3.new(road[i][1] + dx * t, 0, road[i][2] + dz * t), Vector3.new(-dz / len, 0, dx / len)
		end
		acc += len
	end
	return Vector3.zero, Vector3.xAxis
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
function Lib.obbOverlap(a: Obb, b: Obb, margin: number): boolean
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
		if a1 + margin < b0 or b1 + margin < a0 then
			return false
		end
	end
	return true
end
local function samples(o: Obb, step: number): { Vector2 }
	local nx = math.clamp(math.ceil(o.hx * 2 / step), 1, 8)
	local nz = math.clamp(math.ceil(o.hz * 2 / step), 1, 8)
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

-- Ouvre un lot : remplace le dossier World.<name>.
function Lib.begin(name: string, seed: number, reserved: { { number | string } }): Ctx
	local world = Workspace:FindFirstChild("World")
	assert(world, "Workspace.World absent")
	local old = world:FindFirstChild(name)
	if old then
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = name
	folder:SetAttribute("Seed", seed)
	folder.Parent = world
	return {
		folder = folder, rng = Random.new(seed), count = 0, triangles = 0, failures = {}, skipped = 0, lastWhy = "",
		reserved = reserved, frames = {}, buildings = {},
	}
end

local overlapParams = OverlapParams.new()
overlapParams.FilterType = Enum.RaycastFilterType.Exclude

local function reject(ctx: Ctx, m: Model, why: string): Model?
	ctx.lastWhy = why
	m:Destroy()
	return nil
end

-- Pose un modèle : (x, z) = centre d'emprise ; yawOrLook : angle (rad) ou point regardé par la face -Z.
function Lib.place(ctx: Ctx, name: string, x: number, z: number, yawOrLook: number | Vector3, o: Opts?): Model?
	local opt: Opts = o or {}
	local tpl = index()[name]
	if not tpl then
		table.insert(ctx.failures, name .. " : modèle absent")
		return nil
	end
	local m = tpl:Clone()
	m:ScaleTo((opt.scale or 1) * (1 + ctx.rng:NextNumber(-(opt.jitter or 0), opt.jitter or 0)))
	m:PivotTo(CFrame.new(m:GetPivot().Position))
	local bbCf, bbSize = m:GetBoundingBox()
	local localOffset = Vector3.new(bbCf.X, bbCf.Y - bbSize.Y / 2, bbCf.Z) - m:GetPivot().Position
	local yaw: number
	if typeof(yawOrLook) == "Vector3" then
		yaw = math.atan2(-(yawOrLook.X - x), -(yawOrLook.Z - z))
	else
		yaw = yawOrLook
	end
	local fp = opt.footprint
	local hx = if fp then fp else bbSize.X / 2
	local hz = if fp then fp else bbSize.Z / 2
	local ob: Obb = { x = x, z = z, hx = hx, hz = hz, yaw = yaw }

	if not opt.free then
		for _, r in ctx.reserved do
			local rx, rz, rr = r[1] :: number, r[2] :: number, r[3] :: number
			local dx, dz = rx - x, rz - z
			local c, s = math.cos(yaw), math.sin(yaw)
			local lx, lz = c * dx - s * dz, s * dx + c * dz
			local cx, cz = math.clamp(lx, -hx, hx), math.clamp(lz, -hz, hz)
			if (lx - cx) ^ 2 + (lz - cz) ^ 2 < rr * rr then
				return reject(ctx, m, "zone réservée : " .. (r[4] :: string))
			end
		end
		for _, t in Lib.TELEPORTS do
			if Lib.obbOverlap(ob, { x = t[1], z = t[2], hx = TELEPORT_HALF, hz = TELEPORT_HALF, yaw = 0 }, 0) then
				return reject(ctx, m, "carré de téléportation")
			end
		end
	end
	local roadClear = opt.roadClear or ROAD_CLEAR_DEFAULT
	local minG, maxG = math.huge, -math.huge
	local fixed = opt.fixedY
	for _, p in samples(ob, GROUND_STEP) do
		if roadClear > 0 and Lib.distToRoad(p.X, p.Y) < roadClear then
			return reject(ctx, m, "trop près de la route")
		end
		if fixed == nil then
			local g = Lib.ground(p.X, p.Y)
			if g == nil then
				return reject(ctx, m, "pas de sol")
			end
			minG, maxG = math.min(minG, g), math.max(maxG, g)
		end
	end
	local sink = opt.sink or SINK_DEFAULT
	local baseY = if fixed then fixed else maxG - sink
	local height = bbSize.Y
	if fixed == nil and (baseY - minG > (opt.maxSlope or FLOAT_TOLERANCE) or (maxG - baseY) / height > (opt.buryMax or BURY_MAX_DEFAULT)) then
		return reject(ctx, m, string.format("pente (écart de sol %.2f)", maxG - minG))
	end
	if opt.overlap ~= false then
		local filter: { Instance } = { Workspace.Terrain }
		for _, i in opt.ignore or {} do
			table.insert(filter, i)
		end
		overlapParams.FilterDescendantsInstances = filter
		local margin = opt.margin or OVERLAP_MARGIN_DEFAULT
		local boxH = math.max(height - 0.8, 0.5)
		local box = CFrame.new(x, baseY + 0.4 + boxH / 2, z) * CFrame.Angles(0, yaw, 0)
		local hits = Workspace:GetPartBoundsInBox(box, Vector3.new(hx * 2 + 2 * margin, boxH, hz * 2 + 2 * margin), overlapParams)
		if #hits > 0 then
			return reject(ctx, m, string.format("(%.0f, %.0f) chevauche %s", x, z, hits[1]:GetFullName()))
		end
	end
	if opt.building then
		for _, b in ctx.buildings do
			if Lib.obbOverlap(ob, b, 1.5) then
				return reject(ctx, m, "bâtiment voisin trop proche")
			end
		end
	end

	m:PivotTo(CFrame.new(x, baseY, z) * CFrame.Angles(0, yaw, 0) * CFrame.new(-localOffset))
	local solid = opt.solid ~= false
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			local role = d:GetAttribute("Role")
			d.Anchored = true
			d.CanTouch = false
			local collide = solid and role ~= "Glass" and role ~= "Glow" and role ~= "Foliage_A" and role ~= "Foliage_B"
			d.CanCollide = collide
			d.CanQuery = collide
			if collide then
				d.CollisionFidelity = Enum.CollisionFidelity.Box
			end
			d.CastShadow = d.Size.Magnitude >= SHADOW_MIN_SIZE
			if d:IsA("MeshPart") then
				d.RenderFidelity = Enum.RenderFidelity.Automatic
			end
		end
	end
	m:SetAttribute("DecorName", name)
	m:SetAttribute("DecorBaseY", baseY)
	m:SetAttribute("DecorCenter", Vector3.new(x, baseY, z))
	m:SetAttribute("DecorSize", bbSize)
	m:SetAttribute("DecorYaw", yaw)
	m:SetAttribute("Tris", Lib.TRIS[name] or 0)
	if opt.lot then
		m:SetAttribute("DecorLot", opt.lot)
	end
	if opt.building then
		m.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
		table.insert(ctx.buildings, ob)
	end
	m.Parent = ctx.folder
	ctx.frames[m] = { cf = CFrame.new(x, baseY, z) * CFrame.Angles(0, yaw, 0), size = bbSize }
	ctx.count += 1
	ctx.triangles += Lib.TRIS[name] or 0
	if ctx.count % BATCH == 0 then
		task.wait()
	end
	return m
end

-- Premier candidat valide ; optional = ignoré sans compter comme échec.
function Lib.placeFirst(ctx: Ctx, name: string, cands: { { number } }, look: number | Vector3?, o: Opts?, optional: boolean?): Model?
	local reasons: { string } = {}
	for _, c in cands do
		local target: number | Vector3 = if look ~= nil then look else (c[3] or 0)
		local m = Lib.place(ctx, name, c[1], c[2], target, o)
		if m then
			return m
		end
		table.insert(reasons, ctx.lastWhy)
	end
	if optional then
		ctx.skipped += 1
	else
		table.insert(ctx.failures, string.format("%s : aucun emplacement (%d essais) : %s", name, #cands, table.concat(reasons, " | ")))
	end
	return nil
end

function Lib.report(ctx: Ctx, title: string): string
	local lines = { string.format("%s : %d modèles, %d triangles (modèles complets), %d échecs, %d facultatifs ignorés", title, ctx.count, ctx.triangles, #ctx.failures, ctx.skipped) }
	for i = 1, math.min(#ctx.failures, 14) do
		table.insert(lines, "  ECHEC " .. ctx.failures[i])
	end
	return table.concat(lines, "\n")
end

-- Triangles visibles : cône horizontal (demi-angle halfAngleDeg), distance maxDist, modèles des dossiers donnés.
function Lib.visibleTris(origin: Vector3, headingDeg: number, halfAngleDeg: number, maxDist: number, roots: { Instance }): (number, number)
	local hx, hz = math.sin(math.rad(headingDeg)), -math.cos(math.rad(headingDeg))
	local cosLimit = math.cos(math.rad(halfAngleDeg))
	local tris, n = 0, 0
	local function visit(inst: Instance)
		for _, c in inst:GetChildren() do
			if c:IsA("Model") then
				local t = (c:GetAttribute("Tris") :: number?) or Lib.TRIS[c:GetAttribute("DecorName") :: string? or c.Name]
				if t then
					local pos = (c:GetAttribute("DecorCenter") :: Vector3?) or c:GetPivot().Position
					local dx, dz = pos.X - origin.X, pos.Z - origin.Z
					local d = math.sqrt(dx * dx + dz * dz)
					if d <= maxDist and (d < 1 or (dx * hx + dz * hz) / d >= cosLimit) then
						tris += t
						n += 1
					end
				else
					visit(c)
				end
			elseif c:IsA("Folder") then
				visit(c)
			end
		end
	end
	for _, r in roots do
		visit(r)
	end
	return tris, n
end

return Lib
]==]

local ServerStorage = game:GetService("ServerStorage")
local old = ServerStorage:FindFirstChild(MODULE_NAME)
if old then
	old:Destroy()
end
local mod = Instance.new("ModuleScript")
mod.Name = MODULE_NAME
mod.Source = SOURCE
mod.Parent = ServerStorage
return "installé : ServerStorage." .. MODULE_NAME .. " (" .. #SOURCE .. " octets)"
