--!strict
-- Télégraphes de boss au sol : disques, anneaux, cônes et bandes qui annoncent une attaque avant qu'elle
-- frappe. Ce contrôleur ne fait que dessiner ce que le serveur envoie (remote BossTelegraph) : les zones
-- sont déjà en coordonnées du monde et le préavis est déjà ajusté. Les parts sont neutres, ancrées, sans
-- collision ni requête : elles ne gênent ni le combat ni le déplacement. Tout rendu est protégé par pcall,
-- un échec d'affichage ne doit jamais interrompre le jeu. Désactivé par défaut (ServerConfig.features).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local VfxRules = require(ReplicatedStorage:WaitForChild("Shared").logic.VfxRules)
local RemoteClient = require(script.Parent.RemoteClient)
local QualitySafe = require(script.Parent.QualitySafe)

local BossTelegraphController = {}

local FOLDER_NAME = "BossTelegraphs"
-- Épaisseur des zones : assez pour se voir au sol, sans flotter.
local THICKNESS = 0.25
-- Léger décalage au-dessus du sol, pour éviter le scintillement (z-fighting) avec le terrain.
local LIFT = 0.12
-- Une tranche par SLICE_STUDS de contour ou de longueur d'arc : assez fin pour un anneau lisible.
local SLICE_STUDS = 4
local MIN_SLICES = 6
local MAX_SLICES = 48
-- Plafond de parts pour un télégraphe, pour les appareils modestes. Au-delà, on ne dessine plus de tranches.
local MAX_PARTS = 90
-- Le détail est réduit à ce niveau minimal de qualité (QualitySafe renvoie 1 si le contrôleur manque).
local MIN_DENSITY = 0.25
-- Hauteur de départ du rayon qui cherche le sol, et sa longueur : couvre les reliefs du continent.
local RAY_START_HEIGHT = 600
local RAY_LENGTH = 1200
local FALLBACK_COLOR = Color3.fromRGB(230, 159, 0)
local FADE_MARGIN = 0.25
-- Contour sombre sous chaque pièce : il garde la zone lisible sur sable ou neige (où le jaune se perd)
-- et sur herbe (où le rouge ressemble au vert pour un daltonien). Dépassement en studs, de chaque côté.
local RIM = 0.45
local RIM_TRANSPARENCY = 0.3
-- Sous cette densité (appareil modeste), pas de contour : on garde le budget de pièces.
local RIM_MIN_DENSITY = 0.5
-- Sur un sol clair, le remplissage est un peu plus opaque.
local BRIGHT_GROUND_OPACITY_GAIN = 0.12
local DEFAULT_GROUND: { number } = { 92, 116, 62 } -- herbe de la direction artistique

-- Motif par niveau de danger : le motif porte l'information, la couleur ne suffit jamais.
-- solid : plein (Neon) ; striped : rayé, plus transparent ; dotted : pointillé, matériau scintillant.
local TRANSPARENCY = { solid = 0.35, striped = 0.6, dotted = 0.45 }
local MATERIAL = {
	solid = Enum.Material.Neon,
	striped = Enum.Material.Neon,
	dotted = Enum.Material.ForceField,
}

local started = false
local active: { Folder } = {}
-- Change à chaque phase : les zones encore en attente d'un boss ne s'affichent plus.
local epochs: { [string]: number } = {}

local function folderFor(): Folder?
	local existing = Workspace:FindFirstChild(FOLDER_NAME)
	if existing ~= nil and existing:IsA("Folder") then
		return existing
	end
	local folder = Instance.new("Folder")
	folder.Name = FOLDER_NAME
	folder.Parent = Workspace
	return folder
end

-- Hauteur et couleur du sol sous un point (x, z). Renvoie nil si le rayon ne touche rien : on dessine
-- alors à y = 0, avec la couleur d'herbe de la direction artistique.
local function groundAt(x: number, z: number, ignore: Instance): (number?, { number }?)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	-- Ni le boss ni un personnage : la zone se pose sur le sol, pas sur leur dos.
	local ignored: { Instance } = { ignore }
	for _, player in Players:GetPlayers() do
		if player.Character ~= nil then
			table.insert(ignored, player.Character)
		end
	end
	params.FilterDescendantsInstances = ignored
	params.RespectCanCollide = true
	local hit = Workspace:Raycast(
		Vector3.new(x, RAY_START_HEIGHT, z),
		Vector3.new(0, -RAY_LENGTH, 0),
		params
	)
	if hit == nil then
		return nil, nil
	end
	local color: Color3? = nil
	if hit.Instance:IsA("Terrain") then
		local ok, found = pcall(function()
			return Workspace.Terrain:GetMaterialColor(hit.Material)
		end)
		color = if ok then found else nil
	elseif hit.Instance:IsA("BasePart") then
		color = hit.Instance.Color
	end
	return hit.Position.Y, if color then { color.R * 255, color.G * 255, color.B * 255 } else nil
end

-- Part neutre au motif du niveau de danger. Renvoie nil si la création échoue (appareil ou API).
local function makePart(
	parent: Instance,
	color: Color3,
	pattern: string,
	shape: Enum.PartType,
	size: Vector3,
	cframe: CFrame,
	transparency: number
): Part?
	local ok, part = pcall(function()
		local created = Instance.new("Part")
		created.Anchored = true
		created.CanCollide = false
		created.CanQuery = false
		created.CanTouch = false
		created.CastShadow = false
		created.Shape = shape
		created.Material = MATERIAL[pattern] or Enum.Material.Neon
		created.Color = color
		created.Transparency = transparency
		created.Size = size
		created.CFrame = cframe
		created.Parent = parent
		return created
	end)
	if ok then
		return part
	end
	return nil
end

-- Nombre de tranches voulu pour un arc (ou un contour) de `studs` de long, réduit en bas niveau de qualité.
local function sliceCount(studs: number, density: number): number
	local wanted = math.ceil(studs / SLICE_STUDS)
	local scaled = math.floor(wanted * density)
	return math.clamp(math.max(MIN_SLICES, scaled), MIN_SLICES, MAX_SLICES)
end

-- Couleur du télégraphe, reprise du serveur ; repli sur l'orange si la donnée manque.
local function colorOf(zone: any): Color3
	local rgb = zone.color
	if
		type(rgb) == "table"
		and type(rgb[1]) == "number"
		and type(rgb[2]) == "number"
		and type(rgb[3]) == "number"
	then
		return Color3.fromRGB(rgb[1], rgb[2], rgb[3])
	end
	return FALLBACK_COLOR
end

-- Dessine une zone (cercle, anneau, cône ou ligne) en parts minces posées au sol.
local function drawZone(
	parent: Instance,
	zone: any,
	density: number,
	groundY: number,
	groundColor: { number }
)
	local shape = zone.shape
	local danger = colorOf(zone)
	local tone =
		VfxRules.telegraphTone({ danger.R * 255, danger.G * 255, danger.B * 255 }, groundColor)
	local color = Color3.fromRGB(tone.fill[1], tone.fill[2], tone.fill[3])
	local rimColor = Color3.fromRGB(tone.rim[1], tone.rim[2], tone.rim[3])
	local pattern = zone.pattern or "solid"
	local opacity = TRANSPARENCY[pattern] or TRANSPARENCY.solid
	if tone.fillTransparency < 0.6 then
		opacity = math.max(0.1, opacity - BRIGHT_GROUND_OPACITY_GAIN)
	end
	local withRim = density >= RIM_MIN_DENSITY
	local y = groundY + LIFT
	local budget = MAX_PARTS
	local function put(shapeKind: Enum.PartType, size: Vector3, cframe: CFrame)
		if budget <= 0 then
			return
		end
		budget -= 1
		if withRim then
			-- Cylindre : l'épaisseur est l'axe X, le diamètre les axes Y et Z.
			local grown = if shapeKind == Enum.PartType.Cylinder
				then Vector3.new(size.X, size.Y + 2 * RIM, size.Z + 2 * RIM)
				else Vector3.new(size.X + 2 * RIM, size.Y, size.Z + 2 * RIM)
			-- Le contour est toujours plein (Neon) : le motif du danger reste porté par le remplissage.
			makePart(
				parent,
				rimColor,
				"solid",
				shapeKind,
				grown,
				cframe - Vector3.new(0, 0.04, 0),
				RIM_TRANSPARENCY
			)
		end
		makePart(parent, color, pattern, shapeKind, size, cframe, opacity)
	end

	if shape.kind == "circle" then
		-- Un cylindre posé à plat : son axe X devient vertical grâce à la rotation de 90° autour de Z.
		local diameter = 2 * shape.radius
		put(
			Enum.PartType.Cylinder,
			Vector3.new(THICKNESS, diameter, diameter),
			CFrame.new(shape.x, y, shape.z) * CFrame.Angles(0, 0, math.rad(90))
		)
	elseif shape.kind == "ring" then
		local middle = (shape.inner + shape.outer) / 2
		local count = sliceCount(2 * math.pi * shape.outer, density)
		local width = 2 * math.pi * middle / count * 1.15
		for index = 0, count - 1 do
			local angle = 2 * math.pi * index / count
			local direction = Vector3.new(math.sin(angle), 0, math.cos(angle))
			local center = Vector3.new(shape.x, y, shape.z) + direction * middle
			put(
				Enum.PartType.Block,
				Vector3.new(width, THICKNESS, shape.outer - shape.inner),
				CFrame.lookAt(center, center + direction)
			)
		end
	elseif shape.kind == "cone" then
		local half = math.rad(shape.angle) / 2
		local count = sliceCount(math.rad(shape.angle) * shape.radius, density)
		local step = 2 * half / count
		-- Direction de référence du cône (normalisée), puis tranches réparties de part et d'autre.
		local length = math.sqrt(shape.dirX * shape.dirX + shape.dirZ * shape.dirZ)
		local baseX = shape.dirX / length
		local baseZ = shape.dirZ / length
		for index = 0, count - 1 do
			local offset = -half + (index + 0.5) * step
			local cosine = math.cos(offset)
			local sine = math.sin(offset)
			-- Rotation de la direction de base d'un angle `offset`, dans le plan (x, z).
			local direction =
				Vector3.new(baseX * cosine - baseZ * sine, 0, baseX * sine + baseZ * cosine)
			local origin = Vector3.new(shape.x, y, shape.z)
			local center = origin + direction * (shape.radius / 2)
			put(
				Enum.PartType.Block,
				Vector3.new(shape.radius * step * 1.1, THICKNESS, shape.radius),
				CFrame.lookAt(center, center + direction)
			)
		end
	elseif shape.kind == "line" then
		local length = math.sqrt(shape.dirX * shape.dirX + shape.dirZ * shape.dirZ)
		local direction = Vector3.new(shape.dirX / length, 0, shape.dirZ / length)
		local center = Vector3.new(shape.x, y, shape.z) + direction * (shape.length / 2)
		put(
			Enum.PartType.Block,
			Vector3.new(shape.width, THICKNESS, shape.length),
			CFrame.lookAt(center, center + direction)
		)
	end
end

-- Retire un télégraphe et l'oublie. Sans effet s'il a déjà disparu.
local function removeFolder(folder: Folder)
	for index, item in active do
		if item == folder then
			table.remove(active, index)
			break
		end
	end
	if folder.Parent ~= nil then
		folder:Destroy()
	end
end

-- Affiche une zone pendant son préavis, puis la retire. Le serveur donne l'instant de début de la zone.
local function showZone(bossId: string, zone: any, density: number)
	local container = folderFor()
	if container == nil then
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = "Zone"
	folder:SetAttribute("Boss", bossId)
	folder.Parent = container
	table.insert(active, folder)

	local groundY, groundColor = groundAt(zone.shape.x, zone.shape.z, container)
	drawZone(folder, zone, density, groundY or 0, groundColor or DEFAULT_GROUND)

	local remaining = zone.startedAt + zone.windup + FADE_MARGIN - Workspace:GetServerTimeNow()
	task.delay(math.max(0, remaining), function()
		pcall(removeFolder, folder)
	end)
end

-- Reçoit une annonce de compétence : une tâche par zone, qui démarre à l'instant de la zone.
local function onTelegraph(payload: any)
	if type(payload) ~= "table" or type(payload.zones) ~= "table" then
		return
	end
	local bossId = if type(payload.boss) == "string" then payload.boss else "?"
	local density = math.clamp(QualitySafe.densityScale(), MIN_DENSITY, 1)
	local now = Workspace:GetServerTimeNow()
	local epoch = epochs[bossId] or 0
	for _, zone in payload.zones do
		local ok, err = pcall(function()
			local startIn = math.max(0, zone.startedAt - now)
			task.delay(startIn, function()
				if (epochs[bossId] or 0) == epoch then
					pcall(showZone, bossId, zone, density)
				end
			end)
		end)
		if not ok then
			warn("[RobloxForge] télégraphe de boss ignoré : " .. tostring(err))
		end
	end
end

-- Changement de phase : le boss devient invulnérable et ses annonces précédentes ne sont plus valables.
local function onPhaseChanged(payload: any)
	if type(payload) ~= "table" or type(payload.boss) ~= "string" then
		return
	end
	epochs[payload.boss] = (epochs[payload.boss] or 0) + 1
	local stale = {}
	for _, folder in active do
		if folder:GetAttribute("Boss") == payload.boss then
			table.insert(stale, folder)
		end
	end
	for _, folder in stale do
		pcall(removeFolder, folder)
	end
end

-- Démarre l'écoute des remotes. Idempotent. Les remotes peuvent arriver après le démarrage du client :
-- l'écoute se fait donc dans une tâche séparée.
function BossTelegraphController.start()
	if started then
		return
	end
	started = true
	task.spawn(function()
		local ok, err = pcall(function()
			RemoteClient.listen("BossTelegraph", onTelegraph)
			RemoteClient.listen("BossPhaseChanged", onPhaseChanged)
		end)
		if not ok then
			warn("[RobloxForge] BossTelegraphController indisponible : " .. tostring(err))
		end
	end)
end

return BossTelegraphController
