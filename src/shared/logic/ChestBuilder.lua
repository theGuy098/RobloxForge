--!strict
-- Modèles de coffres en Parts, selon la rareté :
--   commun     : simple coffre de bois cerclé de fer ;
--   rare       : bois lustré, cerclage d'acier, pierres bleues ;
--   epique     : bois sombre, argent, pierres violettes, lueur douce ;
--   legendaire : coffre royal blanc, or et orange, couronne sur le couvercle, lumière et étincelles.
-- `build` renvoie un Model ancré : PrimaryPart "Base", sous-modèle "Lid" qui pivote à l'ouverture.

local ChestBuilder = {}

type Style = {
	wood: Color3,
	woodMaterial: Enum.Material,
	band: Color3,
	bandMaterial: Enum.Material,
	gem: Color3?,
	glow: Color3?,
	trim: Color3?,
	scale: number,
}

local STYLES: { [string]: Style } = {
	commun = {
		wood = Color3.fromRGB(124, 86, 52),
		woodMaterial = Enum.Material.Wood,
		band = Color3.fromRGB(70, 70, 76),
		bandMaterial = Enum.Material.Metal,
		scale = 1,
	},
	rare = {
		wood = Color3.fromRGB(96, 62, 40),
		woodMaterial = Enum.Material.WoodPlanks,
		band = Color3.fromRGB(150, 160, 178),
		bandMaterial = Enum.Material.Metal,
		gem = Color3.fromRGB(70, 140, 255),
		scale = 1.08,
	},
	epique = {
		wood = Color3.fromRGB(58, 38, 34),
		woodMaterial = Enum.Material.WoodPlanks,
		band = Color3.fromRGB(196, 200, 214),
		bandMaterial = Enum.Material.Metal,
		gem = Color3.fromRGB(168, 84, 240),
		glow = Color3.fromRGB(170, 100, 255),
		trim = Color3.fromRGB(120, 80, 170),
		scale = 1.16,
	},
	legendaire = {
		wood = Color3.fromRGB(244, 238, 222),
		woodMaterial = Enum.Material.Marble,
		band = Color3.fromRGB(232, 178, 56),
		bandMaterial = Enum.Material.Metal,
		gem = Color3.fromRGB(255, 150, 40),
		glow = Color3.fromRGB(255, 200, 90),
		trim = Color3.fromRGB(255, 120, 30),
		scale = 1.3,
	},
}

local function part(
	parent: Instance,
	name: string,
	size: Vector3,
	cframe: CFrame,
	color: Color3,
	material: Enum.Material,
	shape: Enum.PartType?
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cframe
	p.Color = color
	p.Material = material
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if shape then
		p.Shape = shape
	end
	p.Parent = parent
	return p
end

local function gem(parent: Instance, name: string, at: CFrame, size: number, color: Color3): Part
	local g =
		part(parent, name, Vector3.one * size, at, color, Enum.Material.Neon, Enum.PartType.Ball)
	g.CanCollide = false
	return g
end

-- Construit un coffre centré en (0, 0, 0) posé sur y = 0 ; face avant vers -Z.
function ChestBuilder.build(rarity: string): Model
	local style = STYLES[rarity] or STYLES.commun
	local k = style.scale
	local model = Instance.new("Model")
	model.Name = "Coffre_" .. rarity
	local W, D = 3.2 * k, 2.1 * k
	local baseH = 1.5 * k

	local base = part(
		model,
		"Base",
		Vector3.new(W, baseH, D),
		CFrame.new(0, baseH / 2, 0),
		style.wood,
		style.woodMaterial
	)
	model.PrimaryPart = base
	-- Pieds / plinthe.
	part(
		model,
		"Plinth",
		Vector3.new(W + 0.2 * k, 0.25 * k, D + 0.2 * k),
		CFrame.new(0, 0.125 * k, 0),
		style.band,
		style.bandMaterial
	)
	-- Cerclages verticaux et fermoir.
	for _, x in { -1, 1 } do
		part(
			model,
			"Band",
			Vector3.new(0.28 * k, baseH + 0.05, D + 0.08),
			CFrame.new(x * W * 0.34, baseH / 2, 0),
			style.band,
			style.bandMaterial
		)
	end
	part(
		model,
		"LockPlate",
		Vector3.new(0.6 * k, 0.8 * k, 0.12 * k),
		CFrame.new(0, baseH * 0.78, -D / 2 - 0.05),
		style.band,
		style.bandMaterial
	)

	-- Couvercle : demi-cylindre (axe X) dont la charnière est l'arête arrière haute de la base.
	local lid = Instance.new("Model")
	lid.Name = "Lid"
	local hinge = Vector3.new(0, baseH, D / 2)
	local lidRadius = D
	local arch = part(
		lid,
		"Arch",
		Vector3.new(W, lidRadius, lidRadius),
		CFrame.new(0, baseH, 0),
		style.wood,
		style.woodMaterial,
		Enum.PartType.Cylinder
	)
	arch.Size = Vector3.new(W, lidRadius, lidRadius)
	-- On masque la moitié basse du cylindre dans la base : ce qui dépasse au-dessus est l'arche.
	for _, x in { -1, 1 } do
		local ring = part(
			lid,
			"LidBand",
			Vector3.new(0.3 * k, lidRadius + 0.1, lidRadius + 0.1),
			CFrame.new(x * W * 0.34, baseH, 0),
			style.band,
			style.bandMaterial,
			Enum.PartType.Cylinder
		)
		ring.CanCollide = false
	end
	local latch = part(
		lid,
		"Latch",
		Vector3.new(0.5 * k, 0.5 * k, 0.16 * k),
		CFrame.new(0, baseH + 0.35 * k, -D / 2 - 0.02),
		style.band,
		style.bandMaterial
	)
	latch.CanCollide = false
	lid.Parent = model

	-- Pierres et ornements propres à la rareté.
	if style.gem then
		local gemColor = style.gem
		gem(model, "LockGem", CFrame.new(0, baseH * 0.78, -D / 2 - 0.14 * k), 0.34 * k, gemColor)
		for _, x in { -1, 1 } do
			for _, z in { -1, 1 } do
				gem(
					model,
					"CornerGem",
					CFrame.new(x * (W / 2 - 0.12), baseH - 0.1, z * (D / 2 - 0.12)),
					0.26 * k,
					gemColor
				)
			end
		end
	end
	if rarity == "epique" or rarity == "legendaire" then
		-- Liseré supérieur de la base.
		local trim = style.trim or style.band
		part(
			model,
			"Trim",
			Vector3.new(W + 0.12, 0.14 * k, D + 0.12),
			CFrame.new(0, baseH - 0.02, 0),
			trim,
			Enum.Material.Metal
		)
	end
	if rarity == "legendaire" then
		-- Couronne sur le couvercle : socle doré et pointes ornées de joyaux.
		local crownBase = part(
			lid,
			"CrownBase",
			Vector3.new(1.5 * k, 0.28 * k, 0.8 * k),
			CFrame.new(0, baseH + lidRadius / 2 + 0.05, 0),
			style.band,
			Enum.Material.Metal
		)
		crownBase.CanCollide = false
		for i = -2, 2 do
			local tall = if i % 2 == 0 then 0.6 else 0.38
			local spike = part(
				lid,
				"CrownSpike",
				Vector3.new(0.2 * k, tall * k, 0.2 * k),
				CFrame.new(i * 0.32 * k, baseH + lidRadius / 2 + 0.2 + tall * k / 2, 0),
				style.band,
				Enum.Material.Metal
			)
			spike.CanCollide = false
			local jewel = Instance.new("Part")
			jewel.Shape = Enum.PartType.Ball
			jewel.Size = Vector3.one * 0.2 * k
			jewel.Color = style.gem :: Color3
			jewel.Material = Enum.Material.Neon
			jewel.Anchored = true
			jewel.CanCollide = false
			jewel.CFrame = CFrame.new(i * 0.32 * k, baseH + lidRadius / 2 + 0.25 + tall * k, 0)
			jewel.Parent = lid
		end
		-- Piliers d'angle dorés.
		for _, x in { -1, 1 } do
			for _, z in { -1, 1 } do
				part(
					model,
					"Pillar",
					Vector3.new(0.3 * k, baseH, 0.3 * k),
					CFrame.new(x * (W / 2 - 0.05), baseH / 2, z * (D / 2 - 0.05)),
					style.band,
					Enum.Material.Metal
				)
			end
		end
	end
	if style.glow then
		local light = Instance.new("PointLight")
		light.Color = style.glow
		light.Range = if rarity == "legendaire" then 16 else 9
		light.Brightness = if rarity == "legendaire" then 2.2 else 1.2
		light.Parent = base
		local sparks = Instance.new("ParticleEmitter")
		sparks.Color = ColorSequence.new(style.glow)
		sparks.LightEmission = 1
		sparks.Size = NumberSequence.new(0.25, 0)
		sparks.Lifetime = NumberRange.new(1.2, 2.2)
		sparks.Rate = if rarity == "legendaire" then 14 else 6
		sparks.Speed = NumberRange.new(0.6, 1.6)
		sparks.EmissionDirection = Enum.NormalId.Top
		sparks.SpreadAngle = Vector2.new(40, 40)
		sparks.Parent = base
	end

	-- Mémorise le pivot du couvercle (charnière arrière) pour l'animation.
	model:SetAttribute("HingeY", baseH)
	model:SetAttribute("HingeZ", hinge.Z)
	return model
end

-- Ouvre ou ferme le couvercle (angle en degrés, 0 = fermé) autour de la charnière arrière.
function ChestBuilder.setLid(model: Model, degrees: number)
	local base = model.PrimaryPart
	local lid = model:FindFirstChild("Lid")
	if base == nil or lid == nil or not lid:IsA("Model") then
		return
	end
	local rest = lid:GetAttribute("Rest") :: CFrame?
	if rest == nil then
		rest = base.CFrame:ToObjectSpace(lid:GetPivot())
		lid:SetAttribute("Rest", rest)
	end
	local y = (model:GetAttribute("HingeY") :: number?) or 1.5
	local z = (model:GetAttribute("HingeZ") :: number?) or 1
	local pivot = CFrame.new(0, y, z)
	local offset = pivot * CFrame.Angles(math.rad(-degrees), 0, 0) * pivot:Inverse()
	lid:PivotTo(base.CFrame * offset * (rest :: CFrame))
end

return ChestBuilder
