--!strict
-- Faune d'ambiance du Val d'Aube, jouée seulement chez le joueur : lapins, cerfs, renards, moutons, perdrix, hérons
-- et bancs de poissons dans la rivière. Aucun effet sur le jeu, rien n'est envoyé au serveur : les animaux naissent
-- de la graine de la région (FauneAmbiance), broutent, lèvent la tête, fuient ou s'envolent selon la distance, le
-- bruit du joueur et l'heure. Coût : au plus `maxAlive` animaux, `maxAnimated` en mouvement, un calcul à 4 Hz.
-- Les modèles viennent de ReplicatedStorage.MonsterVisuals (tools/studio/installer_faune.luau) et bougent comme ceux des
-- monstres : foulées de logic/monstres/Poses, tête qui broute ou guette de Gestes. Une espèce sans modèle ne paraît pas ;
-- seuls les poissons, silhouettes sous l'eau, sont de simples volumes.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Carte = require(Shared.data.carte)
local CarteRelief = require(Shared.logic.CarteRelief)
local Faune = require(Shared.logic.Faune)
local Catalogue = require(Shared.data.monstres.catalogue)
local FauneAmbiance = require(Shared.logic.FauneAmbiance)
local FauneRegionData = require(Shared.data.FauneRegionData)
local GameClock = require(Shared.logic.GameClock)
local GatherRegions = require(Shared.data.GatherRegions)
local Gestes = require(Shared.logic.monstres.Gestes)
local GestesAnimaux = require(Shared.data.monstres.gestes_animaux)
local Poses = require(Shared.logic.monstres.Poses)
local Region = require(Shared.logic.Region)
local ServerConfig = require(Shared.data.ServerConfig)
local ModelAnimator = require(script.Parent.ModelAnimator)

local FauneAmbianceController = {}

local REGION_ID = "val_d_aube"
local WORLD_SEED = "orrevane"
local DECIDE_PERIOD = 0.25 -- secondes entre deux évaluations des animaux
local POPULATE_PERIOD = 1.5 -- secondes entre deux peuplements
local SCARED_SECONDS = 150 -- un groupe parti ne revient pas avant ce délai
local SPREAD = 3.5 -- studs : étalement d'un groupe
local FLIGHT_RISE = 12 -- studs par seconde : montée d'un envol
local FISH_SPEED = 2.5
local TURN_SPEED = 5 -- radians par seconde : un animal se tourne, il ne pivote pas d'un coup
local GROUND_PROBE = 30 -- studs au-dessus et au-dessous de la carte où l'on cherche le vrai sol
local FISH_COLOR = Color3.fromRGB(70, 90, 100)
-- Les échassiers n'ont qu'une pose de vol (ailes ouvertes, pattes en arrière) : posés, ils seraient couchés au sol.
local NO_STANDING = { echassier = true }
local VIVANT = (ServerConfig.features :: any).animMonstres == true
-- Drapeau `petitsObjets3d` : échassier debout quand son modèle est installé, et seuls les animaux à l'écran bougent.
local PETITS = (ServerConfig.features :: any).petitsObjets3d == true
local EN_VUE = 0.35 -- cosinus de l'angle avec le regard : un peu plus large que l'écran

-- Un individu : son modèle articulé, ou le volume d'un poisson.
type Body = {
	instance: PVInstance,
	rig: ModelAnimator.Rig?,
	morphotype: string,
	params: any,
	phase: number,
	cycles: number,
	y: number, -- sol sous lui
}

type Group = {
	key: string,
	spawn: FauneAmbiance.Spawn,
	models: { Body },
	offsets: { Vector3 },
	x: number,
	y: number,
	z: number,
	yaw: number, -- direction voulue
	cap: number, -- direction montrée
	mode: FauneAmbiance.Mode,
	stopAt: number,
	lift: number,
	fx: number,
	fz: number,
}

local localPlayer = Players.LocalPlayer
local cfg = FauneRegionData.config
local region = FauneRegionData.get(REGION_ID) :: FauneRegionData.Region
local groups: { [string]: Group } = {}
local scared: { [string]: number } = {}
local animated: { [string]: boolean } = {}
local connection: RBXScriptConnection? = nil
local folder: Folder? = nil
local reader: any = nil
local context: FauneAmbiance.Context? = nil
local sinceDecide, sincePopulate = 0, 0

local function playerState(): (Vector3?, number, boolean)
	local character = localPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root == nil or not root:IsA("BasePart") then
		return nil, 0, false
	end
	local velocity = root.AssemblyLinearVelocity
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local airborne = humanoid ~= nil and humanoid.FloorMaterial == Enum.Material.Air
	return root.Position, Vector3.new(velocity.X, 0, velocity.Z).Magnitude, airborne
end

local function hour(): number
	return GameClock.hour(true, Workspace:GetServerTimeNow(), Lighting.ClockTime)
end

local function groundAt(x: number, z: number): (number?, boolean)
	local h, level = reader.sample(x, z)
	return h, level ~= nil
end

-- Le terrain posé fait foi ; la carte donne la hauteur prévue.
local function footing(x: number, y: number, z: number): number
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { (Workspace :: any).Terrain }
	local hit = Workspace:Raycast(
		Vector3.new(x, y + GROUND_PROBE, z),
		Vector3.new(0, -2 * GROUND_PROBE, 0),
		params
	)
	return if hit ~= nil and hit.Material ~= Enum.Material.Water then hit.Position.Y else y
end

-- Modèle installé de l'espèce, ou nil.
local function templateOf(species: any): Model?
	local templates = ReplicatedStorage:FindFirstChild("MonsterVisuals")
	local template = templates and templates:FindFirstChild(species.id)
	if PETITS and species.kind == "echassier" and templates ~= nil then
		template = templates:FindFirstChild(species.id .. "_debout") or template
	end
	return if template ~= nil and template:IsA("Model") then template else nil
end

-- Vrai si l'espèce peut se tenir posée : un échassier n'a qu'un modèle de vol, sauf son modèle debout.
local function canStand(species: any): boolean
	if not NO_STANDING[species.kind] then
		return true
	end
	local template = if PETITS then templateOf(species) else nil
	return template ~= nil and string.sub(template.Name, -7) == "_debout"
end

local function makeFish(): Part
	local part = Instance.new("Part")
	part.Size = Vector3.new(0.5, 0.4, 1.6)
	part.Transparency = 0.3
	part.Anchored = true
	part.Color = FISH_COLOR
	part.Material = Enum.Material.SmoothPlastic
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	return part
end

local function makeBody(species: any, phase: number): Body?
	if species.kind == "poisson" then
		local fish: Body = {
			instance = makeFish() :: PVInstance,
			rig = nil,
			morphotype = "",
			params = nil,
			phase = phase,
			cycles = 0,
			y = 0,
		}
		return fish
	end
	local template = templateOf(species)
	if template == nil then
		return nil
	end
	local model = template:Clone()
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") then
			item.CastShadow = false
		end
	end
	local rig = ModelAnimator.new(model)
	local def = Catalogue[species.id]
	-- Le modèle debout a un squelette de bipède : les réglages de vol du catalogue ne le concernent pas.
	local debout = string.sub(template.Name, -7) == "_debout"
	local animParams = if def ~= nil and not debout then table.clone(def.animParams) else nil
	local gestes = GestesAnimaux[species.id]
	if animParams ~= nil and gestes ~= nil and gestes.fuite then
		animParams.allure = "fuite" -- course = galop tête haute
	end
	local morphotype = if debout
		then "Bipede"
		elseif def ~= nil then def.morphotype
		else "Quadrupede"
	local params: any = Poses.params(morphotype, animParams, phase)
	if VIVANT then
		params.vivant = true
		params.mesures = rig.mesures
	end
	local body: Body = {
		instance = model :: PVInstance,
		rig = rig,
		morphotype = morphotype :: string,
		params = params,
		phase = phase,
		cycles = 0,
		y = 0,
	}
	return body
end

-- Place le groupe. `dt` nul : pose de repos, sans rien animer.
local function place(group: Group, dt: number)
	local species = group.spawn.species
	local running = group.mode == "fuite" or group.mode == "envol"
	for i, body in group.models do
		local o = group.offsets[i]
		local x, z = group.x + o.X, group.z + o.Z
		local instance, rig = body.instance, body.rig
		if rig == nil then
			if instance:IsA("BasePart") then
				instance.CFrame = CFrame.new(x, group.y, z) * CFrame.Angles(0, group.cap, 0)
			end
			continue
		end
		if dt <= 0 or running then
			body.y = footing(x, group.y, z)
		end
		local pose: any = {}
		local echelle: any = nil
		if dt > 0 then
			local clock = os.clock()
			local flying = body.morphotype == "Volant"
			-- Un échassier debout s'envole pattes pendantes, sans marcher en l'air.
			local anim = if running and not (PETITS and species.kind == "echassier")
				then "course"
				else "repos"
			if running then
				local stride = Poses.foulee(body.morphotype, "course", rig.hauteur, body.params)
				body.cycles += species.speed * dt / math.max(stride, 0.1)
			end
			-- Un oiseau posé garde ses ailes fermées : le repos des volants bat des ailes en l'air.
			if running or not flying then
				pose, echelle = Poses.compute(
					body.morphotype,
					anim,
					if running then body.cycles else clock + body.phase * 7,
					body.params
				)
			end
			local gestes = GestesAnimaux[species.id]
			if gestes ~= nil then
				pose, echelle = Gestes.ajouter(pose, echelle, {
					famille = gestes.famille :: any,
					morphotype = body.morphotype,
					cle = anim,
					horloge = clock,
					depuisEtat = 0,
					cycles = body.cycles,
					phase = body.phase,
					statique = false,
					alerte = group.mode == "alerte",
				})
			end
		end
		ModelAnimator.apply(
			rig,
			CFrame.new(x, body.y + group.lift, z) * CFrame.Angles(0, group.cap, 0),
			pose,
			echelle
		)
	end
end

local function destroy(group: Group)
	for _, body in group.models do
		(body.instance :: Instance):Destroy()
	end
	groups[group.key] = nil
	animated[group.key] = nil
end

local function spawnGroup(spawn: FauneAmbiance.Spawn)
	local key = spawn.id
	local species = spawn.species
	if
		groups[key] ~= nil
		or (scared[key] or 0) > os.clock()
		or folder == nil
		or not canStand(species)
		or (species.kind ~= "poisson" and templateOf(species) == nil)
	then
		return
	end
	local group: Group = {
		key = key,
		spawn = spawn,
		models = {},
		offsets = {},
		x = spawn.x,
		y = spawn.y,
		z = spawn.z,
		yaw = spawn.yaw,
		cap = spawn.yaw,
		mode = "brouter",
		stopAt = 0,
		lift = 0,
		fx = 0,
		fz = 0,
	}
	local rng = Random.new(#key * 977 + math.floor(spawn.x))
	for i = 1, spawn.count do
		local body = makeBody(species, rng:NextNumber())
		if body == nil then
			break
		end
		body.instance.Parent = folder
		group.models[i] = body
		group.offsets[i] =
			Vector3.new(rng:NextNumber(-SPREAD, SPREAD), 0, rng:NextNumber(-SPREAD, SPREAD))
	end
	groups[key] = group
	place(group, 0)
end

-- Animaux terrestres présents ; les poissons, de simples volumes, ont leur propre plafond.
local function aliveCount(): number
	local n = 0
	for _, group in groups do
		if group.spawn.species.kind ~= "poisson" then
			n += #group.models
		end
	end
	return n
end

local function populate(px: number, pz: number)
	local ctx = context
	if ctx == nil then
		return
	end
	local now = hour()
	local wanted: { FauneAmbiance.Spawn } = {}
	for _, c in FauneAmbiance.cellsAround(cfg, px, pz) do
		for _, spawn in FauneAmbiance.cell(ctx, c[1], c[2], now) do
			table.insert(wanted, spawn)
		end
	end
	local fish = 0
	for _, group in groups do
		if group.spawn.species.kind == "poisson" then
			fish += 1
		end
	end
	for _, c in FauneAmbiance.cellsAround(cfg, px, pz) do
		for _, school in FauneAmbiance.fish(ctx, c[1], c[2]) do
			if fish < cfg.maxFish then
				table.insert(wanted, school)
				fish += 1
			end
		end
	end
	table.sort(wanted, function(a, b)
		return (a.x - px) ^ 2 + (a.z - pz) ^ 2 < (b.x - px) ^ 2 + (b.z - pz) ^ 2
	end)
	for _, spawn in wanted do
		local room = spawn.species.kind == "poisson" or aliveCount() + spawn.count <= cfg.maxAlive
		if room and (spawn.x - px) ^ 2 + (spawn.z - pz) ^ 2 <= cfg.radius ^ 2 then
			spawnGroup(spawn)
		end
	end
	for key, group in groups do
		if (group.x - px) ^ 2 + (group.z - pz) ^ 2 > cfg.despawn ^ 2 then
			destroy(group)
			scared[key] = nil
		end
	end
end

-- Pas de fuite : à l'opposé du joueur ; essaie d'autres directions quand l'eau ou le vide barre la route.
local function flee(group: Group, px: number, pz: number, dt: number)
	local species = group.spawn.species
	for attempt = 0, Faune.fleeAttempts do
		local dx, dz = Faune.fleeDirection(group.x, group.z, { { x = px, z = pz } }, attempt)
		local step = species.speed * dt
		local nx, nz = group.x + dx * step, group.z + dz * step
		local h, wet = groundAt(nx, nz)
		if species.kind == "poisson" or (h ~= nil and not wet) then
			group.x, group.z = nx, nz
			group.y = if species.kind == "poisson" then group.y else h :: number
			group.yaw = math.atan2(-dx, -dz)
			return
		end
	end
end

-- Devant la caméra (sans caméra : oui).
local function onScreen(x: number, y: number, z: number): boolean
	local camera = Workspace.CurrentCamera
	if camera == nil then
		return true
	end
	local to = Vector3.new(x, y, z) - camera.CFrame.Position
	return to.Magnitude < 8 or to.Unit:Dot(camera.CFrame.LookVector) > EN_VUE
end

local function decide(px: number, pz: number, speed: number, airborne: boolean)
	local noise = FauneAmbiance.noiseRadius(cfg, speed, airborne, false)
	local now, clock = hour(), os.clock()
	local list: { { key: string, x: number, z: number, mode: FauneAmbiance.Mode } } = {}
	for key, group in groups do
		local species = group.spawn.species
		local distance = math.sqrt((group.x - px) ^ 2 + (group.z - pz) ^ 2)
		local mode: FauneAmbiance.Mode = group.mode
		-- Une fuite ou un envol va à son terme avant de retrouver le calme.
		if not ((mode == "fuite" or mode == "envol") and clock < group.stopAt) then
			mode = FauneAmbiance.mode(cfg, species, distance, noise, now)
			if mode == "fuite" or mode == "envol" then
				group.stopAt = clock + cfg.flightSeconds
			end
		end
		if mode == "alerte" then
			group.yaw = math.atan2(px - group.x, pz - group.z) + math.pi
		end
		group.mode = mode
		-- Une fuite commencée se termine, vue ou non.
		if
			not PETITS
			or mode == "fuite"
			or mode == "envol"
			or onScreen(group.x, group.y, group.z)
		then
			table.insert(list, { key = key, x = group.x, z = group.z, mode = mode })
		end
		-- Un oiseau parti ne revient pas tout de suite.
		if mode == "envol" and clock >= group.stopAt - 0.05 then
			scared[key] = clock + SCARED_SECONDS
			destroy(group)
		end
	end
	local before = animated
	animated = FauneAmbiance.animated(list, px, pz, cfg)
	-- Un animal qu'on cesse d'animer reprend sa pose de repos, jamais figé au milieu d'une foulée.
	for key in before do
		local group = groups[key]
		if group ~= nil and not animated[key] then
			group.lift = 0
			place(group, 0)
		end
	end
end

local function move(dt: number, px: number, pz: number)
	for key in animated do
		local group = groups[key]
		if group == nil then
			continue
		end
		local kind = group.spawn.species.kind
		if group.mode == "envol" then
			group.lift += FLIGHT_RISE * dt
			flee(group, px, pz, dt)
		elseif group.mode == "fuite" then
			flee(group, px, pz, dt)
		elseif kind == "poisson" then
			group.x += math.sin(group.yaw) * -FISH_SPEED * dt
			group.z += math.cos(group.yaw) * -FISH_SPEED * dt
			local _, wet = groundAt(group.x, group.z)
			if not wet then
				group.yaw += math.pi
			end
		end
		local turn = (group.yaw - group.cap + math.pi) % (2 * math.pi) - math.pi
		group.cap += math.clamp(turn, -TURN_SPEED * dt, TURN_SPEED * dt)
		place(group, dt)
	end
end

function FauneAmbianceController.start()
	if connection ~= nil then
		return
	end
	reader = CarteRelief.new(Carte :: any)
	context = {
		reader = reader,
		region = region,
		regionAt = Region.regionAt,
		keepOut = (GatherRegions.get(REGION_ID) :: GatherRegions.Region).keepOut,
		config = cfg,
		seed = WORLD_SEED,
	}
	local made = Instance.new("Folder")
	made.Name = "FauneAmbiance"
	made.Parent = Workspace
	folder = made
	local position, speed, airborne = nil :: Vector3?, 0, false
	-- Avant la physique : les articulations (Motor6D.Transform) se posent à ce moment-là.
	connection = RunService.PreSimulation:Connect(function(dt: number)
		sinceDecide += dt
		sincePopulate += dt
		if sinceDecide >= DECIDE_PERIOD or position == nil then
			position, speed, airborne = playerState()
			if position ~= nil and Region.regionAt(position.X, position.Z) == REGION_ID then
				if sincePopulate >= POPULATE_PERIOD then
					sincePopulate = 0
					populate(position.X, position.Z)
				end
				decide(position.X, position.Z, speed, airborne)
			end
			sinceDecide = 0
		end
		if position ~= nil and next(animated) ~= nil then
			move(dt, position.X, position.Z)
		end
	end)
end

function FauneAmbianceController.stop()
	if connection ~= nil then
		connection:Disconnect()
		connection = nil
	end
	for _, group in groups do
		destroy(group)
	end
	if folder ~= nil then
		folder:Destroy()
		folder = nil
	end
end

return FauneAmbianceController
