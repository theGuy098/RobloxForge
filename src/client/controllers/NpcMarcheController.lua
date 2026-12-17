--!strict
-- Déplacement des PNJ côté client : ronde calculée d'après les attributs posés par NpcService,
-- rotation progressive, et regard vers celui qui parle. NpcIdleController applique les poses.
--
-- Attributs : HomeYaw ; Listener (joueur qui parle) ; pour une ronde, Round, Speed, Stride,
-- TimeShift, HaltAt, ResumeAt.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local NpcMarcheData = require(Shared.data.NpcMarcheData)
local Marche = require(Shared.logic.npc.Marche)
local QualityController = require(script.Parent.QualityController)

-- Au-delà de cet écart (studs), le PNJ est replacé d'un coup plutôt que rattrapé.
local SNAP_DISTANCE = 3

export type Walker = {
	model: Model,
	route: Marche.Route?,
	routeKey: string,
	height: number,
	x: number,
	z: number,
	yaw: number,
	homeYaw: number,
	-- Écart à résorber quand la ronde s'arrête ou repart (latence du réseau).
	clock: string,
	errorX: number,
	errorZ: number,
	errorLeft: number,
	-- Part de la marche dans la pose (0 : repos, 1 : marche) et avancement dans le cycle.
	weight: number,
	cycle: number,
	listening: boolean,
	joints: { [string]: any },
	variation: Marche.Variation,
	animating: boolean,
}

local NpcMarcheController = {}

local function number(model: Model, name: string): number?
	local value = model:GetAttribute(name)
	return if typeof(value) == "number" then value else nil
end

-- Articulations du corps R15 par nom (Motor6D ou AnimationConstraint).
function NpcMarcheController.jointsOf(model: Model): { [string]: any }
	local joints: { [string]: any } = {}
	for _, item in model:GetDescendants() do
		if item:IsA("Motor6D") or item.ClassName == "AnimationConstraint" then
			joints[item.Name] = item
		end
	end
	return joints
end

function NpcMarcheController.new(model: Model): Walker
	local pivot = model:GetPivot()
	local yaw = Marche.yawToward(pivot.LookVector.X, pivot.LookVector.Z)
	return {
		model = model,
		route = nil,
		routeKey = "",
		height = pivot.Position.Y,
		x = pivot.Position.X,
		z = pivot.Position.Z,
		yaw = yaw,
		homeYaw = number(model, "HomeYaw") or yaw,
		clock = "",
		errorX = 0,
		errorZ = 0,
		errorLeft = 0,
		weight = 0,
		cycle = 0,
		listening = false,
		joints = NpcMarcheController.jointsOf(model),
		variation = Marche.variation(model.Name, NpcMarcheData),
		animating = false,
	}
end

local function refreshRoute(walker: Walker)
	local text = walker.model:GetAttribute("Round")
	local speed = number(walker.model, "Speed")
	if typeof(text) ~= "string" or speed == nil then
		walker.route, walker.routeKey = nil, ""
		return
	end
	local key = `{speed}|{text}`
	if key ~= walker.routeKey then
		walker.routeKey = key
		walker.route = Marche.compile(Marche.decode(text), speed, NpcMarcheData.roundTurnRate)
	end
end

local function listenerPosition(model: Model): Vector3?
	local userId = number(model, "Listener")
	local player = userId and Players:GetPlayerByUserId(userId)
	local character = player and player.Character
	return if character then character:GetPivot().Position else nil
end

-- Avance le PNJ de `delta` secondes et place son modèle.
function NpcMarcheController.update(walker: Walker, delta: number)
	refreshRoute(walker)
	local model = walker.model
	local x, z, heading = walker.x, walker.z, walker.homeYaw
	local walking = false
	local route = walker.route
	if route then
		local now = Workspace:GetServerTimeNow()
		local haltAt = number(model, "HaltAt")
		local resumeAt = number(model, "ResumeAt")
		local shift = number(model, "TimeShift") or 0
		local at = Marche.sample(route, Marche.pathTime(now, shift, haltAt, resumeAt))
		x, z, heading = at.x, at.z, at.yaw
		walking = at.walking and haltAt == nil and (resumeAt == nil or now >= resumeAt)
		local stride = number(model, "Stride") or 1
		walker.cycle = at.distance / stride
		local clock = `{shift}|{haltAt}`
		if clock ~= walker.clock then
			local gapX, gapZ = walker.x - x, walker.z - z
			if walker.clock ~= "" and gapX * gapX + gapZ * gapZ < SNAP_DISTANCE ^ 2 then
				walker.errorX, walker.errorZ = gapX, gapZ
				walker.errorLeft = NpcMarcheData.fadeSeconds
			end
			walker.clock = clock
		end
		if walker.errorLeft > 0 then
			walker.errorLeft = math.max(0, walker.errorLeft - delta)
			local left = walker.errorLeft / NpcMarcheData.fadeSeconds
			x += walker.errorX * left
			z += walker.errorZ * left
		end
	end

	local listener = listenerPosition(model)
	walker.listening = listener ~= nil
	if listener then
		heading = Marche.yawToward(listener.X - x, listener.Z - z)
	end
	local step = math.rad(NpcMarcheData.maxTurnRate) * delta
	walker.yaw = Marche.turnToward(walker.yaw, heading, step)
	walker.x, walker.z = x, z

	local goal = if walking then 1 else 0
	local fade = delta / NpcMarcheData.fadeSeconds
	walker.weight += math.clamp(goal - walker.weight, -fade, fade)

	-- Comparé au modèle réel : le serveur le replace aussi de temps en temps.
	local pivot = model:GetPivot()
	local target = CFrame.new(x, walker.height, z) * CFrame.Angles(0, walker.yaw, 0)
	if
		(pivot.Position - target.Position).Magnitude > 0.005
		or pivot.LookVector:Dot(target.LookVector) < 0.99999
	then
		model:PivotTo(target)
	end
end

---------------------------------------------------------------------------------------- Poses

local function rad(value: number): number
	return math.rad(value)
end

local function setTransform(joint: any, transform: CFrame)
	if joint then
		joint.Transform = transform
	end
end

-- Pose les articulations d'après une pose de Marche (degrés). Flexion positive vers l'avant :
-- rotation positive autour de X pour la hanche, l'épaule, le coude et la cheville ; le genou et
-- l'inclinaison du buste tournent dans l'autre sens.
function NpcMarcheController.apply(joints: { [string]: any }, pose: Marche.Pose)
	setTransform(
		joints.Root,
		CFrame.new(pose.side, pose.height, 0)
			* CFrame.Angles(0, -rad(pose.pelvisYaw), -rad(pose.pelvisRoll))
	)
	setTransform(
		joints.Waist,
		CFrame.Angles(-rad(pose.torsoLean), -rad(pose.torsoYaw), -rad(pose.torsoRoll))
	)
	setTransform(
		joints.Neck,
		CFrame.Angles(-rad(pose.headPitch), -rad(pose.headYaw), -rad(pose.headRoll))
	)
	for _, side in { "Left", "Right" } do
		local key = if side == "Left" then "L" else "R"
		local out = if side == "Left" then -1 else 1
		setTransform(joints[side .. "Hip"], CFrame.Angles(rad(pose["hip" .. key]), 0, 0))
		setTransform(joints[side .. "Knee"], CFrame.Angles(-rad(pose["knee" .. key]), 0, 0))
		setTransform(joints[side .. "Ankle"], CFrame.Angles(rad(pose["ankle" .. key]), 0, 0))
		setTransform(
			joints[side .. "Shoulder"],
			CFrame.Angles(rad(pose["shoulder" .. key]), 0, out * rad(pose["armOut" .. key]))
		)
		setTransform(joints[side .. "Elbow"], CFrame.Angles(rad(pose["elbow" .. key]), 0, 0))
		setTransform(joints[side .. "Wrist"], CFrame.Angles(rad(pose["wrist" .. key]), 0, 0))
	end
end

-- Pose de l'instant : repos, marche, ou fondu entre les deux.
function NpcMarcheController.pose(walker: Walker, now: number): Marche.Pose
	local rest = Marche.restPose(NpcMarcheData, now, walker.variation, walker.listening)
	if walker.weight <= 0 then
		return rest
	end
	local walk =
		Marche.walkPose(NpcMarcheData, walker.cycle + walker.variation.phase, walker.variation)
	return Marche.blend(rest, walk, walker.weight)
end

function NpcMarcheController.relax(walker: Walker)
	for _, joint in walker.joints do
		joint.Transform = CFrame.identity
	end
	walker.weight = 0
end

------------------------------------------------------------------------------------- Boucle

local walkers: { [Model]: Walker } = {}
-- Modèles dont l'animation est active (les plus proches de la caméra).
local animated: { [Model]: boolean } = {}
local distances: { [Model]: number } = {}

local function refresh()
	local folder = Workspace:FindFirstChild("Npcs")
	local camera = Workspace.CurrentCamera
	local settings = NpcMarcheData.client
	for model in walkers do
		if folder == nil or model.Parent ~= folder then
			walkers[model], distances[model] = nil, nil
		end
	end
	table.clear(animated)
	if folder == nil or camera == nil then
		return
	end
	local near: { Model } = {}
	for _, model in folder:GetChildren() do
		if not model:IsA("Model") then
			continue
		end
		local distance = (model:GetPivot().Position - camera.CFrame.Position).Magnitude
		distances[model] = distance
		local range = if model:GetAttribute("Round") ~= nil
			then settings.moveRange
			else settings.animationRange
		if distance <= range and walkers[model] == nil then
			walkers[model] = NpcMarcheController.new(model)
		end
		if distance <= settings.animationRange then
			table.insert(near, model)
		end
	end
	table.sort(near, function(a: Model, b: Model)
		return (distances[a] or 0) < (distances[b] or 0)
	end)
	for i = 1, math.min(settings.maxAnimated, QualityController.maxNpcAnimated(), #near) do
		animated[near[i]] = true
	end
end

-- Lance la boucle : mouvement des PNJ proches (toutes les rondes dans moveRange), animation des
-- plus proches seulement ; au-delà, rien ne tourne. Aucune écriture vers le serveur.
function NpcMarcheController.start()
	local settings = NpcMarcheData.client
	local sinceRefresh = settings.refresh
	local sinceFar = 0
	RunService.PreRender:Connect(function(delta: number)
		sinceRefresh += delta
		sinceFar += delta
		if sinceRefresh >= settings.refresh then
			sinceRefresh = 0
			refresh()
		end
		local farStep = sinceFar >= settings.farInterval
		local now = os.clock()
		for model, walker in walkers do
			local distance = distances[model]
			if distance == nil then
				continue
			end
			if animated[model] then
				NpcMarcheController.update(walker, delta)
				NpcMarcheController.apply(walker.joints, NpcMarcheController.pose(walker, now))
				walker.animating = true
			else
				if walker.animating then
					-- Sorti de la zone d'animation : le corps se fige au repos.
					walker.animating = false
					NpcMarcheController.relax(walker)
				end
				if farStep and walker.route and distance <= settings.moveRange then
					NpcMarcheController.update(walker, sinceFar)
				end
			end
		end
		if farStep then
			sinceFar = 0
		end
	end)
end

return NpcMarcheController
