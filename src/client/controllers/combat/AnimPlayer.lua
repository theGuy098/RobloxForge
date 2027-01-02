--!strict
-- Joue les AnimDef sur les personnages R15 (articulations AnimationConstraint ou Motor6D) en
-- écrivant Transform en PreSimulation, après l'Animator. Deux couches : la posture (attente,
-- marche, course) et l'action (coup, esquive, capacité), avec fondus, hitstop et marqueurs.
-- Transform n'est pas répliqué : chaque client anime lui-même tous les personnages.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AnimDef = require(Shared.logic.combat.AnimDef)
local Moveset = require(Shared.logic.combat.Moveset)
local Balance = require(Shared.data.combat.Balance)
local Rig = require(Shared.data.combat.Rig)
local ServerConfig = require(Shared.data.ServerConfig)
-- Drapeau `animDeplacement` : nage, escalade, air, blessure et allure de l'arme à la place des poses de Roblox.
local Corps = if (ServerConfig.features :: any).animDeplacement == true
	then require(script.Parent.DeplacementCorps)
	else nil

export type PlayOptions = {
	speed: number?,
	fade: number?,
	tag: string?,
	hold: boolean?, -- garde la dernière pose jusqu'à stop()
	onMarker: ((marker: AnimDef.AnimMarker) -> ())?,
	onDone: ((interrupted: boolean) -> ())?,
}
type Action = {
	def: AnimDef.AnimDef,
	time: number,
	speed: number,
	tag: string?,
	hold: boolean,
	marker: number,
	onMarker: ((marker: AnimDef.AnimMarker) -> ())?,
	onDone: ((interrupted: boolean) -> ())?,
}
type Actor = {
	character: Model,
	humanoid: Humanoid,
	root: BasePart,
	joints: { [string]: any },
	category: string?,
	set: Moveset.Set?,
	action: Action?,
	sample: AnimDef.Sample,
	stanceSample: AnimDef.Sample,
	shown: { [string]: CFrame }, -- dernière pose écrite
	from: { [string]: CFrame }?, -- pose de départ du fondu
	fade: number,
	fadeLength: number,
	stanceTime: number,
	gaitSample: AnimDef.Sample,
	gaitTime: number,
	move: number, -- part de la locomotion dans les jambes (0 à 1)
	freeze: number, -- hitstop restant (s)
	weight: number, -- poids global de la posture (fondu à l'équipement)
	sheathed: boolean, -- arme au dos : la posture rend la main à l'Animator
	-- Dernier Transform auquel on a ajouté une rotation, et sa valeur d'avant : si l'Animator n'a pas réécrit
	-- l'articulation entre-temps, on repart d'ici au lieu d'ajouter deux fois.
	ecrit: { [string]: CFrame },
	brut: { [string]: CFrame },
}

local AnimPlayer = {}

local LOWER = {
	RightHip = true,
	RightKnee = true,
	RightAnkle = true,
	LeftHip = true,
	LeftKnee = true,
	LeftAnkle = true,
}
-- Distances (studs) au-delà desquelles on anime moins souvent, puis plus du tout.
local FAR, TOO_FAR = 90, 220

local actors: { [Model]: Actor } = {}
local frame = 0

local function collect(character: Model): { [string]: any }
	local joints = {}
	for _, descendant in character:GetDescendants() do
		if
			(descendant:IsA("AnimationConstraint") or descendant:IsA("Motor6D"))
			and Rig.joints[descendant.Name]
		then
			joints[descendant.Name] = descendant
		end
	end
	return joints
end

local function actorFor(character: Model): Actor?
	local existing = actors[character]
	if existing then
		return existing
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root or humanoid.RigType ~= Enum.HumanoidRigType.R15 then
		return nil
	end
	local actor: Actor = {
		character = character,
		humanoid = humanoid,
		root = root :: BasePart,
		joints = collect(character),
		category = nil,
		set = nil,
		action = nil,
		sample = {},
		stanceSample = {},
		shown = {},
		from = nil,
		fade = 0,
		fadeLength = 0,
		stanceTime = 0,
		gaitSample = {},
		gaitTime = 0,
		move = 0,
		freeze = 0,
		weight = 0,
		sheathed = false,
		ecrit = {},
		brut = {},
	}
	actors[character] = actor
	return actor
end

local function toCFrame(values: { number }, scale: number): CFrame
	local rotation =
		CFrame.fromEulerAnglesYXZ(math.rad(values[1]), math.rad(values[2]), math.rad(values[3]))
	if values[4] then
		return CFrame.new(values[4] * scale, values[5] * scale, values[6] * scale) * rotation
	end
	return rotation
end

-- Rapport entre la hauteur de hanches du personnage et celle du rig de référence.
local function scaleOf(actor: Actor): number
	local height = actor.humanoid.HipHeight + actor.root.Size.Y / 2
	return math.clamp(height / -Rig.floorY, 0.5, 2)
end

local function startFade(actor: Actor, length: number)
	if length <= 0 then
		actor.from = nil
		return
	end
	actor.from = table.clone(actor.shown)
	actor.fade = 0
	actor.fadeLength = length
end

-- Plus grand écart (degrés) entre la pose affichée et la première pose d'une animation.
local function gap(actor: Actor, def: AnimDef.AnimDef): number
	local worst = 0
	for name, joint in def.keyposes[1].joints do
		local shown = actor.shown[name]
		if shown then
			local _, angle = shown:ToObjectSpace(toCFrame(joint.rot, 1)):ToAxisAngle()
			worst = math.max(worst, math.deg(math.abs(angle)))
		end
	end
	return worst
end

local function finish(actor: Actor, interrupted: boolean)
	local action = actor.action
	actor.action = nil
	if action and action.onDone then
		task.spawn(action.onDone, interrupted)
	end
end

function AnimPlayer.play(character: Model, def: AnimDef.AnimDef, options: PlayOptions?): boolean
	local actor = actorFor(character)
	if not actor then
		return false
	end
	local settings: PlayOptions = options or {}
	finish(actor, true)
	local fade = settings.fade or 0.06
	if fade > 0 then
		fade = AnimDef.blendTime(gap(actor, def), fade, Balance.blend.enter)
	end
	startFade(actor, fade)
	actor.freeze = 0
	table.clear(actor.sample)
	actor.action = {
		def = def,
		time = 0,
		speed = settings.speed or 1,
		tag = settings.tag,
		hold = settings.hold == true,
		marker = 1,
		onMarker = settings.onMarker,
		onDone = settings.onDone,
	}
	return true
end

function AnimPlayer.stop(character: Model, fade: number?, tag: string?)
	local actor = actors[character]
	if not actor or not actor.action or (tag and actor.action.tag ~= tag) then
		return
	end
	startFade(actor, fade or 0.12)
	finish(actor, true)
end

-- Hitstop : fige l'action du personnage quelques centièmes de seconde.
function AnimPlayer.freeze(character: Model, duration: number)
	local actor = actors[character]
	if actor and actor.action then
		actor.freeze = math.max(actor.freeze, duration)
	end
end

function AnimPlayer.current(character: Model): (AnimDef.AnimDef?, number, string?)
	local actor = actors[character]
	local action = actor and actor.action
	if action then
		return action.def, action.time, action.tag
	end
	return nil, 0, nil
end

-- Mise au point : fige une animation à l'instant voulu (captures de la tranche verticale).
function AnimPlayer.seek(character: Model, def: AnimDef.AnimDef, t: number)
	if AnimPlayer.play(character, def, { hold = true, fade = 0, speed = 0, tag = "seek" }) then
		local actor = actors[character]
		if actor and actor.action then
			actor.action.time = t
		end
	end
end

-- Catégorie d'arme tenue : détermine la posture. `nil` rend la main à l'Animator.
function AnimPlayer.setCategory(character: Model, category: string?)
	local actor = actorFor(character)
	if not actor or actor.category == category then
		return
	end
	actor.category = category
	actor.set = nil
	if not category then
		return
	end
	task.spawn(function()
		local set = Moveset.get(category, task.wait)
		if actor.category == category then
			actor.set = set
			startFade(actor, 0.15)
			if set.common.draw and not actor.action then
				AnimPlayer.play(character, set.common.draw, { tag = "draw" })
			end
		end
	end)
end

-- Rengaine ou dégaine, sans interrompre un coup en cours.
function AnimPlayer.sheathe(character: Model, sheathed: boolean)
	local actor = actorFor(character)
	if not actor or actor.sheathed == sheathed then
		return
	end
	actor.sheathed = sheathed
	local set = actor.set
	if not set or (actor.action and actor.action.tag ~= "draw") then
		return
	end
	local anim = if sheathed then set.common.sheath else set.common.draw
	if anim then
		AnimPlayer.play(character, anim, { tag = "draw", fade = 0.1 })
	end
end

function AnimPlayer.set(character: Model): Moveset.Set?
	local actor = actors[character]
	return actor and actor.set
end

-- États où Roblox tient tout le corps. Aucune de nos poses n'y convenait (une garde debout dans l'eau) : on y coupait
-- l'action et on rendait la main. Avec `animDeplacement`, l'eau et la paroi ont leurs poses : seules la mort et le
-- siège restent fermés. Dans l'eau un coup garde ses bras ; sur une paroi les mains sont prises, il reste coupé.
local BLOCKED = {
	[Enum.HumanoidStateType.Dead] = true,
	[Enum.HumanoidStateType.Seated] = true,
	[Enum.HumanoidStateType.Swimming] = true,
	[Enum.HumanoidStateType.Climbing] = true,
}
local FERME = {
	[Enum.HumanoidStateType.Dead] = true,
	[Enum.HumanoidStateType.Seated] = true,
}
local AIRBORNE = {
	[Enum.HumanoidStateType.Freefall] = true,
	[Enum.HumanoidStateType.Jumping] = true,
}

local function update(actor: Actor, dt: number, loin: boolean?)
	local humanoid = actor.humanoid
	local state = humanoid:GetState()
	local set = actor.set
	local action = actor.action
	-- Le geste de la mort (GesteVieController) est le seul à jouer sur un corps tombé.
	local gisant = action ~= nil and action.tag == "vie_mort"
	local dep = nil
	if Corps ~= nil and humanoid.Health > 0 and not FERME[state] then
		if state == Enum.HumanoidStateType.Climbing and action ~= nil then
			startFade(actor, 0.12)
			finish(actor, true)
			action = actor.action
		end
		dep = Corps.avancer({
			humanoid = humanoid,
			root = actor.root,
			joints = actor.joints,
			category = actor.category,
			arme = set ~= nil and not actor.sheathed,
			action = action ~= nil,
			loin = loin == true,
		}, state, dt)
	end
	if (BLOCKED[state] or humanoid.Health <= 0) and not gisant and dep == nil then
		finish(actor, true)
		actor.weight = 0
		table.clear(actor.shown)
		return
	end
	if not set and not action and not actor.from and dep == nil then
		return
	end

	local velocity = actor.root.AssemblyLinearVelocity
	local speed = math.sqrt(velocity.X * velocity.X + velocity.Z * velocity.Z)
	local moving = if AIRBORNE[state] then 1 else math.clamp((speed - 0.5) / 7, 0, 1)
	actor.move += (moving - actor.move) * math.min(1, dt * 10)

	-- Avance de l'action et marqueurs.
	if action then
		if actor.freeze > 0 then
			actor.freeze -= dt
		else
			action.time += dt * action.speed
		end
		local markers = action.def.markers
		while action.marker <= #markers and markers[action.marker].t <= action.time do
			local marker = markers[action.marker]
			action.marker += 1
			if action.onMarker then
				task.spawn(action.onMarker, marker)
			end
		end
		if not action.def.looped and not action.hold and action.time >= action.def.duration then
			-- Une pose finale éloignée de la garde revient plus lentement (pas de fin brutale).
			local blend = Balance.blend
			local rest = if set and not actor.sheathed then gap(actor, set.common.idle) else 0
			startFade(actor, AnimDef.blendTime(rest, blend.leaveMin, blend.leaveMax))
			finish(actor, false)
			action = actor.action -- brique suivante : pas d'image en garde entre les deux
		else
			action = actor.action -- un marqueur a pu lancer autre chose
		end
	end

	-- Posture : attente sur place ; en marche ou en course, haut du corps seulement.
	local stance: AnimDef.Sample? = nil
	local overlay: AnimDef.Sample? = nil
	if set and not actor.sheathed then
		actor.stanceTime += dt
		stance = AnimDef.sample(set.common.idle, actor.stanceTime, actor.stanceSample)
		if actor.move > 0.02 then
			local gait = if speed > 19 then set.common.run else set.common.walk
			local rate = if speed > 19 then speed / 24 else speed / 14
			actor.gaitTime += dt * math.clamp(rate, 0.6, 1.4)
			overlay = AnimDef.sample(gait, actor.gaitTime, actor.gaitSample)
		end
	end

	local posed: AnimDef.Sample? = nil
	if action then
		posed = AnimDef.sample(action.def, math.min(action.time, action.def.duration), actor.sample)
	end

	local fade = 1
	if actor.from then
		actor.fade += dt
		fade = math.clamp(actor.fade / actor.fadeLength, 0, 1)
		fade = fade * fade * (3 - 2 * fade)
	end

	local animator = humanoid:FindFirstChildOfClass("Animator")
	local throttled = animator ~= nil and animator.EvaluationThrottled
	local scale = scaleOf(actor)
	local move = actor.move
	local upperOnly = action ~= nil and action.def.priority == "Movement"

	for name, joint in actor.joints do
		if joint.Parent == nil then
			actor.joints = collect(actor.character) -- apparence rechargée
			break
		end
		local walking: CFrame = joint.Transform -- pose de l'Animator (locomotion)
		local ajout = if dep ~= nil then dep.ajout[name] else nil
		local brut: any = actor.brut[name]
		if ajout ~= nil and brut ~= nil and walking == actor.ecrit[name] then
			walking = brut
		end
		local target: CFrame? = nil
		if posed and posed[name] then
			target = toCFrame(posed[name], scale)
		elseif stance and stance[name] then
			target = toCFrame(stance[name], scale)
			if overlay and overlay[name] then
				target = toCFrame(stance[name], scale):Lerp(toCFrame(overlay[name], scale), move)
			end
		end
		local place = if dep ~= nil then dep.pose[name] else nil
		if dep ~= nil and place ~= nil then
			local part = dep.part[name]
			walking = walking:Lerp(place, part)
			target = if target ~= nil then target:Lerp(place, part) else walking
		end
		if not target then
			-- Rien à montrer (arme rangée ou retirée) : on rend la main à l'Animator en fondu.
			local last = actor.from and actor.from[name]
			if last and fade < 1 and not throttled then
				local blended = last:Lerp(walking, fade)
				actor.shown[name] = blended
				joint.Transform = if ajout ~= nil then blended * ajout else blended
			else
				actor.shown[name] = nil
				if ajout ~= nil then
					local somme = walking * ajout
					actor.brut[name], actor.ecrit[name] = walking, somme
					joint.Transform = somme
				end
			end
			continue
		end
		-- Jambes et bassin rejoignent la locomotion quand le personnage se déplace.
		if not throttled and move > 0.01 then
			if LOWER[name] then
				target = target:Lerp(walking, move)
			elseif name == "Root" then
				-- Pendant une action, le bassin garde un peu de la torsion du coup.
				local twist = if posed and posed[name] and not upperOnly then 0.7 else 1
				local turned = target:Lerp(walking, move * twist)
				target = CFrame.new(target.Position:Lerp(walking.Position, move)) * turned.Rotation
			end
		end
		local from = actor.from and actor.from[name]
		if from and fade < 1 then
			target = from:Lerp(target, fade)
		elseif actor.from and not from and fade < 1 and not throttled then
			target = walking:Lerp(target, fade)
		end
		actor.shown[name] = target
		joint.Transform = if ajout ~= nil then target * ajout else target
	end
	if fade >= 1 then
		actor.from = nil
	end
end

local started = false

function AnimPlayer.start()
	if started then
		return
	end
	started = true
	local localPlayer = Players.LocalPlayer
	RunService.PreSimulation:Connect(function(dt: number)
		frame += 1
		debug.profilebegin("AnimPlayer.step")
		local camera = workspace.CurrentCamera
		local eye = if camera then camera.CFrame.Position else Vector3.zero
		for character, actor in actors do
			if not character.Parent or not actor.root.Parent then
				finish(actor, true)
				actors[character] = nil
				continue
			end
			if character ~= localPlayer.Character then
				local distance = (actor.root.Position - eye).Magnitude
				if distance > TOO_FAR then
					continue
				end
				if distance > FAR then
					if frame % 2 == 0 then
						update(actor, dt * 2, true)
					else
						-- Sans mise à jour, on réécrit la dernière pose pour éviter le clignotement.
						for name, joint in actor.joints do
							local shown = actor.shown[name]
							if shown then
								joint.Transform = shown
							end
						end
					end
					continue
				end
			end
			update(actor, dt)
		end
		debug.profileend()
	end)
end

return AnimPlayer
