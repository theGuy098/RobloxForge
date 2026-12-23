--!nocheck
-- Essai Studio (Edit seulement, sous verrou) : pose les rayons de soleil de LightShafts autour d'un bosquet,
-- comme le fait LightShaftsController, et place la caméra pour la capture. Relançable sans doublon.
-- Ce fichier est un module : le coller comme Source d'un ModuleScript « Pose » du dossier d'essai, puis
--   return require(workspace._Test_lumiere_feuillage.Pose)("aube", "lisiere")
-- (mode « aube » | « couchant », vue « lisiere » | « sousbois »). Le dossier est créé s'il manque.
-- L'heure de Lighting est changée : lancer essai_rayons_fin.luau avant de rendre le verrou.
local CENTRE = Vector3.new(113.6, 23.1, -206.9)
-- Cible de hauteur du soleil (degrés) : l'heure est cherchée pour s'en approcher.
local ELEVATION_CIBLE = 9

local function pose(MODE, VUE, EXPOSITION)
	local Lighting = game:GetService("Lighting")
	local Shared = game:GetService("ReplicatedStorage").Shared

	local folder = workspace:FindFirstChild("_Test_lumiere_feuillage")
	if folder:GetAttribute("HeureInitiale") == nil then
		folder:SetAttribute("HeureInitiale", Lighting.ClockTime)
	end
	local kept = { Pose = true, LightShaftsCopie = true, DataCopie = true }
	for _, child in folder:GetChildren() do
		if not kept[child.Name] then
			child:Destroy()
		end
	end

	-- Copies des modules : `require` garde l'ancien code en cache, on clone donc les deux.
	local dataCopy = folder:FindFirstChild("DataCopie")
	local copy = folder:FindFirstChild("LightShaftsCopie")
	if dataCopy == nil or copy == nil then
		local liveData = Shared.data:FindFirstChild("LightShaftsData")
		local live = Shared.logic:FindFirstChild("LightShafts")
		assert(
			live ~= nil and liveData ~= nil,
			"LightShafts absent de Studio : attendre la synchronisation"
		)
		dataCopy = liveData:Clone()
		dataCopy.Name = "DataCopie"
		dataCopy.Parent = folder
		copy = Instance.new("ModuleScript")
		copy.Name = "LightShaftsCopie"
		copy.Source = (
			string.gsub(
				live.Source,
				'require%("%.%./data/LightShaftsData"%)',
				"require(workspace._Test_lumiere_feuillage.DataCopie)"
			)
		)
		copy.Parent = folder
	end
	local Logic = require(copy)
	local Data = require(dataCopy)

	-- Heure : cherche la plus proche de la hauteur voulue, le matin (aube) ou le soir (couchant).
	local first, last = 4, 9
	if MODE == "couchant" then
		first, last = 15, 20
	end
	local bestHour, bestGap = first, math.huge
	local previous = Lighting.ClockTime
	for tenth = first * 10, last * 10 do
		Lighting.ClockTime = tenth / 10
		local sun = Lighting:GetSunDirection()
		local gap = math.abs(Logic.elevation({ x = sun.X, y = sun.Y, z = sun.Z }) - ELEVATION_CIBLE)
		if gap < bestGap then
			bestHour, bestGap = tenth / 10, gap
		end
	end
	Lighting.ClockTime = bestHour
	local sun = Lighting:GetSunDirection()
	local sunVec = { x = sun.X, y = sun.Y, z = sun.Z }
	local elevation = Logic.elevation(sunVec)
	local strength = Logic.sunStrength(elevation)
	local color = Logic.sunColor(elevation)
	local rayColor = Color3.fromRGB(color[1], color[2], color[3])

	-- Arbres : modèles « Arbre* » du monde, boîte englobante (comme le contrôleur).
	local trees = {}
	local count = 0
	for _, name in { "Vegetation", "DecorNature" } do
		for _, model in workspace.World[name]:GetChildren() do
			if model:IsA("Model") and string.sub(model.Name, 1, 5) == "Arbre" then
				local frame, size = model:GetBoundingBox()
				count += 1
				table.insert(trees, {
					key = "a" .. count,
					x = frame.Position.X,
					y = frame.Position.Y - size.Y / 2,
					z = frame.Position.Z,
					height = size.Y,
				})
			end
		end
	end
	local near = {}
	local limit = Data.SEARCH_RADIUS + Data.DENSITY_RADIUS
	for _, tree in trees do
		if (tree.x - CENTRE.X) ^ 2 + (tree.z - CENTRE.Z) ^ 2 <= limit * limit then
			table.insert(near, tree)
		end
	end
	local places = {}
	local World = require(Shared.logic.WorldPlaces)
	for _, place in World.cities(false) do
		table.insert(places, { id = place.id, x = place.x, z = place.z, radius = place.radius })
	end
	local candidates = Logic.candidates(near, places)
	local chosen = Logic.select(candidates, CENTRE.X, CENTRE.Z, Logic.tier("haut").shafts, nil)

	-- Caméra : de côté par rapport au soleil pour voir les rayons en diagonale. Sous-bois : au pied d'un
	-- rayon choisi, à 20 studs, dans la trouée.
	local sunFlat = Vector3.new(sun.X, 0, sun.Z).Unit
	local side = sunFlat:Cross(Vector3.yAxis)
	local camPos, lookAt
	local target = chosen[2] or chosen[1]
	if VUE == "lisiere" or target == nil then
		camPos = CENTRE + side * 62 + Vector3.new(0, 7, 0) - sunFlat * 6
		lookAt = CENTRE + Vector3.new(0, 11, 0)
	else
		local foot = Vector3.new(target.x, target.y, target.z)
		camPos = foot + side * 20 + Vector3.new(0, 4, 0) - sunFlat * 2
		lookAt = foot + Vector3.new(0, 7, 0) + sunFlat * 4
	end

	-- Éclairage d'essai facultatif (EXPOSITION = vrai), rendu par essai_rayons_fin.
	if EXPOSITION then
		for _, name in { "ExposureCompensation", "Brightness" } do
			if folder:GetAttribute("Avant" .. name) == nil then
				folder:SetAttribute("Avant" .. name, (Lighting :: any)[name])
			end
		end
		Lighting.ExposureCompensation = -0.6
		Lighting.Brightness = 1.6
	end

	local support = Instance.new("Part")
	support.Name = "Support"
	support.Anchored = true
	support.CanCollide = false
	support.CanQuery = false
	support.Transparency = 1
	support.Size = Vector3.one
	support.Position = Vector3.new(0, -5000, 0)
	support.Parent = folder

	local function curve(alpha)
		local t = 1 - alpha
		return NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.25, t),
			NumberSequenceKeypoint.new(0.75, t),
			NumberSequenceKeypoint.new(1, 1),
		})
	end

	-- Textures des rayons : mêmes règles que LightShaftsController.
	local textures = {}
	for _, id in { Data.TEXTURE_A, Data.TEXTURE_B } do
		if string.match(id, "^rbxassetid://%d+$") then
			table.insert(textures, id)
		end
	end

	local function beam(name, top, base, layer, alpha, texture)
		local b = Instance.new("Beam")
		b.Name = name
		b.Attachment0 = top
		b.Attachment1 = base
		b.FaceCamera = true
		b.LightEmission = 1
		b.LightInfluence = 0
		b.Segments = 8
		b.CurveSize0 = 0
		b.CurveSize1 = 0
		if texture then
			b.Texture = texture
			b.TextureMode = Enum.TextureMode.Stretch
			b.TextureLength = 1
			b.TextureSpeed = 0
		end
		b.Width0 = Data.WIDTH_TOP * layer.scale
		b.Width1 = Data.WIDTH_BASE * layer.scale
		b.Transparency = curve(alpha)
		b.Color = ColorSequence.new(rayColor)
		b.Parent = top
	end

	local cameraPoint = { x = camPos.X, y = camPos.Y, z = camPos.Z }
	local report = {}
	for index, choice in chosen do
		local base, top = Logic.geometry(choice, sunVec)
		local topAttachment = Instance.new("Attachment")
		topAttachment.Name = "Haut" .. index
		topAttachment.Parent = support
		topAttachment.WorldPosition = Vector3.new(top.x, top.y, top.z)
		local baseAttachment = Instance.new("Attachment")
		baseAttachment.Name = "Pied" .. index
		baseAttachment.Parent = support
		baseAttachment.WorldPosition = Vector3.new(base.x, base.y, base.z)
		local fade = Logic.distanceFade(
			Logic.distanceToSegment(cameraPoint, base, top),
			math.sqrt((choice.x - CENTRE.X) ^ 2 + (choice.z - CENTRE.Z) ^ 2)
		)
		local breath = Logic.breath(0, choice.seed, false)
		local core = 0
		local texture = if #textures > 0 then textures[choice.seed % #textures + 1] else nil
		for layerIndex, layer in Logic.layers(#textures > 0) do
			local alpha = Logic.alpha(strength, breath, fade, layer)
			if layerIndex == 1 then
				core = alpha
			end
			if alpha >= 0.004 then
				beam("Couche" .. layerIndex, topAttachment, baseAttachment, layer, alpha, texture)
			end
		end
		table.insert(report, ("#%d fade %.2f core %.3f"):format(index, fade, core))
	end

	return string.format(
		"%s/%s heure %.1f (avant %.2f) hauteur soleil %.1f force %.2f | arbres %d proches %d trouees %d posees %d\ncamera (%.1f, %.1f, %.1f) vers (%.1f, %.1f, %.1f)\n%s",
		MODE,
		VUE,
		bestHour,
		previous,
		elevation,
		strength,
		#trees,
		#near,
		#candidates,
		#chosen,
		camPos.X,
		camPos.Y,
		camPos.Z,
		lookAt.X,
		lookAt.Y,
		lookAt.Z,
		table.concat(report, "; ")
	)
end

return pose
