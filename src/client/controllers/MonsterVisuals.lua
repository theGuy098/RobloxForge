--!strict
-- Visuels des monstres du bestiaire : le modèle importé suit le Part serveur et joue ses poses.
-- Le Part reste la référence (position, hitbox, dégâts, étiquette) ; ici on ne fait que l'habiller.
-- L'état vient des attributs posés par MonsterService (lus par monstres/Lecteur), la pose du
-- module de morphotype (shared/logic/monstres/Poses) et ModelAnimator l'applique aux pièces.
-- Un seul RenderStepped pour tous les monstres, local à chaque client.
-- Budget (data/monstres/performance) : image par image tout près, à cadence réduite plus loin,
-- repos au-delà, et rien du tout hors de la vue.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Bestiary = require(Shared.data.Bestiary)
local WildlifeData = require(Shared.data.WildlifeData)
local Catalogue = require(Shared.data.monstres.catalogue)
local Performance = require(Shared.data.monstres.performance)
local Types = require(Shared.data.monstres.types)
local Styles = require(Shared.logic.monstres.Styles)
local Lecteur = require(script.Parent.monstres.Lecteur)
local MonsterBuilder = require(script.Parent.monstres.MonsterBuilder)
local ModelAnimator = require(script.Parent.ModelAnimator)
-- Dossier des modèles importés (peut manquer tant que rien n'est importé dans Studio).
local Templates: Instance = ReplicatedStorage:FindFirstChild("MonsterVisuals")
	or Instance.new("Folder")

-- Espèces du bestiaire par identifiant (pour construire un modèle en Parts à défaut d'import).
local Species: { [string]: MonsterBuilder.Spec } = {}
for _, zone in Bestiary.zones do
	for _, list in { zone.species :: any, zone.bosses :: any } do
		for _, entry in list do
			Species[entry.id] = entry :: any
		end
	end
end
for _, entry in WildlifeData.species do
	Species[entry.id] = entry :: any
end

local MonsterVisuals = {}

type Visuel = {
	model: Model,
	rig: ModelAnimator.Rig,
	lecteur: Lecteur.Lecteur,
	highlight: Highlight,
	color: Color3,
	flashing: boolean,
	shown: boolean,
	mortDepuis: number?, -- instant où le Part est devenu transparent
	derniere: number, -- dernière mise à jour de la pose
	prochaine: number, -- pas de mise à jour avant cet instant
	position: Vector3, -- position du Part à la dernière mise à jour
	cap: number, -- orientation affichée (radians autour de Y)
	vitesse: number, -- vitesse lissée, studs par seconde
	repos: boolean, -- le modèle est déjà en pose de repos (loin)
}

-- Temps sur lequel la vitesse mesurée est lissée : le serveur déplace le Part par à-coups.
local LISSAGE_VITESSE = 0.15
-- Un monstre plus loin derrière la caméra que cette fraction de sa hauteur n'est pas dessiné.
local MARGE_HORS_ECRAN = 3
local PAUSE_MAX = 0.1 -- plus long, l'image est une reprise : on ne rattrape pas
local REPOS: Types.Pose = {}

local visuals: { [BasePart]: Visuel } = {}
local skipped: { [BasePart]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local container: Folder? = nil
local connection: RBXScriptConnection? = nil
local lastScan = 0
local WHITE = Color3.new(1, 1, 1)
local random = Random.new()

-- Pose le modèle au sol du Part, centré sur lui (translation seulement).
local function place(model: Model, anchor: BasePart)
	local box, size = model:GetBoundingBox()
	local target = anchor.Position + Vector3.new(0, -anchor.Size.Y / 2 + size.Y / 2, 0)
	model:PivotTo(model:GetPivot() + (target - box.Position))
end

-- Orientation (radians autour de Y) d'un CFrame dont l'avant est -Z.
local function capDe(cf: CFrame): number
	local look = cf.LookVector
	return math.atan2(-look.X, -look.Z)
end

local function ecartAngle(a: number, b: number): number
	return (b - a + math.pi) % (2 * math.pi) - math.pi
end

-- Point au sol sous le Part, tourné vers l'avant du monstre.
local function sol(anchor: BasePart, cap: number): CFrame
	local p = anchor.Position
	return CFrame.new(p.X, p.Y - anchor.Size.Y / 2, p.Z) * CFrame.Angles(0, cap, 0)
end

-- Couleurs franches et claires (jamais noires), matière mate sans reflet ; les boss tirent vers le rouge.
local ANGRY = Color3.fromRGB(230, 70, 50)
local function restyle(model: Model, angry: boolean)
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") then
			local h, s, v = item.Color:ToHSV()
			if s > 0.12 or v < 0.5 then
				s = math.max(s, 0.45)
			end
			v = math.max(v, 0.74)
			local color = Color3.fromHSV(h, math.min(s, 1), math.min(v, 1))
			if angry then
				color = color:Lerp(ANGRY, 0.2)
			end
			item.Color = color
			item.Material = Enum.Material.Plastic
			item.Reflectance = 0
		end
	end
end

local function create(anchor: BasePart)
	local species = anchor:GetAttribute("Species")
	-- Boss : variante agrandie d'une espèce normale (même modèle, plus grand, teinte plus chaude).
	local variant = anchor:GetAttribute("VariantOf")
	local scale = anchor:GetAttribute("VariantScale")
	local source = if type(variant) == "string"
			and (Templates:FindFirstChild(variant) or Species[variant])
		then variant
		else species
	local template = if type(source) == "string" then Templates:FindFirstChild(source) else nil
	if container == nil or type(source) ~= "string" then
		skipped[anchor] = true
		return
	end
	local model: Model? = nil
	if template ~= nil and template:IsA("Model") then
		model = template:Clone()
	else
		-- Pas de modèle importé : on le construit en Parts d'après le bestiaire (style des vidéos de référence).
		local entry = Species[source]
		model = if entry then MonsterBuilder.build(entry) else nil
	end
	if model == nil then
		skipped[anchor] = true
		return
	end
	restyle(model, source ~= species)
	if source ~= species and type(scale) == "number" then
		model:ScaleTo(model:GetScale() * math.clamp(scale, 1.2, 3))
	end
	place(model, anchor)
	local rig = ModelAnimator.new(model)
	local def = Catalogue[source :: string]
	local style = Styles.pour(species :: string, source :: string)
	local animParams = if def then table.clone(def.animParams) else nil
	if animParams and style then
		animParams.style = Styles.geste(style, def.m1.membre)
		animParams.allure = style.allure
	elseif animParams then
		animParams.style = Styles.geste(nil, def.m1.membre)
	end
	local lecteur = Lecteur.nouveau(
		if def then def.morphotype else "Generique",
		animParams,
		rig.hauteur,
		random:NextNumber()
	)
	-- Coup reçu : le serveur passe le Part en blanc (0,08 s), invisible ici ; on le reporte sur le modèle.
	local highlight = Instance.new("Highlight")
	highlight.FillColor = WHITE
	highlight.FillTransparency = 0.3
	highlight.OutlineTransparency = 1
	highlight.Enabled = false
	highlight.Adornee = model
	highlight.Parent = model
	model.Parent = container
	-- Le Part est caché pour ce joueur seulement ; son étiquette (BillboardGui) reste visible.
	anchor.LocalTransparencyModifier = 1
	for _, child in anchor:GetChildren() do
		if child:IsA("BasePart") then
			child.LocalTransparencyModifier = 1
		end
	end
	local now = os.clock()
	visuals[anchor] = {
		model = model,
		rig = rig,
		lecteur = lecteur,
		highlight = highlight,
		color = anchor.Color,
		flashing = false,
		shown = true,
		mortDepuis = nil,
		derniere = now,
		prochaine = 0,
		position = anchor.Position,
		cap = capDe(anchor.CFrame),
		vitesse = 0,
		repos = false,
	}
end

local function scan()
	local greybox = Workspace:FindFirstChild("Greybox")
	if greybox == nil then
		return
	end
	for _, item in greybox:GetChildren() do
		if item:IsA("BasePart") and visuals[item] == nil and not skipped[item] then
			if item:GetAttribute("Species") ~= nil then
				create(item)
			end
		end
	end
end

local function retirer(anchor: BasePart, v: Visuel)
	v.model:Destroy()
	visuals[anchor] = nil
end

-- Mort : le Part est transparent côté serveur. Le modèle s'effondre, reste au sol un moment,
-- puis disparaît ; si le Part revient (réapparition), le modèle revient avec lui.
-- Renvoie false quand il n'y a plus rien à animer.
local function vivant(anchor: BasePart, v: Visuel, now: number): boolean
	if anchor.Transparency < 0.5 then
		if not v.shown then
			v.model.Parent = container
			v.shown = true
			v.repos = false
			Lecteur.reinitialiser(v.lecteur)
		end
		v.mortDepuis = nil
		return true
	end
	if not v.shown then
		return false
	end
	local depuis = v.mortDepuis
	if depuis == nil then
		v.mortDepuis = now
	elseif now - depuis > Performance.mort + Performance.mortTenue then
		v.model.Parent = nil
		v.shown = false
		return false
	end
	return true
end

-- Applique la pose du moment ; `proche` : sinon le modèle ne fait que suivre son Part, au repos.
local function animer(anchor: BasePart, v: Visuel, now: number, alive: boolean, proche: boolean)
	local pause = now - v.derniere
	local dt = math.min(pause, PAUSE_MAX)
	v.derniere = now

	-- Déplacement du Part depuis la dernière mise à jour : vitesse et orientation affichée.
	local position = anchor.Position
	local delta = Vector3.new(position.X - v.position.X, 0, position.Z - v.position.Z).Magnitude
	local saut = delta > Performance.teleportation
	local mesuree = if saut or pause > 4 * PAUSE_MAX or pause <= 0 then 0 else delta / pause
	v.vitesse += (mesuree - v.vitesse) * (1 - math.exp(-dt / LISSAGE_VITESSE))
	v.position = position
	local voulu = capDe(anchor.CFrame)
	if saut then
		v.cap = voulu
	else
		local pas = Performance.rotationMax * dt
		v.cap += math.clamp(ecartAngle(v.cap, voulu), -pas, pas)
	end
	local point = sol(anchor, v.cap)

	if not proche then
		-- Loin : plus de pose calculée, le modèle reprend le repos et suit son Part.
		if not v.repos then
			Lecteur.reinitialiser(v.lecteur)
			v.repos = true
		end
		ModelAnimator.apply(v.rig, point, REPOS, nil)
		return
	end
	v.repos = false
	local pose, echelle = Lecteur.mettreAJour(v.lecteur, anchor, dt, v.vitesse, alive)
	ModelAnimator.apply(v.rig, point, pose, echelle)
end

local function step()
	local now = os.clock()
	if now - lastScan >= Performance.recherche then
		lastScan = now
		scan()
	end
	local camera = Workspace.CurrentCamera
	local eye: Vector3? = nil
	local look = Vector3.zero
	if camera then
		eye, look = camera.CFrame.Position, camera.CFrame.LookVector
	else
		local character = Players.LocalPlayer.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			eye = root.Position
		end
	end
	for anchor, v in visuals do
		if anchor.Parent == nil then
			retirer(anchor, v)
			continue
		end
		local alive = anchor.Transparency < 0.5
		if not vivant(anchor, v, now) then
			continue
		end
		-- Flash de coup reçu.
		local flashing = alive and anchor.Color == WHITE and v.color ~= WHITE
		v.highlight.Enabled = flashing
		v.flashing = flashing

		local distance, proche = 0, true
		if eye then
			local ecart = anchor.Position - eye
			distance = ecart.Magnitude
			-- Hors de la vue (derrière la caméra) et à distance : on ne le met pas à jour.
			if
				look:Dot(ecart) < -v.rig.hauteur * MARGE_HORS_ECRAN
				and distance > v.rig.hauteur * 2
			then
				v.prochaine = 0
				continue
			end
			proche = distance <= Performance.distanceCoupee
		end
		if distance > Performance.distancePleine and now < v.prochaine then
			continue -- cadence réduite
		end
		v.prochaine = if distance > Performance.distancePleine
			then now + Performance.intervalleReduit
			else 0
		animer(anchor, v, now, alive, proche)
	end
end

function MonsterVisuals.start()
	if connection then
		return
	end
	local folder = Workspace:FindFirstChild("MonsterVisuals")
	if folder == nil then
		folder = Instance.new("Folder")
		folder.Name = "MonsterVisuals"
		folder.Parent = Workspace
	end
	container = folder
	connection = RunService.RenderStepped:Connect(step)
end

return MonsterVisuals
