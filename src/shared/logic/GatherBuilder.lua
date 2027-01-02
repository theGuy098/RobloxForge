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

-- Drapeau `petitsObjets3d` : les modèles importés prennent la place des Parts. Lu à chaque appel ; éteint, ou modèle
-- absent, rien ne change.
local function importes(): boolean
	if game == nil then
		return false
	end
	local config = require(script.Parent.Parent.data.ServerConfig)
	return (config.features :: any).petitsObjets3d == true
end

-- Gisements modelés (ServerStorage._MobilierPremium, posés par tools/studio/installer_premium_mobilier.luau en mode
-- « install »). Maillages bruts : les couleurs sont celles de cet installateur, redonnées ici.
local GISEMENTS: { [string]: string } =
	{ minerai = "gisement_minerai", arbre = "gisement_bois", herbe = "gisement_herbe" }
local VARIANTES = { "a", "b", "c" }
local TEINTES: { [string]: { any } } = {
	Stone = { Color3.fromRGB(106, 114, 132), Enum.Material.Slate, true },
	Stone2 = { Color3.fromRGB(160, 168, 184), Enum.Material.Slate, true },
	Ore = { Color3.fromRGB(160, 70, 48), Enum.Material.Metal },
	Ore2 = { Color3.fromRGB(214, 130, 88), Enum.Material.Metal },
	Wood = { Color3.fromRGB(126, 108, 90), Enum.Material.Wood, true },
	Wood2 = { Color3.fromRGB(176, 142, 100), Enum.Material.Wood, true },
	Trim = { Color3.fromRGB(86, 92, 106), Enum.Material.Metal },
	Cut = { Color3.fromRGB(238, 218, 172), Enum.Material.SmoothPlastic },
	Earth = { Color3.fromRGB(94, 104, 66), Enum.Material.Ground },
	Blade = { Color3.fromRGB(146, 184, 128), Enum.Material.SmoothPlastic },
	Blade2 = { Color3.fromRGB(206, 226, 164), Enum.Material.SmoothPlastic },
	Bud = { Color3.fromRGB(196, 120, 190), Enum.Material.SmoothPlastic },
}

-- Ajoute les maillages du gisement à `model` ; faux (rien ajouté) si le modèle n'est pas là.
local function poserGisement(model: Model, kind: string, seed: number): boolean
	local famille = GISEMENTS[kind]
	if famille == nil or not importes() then
		return false
	end
	local dossier = game:GetService("ServerStorage"):FindFirstChild("_MobilierPremium")
	local variante = VARIANTES[math.abs(math.floor(seed)) % #VARIANTES + 1]
	local source = if dossier then dossier:FindFirstChild(famille .. "_" .. variante) else nil
	if source == nil then
		return false
	end
	-- L'installateur note où tombe l'origine du modèle et si l'import l'a retourné.
	local origine = source:GetAttribute("OriginOffset")
	if typeof(origine) ~= "Vector3" then
		return false
	end
	local repere = CFrame.new(0, 0.1, 0)
		* CFrame.Angles(0, if source:GetAttribute("Flip") == 1 then math.pi else 0, 0)
		* CFrame.new(-origine)
	local poses = 0
	for _, item in source:GetChildren() do
		if item:IsA("BasePart") then
			local p = item:Clone()
			local teinte = TEINTES[p.Name]
			if teinte then
				p.Color, p.Material = teinte[1], teinte[2]
			end
			p.CFrame = repere * item.CFrame
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
			p.CastShadow = teinte ~= nil and teinte[3] == true
			p.Transparency = 0
			p.Parent = model
			poses += 1
		end
	end
	return poses > 0
end

local function build(kind: string, seed: number, tint: Color3): Model
	local model = Instance.new("Model")
	local rng = Random.new(seed)
	local root =
		part(model, Vector3.new(2, 0.2, 2), CFrame.new(0, 0.1, 0), tint, Enum.Material.Grass)
	root.Transparency = 1
	model.PrimaryPart = root
	if poserGisement(model, kind, seed) then
		return model
	end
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
	-- Vrai outil (ReplicatedStorage.ObjetsTenus), tenu par une prise invisible là où était le manche.
	local function vraiOutil(): Part?
		if not importes() then
			return nil
		end
		local x, y, z = Vector3.xAxis, Vector3.yAxis, Vector3.zAxis
		-- modèle, images de ses axes X, Y, Z dans le repère de l'ancien manche, recul de la prise (studs)
		local fiche = ({
			hache = { "hache", y, z, x, 0 },
			pioche = { "pioche", y, -x, z, 0 },
			faucille = { "faucille", -z, x, -y, 0 },
			canne = { "canne_a_peche", y, -z, -x, -1.6 },
		} :: { [string]: { any } })[tool]
		if fiche == nil then
			return nil
		end
		local dossier = game:GetService("ReplicatedStorage"):FindFirstChild("ObjetsTenus")
		local source = if dossier then dossier:FindFirstChild(fiche[1]) else nil
		if source == nil or not source:IsA("Model") then
			return nil
		end
		local copie = source:Clone()
		copie:PivotTo(CFrame.fromMatrix(Vector3.new(0, fiche[5], 0), fiche[2], fiche[3], fiche[4]))
		local prise = piece(Vector3.new(0.2, 0.2, 0.2), CFrame.new(), wood, Enum.Material.Wood)
		prise.Transparency = 1
		for _, maille in copie:GetDescendants() do
			if maille:IsA("BasePart") then
				maille.Anchored, maille.Massless = false, true
				maille.CanCollide, maille.CanQuery, maille.CanTouch = false, false, false
				maille.CastShadow = false
				maille.Parent = model
			end
		end
		copie:Destroy()
		return prise
	end
	local handle: Part
	local vrai = vraiOutil()
	if vrai ~= nil then
		handle = vrai
	elseif tool == "hache" then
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
