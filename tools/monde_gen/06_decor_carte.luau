--!strict
-- 06_decor_carte.luau : quartier témoin « Place d'Anse-aux-Mouettes » habillé avec ReplicatedStorage.CarteVisuals.
-- À lancer en Edit (execute_luau) APRÈS 02_villes, 03_vegetation et tools/studio/installer_carte.luau.
-- Ne remplace QUE Workspace.World.DecorCarte (jamais 01_terrain ni 02_villes). Graine fixe : relancer redonne le même résultat.
-- Contrôle indépendant : tools/monde_gen/07_controle_decor.luau.
--
-- Composition (nord = -Z, mer = +Z) : le joueur apparaît au nord de la place (0, 250) face au sud ; l'axe de la
-- place mène du point d'arrivée à la fontaine (focale), fermée au fond par l'auberge. Bâtiments serrés autour de
-- la place, étals côté est, puis clôtures et jardins derrière les maisons existantes (densité décroissante).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local SEED = 60601 -- graine fixe
local DECOR_NAME = "DecorCarte"
local BATCH = 12 -- modèles posés entre deux task.wait()
local FOUNTAIN = Vector3.new(2, 0, 286) -- centre de la place, focale visible depuis l'apparition

-- Échelles : les modèles sont dessinés pour une porte de 13 studs ; le joueur mesure 5,5 studs.
local SCALE_BUILDING = 0.62 -- porte ~8 studs, étage ~7,4 studs (comme les maisons existantes)
local SCALE_STALL = 0.8 -- le vendeur doit tenir sous l'auvent
local SCALE_PROP = 0.62
local SCALE_FOUNTAIN = 0.85
local SCALE_JITTER = 0.05 -- variation aléatoire d'échelle, ± (évite les clones identiques)

-- Tolérances de pose (studs)
local FLOAT_TOLERANCE = 0.5 -- écart maximal entre la base du modèle et le point le plus bas du sol dessous
local SINK = 0.2 -- enfoncement de la base sous le point le plus haut du sol (cache la jonction)
local BURY_MAX = 0.2 -- part maximale de la hauteur enterrée (consigne : 20 %)
local GROUND_STEP = 2.5 -- pas d'échantillonnage du sol sous l'empreinte
local OVERLAP_MARGIN_BUILDING = 1.5 -- espace libre exigé entre deux bâtiments neufs
local OVERLAP_MARGIN_WORLD = 0.6 -- espace libre exigé autour d'un bâtiment par rapport au monde existant (toits débordants)
local OVERLAP_MARGIN_PROP = 0.3
local SHADOW_MIN_SIZE = 6 -- diagonale minimale d'une pièce qui projette une ombre (mobile)

-- Zones à garder libres
local ROAD_CLEAR_BUILDING = 9 -- demi-largeur de route (6,5 de pavé) + marge
local ROAD_CLEAR_PROP = 8
local TELEPORT_HALF = 8 -- 8 studs de côté, ciel ouvert, 12 de haut (consigne du pilote)
local TELEPORT_MARGIN = 2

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
-- Cercles réservés : { x, z, rayon, raison }. Façades à laisser accessibles pour l'agent « pnj ».
local RESERVED: { { number | string } } = {
	{ -2, 232, 12, "apparition" },
	{ -22, 272, 10, "facade forge (PNJ forgeron)" },
	{ 22, 274, 9, "facade atelier" },
	{ 28, 245, 11, "facade boutique (etal existant)" },
	{ -34, 213, 7, "maitre de guilde" },
}
-- Points d'arrivée de téléportation (LocalWorldData) : carré dégagé.
local TELEPORTS: { { number } } = { { 0, 250 }, { -620, 650 }, { 434, -720 } }

-- Triangles par modèle (manifestes art/export/carte ; brisants/couronne comptés dans les GLB).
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

type Spec = {
	domain: string,
	scale: number,
	kind: string, -- "batiment" | "prop"
	solid: boolean, -- collisions Box sur les pièces
	frontYaw: number, -- rotation (rad) pour que la façade regarde le long de -Z local
}
local function spec(
	domain: string,
	scale: number,
	kind: string,
	solid: boolean?,
	frontYaw: number?
): Spec
	return {
		domain = domain,
		scale = scale,
		kind = kind,
		solid = solid ~= false,
		frontYaw = frontYaw or 0,
	}
end
local SPECS: { [string]: Spec } = {
	sylvestres_maison = spec("archi_a", SCALE_BUILDING, "batiment"),
	sylvestres_grande_maison = spec("archi_a", SCALE_BUILDING, "batiment"),
	sylvestres_boutique = spec("archi_a", SCALE_BUILDING, "batiment"),
	brisants_maison = spec("archi_a", SCALE_BUILDING, "batiment"),
	couronne_chalet = spec("archi_a", SCALE_BUILDING, "batiment"),
	fontaine_statue = spec("mobilier", SCALE_FOUNTAIN, "prop"),
	puits_pierre = spec("mobilier", SCALE_PROP, "prop"),
	puits_couvert = spec("mobilier", SCALE_PROP, "prop"),
	lampadaire_fer = spec("mobilier", SCALE_PROP, "prop"),
	lanterne_pierre = spec("mobilier", SCALE_PROP, "prop"),
	tonneau = spec("mobilier", SCALE_PROP, "prop"),
	tonneaux_pile = spec("mobilier", SCALE_PROP, "prop"),
	caisse = spec("mobilier", SCALE_PROP, "prop"),
	caisses_pile = spec("mobilier", SCALE_PROP, "prop"),
	banc_pierre = spec("mobilier", 0.8, "prop"),
	banc_bois = spec("mobilier", 0.8, "prop"),
	etal_fruits = spec("mobilier", SCALE_STALL, "prop"),
	etal_tissus = spec("mobilier", SCALE_STALL, "prop"),
	etal_boulanger = spec("mobilier", SCALE_STALL, "prop"),
	etal_poisson = spec("mobilier", SCALE_STALL, "prop"),
	etal_herbes = spec("mobilier", SCALE_STALL, "prop"),
	charrette = spec("mobilier", SCALE_PROP, "prop"),
	charrette_foin = spec("mobilier", SCALE_PROP, "prop"),
	abreuvoir = spec("mobilier", SCALE_PROP, "prop"),
	jardiniere = spec("mobilier", SCALE_PROP, "prop"),
	arbre_pot = spec("mobilier", SCALE_PROP, "prop"),
	arbre_pot_topiaire = spec("mobilier", SCALE_PROP, "prop"),
	panneau_route = spec("mobilier", SCALE_PROP, "prop"),
	borne_milliaire = spec("mobilier", SCALE_PROP, "prop"),
	brasero = spec("mobilier", SCALE_PROP, "prop"),
	enseigne_auberge = spec("mobilier", SCALE_PROP, "prop"),
	enseigne_boulanger = spec("mobilier", SCALE_PROP, "prop"),
	enseigne_apothicaire = spec("mobilier", SCALE_PROP, "prop"),
	sylvestres_cloture = spec("archi_a", SCALE_PROP, "prop"),
	brisants_cloture = spec("archi_a", SCALE_PROP, "prop"),
	couronne_cloture = spec("archi_a", SCALE_PROP, "prop"),
}

local rng = Random.new(SEED)
local world = Workspace:FindFirstChild("World")
assert(world, "Workspace.World absent : lancer 02_villes d'abord")
local carte = ReplicatedStorage:FindFirstChild("CarteVisuals")
assert(carte, "ReplicatedStorage.CarteVisuals absent : lancer installer_carte.luau d'abord")

local old = world:FindFirstChild(DECOR_NAME)
if old then
	old:Destroy()
end
local folder = Instance.new("Folder")
folder.Name = DECOR_NAME
folder:SetAttribute("Seed", SEED)
folder.Parent = world

local terrainParams = RaycastParams.new()
terrainParams.FilterType = Enum.RaycastFilterType.Include
terrainParams.FilterDescendantsInstances = { Workspace.Terrain }
terrainParams.IgnoreWater = true

local function ground(x: number, z: number): number?
	local hit = Workspace:Raycast(Vector3.new(x, 600, z), Vector3.new(0, -800, 0), terrainParams)
	return if hit then hit.Position.Y else nil
end

-- Empreinte au sol (rectangle orienté dans le plan XZ).
type Obb = { x: number, z: number, hx: number, hz: number, yaw: number }

local function toLocal(o: Obb, px: number, pz: number): (number, number)
	local dx, dz = px - o.x, pz - o.z
	local c, s = math.cos(o.yaw), math.sin(o.yaw)
	-- CFrame.Angles(0, yaw, 0) : x' = c*x + s*z ; z' = -s*x + c*z. Inverse :
	return c * dx - s * dz, s * dx + c * dz
end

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

local function obbOverlap(a: Obb, b: Obb, margin: number): boolean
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

-- Points d'échantillonnage de l'empreinte (coins, bords, centre).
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

local placedLog: { { name: string, kind: string, x: number, z: number, yaw: number, w: number, d: number, h: number } } =
	{}
local failures: { string } = {}
local triangles = 0
local count = 0
local placedBuildings: { Obb } = {}
local frames: { [Model]: { cf: CFrame, size: Vector3 } } = {} -- repère (base-centre, façade en -Z) de chaque modèle posé

local overlapParams = OverlapParams.new()
overlapParams.FilterType = Enum.RaycastFilterType.Exclude
overlapParams.FilterDescendantsInstances = { Workspace.Terrain }

local lastWhy = "" -- raison du dernier rejet (diagnostic)
local function reject(m: Model, why: string): Model?
	lastWhy = why
	m:Destroy()
	return nil
end

-- Pose un modèle dont la base-centre est au sol en (x, z). `lookAt` : la façade regarde ce point.
local function place(
	name: string,
	x: number,
	z: number,
	yawOrLook: number | Vector3,
	ignore: { Instance }?
): Model?
	local sp = SPECS[name]
	local dom = carte:FindFirstChild(sp.domain)
	local tpl = dom and dom:FindFirstChild(name)
	if not tpl then
		table.insert(failures, name .. " : modèle absent")
		return nil
	end
	local m = (tpl :: Model):Clone()
	local scale = sp.scale * (1 + rng:NextNumber(-SCALE_JITTER, SCALE_JITTER))
	m:ScaleTo(scale)
	m:PivotTo(CFrame.new(m:GetPivot().Position)) -- retire toute rotation d'import
	local bbCf, bbSize = m:GetBoundingBox()
	local pivotCf = m:GetPivot()
	local localOffset = Vector3.new(bbCf.X, bbCf.Y - bbSize.Y / 2, bbCf.Z) - pivotCf.Position

	local yaw: number
	if typeof(yawOrLook) == "Vector3" then
		yaw = math.atan2(-(yawOrLook.X - x), -(yawOrLook.Z - z)) + sp.frontYaw
	else
		yaw = yawOrLook
	end
	local o: Obb = { x = x, z = z, hx = bbSize.X / 2, hz = bbSize.Z / 2, yaw = yaw }
	local isBuilding = sp.kind == "batiment"

	-- zones réservées
	for _, r in RESERVED do
		local rx, rz, rr = r[1] :: number, r[2] :: number, r[3] :: number
		local lx, lz = toLocal(o, rx, rz)
		local cx, cz = math.clamp(lx, -o.hx, o.hx), math.clamp(lz, -o.hz, o.hz)
		if (lx - cx) ^ 2 + (lz - cz) ^ 2 < rr * rr then
			return reject(m, "zone réservée : " .. (r[4] :: string))
		end
	end
	for _, t in TELEPORTS do
		local half = TELEPORT_HALF + TELEPORT_MARGIN
		local box: Obb = { x = t[1], z = t[2], hx = half, hz = half, yaw = 0 }
		if obbOverlap(o, box, 0) then
			return reject(m, "carré de téléportation")
		end
	end
	-- route et sol
	local roadClear = if isBuilding then ROAD_CLEAR_BUILDING else ROAD_CLEAR_PROP
	local minG, maxG = math.huge, -math.huge
	for _, p in samples(o, GROUND_STEP) do
		if distToRoad(p.X, p.Y) < roadClear then
			return reject(m, "trop près de la route")
		end
		local g = ground(p.X, p.Y)
		if g == nil then
			return reject(m, "pas de sol")
		end
		minG, maxG = math.min(minG, g), math.max(maxG, g)
	end
	local baseY = maxG - SINK
	local height = bbSize.Y
	if baseY - minG > FLOAT_TOLERANCE or (maxG - baseY) / height > BURY_MAX then
		return reject(m, string.format("pente (écart de sol %.2f)", maxG - minG))
	end
	-- chevauchements avec tout ce qui existe déjà (Terrain exclu)
	local filter: { Instance } = { Workspace.Terrain }
	for _, i in ignore or {} do
		table.insert(filter, i)
	end
	overlapParams.FilterDescendantsInstances = filter
	local margin = if isBuilding then OVERLAP_MARGIN_WORLD else OVERLAP_MARGIN_PROP
	local box = CFrame.new(x, baseY + 0.4 + height / 2, z) * CFrame.Angles(0, yaw, 0)
	local hits = Workspace:GetPartBoundsInBox(
		box,
		Vector3.new(bbSize.X + 2 * margin, height - 0.8, bbSize.Z + 2 * margin),
		overlapParams
	)
	if #hits > 0 then
		return reject(m, "chevauche " .. hits[1]:GetFullName())
	end
	if isBuilding then
		for _, b in placedBuildings do
			if obbOverlap(o, b, OVERLAP_MARGIN_BUILDING) then
				return reject(m, "bâtiment voisin trop proche")
			end
		end
	end

	m:PivotTo(CFrame.new(x, baseY, z) * CFrame.Angles(0, yaw, 0) * CFrame.new(-localOffset))
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			local role = d:GetAttribute("Role")
			d.Anchored = true
			d.CanTouch = false
			local collide = sp.solid and role ~= "Glass" and role ~= "Glow"
			d.CanCollide = collide
			if collide then
				d.CollisionFidelity = Enum.CollisionFidelity.Box
			end
			d.CastShadow = d.Size.Magnitude >= SHADOW_MIN_SIZE
			if d:IsA("MeshPart") then
				d.RenderFidelity = Enum.RenderFidelity.Automatic
			end
		end
	end
	m:SetAttribute("DecorKind", sp.kind)
	m:SetAttribute("DecorName", name)
	m:SetAttribute("DecorBaseY", baseY)
	m:SetAttribute("DecorCenter", Vector3.new(x, baseY, z)) -- base-centre ; lu par 07_controle_decor
	m:SetAttribute("DecorSize", bbSize) -- taille locale (X largeur, Y hauteur, Z profondeur)
	m:SetAttribute("DecorYaw", yaw)
	if isBuilding then
		m.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
		table.insert(placedBuildings, o)
	end
	m.Parent = folder
	frames[m] = { cf = CFrame.new(x, baseY, z) * CFrame.Angles(0, yaw, 0), size = bbSize }
	count += 1
	triangles += TRIS[name] or 0
	table.insert(placedLog, {
		name = name,
		kind = sp.kind,
		x = x,
		z = z,
		yaw = yaw,
		w = bbSize.X,
		d = bbSize.Z,
		h = height,
	})
	if count % BATCH == 0 then
		task.wait()
	end
	return m
end

-- Premier candidat valide.
local skippedOptional = 0 -- éléments facultatifs sans emplacement libre (ne comptent pas comme échec)
local function placeFirst(
	name: string,
	cands: { { number } },
	look: Vector3?,
	ignore: { Instance }?,
	optional: boolean?
): Model?
	for _, c in cands do
		local target: number | Vector3 = if look then look else (c[3] or 0)
		local m = place(name, c[1], c[2], target, ignore)
		if m then
			return m
		end
	end
	if optional then
		skippedOptional += 1
	else
		table.insert(
			failures,
			string.format(
				"%s : aucun emplacement libre (%d essais), dernier rejet : %s",
				name,
				#cands,
				lastWhy
			)
		)
	end
	return nil
end

local function polar(angleDeg: number, radius: number): (number, number)
	local a = math.rad(angleDeg)
	return FOUNTAIN.X + math.cos(a) * radius, FOUNTAIN.Z + math.sin(a) * radius
end

local function around(x: number, z: number, offsets: { { number } }): { { number } }
	local out = {}
	for _, o in offsets do
		table.insert(out, { x + o[1], z + o[2] })
	end
	return out
end
local NUDGES: { { number } } = {
	{ 0, 0 },
	{ 2, 0 },
	{ -2, 0 },
	{ 0, 2 },
	{ 0, -2 },
	{ 4, 0 },
	{ -4, 0 },
	{ 0, 4 },
	{ 0, -4 },
	{ 3, 3 },
	{ -3, 3 },
	{ 3, -3 },
	{ -3, -3 },
}

---------------------------------------------------------------------------------------------------
-- 1. Bâtiments : un front continu autour de la place (façades tournées vers la fontaine)
---------------------------------------------------------------------------------------------------
local focus = FOUNTAIN
local auberge = placeFirst(
	"brisants_maison",
	{ { 6.5, 309 }, { 6, 309 }, { 7, 309 }, { 6.5, 311 }, { 6.5, 307 }, { 5.5, 310 }, { 7.5, 310 } },
	focus
)
local boutique = placeFirst(
	"sylvestres_boutique",
	{ { -21, 290 }, { -21, 292 }, { -22, 288 }, { -20, 290 }, { -21, 294 }, { -19, 292 } },
	focus
)
local chalet = placeFirst("couronne_chalet", around(44, 304, NUDGES), focus)
local maisonNE = placeFirst("sylvestres_maison", around(47, 240, NUDGES), Vector3.new(10, 0, 242))
local grandeNO = placeFirst(
	"sylvestres_grande_maison",
	{ { -38, 233 }, { -38, 231 }, { -40, 233 }, { -40, 235 }, { -36, 232 }, { -42, 234 } },
	Vector3.new(0, 0, 250)
)

---------------------------------------------------------------------------------------------------
-- 2. Focale : fontaine, bancs et lampadaires en couronne
---------------------------------------------------------------------------------------------------
placeFirst("fontaine_statue", { { FOUNTAIN.X, FOUNTAIN.Z } }, nil)
for _, a in { 20, 160, 200, 340 } do
	local x, z = polar(a, 13.5)
	placeFirst("banc_pierre", around(x, z, { { 0, 0 }, { 1.5, 0 }, { -1.5, 0 } }), FOUNTAIN)
end
for _, a in { 45, 135, 225, 315 } do
	local x, z = polar(a, 17)
	placeFirst("lampadaire_fer", around(x, z, { { 0, 0 }, { 2, 2 }, { -2, 2 } }), nil)
end

---------------------------------------------------------------------------------------------------
-- 3. Marché (côté est) : étals tournés vers l'ouest
---------------------------------------------------------------------------------------------------
local market = {
	{ "etal_fruits", { { 43, 256 }, { 45, 258 }, { 41, 254 } } },
	{ "etal_tissus", { { 43, 268 }, { 47, 268 }, { 47, 272 }, { 45, 274 }, { 41, 266 } } },
	{ "etal_boulanger", { { 43, 280 }, { 45, 278 }, { 41, 282 } } },
	{ "etal_herbes", { { 28, 296 }, { 30, 298 }, { 26, 300 } } },
}
for _, s in market do
	placeFirst(s[1] :: string, s[2] :: { { number } }, Vector3.new(6, 0, 270))
end

---------------------------------------------------------------------------------------------------
-- 4. Détails de façade (relatifs au bâtiment) : enseigne, jardinières, tonneaux, abreuvoir
---------------------------------------------------------------------------------------------------
local function beside(b: Model?, name: string, along: number, out: number)
	local f = if b then frames[b] else nil
	if not f or not b then
		return
	end
	-- repère local du bâtiment : -Z = façade, +X = droite
	local p = f.cf * Vector3.new(along, 0, -(f.size.Z / 2 + out))
	local look = f.cf * Vector3.new(along, 0, -(f.size.Z / 2 + out + 10))
	placeFirst(name, { { p.X, p.Z } }, look, { b })
end
beside(auberge, "enseigne_auberge", 5.5, 1.2)
beside(auberge, "arbre_pot_topiaire", -8, 2.2)
beside(auberge, "jardiniere", -3, 1.4)
beside(auberge, "tonneaux_pile", -12, 3)
beside(boutique, "enseigne_apothicaire", 7, 1.2)
beside(boutique, "jardiniere", -4, 1.4)
beside(boutique, "caisses_pile", 9, 3)
beside(chalet, "jardiniere", -4, 1.4)
beside(chalet, "arbre_pot", 5, 2)
beside(maisonNE, "jardiniere", 4, 1.4)
beside(maisonNE, "tonneau", 8.5, 2)
beside(grandeNO, "jardiniere", 5, 1.4)
beside(grandeNO, "lanterne_pierre", -8, 2)

---------------------------------------------------------------------------------------------------
-- 5. Mobilier du carrefour d'entrée : panneau, borne, puits, brasero (hors route, hors apparition)
---------------------------------------------------------------------------------------------------
placeFirst("panneau_route", around(-14, 252, NUDGES), Vector3.new(0, 0, 250))
placeFirst("borne_milliaire", around(12, 250, NUDGES), Vector3.new(0, 0, 250))
placeFirst("puits_pierre", around(-30, 322, NUDGES), nil)
placeFirst("brasero", around(-10, 298, NUDGES), nil, nil, true)
placeFirst("charrette", around(36, 322, NUDGES), nil)

---------------------------------------------------------------------------------------------------
-- 6. (retiré au cycle 2) Les clôtures isolées flottaient dans l'herbe : les jardins clos sont posés par 08_retouches_villes.luau
---------------------------------------------------------------------------------------------------

---------------------------------------------------------------------------------------------------
-- 7. Sols : place pavée autour de la fontaine et calade qui la relie à l'entrée (posés en dernier : ne gênent pas les tests)
---------------------------------------------------------------------------------------------------
local PAVE_PLAZA_RADIUS = 18 -- studs
local PAVE_CENTER_RADIUS = 10.5
local PAVE_THICKNESS = 0.6 -- plus épais que l'écart du sol (0,2) : aucune arête ne flotte
local PAVE_LIFT = 0.08 -- la dalle dépasse le point le plus haut du sol
local PAVE_PATH_WIDTH = 7
local PAVE_PATH_FROM = Vector3.new(2, 0, 262) -- juste au sud du carré de téléportation (fin à z = 260)
local PAVE_COLOR = Color3.fromRGB(128, 118, 104) -- même teinte que la route (docs/direction_artistique.md)
local PAVE_CENTER_COLOR = Color3.fromRGB(150, 140, 124)

local function topAround(x: number, z: number, radius: number): number
	local top = -math.huge
	for dx = -radius, radius, GROUND_STEP * 2 do
		for dz = -radius, radius, GROUND_STEP * 2 do
			local g = ground(x + dx, z + dz)
			if g and dx * dx + dz * dz <= radius * radius then
				top = math.max(top, g)
			end
		end
	end
	return top
end
local function slab(name: string, cf: CFrame, size: Vector3, color: Color3, shape: Enum.PartType)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Shape = shape
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = Enum.Material.Cobblestone
	p.CastShadow = false
	p.CanTouch = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = folder
end
do
	local topPlaza = topAround(FOUNTAIN.X, FOUNTAIN.Z, PAVE_PLAZA_RADIUS) + PAVE_LIFT
	local axisY = CFrame.Angles(0, 0, math.pi / 2) -- un cylindre Roblox est couché le long de X
	slab(
		"PlacePavee",
		CFrame.new(FOUNTAIN.X, topPlaza - PAVE_THICKNESS / 2, FOUNTAIN.Z) * axisY,
		Vector3.new(PAVE_THICKNESS, PAVE_PLAZA_RADIUS * 2, PAVE_PLAZA_RADIUS * 2),
		PAVE_COLOR,
		Enum.PartType.Cylinder
	)
	slab(
		"PlaceCentre",
		CFrame.new(FOUNTAIN.X, topPlaza + 0.04 - PAVE_THICKNESS / 2, FOUNTAIN.Z) * axisY,
		Vector3.new(PAVE_THICKNESS, PAVE_CENTER_RADIUS * 2, PAVE_CENTER_RADIUS * 2),
		PAVE_CENTER_COLOR,
		Enum.PartType.Cylinder
	)
	local from = PAVE_PATH_FROM
	local to = Vector3.new(FOUNTAIN.X, 0, FOUNTAIN.Z - PAVE_PLAZA_RADIUS + 2)
	local length = (to - from).Magnitude
	local mid = (from + to) / 2
	local topPath = math.max(topAround(mid.X, mid.Z, length / 2), topPlaza - PAVE_LIFT) + PAVE_LIFT
	slab(
		"Calade",
		CFrame.lookAt(
			Vector3.new(mid.X, topPath - PAVE_THICKNESS / 2, mid.Z),
			Vector3.new(to.X, topPath - PAVE_THICKNESS / 2, to.Z)
		),
		Vector3.new(PAVE_PATH_WIDTH, PAVE_THICKNESS, length),
		PAVE_COLOR,
		Enum.PartType.Block
	)
end

local lines = {
	string.format(
		"DecorCarte : %d modèles, %d triangles (modèles complets), %d échecs de placement, %d facultatifs ignorés",
		count,
		triangles,
		#failures,
		skippedOptional
	),
}
for _, e in placedLog do
	if e.kind == "batiment" or e.name:find("^etal") or e.name == "fontaine_statue" then
		table.insert(
			lines,
			string.format(
				"  %s (%.0f, %.0f) yaw=%.0f taille %.0fx%.0fx%.0f",
				e.name,
				e.x,
				e.z,
				math.deg(e.yaw),
				e.w,
				e.h,
				e.d
			)
		)
	end
end
for _, f in failures do
	table.insert(lines, "  ECHEC " .. f)
end
return table.concat(lines, "\n")
