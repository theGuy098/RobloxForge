--!strict
-- Modèles des points de récolte, en Parts (aucun import nécessaire) : filon, arbre, plantes, champignons, champ.
-- `seed` varie les formes ; `tint` colore le point selon la région.

local GatherBuilder = {}

local function part(
	model: Model,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	material: Enum.Material?,
	shape: Enum.PartType?
): Part
	local p = Instance.new("Part")
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.Plastic
	if shape then
		p.Shape = shape
	end
	p.Anchored = true
	p.CanCollide = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = model
	return p
end

local function build(kind: string, seed: number, tint: Color3): Model
	local model = Instance.new("Model")
	local rng = Random.new(seed)
	local root =
		part(model, Vector3.new(2, 0.2, 2), CFrame.new(0, 0.1, 0), tint, Enum.Material.Grass)
	root.Transparency = 1
	model.PrimaryPart = root
	local function at(x: number, y: number, z: number?, ry: number?): CFrame
		return CFrame.new(x, y, z or 0) * CFrame.Angles(0, ry or 0, 0)
	end
	if kind == "minerai" then
		local rock = Color3.fromRGB(150, 150, 160)
		for i = 1, 3 do
			local s = 2 + rng:NextNumber(0, 1.6)
			part(
				model,
				Vector3.new(s, s * 0.9, s),
				at((i - 2) * 1.5, s * 0.4, rng:NextNumber(-0.6, 0.6), rng:NextNumber(0, 3))
					* CFrame.Angles(rng:NextNumber(0, 0.5), 0, rng:NextNumber(0, 0.5)),
				rock:Lerp(tint, 0.15),
				Enum.Material.Slate
			)
		end
		for _i = 1, 5 do
			part(
				model,
				Vector3.new(0.5, 0.9, 0.5),
				at(
					rng:NextNumber(-2, 2),
					1 + rng:NextNumber(0, 1.4),
					rng:NextNumber(-1.4, -0.8),
					rng:NextNumber(0, 3)
				),
				tint:Lerp(Color3.new(1, 1, 1), 0.35),
				Enum.Material.Neon
			)
		end
	elseif kind == "arbre" then
		local height = 8 + rng:NextNumber(0, 5)
		part(
			model,
			Vector3.new(1.2, height, 1.2),
			at(0, height / 2),
			Color3.fromRGB(122, 86, 58),
			Enum.Material.Wood
		)
		for i = 1, 3 do
			local s = 6 - i * 1.1
			part(
				model,
				Vector3.new(s, 2.4, s),
				at(0, height - 1 + i * 1.8, 0, i),
				tint,
				Enum.Material.Plastic
			)
		end
	elseif kind == "herbe" then
		for i = 1, 9 do
			local h = 0.9 + rng:NextNumber(0, 1.2)
			part(
				model,
				Vector3.new(0.25, h, 0.25),
				at(rng:NextNumber(-1.6, 1.6), h / 2, rng:NextNumber(-1.6, 1.6))
					* CFrame.Angles(rng:NextNumber(-0.3, 0.3), 0, rng:NextNumber(-0.3, 0.3)),
				tint,
				Enum.Material.Grass
			)
			if i % 3 == 0 then
				part(
					model,
					Vector3.new(0.55, 0.55, 0.55),
					at(rng:NextNumber(-1.6, 1.6), h + 0.2, rng:NextNumber(-1.6, 1.6)),
					Color3.fromRGB(255, 200 + rng:NextInteger(0, 50), 120 + rng:NextInteger(0, 100)),
					Enum.Material.Plastic,
					Enum.PartType.Ball
				)
			end
		end
	elseif kind == "champignon" then
		for _i = 1, 5 do
			local h = 0.8 + rng:NextNumber(0, 0.9)
			local x, z = rng:NextNumber(-1.5, 1.5), rng:NextNumber(-1.5, 1.5)
			part(model, Vector3.new(0.35, h, 0.35), at(x, h / 2, z), Color3.fromRGB(240, 236, 220))
			part(
				model,
				Vector3.new(1.2, 0.5, 1.2),
				at(x, h + 0.1, z),
				tint,
				Enum.Material.Plastic,
				Enum.PartType.Ball
			)
		end
	elseif kind == "verger" then
		-- Pommier bas : tronc, couronne ronde, fruits rouges.
		part(
			model,
			Vector3.new(0.9, 3.2, 0.9),
			at(0, 1.6),
			Color3.fromRGB(110, 80, 56),
			Enum.Material.Wood
		)
		part(
			model,
			Vector3.new(6.2, 4.4, 6.2),
			at(0, 4.6),
			tint:Lerp(Color3.fromRGB(96, 150, 70), 0.6),
			Enum.Material.Grass,
			Enum.PartType.Ball
		)
		for _ = 1, 7 do
			part(
				model,
				Vector3.new(0.5, 0.5, 0.5),
				at(
					rng:NextNumber(-2.2, 2.2),
					3.6 + rng:NextNumber(0, 1.6),
					rng:NextNumber(-2.2, 2.2)
				),
				Color3.fromRGB(190, 52, 44),
				Enum.Material.Plastic,
				Enum.PartType.Ball
			)
		end
	elseif kind == "berge" then
		-- Roseaux : tiges hautes et fines, épis bruns.
		for _ = 1, 12 do
			local h = 2.2 + rng:NextNumber(0, 1.8)
			local x, z = rng:NextNumber(-1.4, 1.4), rng:NextNumber(-1.4, 1.4)
			part(
				model,
				Vector3.new(0.14, h, 0.14),
				at(x, h / 2, z),
				tint:Lerp(Color3.fromRGB(150, 160, 90), 0.5),
				Enum.Material.Grass
			)
			part(
				model,
				Vector3.new(0.3, 0.7, 0.3),
				at(x, h + 0.2, z),
				Color3.fromRGB(120, 86, 56),
				Enum.Material.Wood
			)
		end
	else -- champ cultivé : 4 rangs de cultures sur un carré de terre
		part(
			model,
			Vector3.new(11, 0.3, 11),
			at(0, 0.15, 0),
			Color3.fromRGB(110, 84, 58),
			Enum.Material.Ground
		)
		for row = -2, 1 do
			for i = -3, 3 do
				local h = 1.2 + rng:NextNumber(0, 0.5)
				part(
					model,
					Vector3.new(0.9, h, 0.9),
					at(i * 1.4, 0.3 + h / 2, (row + 0.5) * 2.2),
					tint,
					Enum.Material.Grass
				)
				part(
					model,
					Vector3.new(0.7, 0.7, 0.7),
					at(i * 1.4, 0.3 + h, (row + 0.5) * 2.2),
					Color3.fromRGB(250, 240, 200),
					Enum.Material.Plastic,
					Enum.PartType.Ball
				)
			end
		end
	end
	return model
end

GatherBuilder.build = build

-- Outil tenu pendant le geste (hache, pioche, faucille, panier, canne) : quelques Parts soudées à la main droite.
-- Retourne le modèle, non parenté ; le service le soude (WeldConstraint) à la main du joueur.
function GatherBuilder.buildTool(tool: string): Model
	local model = Instance.new("Model")
	model.Name = "OutilRecolte"
	local wood, metal = Color3.fromRGB(122, 86, 58), Color3.fromRGB(168, 170, 178)
	local function piece(
		size: Vector3,
		cf: CFrame,
		color: Color3,
		material: Enum.Material,
		shape: Enum.PartType?
	): Part
		local p = Instance.new("Part")
		p.Size = size
		p.CFrame = cf
		p.Color = color
		p.Material = material
		if shape then
			p.Shape = shape
		end
		p.Anchored = false
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Massless = true
		p.CastShadow = false
		p.Parent = model
		return p
	end
	local handle: Part
	if tool == "hache" then
		handle = piece(Vector3.new(0.25, 3, 0.25), CFrame.new(), wood, Enum.Material.Wood)
		piece(Vector3.new(0.2, 0.9, 0.9), CFrame.new(0, 1.3, 0.45), metal, Enum.Material.Metal)
	elseif tool == "pioche" then
		handle = piece(Vector3.new(0.25, 3, 0.25), CFrame.new(), wood, Enum.Material.Wood)
		piece(Vector3.new(0.2, 0.25, 2.2), CFrame.new(0, 1.4, 0), metal, Enum.Material.Metal)
	elseif tool == "faucille" then
		handle = piece(Vector3.new(0.22, 1, 0.22), CFrame.new(), wood, Enum.Material.Wood)
		piece(
			Vector3.new(0.12, 0.2, 1.4),
			CFrame.new(0, 0.6, 0.6) * CFrame.Angles(-0.5, 0, 0),
			metal,
			Enum.Material.Metal
		)
	elseif tool == "canne" then
		handle = piece(Vector3.new(0.18, 5.5, 0.18), CFrame.new(), wood, Enum.Material.Wood)
		piece(
			Vector3.new(0.3, 0.3, 0.3),
			CFrame.new(0, 0.6, 0.2),
			metal,
			Enum.Material.Metal,
			Enum.PartType.Ball
		)
	else -- panier
		handle = piece(
			Vector3.new(1.4, 0.9, 1.4),
			CFrame.new(),
			Color3.fromRGB(176, 138, 84),
			Enum.Material.Wood
		)
		piece(Vector3.new(1.2, 0.1, 0.1), CFrame.new(0, 0.7, 0), wood, Enum.Material.Wood)
	end
	model.PrimaryPart = handle
	for _, item in model:GetChildren() do
		if item:IsA("BasePart") and item ~= handle then
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = handle
			weld.Part1 = item
			weld.Parent = handle
		end
	end
	return model
end

return GatherBuilder
