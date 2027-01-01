--!strict
-- Déplacement des PNJ côté client : ronde calculée d'après les attributs posés par NpcService,
-- rotation progressive, regard vers le joueur proche et vers celui qui parle, gestes de métier au repos.
--
-- Attributs : HomeYaw ; Listener (joueur qui parle) ; pour une ronde, Round, Speed, Stride,
-- TimeShift, HaltAt, ResumeAt.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local NpcMarcheData = require(Shared.data.NpcMarcheData)
local Gestures = require(Shared.logic.npc.Gestures)
local Marche = require(Shared.logic.npc.Marche)
local Reactions = require(Shared.logic.npc.Reactions)
local ServerConfig = require(Shared.data.ServerConfig)
local CombatController = require(script.Parent.combat.CombatController)
local NpcBubbles = require(script.Parent.NpcBubbles)
local QualityController = require(script.Parent.QualitySafe)

-- Drapeau `pnjVivants` : gestes de métier complets, et rien de posé hors de l'écran ni au loin.
-- Éteint, rien n'est chargé et rien ne change.
local Vivant = if (ServerConfig.features :: any).pnjVivants == true
	then require(Shared.logic.npc.Vivant)
	else nil
local Gestes = if Vivant ~= nil then require(script.Parent.NpcIdleController) else nil

-- Au-delà de cet écart (studs), le PNJ est replacé d'un coup plutôt que rattrapé.
local SNAP_DISTANCE = 3

export type Walker = {
	model: Model,
	route: Marche.Route?,
	-- Ronde déjà compilée : texte et vitesse lus sur le modèle.
	routeText: string?,
	routeSpeed: number?,
	height: number,
	x: number,
	z: number,
	yaw: number,
	homeYaw: number,
	-- Écart à résorber quand la ronde s'arrête ou repart (latence du réseau).
	clockShift: number?,
	clockHalt: number?,
	errorX: number,
	errorZ: number,
	errorLeft: number,
	-- Part de la marche dans la pose (0 : repos, 1 : marche) et avancement dans le cycle.
	weight: number,
	cycle: number,
	listening: boolean,
	-- Métier (attribut Trade posé par NpcService) : choisit le geste du repos.
	trade: string,
	-- Écart de la tête vers le joueur proche (degrés de pose), lissé.
	gaze: number,
	-- Jupe longue (attribut LongSkirt) : marche aux jambes réduites et foulée raccourcie (NpcMarcheData.longSkirt).
	skirt: boolean,
	-- Habitant qui réagit au joueur (attribut Reacts) : salut en cours, et pas de côté actuel (studs).
	reacts: boolean,
	greeting: Reactions.Greeting,
	greetStrength: number,
	stepX: number,
	stepZ: number,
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
		routeText = nil,
		routeSpeed = nil,
		height = pivot.Position.Y,
		x = pivot.Position.X,
		z = pivot.Position.Z,
		yaw = yaw,
		homeYaw = number(model, "HomeYaw") or yaw,
		clockShift = nil,
		clockHalt = nil,
		errorX = 0,
		errorZ = 0,
		errorLeft = 0,
		weight = 0,
		cycle = 0,
		listening = false,
		trade = tostring(model:GetAttribute("Trade") or ""),
		gaze = 0,
		skirt = model:GetAttribute("LongSkirt") == true,
		reacts = model:GetAttribute("Reacts") == true,
		greeting = Reactions.newGreeting(),
		greetStrength = 0,
		stepX = 0,
		stepZ = 0,
		joints = NpcMarcheController.jointsOf(model),
		variation = Marche.variation(model.Name, NpcMarcheData),
		animating = false,
	}
end

local function refreshRoute(walker: Walker)
	local text = walker.model:GetAttribute("Round")
	local speed = number(walker.model, "Speed")
	if typeof(text) ~= "string" or speed == nil then
		walker.route, walker.routeText, walker.routeSpeed = nil, nil, nil
		return
	end
	-- Comparés séparément : assembler une chaîne à chaque image et pour chaque PNJ coûtait pour rien.
	if text ~= walker.routeText or speed ~= walker.routeSpeed then
		walker.routeText, walker.routeSpeed = text, speed
		walker.route = Marche.compile(Marche.decode(text), speed, NpcMarcheData.roundTurnRate)
	end
end

-- Dernier coup de combat du joueur (os.clock) : les habitants proches tournent alors la tête vers lui.
local lastFightAt = -math.huge
-- Actions de CombatController qui signalent un combat en cours (les mêmes que MusicController ; les refus n'en sont pas).
local FIGHT_EVENTS: { [string]: boolean } = {
	cooldown = true,
	combo = true,
	skill = true,
	ultimate = true,
	parry = true,
}

local function listenerPosition(model: Model): Vector3?
	local userId = number(model, "Listener")
	local player = userId and Players:GetPlayerByUserId(userId)
	local character = player and player.Character
	return if character then character:GetPivot().Position else nil
end

-- Avance le PNJ de `delta` secondes et place son modèle.
-- `watching` : le PNJ est dans la zone d'animation, donc il suit du regard le joueur proche ; au-delà, seul le
-- déplacement est calculé.
function NpcMarcheController.update(walker: Walker, delta: number, watching: boolean?)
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
		walker.cycle = at.distance
			/ (stride * (if walker.skirt then NpcMarcheData.longSkirt.stride else 1))
		if shift ~= walker.clockShift or haltAt ~= walker.clockHalt then
			local gapX, gapZ = walker.x - x, walker.z - z
			if walker.clockShift ~= nil and gapX * gapX + gapZ * gapZ < SNAP_DISTANCE ^ 2 then
				walker.errorX, walker.errorZ = gapX, gapZ
				walker.errorLeft = NpcMarcheData.fadeSeconds
			end
			walker.clockShift, walker.clockHalt = shift, haltAt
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
	-- Regard : la tête suit le joueur proche (celui qui parle est déjà face au PNJ), de plus loin pendant un combat.
	local gazeGoal = 0
	local character = if watching == true
			and listener == nil
			and not GuiService.ReducedMotionEnabled
		then Players.LocalPlayer.Character
		else nil
	local stepGoalX, stepGoalZ = 0, 0
	local greet = 0
	if character then
		local at = character:GetPivot().Position
		local dx, dz = at.X - x, at.Z - z
		local reactions = NpcMarcheData.reactions
		local distance = math.sqrt(dx * dx + dz * dz)
		local range = nil
		if walker.reacts then
			stepGoalX, stepGoalZ = Reactions.sidestep(dx, dz, reactions)
			greet = Reactions.greet(walker.greeting, distance, os.clock(), reactions)
			if Reactions.watchesFight(lastFightAt, os.clock(), distance, reactions) then
				range = reactions.combatRange
			end
		end
		gazeGoal = Gestures.gazeTarget(dx, dz, walker.yaw, range) or 0
	end
	walker.greetStrength = greet
	-- Le pas de côté se résorbe aussi quand le joueur s'éloigne ou que le PNJ sort de la zone d'animation.
	local stepSpeed = NpcMarcheData.reactions.sidestepSpeed * delta
	walker.stepX = Reactions.approach(walker.stepX, stepGoalX, stepSpeed)
	walker.stepZ = Reactions.approach(walker.stepZ, stepGoalZ, stepSpeed)
	walker.gaze += (gazeGoal - walker.gaze) * math.min(1, delta * Gestures.gaze.smooth)
	walker.x, walker.z = x, z

	local goal = if walking then 1 else 0
	local fade = delta / NpcMarcheData.fadeSeconds
	walker.weight += math.clamp(goal - walker.weight, -fade, fade)

	-- Comparé au modèle réel : le serveur le replace aussi de temps en temps.
	local pivot = model:GetPivot()
	local target = CFrame.new(x + walker.stepX, walker.height, z + walker.stepZ)
		* CFrame.Angles(0, walker.yaw, 0)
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
	if not walker.listening and not GuiService.ReducedMotionEnabled then
		local share = Gestures.gaze.bodyShare
		rest.headYaw += walker.gaze * (1 - share)
		rest.torsoYaw += walker.gaze * share
		-- Geste du métier, d'autant plus faible que le PNJ marche.
		local trade = if Vivant ~= nil then Vivant.famille(walker.trade) else walker.trade
		Gestures.apply(trade, now + walker.variation.offset, rest, 1 - walker.weight)
		Reactions.applyGreeting(rest, walker.greetStrength * (1 - walker.weight), now)
	end
	if walker.weight <= 0 then
		return rest
	end
	local walk =
		Marche.walkPose(NpcMarcheData, walker.cycle + walker.variation.phase, walker.variation)
	if walker.skirt then
		Marche.limitLegs(walk, NpcMarcheData.longSkirt.swing)
	end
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
-- Drapeau `pnjVivants` : candidats du plus proche au plus lointain, et plafond.
local candidates: { Model } = {}
local budget = 0

local function refresh()
	local folder = Workspace:FindFirstChild("Npcs")
	local camera = Workspace.CurrentCamera
	local settings = NpcMarcheData.client
	for model in walkers do
		if folder == nil or model.Parent ~= folder then
			walkers[model], distances[model] = nil, nil
			if Gestes ~= nil then
				Gestes.oublier(model)
			end
		end
	end
	table.clear(animated)
	if folder == nil or camera == nil then
		NpcBubbles.stop()
		return
	end
	local near: { Model } = {}
	-- Membres des scènes à deux, pour les bulles de conversation (attributs SceneKey et SceneSlot posés par NpcService).
	local scenePairs: { [string]: NpcBubbles.Pair } = {}
	for _, model in folder:GetChildren() do
		if not model:IsA("Model") then
			continue
		end
		local sceneKey = model:GetAttribute("SceneKey")
		if typeof(sceneKey) == "string" then
			local pair = scenePairs[sceneKey]
			if pair == nil then
				pair = { first = nil, second = nil }
				scenePairs[sceneKey] = pair
			end
			if model:GetAttribute("SceneSlot") == 1 then
				pair.first = model
			elseif model:GetAttribute("SceneSlot") == 2 then
				pair.second = model
			end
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
	budget = math.min(settings.maxAnimated, QualityController.maxNpcAnimated())
	if Vivant ~= nil then
		-- Le choix suit la caméra à chaque image (voir `visibles`).
		candidates = near
		budget = math.min(budget, Vivant.reglages.maxAnimes)
	else
		for i = 1, math.min(budget, #near) do
			animated[near[i]] = true
		end
	end
	local character = Players.LocalPlayer.Character
	NpcBubbles.update(
		scenePairs,
		if character then character:GetPivot().Position else nil,
		os.clock()
	)
end

local function visibles(): { [Model]: boolean }
	local camera = Workspace.CurrentCamera
	if Vivant == nil or camera == nil then
		return animated
	end
	local size = camera.ViewportSize
	return Vivant.choisir(candidates, function(model: Model)
		return distances[model] or math.huge
	end, function(model: Model)
		local at = camera:WorldToViewportPoint(model:GetPivot().Position)
		return Vivant.aLEcran(at.X, at.Y, at.Z, size.X, size.Y)
	end, budget)
end

-- Lance la boucle : mouvement des PNJ proches (toutes les rondes dans moveRange), animation des
-- plus proches seulement ; au-delà, rien ne tourne. Aucune écriture vers le serveur.
function NpcMarcheController.start()
	local settings = NpcMarcheData.client
	local sinceRefresh = settings.refresh
	local sinceFar = 0
	CombatController.onChange(function(name: string)
		if FIGHT_EVENTS[name] then
			lastFightAt = os.clock()
		end
	end)
	RunService.PreRender:Connect(function(delta: number)
		sinceRefresh += delta
		sinceFar += delta
		if sinceRefresh >= settings.refresh then
			sinceRefresh = 0
			refresh()
		end
		local farStep = sinceFar >= settings.farInterval
		local now = os.clock()
		local shown = visibles()
		local reduced = Gestes ~= nil and Gestes.reduit()
		for model, walker in walkers do
			local distance = distances[model]
			if distance == nil then
				continue
			end
			if shown[model] then
				NpcMarcheController.update(walker, delta, true)
				if reduced and walker.weight <= 0 then
					-- Mouvements réduits : immobile à l'arrêt, la marche seule reste (sinon il glisserait).
					if walker.animating then
						walker.animating = false
						NpcMarcheController.relax(walker)
						if Gestes ~= nil then
							Gestes.oublier(model)
						end
					end
				else
					NpcMarcheController.apply(walker.joints, NpcMarcheController.pose(walker, now))
					walker.animating = true
					if Gestes ~= nil and not reduced then
						Gestes.animer(walker :: any, delta, now, distance)
					end
				end
			else
				if walker.animating then
					-- Sorti de la zone d'animation : le corps se fige au repos.
					walker.animating = false
					NpcMarcheController.relax(walker)
					if Gestes ~= nil then
						Gestes.oublier(model)
					end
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
