--!strict
-- Joue les mises en scène de combat décrites dans data/combat/fx/<catégorie>.lua : pour chaque coup
-- de l'enchaînement (swing = l'élan, hit = l'impact) et chaque compétence (cast, release, impact),
-- une liste de couches datées (FxSpec). Les couleurs viennent de l'arme : même mise en scène pour
-- toute une catégorie, seule la palette change.
--
-- Clés de coup : "m1_1", "m1_2"… et l'identifiant de la compétence ("percee"…).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local FxSpec = require(Shared.data.combat.FxSpec)
local FxData = require(Shared.data.combat.FxData)
local VfxPlayer = require(script.Parent.Parent.VfxPlayer)
local AnimPlayer = require(script.Parent.AnimPlayer)
local CombatFx = require(script.Parent.CombatFx)
local FxKit = require(script.Parent.FxKit)
local FxParticles = require(script.Parent.FxParticles)
local SfxController = require(script.Parent.Parent.SfxController)

local FxDirector = {}

local UP = Vector3.yAxis
local WHITE = Color3.new(1, 1, 1)
local DARK = Color3.fromRGB(12, 10, 18)

export type Env = {
	category: string,
	theme: string?,
	character: Model,
	own: boolean,
	look: CombatFx.Look,
	target: Vector3?, -- point d'impact ou de visée
	tip: (() -> Vector3)?, -- bout de l'arme
}

-- Phase décrite pour (catégorie, clé, phase), ou nil : l'appelant garde alors l'ancien effet.
function FxDirector.phase(category: string, key: string, phase: string): FxSpec.Phase?
	local set = FxData.get(category)
	local move = set and set[key]
	return move and move[phase]
end

local function colorOf(look: CombatFx.Look, name: string?, default: string): Color3
	local key = name or default
	if key == "primary" then
		return look.primary
	elseif key == "secondary" then
		return look.secondary
	elseif key == "glow" then
		return look.glow
	elseif key == "dark" then
		return DARK
	end
	return WHITE
end

local function rootOf(character: Model): BasePart?
	local root = character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

local function flatForward(root: BasePart): Vector3
	local look = root.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	return if flat.Magnitude > 0.01 then flat.Unit else Vector3.zAxis
end

local function anchor(layer: FxSpec.Layer, env: Env, root: BasePart): Vector3
	local at = layer.at or "self"
	local forward = flatForward(root)
	local n = layer.n or 4
	if at == "tip" then
		return if env.tip then env.tip() else root.Position + forward * 2
	elseif at == "target" then
		return env.target or (root.Position + forward * n)
	elseif at == "front" then
		return root.Position + forward * n
	elseif at == "ground_front" then
		return (CombatFx.ground(root.Position + forward * n))
	elseif at == "ground_target" then
		return (CombatFx.ground(env.target or (root.Position + forward * n)))
	end
	return root.Position
end

-- Direction de l'effet : vers la cible si elle existe, sinon devant le personnage.
local function aimOf(env: Env, root: BasePart, from: Vector3): Vector3
	if env.target then
		local offset = env.target - from
		local flat = Vector3.new(offset.X, 0, offset.Z)
		if flat.Magnitude > 1 then
			return flat.Unit
		end
	end
	return flatForward(root)
end

local function play(layer: FxSpec.Layer, env: Env)
	local root = rootOf(env.character)
	if not root then
		return
	end
	local fx = layer.fx
	local own = env.own
	local look = env.look
	local at = anchor(layer, env, root)
	local aim = aimOf(env, root, at)
	local color = colorOf(look, layer.c, "primary")
	local color2 = colorOf(look, layer.c2, "glow")
	local function v(name: string): number
		return FxSpec.value(layer, name)
	end
	if fx == "flash" then
		FxParticles.burst(
			"flash",
			1,
			{
				position = at,
				color = color2,
				color2 = color,
				size = v("size") * look.scale,
				life = v("life"),
			}
		)
	elseif fx == "ring" then
		FxParticles.burst(if v("flat") >= 0.5 then "groundRing" else "ring", 1, {
			position = if v("flat") >= 0.5 then CombatFx.ground(at) + UP * 0.15 else at,
			color = color2,
			color2 = color,
			size = v("radius") * 2 * look.scale,
			life = v("life"),
			opacity = 0.9,
		})
	elseif fx == "shock" then
		CombatFx.shockwave(CombatFx.ground(at), v("radius") * look.scale, look, own)
	elseif fx == "sparks" then
		FxParticles.burst("spark", math.floor(v("count")), {
			position = at,
			color = color2,
			color2 = color,
			size = v("size"),
			life = v("life"),
			speed = v("speed"),
			spread = v("spread"),
			gravity = v("gravity"),
			direction = aim,
		})
	elseif fx == "streaks" then
		FxKit.streaks(
			at,
			aim,
			math.floor(v("count")),
			v("length"),
			v("spread"),
			v("speed"),
			v("life"),
			color,
			own
		)
	elseif fx == "slash" then
		local sign = if layer.side == "left" then -1 else 1
		FxKit.slash(
			at + UP * v("lift") * 0.3,
			aim,
			v("length") * look.scale,
			v("width"),
			v("roll") * sign,
			color,
			color2,
			v("life"),
			own
		)
	elseif fx == "cross" then
		FxKit.cross(
			at + UP * v("lift"),
			aim,
			v("length") * look.scale,
			v("width"),
			color,
			color2,
			v("life"),
			own
		)
	elseif fx == "bolt" then
		local count = math.floor(v("count"))
		for i = 1, count do
			local spread = math.rad(v("spread"))
			local dir = (CFrame.lookAt(Vector3.zero, aim) * CFrame.Angles(
				math.random() * spread - spread / 2,
				math.random() * spread - spread / 2,
				0
			)).LookVector
			local from = at + UP * 0.5
			FxKit.bolt(
				from,
				from + dir * v("length"),
				v("jitter"),
				v("width"),
				color,
				color2,
				v("life"),
				own
			)
			if i > 3 then
				break
			end
		end
	elseif fx == "shards" then
		FxKit.shards(at, math.floor(v("count")), v("length"), v("speed"), v("life"), color, own)
	elseif fx == "dust" then
		FxParticles.burst("dust", math.floor(v("count")), {
			position = CombatFx.ground(at) + UP * 0.4,
			color = color:Lerp(WHITE, 0.3),
			size = v("size"),
			life = v("life"),
			opacity = 0.35,
			speed = v("speed"),
			spread = 90,
			gravity = -1,
		})
	elseif fx == "debris" then
		CombatFx.debris(at, math.floor(v("count")), v("power"), own)
	elseif fx == "fissure" then
		CombatFx.fissure(
			CombatFx.ground(at),
			aim,
			v("length"),
			math.floor(v("branches")),
			look,
			own
		)
	elseif fx == "scorch" then
		CombatFx.scorch(at, v("radius"), look, own)
	elseif fx == "circle" then
		CombatFx.circle(CombatFx.ground(at), v("radius"), v("life"), look, own)
	elseif fx == "afterimage" then
		CombatFx.afterimage(env.character, look, own)
	elseif fx == "light" then
		if CombatFx.detail(at, own) >= 3 then
			FxParticles.light(at, color:Lerp(color2, 0.4), v("range"), v("brightness"), v("life"))
		end
	elseif fx == "shake" then
		if own then
			VfxPlayer.shake(root.Position, v("power"), v("life"))
		end
	elseif fx == "hitstop" then
		if own then
			AnimPlayer.freeze(env.character, v("life"))
		end
	elseif fx == "fov" then
		if own then
			FxKit.fov(v("amount"), v("life"))
		end
	elseif fx == "tint" then
		if own then
			FxKit.tint(color, v("strength"), v("life"))
		end
	elseif fx == "vignette" then
		if own then
			FxKit.vignette(v("strength"), v("life"))
		end
	elseif fx == "wave" then
		CombatFx.wave(
			root.Position + UP * 0.5,
			aim,
			v("range"),
			v("width"),
			v("speed"),
			v("cross") >= 0.5,
			look,
			own
		)
	elseif fx == "beam" then
		local from = if env.tip then env.tip() else root.Position + UP
		CombatFx.beam(from, from + aim * v("range"), v("width"), v("life"), look, own)
	elseif fx == "nova" then
		CombatFx.nova(at, v("radius"), look.impact, look, own)
	elseif fx == "meteor" then
		CombatFx.meteor(at, v("radius"), v("fall"), look, own)
	elseif fx == "rain" then
		CombatFx.rain(at, v("radius"), math.floor(v("count")), look, own)
	elseif fx == "summon" then
		CombatFx.summon(at, v("radius"), math.floor(v("count")), look, own)
	elseif fx == "cone" then
		CombatFx.cone(root.Position, aim, v("length"), v("angle"), look, own)
	elseif fx == "projectile" then
		local from = if env.tip then env.tip() else root.Position + UP
		CombatFx.projectile(
			from,
			from + aim * v("range"),
			"magic",
			v("speed"),
			look,
			v("heavy") >= 0.5,
			own
		)
	elseif fx == "charge" then
		CombatFx.charge(function()
			return if env.tip then env.tip() else root.Position + UP
		end, v("life"), look, own)
	end
end

-- Dernier coup ou brique joué par chaque personnage : l'impact (venu du serveur) s'y rattache.
local lastMove: { [Model]: { category: string, key: string, kind: string } } = setmetatable(
	{},
	{ __mode = "k" }
) :: any

function FxDirector.remember(character: Model, category: string, key: string, kind: string)
	lastMove[character] = { category = category, key = key, kind = kind }
end

local function sound(env: Env, key: string, phase: string, position: Vector3?)
	local at = if env.own then nil else position
	SfxController.custom(`{env.category}.{key}.{phase}`, at, env.own)
	if env.theme then
		SfxController.custom(`elem.{env.theme}.{phase}`, at, env.own, 0.55)
	end
end

-- Joue une phase d'un coup (couches + sons). Renvoie vrai si une mise en scène existe : sinon
-- l'appelant garde l'effet historique.
function FxDirector.fire(env: Env, key: string, phase: string): boolean
	local spec = FxDirector.phase(env.category, key, phase)
	local root = rootOf(env.character)
	sound(env, key, phase, if root then (env.target or root.Position) else nil)
	if not spec then
		return false
	end
	FxDirector.run(spec, env)
	return true
end

-- Impact reçu du serveur à `position` : rejoue la phase d'impact du dernier coup de `character`.
function FxDirector.hit(
	character: Model?,
	look: CombatFx.Look,
	theme: string?,
	position: Vector3,
	own: boolean
): boolean
	local last = character and lastMove[character]
	if not character or not last then
		return false
	end
	local env: Env = {
		category = last.category,
		theme = theme,
		character = character,
		own = own,
		look = look,
		target = position,
		tip = nil,
	}
	return FxDirector.fire(env, last.key, if last.kind == "m1" then "hit" else "impact")
end

-- Joue toutes les couches d'une phase. Une couche qui échoue n'empêche pas les suivantes.
function FxDirector.run(phase: FxSpec.Phase, env: Env)
	for _, layer in phase.layers do
		local function fire()
			local ok, err = (pcall :: any)(play, layer, env)
			if not ok then
				warn(`[RobloxForge] FxDirector {layer.fx} : {err}`)
			end
		end
		if layer.t > 0 then
			task.delay(layer.t, fire)
		else
			fire()
		end
	end
end

return FxDirector
