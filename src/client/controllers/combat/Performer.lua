--!strict
-- Joue une action de combat sur n'importe quel personnage : animation, puis effets et sons
-- déclenchés par les marqueurs de l'AnimDef. Le joueur local et les autres passent par ici.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared.data.combat.Balance)
local Bricks = require(Shared.data.combat.Bricks)
local Categories = require(Shared.data.combat.Categories)
local Moveset = require(Shared.logic.combat.Moveset)
local Profiles = require(Shared.logic.combat.Profiles)
local AnimPlayer = require(script.Parent.AnimPlayer)
local CombatFx = require(script.Parent.CombatFx)
local FxDirector = require(script.Parent.FxDirector)
local GestesClasse = require(script.Parent.GestesClasse)
local SfxController = require(script.Parent.Parent.SfxController)
local VfxPlayer = require(script.Parent.Parent.VfxPlayer)

export type Context = {
	character: Model,
	own: boolean,
	category: string,
	family: string,
	side: string, -- main qui tient l'arme dans l'animation
	length: number,
	sounds: string,
	theme: string?,
	fxKey: string?, -- "m1_n" (coup de l'enchaînement) ou identifiant de brique
	fxKind: string?, -- "m1" | "brick"
	slot: string?, -- "slot_r" | "slot_f" | "slot_g" : touche de la compétence en cours
	hitCount: number?,
	hitTotal: number?,
	look: CombatFx.Look,
	aim: Vector3,
	heavy: boolean,
	params: { [string]: any },
	brick: string?,
	onHit: ((kind: string) -> ())?,
	onMove: ((distance: number, duration: number) -> ())?,
	speed: number?, -- multiplicateur de l'action en cours
	alive: (() -> boolean)?, -- faux dès qu'une autre action (ou la mort) a pris la place
}

local Performer = {}

local UP = Vector3.yAxis

-- Chaque nouvelle action invalide la suite de la précédente (briques enchaînées).
local tokens: { [Model]: number } = setmetatable({}, { __mode = "k" }) :: any

local function renew(character: Model): number
	local token = (tokens[character] or 0) + 1
	tokens[character] = token
	return token
end

local function rootOf(character: Model): BasePart?
	local root = character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

local function forward(root: BasePart): Vector3
	local look = root.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	return if flat.Magnitude > 0.01 then flat.Unit else Vector3.new(0, 0, -1)
end

-- Bout de l'arme tenue (ou la main à défaut).
function Performer.tip(character: Model): Vector3
	for _, child in character:GetChildren() do
		if child:IsA("Model") then
			local core = child:FindFirstChild("Core")
			local tip = core and core:FindFirstChild("TrailTip")
			if tip and tip:IsA("Attachment") then
				return tip.WorldPosition
			end
		end
	end
	local root = rootOf(character)
	return if root then root.Position + forward(root) * 2 else Vector3.zero
end

local function sound(context: Context, name: string)
	local root = rootOf(context.character)
	SfxController.combat(
		name,
		if context.own then nil elseif root then root.Position else nil,
		context.own
	)
end

-- Environnement des mises en scène : personnage, palette, bout de l'arme et point visé.
local function fxEnv(context: Context, target: Vector3?): FxDirector.Env
	return {
		category = context.category,
		theme = context.theme,
		character = context.character,
		own = context.own,
		look = context.look,
		target = target,
		tip = function()
			return Performer.tip(context.character)
		end,
	}
end

local function number(context: Context, field: string, default: number): number
	local value = context.params[field]
	return if type(value) == "number" then value else default
end

-- Tir ou projectile magique depuis l'arme vers une cible.
local function shoot(context: Context, target: Vector3, heavy: boolean)
	local from = Performer.tip(context.character)
	local family = context.family
	local kind = if family == "bow" then "arrow" elseif family == "crossbow" then "bolt" else "magic"
	local speed = Balance.projectileSpeed[kind]
	CombatFx.projectile(from, target, kind, speed, context.look, heavy, context.own, function()
		if heavy or kind == "magic" then
			CombatFx.impact(target, context.look, heavy, context.own)
		end
	end)
	if family == "bow" then
		sound(context, if heavy then "shootHeavy" else "shoot")
	elseif family == "crossbow" then
		sound(context, "bolt")
		if heavy then
			sound(context, "shootHeavy")
		end
	else
		sound(context, if heavy then "castHeavy" else "cast")
	end
	sound(context, context.sounds)
end

-- Cible d'un tir : le point visé, limité à la portée et jamais derrière le tireur.
local function shotTarget(context: Context, root: BasePart, range: number): Vector3
	local origin = root.Position
	local offset = context.aim - origin
	local flat = Vector3.new(offset.X, 0, offset.Z)
	local look = forward(root)
	if flat.Magnitude < 3 or flat.Unit:Dot(look) < 0.2 then
		return origin + look * range * 0.8 + UP * 0.5
	end
	if flat.Magnitude > range then
		return origin + flat.Unit * range + Vector3.new(0, offset.Y, 0)
	end
	return context.aim
end

local AIMED = { meteor = true, channel = true, rain = true, ground_shot = true, summon = true }

local function areaCenter(context: Context, root: BasePart, range: number): Vector3
	local offset = context.aim - root.Position
	local flat = Vector3.new(offset.X, 0, offset.Z)
	if flat.Magnitude > range then
		return root.Position + flat.Unit * range
	end
	return context.aim
end

-- Effets nommés par les données (marqueurs ImpactVfx).
local EFFECTS: { [string]: (context: Context, root: BasePart, look: Vector3) -> () } = {
	projectile = function(context, root)
		if context.brick == "ground_shot" then
			shoot(context, areaCenter(context, root, 36), false)
		elseif context.brick == "spin_shot" then
			local angle = math.random() * math.pi * 2
			shoot(
				context,
				root.Position + Vector3.new(math.cos(angle), 0, math.sin(angle)) * 16,
				false
			)
		else
			shoot(
				context,
				shotTarget(context, root, if context.family == "staff" then 36 else 45),
				false
			)
		end
	end,
	heavyProjectile = function(context, root)
		shoot(context, shotTarget(context, root, 50), true)
		if context.own then
			VfxPlayer.shake(root.Position, 0.22, 0.14)
		end
	end,
	skyShot = function(context, root, look)
		local from = Performer.tip(context.character)
		CombatFx.projectile(
			from,
			root.Position + look * 8 + UP * 34,
			"arrow",
			110,
			context.look,
			false,
			context.own
		)
		sound(context, "shoot")
	end,
	rain = function(context, root)
		CombatFx.rain(
			areaCenter(context, root, 45),
			number(context, "radius", 9),
			number(context, "count", 14),
			context.look,
			context.own
		)
	end,
	fan = function(context, root, look)
		local count = math.floor(number(context, "count", 5))
		local angle = number(context, "angle", 40)
		local from = Performer.tip(context.character)
		for i = 1, count do
			local offset = if count == 1 then 0 else (i - 1) / (count - 1) - 0.5
			local heading = CFrame.Angles(0, math.rad(offset * angle), 0):VectorToWorldSpace(look)
			CombatFx.projectile(
				from,
				root.Position + heading * 30,
				if context.family == "crossbow" then "bolt" else "arrow",
				170,
				context.look,
				false,
				context.own
			)
		end
		sound(context, "shootHeavy")
	end,
	streak = function(context, root, look)
		CombatFx.cone(root.Position + look * 2 + UP, look, 14, 14, context.look, context.own)
	end,
	cone = function(context, root, look)
		CombatFx.cone(root.Position + look * 3 + UP * 0.5, look, 9, 45, context.look, context.own)
	end,
	dash = function(context, root, look)
		CombatFx.afterimage(context.character, context.look, context.own)
		CombatFx.cone(root.Position - look, -look, 8, 25, context.look, context.own)
		sound(context, "dodge")
	end,
	burst = function(context, root, look)
		local reach = math.max(3, context.length + 1)
		CombatFx.impact(root.Position + look * reach + UP * 0.3, context.look, true, context.own)
	end,
	debris = function(context, root, look)
		CombatFx.debris(root.Position + look * 4, 10, 1, context.own)
	end,
	dust = function(context, root)
		CombatFx.debris(root.Position, 4, 0.35, context.own)
	end,
	shockwave = function(context, root, look)
		local center = if context.brick and AIMED[context.brick]
			then areaCenter(context, root, 36)
			else root.Position + look * 3
		local radius = number(context, "radius", 8)
		CombatFx.shockwave(center, radius, context.look, context.own)
		CombatFx.scorch(center, radius * 0.45, context.look, context.own)
		sound(context, "quake")
		if context.own then
			VfxPlayer.shake(center, 0.4, 0.22)
		end
	end,
	fissure = function(context, root, look)
		local branches = math.floor(number(context, "fissures", 5))
		if branches > 0 then
			CombatFx.fissure(
				root.Position + look * 2,
				look,
				number(context, "radius", 8) * 1.3,
				branches,
				context.look,
				context.own
			)
		end
	end,
	ring = function(context, root)
		CombatFx.shockwave(root.Position, number(context, "radius", 7.5), context.look, context.own)
		sound(context, context.sounds)
	end,
	wave = function(context, root, look)
		CombatFx.wave(
			root.Position + look * 2,
			look,
			number(context, "range", 20),
			number(context, "width", 5),
			number(context, "speed", 85),
			false,
			context.look,
			context.own
		)
		sound(context, "slashHeavy")
		sound(context, context.sounds)
	end,
	charge = function(context)
		local character = context.character
		CombatFx.charge(function()
			return Performer.tip(character)
		end, math.max(0.2, number(context, "charge", 0.35)), context.look, context.own)
		sound(context, "charge")
	end,
	reload = function(context)
		sound(context, "reload")
	end,
	circle = function(context, root)
		local brick = context.brick
		local center = if brick == nil or AIMED[brick]
			then areaCenter(context, root, 36)
			else root.Position
		local duration = if brick == "channel" then number(context, "duration", 1.2) + 0.4 else 1.1
		CombatFx.circle(center, number(context, "radius", 7), duration, context.look, context.own)
		sound(context, context.sounds)
	end,
	channel = function(context, root)
		local center = areaCenter(context, root, 36)
		local radius = number(context, "radius", 7)
		local ticks = math.floor(number(context, "ticks", 5))
		local duration = number(context, "duration", 1.2)
		for i = 1, ticks do
			task.delay(duration * i / (ticks + 0.5) / (context.speed or 1), function()
				if context.alive and not context.alive() then
					return
				end
				local angle = math.random() * math.pi * 2
				local spot = center
					+ Vector3.new(math.cos(angle), 0, math.sin(angle))
						* math.random()
						* radius
						* 0.8
				CombatFx.beam(spot + UP * 14, spot, 1.6, 0.22, context.look, context.own)
				CombatFx.impact(spot + UP, context.look, false, context.own)
				sound(context, context.sounds)
			end)
		end
	end,
	nova = function(context, root)
		CombatFx.nova(
			root.Position,
			number(context, "radius", 9),
			context.sounds,
			context.look,
			context.own
		)
		sound(context, "castHeavy")
		sound(context, context.sounds)
	end,
	meteor = function(context, root)
		local radius = number(context, "radius", 8)
		local center = areaCenter(context, root, 36)
		local angle = math.random() * math.pi * 2
		local spread = if number(context, "count", 1) > 1 then radius * 0.55 else 0
		local fall = 0.27 / (context.speed or 1) -- jusqu'à l'impact écrit dans la brique
		CombatFx.meteor(
			center + Vector3.new(math.cos(angle), 0, math.sin(angle)) * math.random() * spread,
			radius * 0.7,
			fall,
			context.look,
			context.own
		)
		sound(context, "cast")
		task.delay(fall, sound, context, "quake")
	end,
	beam = function(context, root, look)
		local from = Performer.tip(context.character)
		local reach = number(context, "range", 30)
		local to = root.Position + look * reach + UP * 0.5
		CombatFx.beam(from, to, number(context, "width", 3), 0.35, context.look, context.own)
		CombatFx.impact(to, context.look, true, context.own)
		sound(context, "castHeavy")
		sound(context, context.sounds)
	end,
	summon = function(context, root)
		CombatFx.summon(
			areaCenter(context, root, 36),
			number(context, "radius", 8),
			math.floor(number(context, "count", 6)),
			context.look,
			context.own
		)
		sound(context, context.sounds)
	end,
}

local function handle(context: Context, action: Moveset.Action, marker: any)
	local root = rootOf(context.character)
	if not root then
		return
	end
	local look = forward(root)
	local name = marker.name
	if name == "TrailOn" then
		CombatFx.trail(context.character, context.look, true)
	elseif name == "TrailOff" then
		CombatFx.trail(context.character, context.look, false)
	elseif name == "Sfx" then
		if context.family == "melee" then
			sound(context, if context.heavy then "swingHeavy" else "swingLight")
		end
	elseif name == "SlashVfx" then
		if context.family == "melee" then
			local from = math.max(0, marker.t - 0.11)
			local staged = if context.fxKey and context.fxKind == "m1"
				then FxDirector.phase(context.category, context.fxKey, "swing")
				else nil
			local arcLook = context.look
			if staged and staged.arc then
				arcLook = table.clone(arcLook)
				arcLook.arc = staged.arc :: string
			end
			CombatFx.arc(
				context.character,
				action.anim,
				from,
				math.min(action.duration, marker.t + 0.035),
				arcLook,
				context.side,
				context.length,
				context.heavy
			)
			if context.fxKey and context.fxKind == "m1" then
				if not FxDirector.fire(fxEnv(context, nil), context.fxKey, "swing") then
					sound(context, if context.heavy then "slashHeavy" else "slashLight")
					sound(context, context.sounds)
				end
			else
				sound(context, if context.heavy then "slashHeavy" else "slashLight")
				sound(context, context.sounds)
			end
		end
	elseif name == "ImpactVfx" then
		local effect = EFFECTS[marker.param]
		if effect then
			effect(context, root, look)
		end
		if
			context.fxKind == "m1"
			and context.family ~= "melee"
			and context.fxKey
			and marker.param == "projectile"
		then
			FxDirector.fire(fxEnv(context, context.aim), context.fxKey, "swing")
		end
	elseif name == "RootMotion" then
		if context.onMove then
			local distance = tonumber(marker.param) or 0
			local duration = action.move and action.move.duration or 0.15
			context.onMove(distance, duration / (context.speed or 1))
		end
	elseif name == "Hit" then
		if context.onHit then
			context.onHit(marker.param)
		end
		-- Briques (compétences et ultimes) : déclenchement au premier impact, éclat final au dernier.
		if context.fxKey and context.fxKind == "brick" then
			context.hitCount = (context.hitCount or 0) + 1
			local target = if AIMED[context.brick or ""] then context.aim else nil
			if context.hitCount == 1 then
				FxDirector.fire(fxEnv(context, target), context.fxKey, "release")
			end
			if context.hitCount == (context.hitTotal or 1) then
				FxDirector.fire(
					fxEnv(context, target or (root.Position + look * 5)),
					context.fxKey,
					"impact"
				)
			end
		end
	end
end

local RELEASES = { projectile = true, heavyProjectile = true, fan = true, skyShot = true }

-- Arcs : la flèche reste encochée jusqu'au lâcher (premier marqueur de tir de l'action).
local function nock(context: Context, action: Moveset.Action, speed: number, token: number)
	if context.family ~= "bow" then
		return
	end
	for _, marker in action.anim.markers do
		if marker.name == "ImpactVfx" and RELEASES[marker.param :: any] then
			local release = marker.t / speed
			local start = release * 0.35
			task.delay(start, function()
				if tokens[context.character] == token then
					CombatFx.nock(context.character, release - start, context.look, context.own)
				end
			end)
			return
		end
	end
end

local function playAction(
	context: Context,
	action: Moveset.Action,
	speed: number,
	token: number,
	onDone: ((interrupted: boolean) -> ())?
)
	nock(context, action, speed, token)
	if context.fxKey and context.fxKind == "brick" then
		FxDirector.fire(fxEnv(context, nil), context.fxKey, "cast")
	end
	local live = table.clone(context)
	live.hitCount = 0
	live.hitTotal = #action.hits
	live.speed = speed
	live.alive = function()
		return tokens[context.character] == token
	end
	AnimPlayer.play(context.character, action.anim, {
		speed = speed,
		fade = 0.05,
		tag = "combat",
		onMarker = function(marker)
			if tokens[context.character] == token then
				handle(live, action, marker)
			end
		end,
		onDone = function(interrupted: boolean)
			CombatFx.trail(context.character, context.look, false)
			if onDone then
				onDone(interrupted)
			end
		end,
	})
end

function Performer.context(
	character: Model,
	category: string,
	weaponId: string?,
	aim: Vector3
): Context
	local profile = Profiles.get(weaponId, category)
	local moveset = Categories.get(category).moveset
	return {
		character = character,
		own = character == Players.LocalPlayer.Character,
		category = category,
		family = moveset.family,
		side = moveset.weaponSide,
		length = moveset.weaponLength,
		sounds = profile.sounds,
		theme = profile.theme,
		look = CombatFx.palette(profile),
		aim = aim,
		heavy = false,
		params = {},
		brick = nil,
		onHit = nil,
		onMove = nil,
	}
end

function Performer.combo(context: Context, index: number, speed: number)
	local set = Moveset.get(context.category)
	local action = set.combo[index]
	if not action then
		return
	end
	context.heavy = action.finisher == true
	local fxKey = `m1_{index}`
	context.fxKey = fxKey
	context.fxKind = "m1"
	FxDirector.remember(context.character, context.category, fxKey, "m1")
	playAction(context, action, speed, renew(context.character))
end

-- Capacité ou ultime : les briques se suivent, chacune à sa vitesse.
function Performer.sequence(
	context: Context,
	steps: { { brick: string, params: { [string]: any }?, speed: number? } },
	speed: number,
	onDone: (() -> ())?
)
	local token = renew(context.character)
	-- Signature de la touche (R, F ou G) : ouverture avant la première brique, finale après la dernière.
	if context.slot then
		FxDirector.fire(fxEnv(context, context.aim), context.slot, "cast")
	end
	local function step(index: number)
		local entry = steps[index]
		if not entry or tokens[context.character] ~= token then
			if context.slot and entry == nil and tokens[context.character] == token then
				FxDirector.fire(fxEnv(context, context.aim), context.slot, "impact")
			end
			if onDone then
				onDone()
			end
			return
		end
		local params = Bricks.defaults(entry.brick)
		local given: { [string]: any } = entry.params or {}
		for field, value in given do
			params[field] = value
		end
		local action = Moveset.brick(context.category, entry.brick, entry.params)
		local stepContext = table.clone(context)
		stepContext.params = params
		stepContext.brick = entry.brick
		stepContext.fxKey = entry.brick
		stepContext.fxKind = "brick"
		FxDirector.remember(context.character, context.category, entry.brick, "brick")
		stepContext.heavy = true
		playAction(stepContext, action, entry.speed or speed, token, function(interrupted: boolean)
			if not interrupted then
				step(index + 1)
			elseif onDone then
				onDone()
			end
		end)
	end
	step(1)
end

-- Animation commune (esquive, roulade, garde).
function Performer.common(context: Context, name: string, hold: boolean?)
	local set = Moveset.get(context.category)
	local anim = set.common[name]
	if not anim then
		return
	end
	renew(context.character)
	CombatFx.trail(context.character, context.look, false)
	AnimPlayer.play(
		context.character,
		anim,
		{ fade = 0.05, tag = if hold then "guard" else "combat", hold = hold }
	)
end

function Performer.dodge(context: Context, way: string, roll: boolean)
	Performer.common(context, if roll then "roll" else "dodge_" .. way, false)
	CombatFx.afterimage(context.character, context.look, context.own)
	sound(context, "dodge")
end

function Performer.guard(context: Context, active: boolean)
	if active then
		Performer.common(context, "block", true)
		sound(context, "guard")
	else
		AnimPlayer.stop(context.character, 0.1, "guard")
	end
end

-- Posture d'une compétence de classe, calée pour que la frappe tombe à la fin de la préparation.
local POSES: { [string]: string } = {
	slash = "first",
	sweep = "second",
	thrust = "second",
	overhead = "last",
	slam = "last",
	shoot = "first",
	aim = "last",
	cast = "first",
	raise = "last",
	guard = "block",
}

-- `id` : compétence de classe, pour son geste à elle (drapeau `animCompetences`).
function Performer.pose(character: Model, pose: string, windup: number, id: string?)
	if id and GestesClasse.jouer(character, id, windup) then
		renew(character)
		return
	end
	local set = AnimPlayer.set(character)
	local which = POSES[pose]
	if not set or not which then
		return
	end
	if which == "block" then
		local token = renew(character)
		AnimPlayer.play(character, set.common.block, { fade = 0.08, tag = "combat" })
		-- La garde boucle : on la relâche nous-mêmes, sinon elle reste jusqu'au prochain coup.
		task.delay(windup + Balance.blend.guardPose, function()
			if tokens[character] == token then
				AnimPlayer.stop(character, 0.15, "combat")
			end
		end)
		return
	end
	local action = set.combo[if which == "first"
		then 1
		elseif which == "second" then math.min(2, #set.combo)
		else #set.combo]
	local first = action.hits[1]
	local speed = if first then math.clamp(first.t / math.max(0.05, windup), 0.5, 1.6) else 1
	renew(character)
	AnimPlayer.play(character, action.anim, { speed = speed, fade = 0.08, tag = "combat" })
end

-- Posture d'une compétence d'armure (voir ArmorPoses) : joue l'animation déjà construite.
function Performer.armorPose(character: Model, def: any)
	renew(character)
	AnimPlayer.play(character, def, { fade = 0.1, tag = "combat" })
end

-- Interrompt tout (mort, changement d'arme). Le dégainage, lui, se termine.
function Performer.cancel(character: Model)
	renew(character)
	local _, _, tag = AnimPlayer.current(character)
	if tag ~= "draw" then
		AnimPlayer.stop(character, 0.1)
	end
end

return Performer
