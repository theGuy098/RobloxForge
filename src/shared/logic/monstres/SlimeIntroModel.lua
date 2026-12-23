--!strict
-- Gélatin, le slime de la cinématique d'arrivée : modèle procédural doux et attachant.
--
-- build(position) renvoie la BasePart racine « IntroSlime » (le corps translucide) ; tous les détails
-- (yeux à pupilles et reflets, bouche, joues, noyau lumineux, bulles, coulures, pousse, flaque) sont des
-- Parts enfants ancrées, sans collision ni requête. Aucune soudure : chaque Part garde en attributs son
-- décalage et sa taille de repos par rapport au pied du slime, et pose() replace l'ensemble.
-- `position` est le centre historique de l'ancienne boule (le sol est 2,6 studs plus bas).
--
-- pose(root, scale, lift, fade) déforme TOUT le slime de façon cohérente :
--   * scale : étirement par axe (1,1,1 = repos), autour du pied (le slime reste posé au sol) ;
--   * lift  : hauteur du saut en studs ;
--   * fade  : 0 = visible, 1 = invisible (transparence de chaque Part et lumière du noyau).

local SlimeIntroModel = {}

-- Distance entre `position` (centre de l'ancienne boule) et le sol.
local GROUND_DROP = 2.6

-- Corps : ellipsoïde dont le centre est à BODY_Y au-dessus du pied, demi-axes A (X, Z) et B (Y).
local BODY_Y = 2.3
local A = 2.7
local B = 2.2

local BODY_COLOR = Color3.fromRGB(110, 210, 130)
local BODY_DEEP = Color3.fromRGB(78, 176, 112)
local MINT = Color3.fromRGB(170, 245, 200)
local CREAM = Color3.fromRGB(255, 250, 232)
local PUPIL = Color3.fromRGB(38, 46, 62)
local WHITE = Color3.fromRGB(255, 255, 255)
local MOUTH = Color3.fromRGB(96, 44, 60)
local TONGUE = Color3.fromRGB(255, 140, 160)
local CHEEK = Color3.fromRGB(255, 160, 180)
local LEAF = Color3.fromRGB(122, 196, 88)
local STEM = Color3.fromRGB(92, 150, 70)
local CORE = Color3.fromRGB(150, 245, 185)
local GLOW = Color3.fromRGB(140, 255, 190)

local ATTR_OFFSET = "SlimeOffset"
local ATTR_SIZE = "SlimeSize"
local ATTR_ALPHA = "SlimeAlpha"
local ATTR_PIVOT = "SlimePivot"
local ATTR_LIGHT = "SlimeLight"

type Shape = "ellipsoid" | "cylinder"

type Spec = {
	name: string,
	shape: Shape,
	cframe: CFrame, -- relatif au pied du slime
	size: Vector3,
	color: Color3,
	material: Enum.Material?,
	transparency: number?,
}

-- Point de la face avant (-Z) du corps, en coordonnées du centre du corps, et repère dont l'axe -Z
-- suit la normale : un détail plat (épaisseur en Z) s'y pose à plat. `push` l'éloigne de la surface.
local function onSurface(x: number, y: number, push: number): CFrame
	local inside = 1 - (x * x) / (A * A) - (y * y) / (B * B)
	local z = -A * math.sqrt(math.max(inside, 0.02))
	local normal = Vector3.new(x / (A * A), y / (B * B), z / (A * A)).Unit
	local point = Vector3.new(x, y + BODY_Y, z) + normal * push
	return CFrame.lookAt(point, point + normal)
end

local function at(x: number, y: number, z: number, rx: number?, ry: number?, rz: number?): CFrame
	return CFrame.new(x, y, z)
		* CFrame.Angles(math.rad(rx or 0), math.rad(ry or 0), math.rad(rz or 0))
end

local function specs(): { Spec }
	local list: { Spec } = {}
	local function add(spec: Spec)
		table.insert(list, spec)
	end

	-- Flaque et jupe : le slime s'étale un peu au sol.
	add({
		name = "Flaque",
		shape = "cylinder",
		cframe = at(0, 0.05, 0, 0, 0, 90),
		size = Vector3.new(0.08, 7.6, 7.6),
		color = BODY_DEEP,
		material = Enum.Material.SmoothPlastic,
		transparency = 0.55,
	})
	add({
		name = "Base",
		shape = "ellipsoid",
		cframe = at(0, 0.55, 0),
		size = Vector3.new(6.3, 1.3, 6.3),
		color = BODY_COLOR,
		material = Enum.Material.Glass,
		transparency = 0.42,
	})

	-- Noyau : gemme menthe lumineuse, visible à travers le corps.
	add({
		name = "Noyau",
		shape = "ellipsoid",
		cframe = at(0, BODY_Y - 1.05, 0.3),
		size = Vector3.new(0.7, 0.85, 0.7),
		color = CORE,
		material = Enum.Material.Neon,
	})
	add({
		name = "Halo",
		shape = "ellipsoid",
		cframe = at(0, BODY_Y - 1.05, 0.3),
		size = Vector3.new(1.6, 1.6, 1.6),
		color = GLOW,
		material = Enum.Material.Neon,
		transparency = 0.75,
	})

	-- Bulles en suspension.
	for _, bubble in
		{
			{ 0.95, 0.55, 0.9, 0.38 },
			{ -1.05, -0.55, 0.8, 0.28 },
			{ 0.45, 1.2, 0.2, 0.22 },
			{ -0.6, 0.9, 1.3, 0.18 },
		}
	do
		add({
			name = "Bulle",
			shape = "ellipsoid",
			cframe = at(bubble[1], BODY_Y + bubble[2], bubble[3]),
			size = Vector3.one * bubble[4],
			color = MINT,
			material = Enum.Material.Glass,
			transparency = 0.45,
		})
	end

	-- Yeux : blanc crème, pupille sombre un peu basse (regard tendre), deux reflets.
	for _, side in { -1, 1 } do
		add({
			name = "Oeil",
			shape = "ellipsoid",
			cframe = onSurface(side * 0.95, 0.45, -0.1),
			size = Vector3.new(1.05, 1.3, 0.45),
			color = CREAM,
			material = Enum.Material.SmoothPlastic,
		})
		add({
			name = "Pupille",
			shape = "ellipsoid",
			cframe = onSurface(side * 0.9, 0.33, 0.06),
			size = Vector3.new(0.64, 0.84, 0.3),
			color = PUPIL,
			material = Enum.Material.SmoothPlastic,
		})
		add({
			name = "Reflet",
			shape = "ellipsoid",
			cframe = onSurface(side * 0.9 - 0.15, 0.55, 0.2),
			size = Vector3.new(0.27, 0.27, 0.1),
			color = WHITE,
			material = Enum.Material.Neon,
		})
		add({
			name = "Reflet",
			shape = "ellipsoid",
			cframe = onSurface(side * 0.9 + 0.16, 0.12, 0.2),
			size = Vector3.new(0.13, 0.13, 0.08),
			color = WHITE,
			material = Enum.Material.Neon,
		})
		-- Joues roses.
		add({
			name = "Joue",
			shape = "ellipsoid",
			cframe = onSurface(side * 1.62, -0.15, 0.0),
			size = Vector3.new(0.72, 0.38, 0.12),
			color = CHEEK,
			material = Enum.Material.SmoothPlastic,
			transparency = 0.2,
		})
	end

	-- Bouche : sourire en deux traits relevés, bout de langue rose.
	for _, side in { -1, 1 } do
		add({
			name = "Sourire",
			shape = "ellipsoid",
			cframe = onSurface(side * 0.2, -0.5, 0) * CFrame.Angles(0, 0, math.rad(side * 22)),
			size = Vector3.new(0.5, 0.11, 0.1),
			color = MOUTH,
			material = Enum.Material.SmoothPlastic,
		})
	end
	add({
		name = "Langue",
		shape = "ellipsoid",
		cframe = onSurface(0, -0.64, 0),
		size = Vector3.new(0.26, 0.2, 0.08),
		color = TONGUE,
		material = Enum.Material.SmoothPlastic,
	})

	-- Reflet brillant sur le haut du corps.
	add({
		name = "Brillance",
		shape = "ellipsoid",
		cframe = onSurface(-1.15, 1.45, 0.02),
		size = Vector3.new(1.1, 0.5, 0.12),
		color = WHITE,
		material = Enum.Material.Neon,
		transparency = 0.5,
	})

	-- Pousse sur la tête : tige et deux feuilles.
	add({
		name = "Tige",
		shape = "cylinder",
		cframe = at(0.15, BODY_Y + B + 0.15, 0.1, 0, 0, 80),
		size = Vector3.new(0.7, 0.14, 0.14),
		color = STEM,
		material = Enum.Material.SmoothPlastic,
	})
	for _, side in { -1, 1 } do
		add({
			name = "Feuille",
			shape = "ellipsoid",
			cframe = at(0.15 + side * 0.42, BODY_Y + B + 0.5, 0.1, 0, side * 20, side * 28),
			size = Vector3.new(0.95, 0.1, 0.48),
			color = LEAF,
			material = Enum.Material.SmoothPlastic,
		})
	end

	-- Coulures sur les flancs et gouttelettes au sol.
	for _, drip in
		{
			{ 2.35, 1.2, -0.9, 0.55, 0.85 },
			{ -2.2, 1.0, -1.4, 0.48, 0.75 },
			{ 1.2, 0.7, -2.3, 0.42, 0.65 },
			{ -1.0, 1.5, 2.2, 0.5, 0.7 },
		}
	do
		add({
			name = "Coulure",
			shape = "ellipsoid",
			cframe = at(drip[1], drip[2], drip[3]),
			size = Vector3.new(drip[4], drip[5], drip[4]),
			color = BODY_COLOR,
			material = Enum.Material.Glass,
			transparency = 0.4,
		})
	end
	for _, drop in
		{
			{ 3.4, -1.6, 0.55 },
			{ -3.1, 1.9, 0.45 },
			{ -2.0, -3.3, 0.35 },
			{ 2.4, 2.9, 0.3 },
		}
	do
		add({
			name = "Goutte",
			shape = "ellipsoid",
			cframe = at(drop[1], 0.12, drop[2]),
			size = Vector3.new(drop[3], drop[3] * 0.5, drop[3]),
			color = BODY_COLOR,
			material = Enum.Material.Glass,
			transparency = 0.4,
		})
	end
	return list
end

local function setShape(part: Part, shape: Shape)
	if shape == "cylinder" then
		part.Shape = Enum.PartType.Cylinder
	elseif shape == "ellipsoid" then
		-- Une boule Roblox reste sphérique : le maillage Sphere suit la taille non uniforme du Part.
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = part
	end
end

local function newPart(name: string): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	return part
end

local function remember(part: BasePart, offset: CFrame, size: Vector3, transparency: number)
	part:SetAttribute(ATTR_OFFSET, offset)
	part:SetAttribute(ATTR_SIZE, size)
	part:SetAttribute(ATTR_ALPHA, transparency)
end

-- Construit Gélatin autour de `position` ; la racine n'a pas de parent (à l'appelant de le fixer).
function SlimeIntroModel.build(position: Vector3): Part
	local pivot = CFrame.new(position - Vector3.new(0, GROUND_DROP, 0))

	local root = newPart("IntroSlime")
	setShape(root, "ellipsoid")
	root.Color = BODY_COLOR
	root.Material = Enum.Material.Glass
	root.Transparency = 0.42
	root.CastShadow = true
	local bodyOffset = CFrame.new(0, BODY_Y, 0)
	local bodySize = Vector3.new(A * 2, B * 2, A * 2)
	root.Size = bodySize
	root.CFrame = pivot * bodyOffset
	root:SetAttribute(ATTR_PIVOT, pivot)
	remember(root, bodyOffset, bodySize, root.Transparency)

	for _, spec in specs() do
		local part = newPart(spec.name)
		setShape(part, spec.shape)
		part.Size = spec.size
		part.CFrame = pivot * spec.cframe
		part.Color = spec.color
		part.Material = spec.material or Enum.Material.SmoothPlastic
		part.Transparency = spec.transparency or 0
		remember(part, spec.cframe, spec.size, part.Transparency)
		if spec.name == "Noyau" then
			local light = Instance.new("PointLight")
			light.Color = GLOW
			light.Range = 9
			light.Brightness = 1.4
			light.Shadows = false
			light.Parent = part
			part:SetAttribute(ATTR_LIGHT, light.Brightness)
		end
		part.Parent = root
	end
	return root
end

-- Les Parts du slime : la racine puis tous ses descendants qui ont un état de repos mémorisé.
local function partsOf(root: BasePart): { BasePart }
	local list: { BasePart } = { root }
	for _, item in root:GetDescendants() do
		if item:IsA("BasePart") and item:GetAttribute(ATTR_OFFSET) ~= nil then
			table.insert(list, item)
		end
	end
	return list
end

-- Facteur d'étirement d'un axe local `axis` (vecteur unitaire monde) sous l'étirement monde `scale`.
local function stretch(axis: Vector3, scale: Vector3): number
	return (axis * scale).Magnitude
end

-- Déforme, soulève et estompe tout le slime de façon cohérente (voir l'en-tête).
function SlimeIntroModel.pose(root: BasePart, scale: Vector3, lift: number, fade: number)
	local pivotValue = root:GetAttribute(ATTR_PIVOT)
	if typeof(pivotValue) ~= "CFrame" then
		return
	end
	local pivot = pivotValue + Vector3.new(0, lift, 0)
	local visible = 1 - math.clamp(fade, 0, 1)
	for _, part in partsOf(root) do
		local offset = part:GetAttribute(ATTR_OFFSET)
		local size = part:GetAttribute(ATTR_SIZE)
		local alpha = part:GetAttribute(ATTR_ALPHA)
		if typeof(offset) ~= "CFrame" or typeof(size) ~= "Vector3" or type(alpha) ~= "number" then
			continue
		end
		local rotation = offset.Rotation
		part.CFrame = pivot * CFrame.new(offset.Position * scale) * rotation
		part.Size = Vector3.new(
			size.X * stretch(rotation.RightVector, scale),
			size.Y * stretch(rotation.UpVector, scale),
			size.Z * stretch(rotation.LookVector, scale)
		)
		part.Transparency = 1 - (1 - alpha) * visible
		local brightness = part:GetAttribute(ATTR_LIGHT)
		local light = part:FindFirstChildOfClass("PointLight")
		if light ~= nil and type(brightness) == "number" then
			light.Brightness = brightness * visible
		end
	end
end

-- Remet le slime au repos (taille, position, transparence).
function SlimeIntroModel.reset(root: BasePart)
	SlimeIntroModel.pose(root, Vector3.one, 0, 0)
end

return SlimeIntroModel
