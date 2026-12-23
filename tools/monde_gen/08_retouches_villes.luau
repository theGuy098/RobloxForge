--!strict
-- Lot 08 : retouches des villes existantes (cycle 2, défauts 1 à 4 du coordinateur).
--  1. dalle d'apparition intégrée (pavés, bordure, deux marches) sans toucher à SpawnLocation ;
--  2. puits et lanternes anciens remplacés par des modèles de CarteVisuals (Role = Glow conservé) ;
--  3. clôtures isolées retirées de DecorCarte, remplacées par de vrais jardins clos ;
--  4. toits et murs des anciennes maisons : palette variée, un voisin ne répète pas la couleur.
-- Prérequis : 00_lib_decor.luau installé, 06_decor_carte.luau lancé. Graine fixe 80801, relançable sans doublon.
-- Les anciennes pièces ne sont pas supprimées : elles sont masquées (attribut CarteMasque) ou recolorées (OrigColor).
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")
local Lib = require(ServerStorage:WaitForChild("_CarteLib")) :: any

local FOLDER = "RetouchesCarte"
local SEED = 80801
local SCALE_LAMP = 0.62 -- le lampadaire_fer mesure ~16 studs à l'échelle 1 ; l'ancienne lanterne 9
local SCALE_WELL = 0.7 -- puits à hauteur de joueur
local SCALE_FENCE = 0.62
local SCALE_PROP = 0.62
local SPAWN_RING_STEP = 14 -- rayon de la marche basse (studs)
local SPAWN_RING_PAD = 9.9 -- rayon de l'anneau haut, affleurant la dalle
local STEP_LOW = 0.35 -- hauteur de la marche basse au-dessus du sol (studs)
local PAVE_COLOR = Color3.fromRGB(128, 118, 104)
local PAVE_PAD_COLOR = Color3.fromRGB(158, 148, 130)
local CURB_COLOR = Color3.fromRGB(96, 92, 86)
local WELL_CENTER = Vector3.new(14, 0, 222)
local WELL_RADIUS = 9 -- rayon de recherche des pièces de l'ancien puits
local LAMP_LIGHT_COLOR = Color3.fromRGB(255, 180, 100)
local LAMP_LIGHT_RANGE = 18 -- studs, comme l'ancienne lanterne
local LAMP_LIGHT_BRIGHTNESS = 0.8
local GARDEN_COUNT = 4 -- jardins clos voulus
local GARDEN_DEPTH = 12 -- profondeur derrière la maison (studs)
local GARDEN_MARGIN = 2 -- débord latéral du jardin (studs)
local GARDEN_FLAT = 1.2 -- écart de sol toléré sur l'emprise du jardin
local FOUNTAIN_MIN_DIST = 40 -- pas de jardin près de la place
local GARDEN_GAP = 2.5 -- recul entre le socle et la clôture : les avant-toits dépassent du socle de 1,5 stud

local RESERVED: { { number | string } } = {}

local world = Workspace:WaitForChild("World")
local ctx = Lib.begin(FOLDER, SEED, RESERVED)
local rng = ctx.rng :: Random
local log: { string } = {}

-- 1. Dalle d'apparition -------------------------------------------------------
local pad = world:FindFirstChild("Spawn") :: BasePart?
if pad then
	if pad:GetAttribute("OrigMaterial") == nil then
		pad:SetAttribute("OrigMaterial", pad.Material.Name)
		pad:SetAttribute("OrigColor", pad.Color)
	end
	local g = Lib.ground(pad.Position.X, pad.Position.Z) :: number
	local padTop = pad.Position.Y + pad.Size.Y / 2
	pad.Material = Enum.Material.Cobblestone
	pad.Color = PAVE_PAD_COLOR
	local axisY = CFrame.Angles(0, 0, math.pi / 2)
	local function disc(name: string, radius: number, top: number, color: Color3)
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.Shape = Enum.PartType.Cylinder
		p.Size = Vector3.new(top - g + 1, radius * 2, radius * 2) -- plonge d'un stud sous le sol
		p.CFrame = CFrame.new(pad.Position.X, (top + g - 1) / 2, pad.Position.Z) * axisY
		p.Material = Enum.Material.Cobblestone
		p.Color = color
		p.CastShadow = false
		p.CanTouch = false
		p.TopSurface = Enum.SurfaceType.Smooth
		p.Parent = ctx.folder
	end
	disc("SpawnMarche", SPAWN_RING_STEP, g + STEP_LOW, PAVE_COLOR)
	disc("SpawnAnneau", SPAWN_RING_PAD, padTop - 0.04, PAVE_COLOR:Lerp(PAVE_PAD_COLOR, 0.5))
	-- bordure : quatre barres sombres affleurantes autour de la dalle
	local half = pad.Size.X / 2
	for _, side in { { 0, -1 }, { 0, 1 }, { -1, 0 }, { 1, 0 } } do
		local along = side[1] == 0
		local bar = Instance.new("Part")
		bar.Name = "SpawnBordure"
		bar.Anchored = true
		bar.Size = if along
			then Vector3.new(pad.Size.X + 2.4, 0.2, 1.2)
			else Vector3.new(1.2, 0.2, pad.Size.Z)
		bar.Position = Vector3.new(
			pad.Position.X + side[1] * (half + 0.6),
			padTop - 0.1,
			pad.Position.Z + side[2] * (half + 0.6)
		)
		bar.Material = Enum.Material.Slate
		bar.Color = CURB_COLOR
		bar.CastShadow = false
		bar.CanTouch = false
		bar.Parent = ctx.folder
	end
	-- trois lanternes de pierre sur l'anneau (est, sud-ouest, sud)
	for _, a in { 0, 225, 270 } do -- est, sud-ouest, sud : ni le carré de téléportation (0, 250), ni le greffier des Halles (-10, 234,5), ni les gardes
		local r = SPAWN_RING_PAD - 1.2
		local x, z =
			pad.Position.X + math.cos(math.rad(a)) * r, pad.Position.Z + math.sin(math.rad(a)) * r
		local m = Lib.place(ctx, "lanterne_pierre", x, z, rng:NextNumber(0, math.pi), {
			scale = SCALE_PROP,
			free = true,
			overlap = false,
			roadClear = 0,
			maxSlope = 2,
			sink = 0,
			lot = "retouches",
		})
		if m then
			m:PivotTo(
				m:GetPivot()
					+ Vector3.new(0, padTop - 0.04 - (m:GetAttribute("DecorBaseY") :: number), 0)
			)
		end
	end
	table.insert(
		log,
		string.format(
			"dalle d'apparition : anneau r%.1f + marche r%.0f, sol %.2f, dalle %.2f",
			SPAWN_RING_PAD,
			SPAWN_RING_STEP,
			g,
			padTop
		)
	)
else
	table.insert(log, "ECHEC : Spawn absent")
end

-- 2a. Puits -------------------------------------------------------------------
local anse = world:FindFirstChild("AnseAuxMouettes") :: Model
local hiddenWell: { Instance } = {}
for _, p in anse:GetChildren() do
	if
		p:IsA("BasePart")
		and (Vector3.new(p.Position.X, 0, p.Position.Z) - WELL_CENTER).Magnitude < WELL_RADIUS
	then
		if
			p.Material == Enum.Material.Cobblestone
			or p.Material == Enum.Material.Glass
			or p.Material == Enum.Material.Wood
			or p.Material == Enum.Material.RoofShingles
		then
			if p:GetAttribute("CarteMasque") == nil then
				p:SetAttribute("CarteMasque", true)
				p:SetAttribute("OrigTransparency", p.Transparency)
				p:SetAttribute("OrigCanCollide", p.CanCollide)
			end
			p.Transparency = 1
			p.CanCollide = false
			p.CanQuery = false
			table.insert(hiddenWell, p)
		end
	end
end
local ignoreWell: { Instance } = table.clone(hiddenWell)
for _, c in ctx.folder:GetChildren() do
	table.insert(ignoreWell, c) -- la marche de l'apparition touche le rayon du puits
end
local well = Lib.place(ctx, "puits_pierre", WELL_CENTER.X, WELL_CENTER.Z, math.rad(20), {
	scale = SCALE_WELL,
	free = true,
	roadClear = 0,
	ignore = ignoreWell,
	maxSlope = 1.5,
	lot = "retouches",
})
table.insert(
	log,
	string.format(
		"puits : %d anciennes pièces masquées, nouveau modèle %s",
		#hiddenWell,
		if well then "posé" else "ECHEC : " .. (ctx.lastWhy :: string)
	)
)

-- 2b. Lanternes ---------------------------------------------------------------
local lampCount = 0
for _, d in world:GetDescendants() do
	if d:IsA("Model") and d.Name == "Lanterne" then
		local pivot = d:GetPivot().Position
		local px, pz = pivot.X, pivot.Z
		for _, p in d:GetChildren() do
			if p:IsA("BasePart") then
				if p:GetAttribute("CarteMasque") == nil then
					p:SetAttribute("CarteMasque", true)
					p:SetAttribute("OrigTransparency", p.Transparency)
					p:SetAttribute("OrigCanCollide", p.CanCollide)
				end
				p.Transparency = 1
				p.CanCollide = false
				p.CanQuery = false
				for _, l in p:GetChildren() do
					if l:IsA("PointLight") then
						l.Enabled = false
					end
				end
			end
		end
		-- le pivot de l'ancien modèle est au milieu du mât : on cherche le pied (premier élément = le mât)
		local pole = d:FindFirstChildWhichIsA("BasePart")
		if pole then
			px, pz = pole.Position.X, pole.Position.Z
		end
		local lamp = Lib.place(ctx, "lampadaire_fer", px, pz, rng:NextNumber(0, math.pi * 2), {
			scale = SCALE_LAMP,
			free = true,
			overlap = false,
			roadClear = 0,
			maxSlope = 3,
			buryMax = 0.3,
			lot = "retouches",
		})
		if lamp then
			lamp.Name = "LanterneCarte"
			lamp:SetAttribute("Remplace", d:GetFullName())
			for _, p in lamp:GetDescendants() do
				if p:IsA("BasePart") and p:GetAttribute("Role") == "Glow" then
					local light = Instance.new("PointLight")
					light.Color = LAMP_LIGHT_COLOR
					light.Range = LAMP_LIGHT_RANGE
					light.Brightness = LAMP_LIGHT_BRIGHTNESS
					light.Shadows = false
					light.Parent = p
					break
				end
			end
			lampCount += 1
		end
	end
end
table.insert(
	log,
	string.format(
		"lanternes remplacées : %d (Role = Glow conservé, PointLight recréée)",
		lampCount
	)
)

-- 3. Clôtures isolées retirées, jardins clos ---------------------------------------
local removed = 0
local decor = world:FindFirstChild("DecorCarte")
if decor then
	for _, m in decor:GetChildren() do
		local n = m:GetAttribute("DecorName") :: string?
		if n and (n:find("_cloture$") or n == "charrette_foin") then
			m:Destroy()
			removed += 1
		end
	end
end
table.insert(log, string.format("clôtures/foin isolés retirés de DecorCarte : %d", removed))

local FOUNTAIN = Vector3.new(2, 0, 286)
local fenceName = { "sylvestres_cloture", "brisants_cloture", "couronne_cloture" }
local houses: { Model } = {}
for _, h in anse:GetChildren() do
	if h:IsA("Model") and h.Name == "Maison" then
		table.insert(houses, h)
	end
end
table.sort(houses, function(a: Model, b: Model)
	local pa, pb = a:GetPivot().Position, b:GetPivot().Position
	return (pa.X * 7 + pa.Z) < (pb.X * 7 + pb.Z)
end)
local gardens = 0
local overlapParams = OverlapParams.new()
overlapParams.FilterType = Enum.RaycastFilterType.Exclude
overlapParams.FilterDescendantsInstances = { Workspace.Terrain }
for _, h in houses do
	if gardens >= GARDEN_COUNT then
		break
	end
	local plinth = h:FindFirstChildWhichIsA("BasePart") :: BasePart
	local pos = plinth.Position
	if (Vector3.new(pos.X, 0, pos.Z) - FOUNTAIN).Magnitude > FOUNTAIN_MIN_DIST then
		local cf = CFrame.new(pos.X, 0, pos.Z) * (plinth.CFrame - plinth.CFrame.Position)
		local w, d = plinth.Size.X, plinth.Size.Z
		local gw, gd = w + 2 * GARDEN_MARGIN, GARDEN_DEPTH
		local centre = cf * Vector3.new(0, 0, d / 2 + gd / 2 + GARDEN_GAP)
		local gMin, gMax = math.huge, -math.huge
		for ix = -1, 1 do
			for iz = -1, 1 do
				local p = cf * Vector3.new(ix * gw / 2, 0, d / 2 + GARDEN_GAP + (iz + 1) * gd / 2)
				local gy = Lib.ground(p.X, p.Z)
				if gy then
					gMin, gMax = math.min(gMin, gy), math.max(gMax, gy)
				end
			end
		end
		local _, ry = cf:ToEulerAnglesYXZ()
		local boxCf = CFrame.new(centre.X, gMax + 2.5, centre.Z) * CFrame.Angles(0, ry, 0)
		local hits =
			Workspace:GetPartBoundsInBox(boxCf, Vector3.new(gw + 1, 3, gd + 1), overlapParams)
		local free = #hits == 0
			and gMax - gMin <= GARDEN_FLAT
			and Lib.distToRoad(centre.X, centre.Z) > gw / 2 + 4
		if free then
			local fname = fenceName[(gardens % #fenceName) + 1]
			local tpl = Lib.template(fname) :: Model
			local _, sz = tpl:GetBoundingBox()
			local step = sz.X * SCALE_FENCE
			local function row(a: Vector3, b: Vector3, gapAt: number?)
				local len = (b - a).Magnitude
				local n = math.floor(len / step)
				local yaw = math.atan2(-(b.Z - a.Z), b.X - a.X)
				for i = 0, n - 1 do
					if i ~= gapAt then
						local t = (i + 0.5) * step / len
						local p = a:Lerp(b, t)
						Lib.place(ctx, fname, p.X, p.Z, yaw, {
							scale = SCALE_FENCE,
							roadClear = 0,
							maxSlope = 1.5,
							margin = 0.1,
							lot = "retouches",
						})
					end
				end
			end
			local c1 = cf * Vector3.new(-gw / 2, 0, d / 2 + GARDEN_GAP)
			local c2 = cf * Vector3.new(gw / 2, 0, d / 2 + GARDEN_GAP)
			local c3 = cf * Vector3.new(gw / 2, 0, d / 2 + GARDEN_GAP + gd)
			local c4 = cf * Vector3.new(-gw / 2, 0, d / 2 + GARDEN_GAP + gd)
			row(c4, c3, nil)
			row(c1, c4, math.floor(gd / step / 2))
			row(c2, c3, nil)
			-- contenu : jardinières le long du mur de fond, un arbre en pot, un tonneau d'eau
			for k = -1, 1 do
				local p = cf * Vector3.new(k * (gw / 3.2), 0, d / 2 + GARDEN_GAP + gd - 2.2)
				Lib.place(
					ctx,
					"jardiniere",
					p.X,
					p.Z,
					ry,
					{ scale = SCALE_PROP, roadClear = 0, maxSlope = 1.5, lot = "retouches" }
				)
			end
			local pt = cf * Vector3.new(gw / 2 - 2.5, 0, d / 2 + GARDEN_GAP + gd / 2)
			Lib.place(
				ctx,
				"arbre_pot",
				pt.X,
				pt.Z,
				ry,
				{ scale = SCALE_PROP, roadClear = 0, maxSlope = 1.5, lot = "retouches" }
			)
			local pb = cf * Vector3.new(-gw / 2 + 2.5, 0, d / 2 + GARDEN_GAP + gd / 2)
			Lib.place(
				ctx,
				"tonneau",
				pb.X,
				pb.Z,
				ry,
				{ scale = SCALE_PROP, roadClear = 0, maxSlope = 1.5, lot = "retouches" }
			)
			gardens += 1
			table.insert(
				log,
				string.format(
					"jardin clos %d derrière (%.0f, %.0f), clôture %s",
					gardens,
					pos.X,
					pos.Z,
					fname
				)
			)
		end
	end
end
if gardens < GARDEN_COUNT then
	table.insert(
		log,
		string.format(
			"jardins clos : %d sur %d voulus (emprises occupées ou en pente)",
			gardens,
			GARDEN_COUNT
		)
	)
end

-- 4. Palette des anciennes maisons ----------------------------------------------
local ROOFS: { [string]: { Color3 } } = {
	AnseAuxMouettes = {
		Color3.fromRGB(150, 72, 50),
		Color3.fromRGB(112, 52, 42),
		Color3.fromRGB(84, 88, 96),
		Color3.fromRGB(116, 86, 58),
		Color3.fromRGB(150, 112, 64),
	},
	PortDeMareval = {
		Color3.fromRGB(66, 84, 98),
		Color3.fromRGB(72, 92, 88),
		Color3.fromRGB(96, 98, 100),
		Color3.fromRGB(156, 96, 70),
		Color3.fromRGB(84, 104, 96),
	},
	Brechemoulin = {
		Color3.fromRGB(150, 120, 66),
		Color3.fromRGB(104, 76, 52),
		Color3.fromRGB(118, 56, 44),
		Color3.fromRGB(74, 78, 84),
		Color3.fromRGB(96, 104, 66),
	},
}
local WALLS: { Color3 } = {
	Color3.fromRGB(222, 206, 176),
	Color3.fromRGB(222, 196, 150),
	Color3.fromRGB(196, 204, 188),
	Color3.fromRGB(190, 198, 204),
	Color3.fromRGB(224, 198, 182),
}
local ROOF_STEP = 2 -- pas dans la palette : 2 est premier avec 5, deux voisins consécutifs diffèrent
local WALL_STEP = 3
local TINT = 0.05 -- ± variation de clarté par maison
local recolored = 0
for townName, palette in ROOFS do
	local town = world:FindFirstChild(townName)
	if town then
		local list: { Model } = {}
		local c0 = Vector3.zero
		for _, h in town:GetChildren() do
			if
				h:IsA("Model")
				and (
					h.Name == "Maison"
					or h.Name == "MaisonDeGuilde"
					or h.Name == "Librairie"
					or h.Name == "GuildeDesEnclumes"
				)
			then
				table.insert(list, h)
				c0 += h:GetPivot().Position
			end
		end
		c0 /= math.max(#list, 1)
		table.sort(list, function(a: Model, b: Model)
			local pa, pb = a:GetPivot().Position - c0, b:GetPivot().Position - c0
			return math.atan2(pa.Z, pa.X) < math.atan2(pb.Z, pb.X)
		end)
		for i, h in list do
			local roof = palette[((i - 1) * ROOF_STEP) % #palette + 1]
			local wall = WALLS[((i - 1) * WALL_STEP + #palette) % #WALLS + 1]
			local k = 1 + rng:NextNumber(-TINT, TINT)
			for _, p in h:GetDescendants() do
				if p:IsA("BasePart") then
					if p.Material == Enum.Material.RoofShingles then
						if p:GetAttribute("OrigColor") == nil then
							p:SetAttribute("OrigColor", p.Color)
						end
						p.Color = Color3.new(
							math.clamp(roof.R * k, 0, 1),
							math.clamp(roof.G * k, 0, 1),
							math.clamp(roof.B * k, 0, 1)
						)
					elseif p.Material == Enum.Material.Plaster then
						if p:GetAttribute("OrigColor") == nil then
							p:SetAttribute("OrigColor", p.Color)
						end
						p.Color = Color3.new(
							math.clamp(wall.R * k, 0, 1),
							math.clamp(wall.G * k, 0, 1),
							math.clamp(wall.B * k, 0, 1)
						)
					end
				end
			end
			recolored += 1
		end
	end
end
table.insert(log, string.format("maisons recolorées : %d (toits et murs)", recolored))

return Lib.report(ctx, "RetouchesCarte") .. "\n" .. table.concat(log, "\n")
