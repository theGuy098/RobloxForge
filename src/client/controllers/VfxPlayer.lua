--!strict
-- Joue un effet au format de shared/logic/Vfx.lua avec des éléments intégrés uniquement
-- (ParticleEmitter, Beam, Trail, Part néon, PointLight, textures rbxasset).
-- Tout est local au client, nettoyé automatiquement, limité en nombre et réduit sur mobile.

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local RetoursCombat = require(ReplicatedStorage:WaitForChild("Shared").logic.RetoursCombat)
local ServerConfig = require(ReplicatedStorage:WaitForChild("Shared").data.ServerConfig)
local VfxRules = require(ReplicatedStorage:WaitForChild("Shared").logic.VfxRules)
local VfxTexture = require(ReplicatedStorage:WaitForChild("Shared").logic.VfxTexture)
local VfxPool = require(script.Parent.VfxPool)
local QualityController = require(script.Parent.QualitySafe)

export type Context = {
	caster: BasePart?,
	tint: Color3?,
	casterPosition: Vector3,
	target: BasePart?,
	targetPosition: Vector3?,
	area: Vector3?,
}

-- Ce qu'une couche reçoit pour se construire.
type Build = {
	layer: any,
	context: Context,
	color: Color3,
	color2: Color3,
	size: number,
	duration: number,
	count: number,
	speed: number,
	loop: boolean,
	-- Enregistre un objet à détruire (après sa durée, ou à l'arrêt d'une aura).
	keep: (instance: Instance, life: number) -> (),
}

local VfxPlayer = {}

local quality =
	VfxRules.quality(UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled)
local active = 0
VfxPool.setBudget(quality.maxParts)
-- Plafond de particules vivantes : suit le préréglage de qualité courant (100 / 150 / 280 / 400).
VfxPool.setParticleCapProvider(function(): number
	return VfxRules.particleCap((QualityController :: any).current())
end)

local PATH = "rbxasset://textures/particles/"

type Look = {
	texture: string,
	engine: string, -- texture du moteur d'origine (repli, et texture des faisceaux)
	squash: number,
	emission: number,
	spin: number,
	gravity: number,
	grid: number?, -- planche animée (côté de la grille) quand la texture dessinée est en place
}

local function look(
	texture: string,
	squash: number,
	emission: number,
	spin: number,
	gravity: number
): Look
	return {
		texture = PATH .. texture,
		engine = PATH .. texture,
		squash = squash,
		emission = emission,
		spin = spin,
		gravity = gravity,
	}
end

local LOOKS: { [string]: Look } = {
	spark = look("sparkles_main.dds", 0, 1, 120, 0),
	smoke = look("smoke_main.dds", 0, 0.25, 40, 2),
	flame = look("fire_main.dds", 0, 0.85, 60, 6),
	shard = look("sparkles_main.dds", 0.3, 0.9, 200, -10),
	orb = look("explosion01_implosion_main.dds", 0, 1, 0, 0),
	leaf = look("explosion01_implosion_main.dds", 1.1, 0.5, 220, -4),
	rune = look("forcefield_vortex_main.dds", 0, 1, 90, 0),
	bolt = look("explosion01_implosion_main.dds", 1.4, 1, 0, 0),
	drop = look("explosion01_implosion_main.dds", 0.8, 0.6, 0, -28),
	feather = look("sparkles_main.dds", 1.2, 0.6, 70, -2),
}

-- Textures dessinées (data/VfxTextures.lua) : elles remplacent celle du moteur dès que leur
-- identifiant est rempli ; sinon la table reste exactement celle ci-dessus.
for name, item in LOOKS do
	item.texture = VfxTexture.forSlot("player", name, item.texture)
	item.grid = VfxTexture.flipbookGrid("player", name)
end

local function toColor(value: any, fallback: Color3): Color3
	if type(value) == "table" and value[1] and value[2] and value[3] then
		return Color3.fromRGB(value[1], value[2], value[3])
	end
	return fallback
end

local function num(value: any, fallback: number): number
	return if type(value) == "number" then value else fallback
end

local folder: Folder? = nil

local function container(): Folder
	local current = folder
	if current == nil or current.Parent == nil then
		local created = Instance.new("Folder")
		created.Name = "VfxClient"
		created.Parent = Workspace
		folder = created
		return created
	end
	return current
end

---------------------------------------------------------------------------------------------------
-- Animations et suivi d'une cible.

local function animate(duration: number, step: (alpha: number) -> boolean?)
	local started = os.clock()
	local connection: RBXScriptConnection
	connection = RunService.RenderStepped:Connect(function()
		local alpha = math.clamp((os.clock() - started) / duration, 0, 1)
		local ok, stop = pcall(step, alpha)
		if not ok or stop == true or alpha >= 1 then
			connection:Disconnect()
		end
	end)
end

-- Déplace `part` avec `leader` tant que les deux existent ; détruit `part` si le meneur disparaît.
local function follow(part: BasePart, leader: BasePart, offset: Vector3)
	local connection: RBXScriptConnection
	connection = RunService.RenderStepped:Connect(function()
		if part.Parent == nil then
			connection:Disconnect()
		elseif not leader:IsDescendantOf(Workspace) then
			connection:Disconnect()
			part:Destroy()
		else
			part.CFrame = CFrame.new(leader.Position + offset)
		end
	end)
end

---------------------------------------------------------------------------------------------------
-- Points d'ancrage.

local function weaponOf(caster: BasePart?): BasePart?
	local character = caster and caster.Parent
	local model = character and character:FindFirstChild("HeldWeapon")
	local core = model and model:FindFirstChild("Core")
	return if core and core:IsA("BasePart") then core else nil
end

local function casterPosition(context: Context): Vector3
	local caster = context.caster
	return if caster and caster.Parent then caster.Position else context.casterPosition
end

local function targetPosition(context: Context): Vector3
	local target = context.target
	if target and target.Parent then
		return target.Position
	end
	local fallback = context.targetPosition
	if fallback then
		return fallback
	end
	local caster = context.caster
	return casterPosition(context) + (if caster then caster.CFrame.LookVector * 8 else Vector3.zero)
end

local function groundBelow(position: Vector3, context: Context): Vector3
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignored: { Instance } = { container(), VfxPool.folder() }
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(ignored, player.Character)
		end
	end
	if context.caster then
		table.insert(ignored, context.caster)
	end
	if context.target then
		table.insert(ignored, context.target)
	end
	params.FilterDescendantsInstances = ignored
	local hit = Workspace:Raycast(position + Vector3.new(0, 2, 0), Vector3.new(0, -40, 0), params)
	return if hit then hit.Position + Vector3.new(0, 0.15, 0) else position - Vector3.new(0, 2.8, 0)
end

-- Position de l'ancre et, si elle bouge, la pièce à suivre.
local function anchorOf(anchor: string, context: Context): (Vector3, BasePart?)
	local caster = context.caster
	if anchor == "target" then
		return targetPosition(context), context.target
	elseif anchor == "weapon" then
		local weapon = weaponOf(caster)
		if weapon then
			return weapon.Position, weapon
		end
		return casterPosition(context), caster
	elseif anchor == "area" then
		return groundBelow(context.area or targetPosition(context), context), nil
	elseif anchor == "ground" then
		if caster and caster.Parent then
			return groundBelow(caster.Position, context), caster
		end
		return groundBelow(context.area or casterPosition(context), context), nil
	end
	return casterPosition(context), caster
end

---------------------------------------------------------------------------------------------------
-- Briques.

local function hidden(position: Vector3, size: Vector3?): Part
	local part = Instance.new("Part")
	part.Name = "Vfx"
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Transparency = 1
	part.Size = size or Vector3.new(0.2, 0.2, 0.2)
	part.CFrame = CFrame.new(position)
	part.Parent = container()
	return part
end

local function neon(position: Vector3, size: Vector3, color: Color3, transparency: number): Part
	local part = hidden(position, size)
	part.Material = Enum.Material.Neon
	part.Color = color
	part.Transparency = transparency
	return part
end

local function attachment(part: BasePart, offset: CFrame): Attachment
	local item = Instance.new("Attachment")
	item.CFrame = offset
	item.Parent = part
	return item
end

local function fade(from: number): NumberSequence
	return NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.12, from),
		NumberSequenceKeypoint.new(0.65, math.min(1, from + 0.25)),
		NumberSequenceKeypoint.new(1, 1),
	})
end

local function emitter(
	parent: Instance,
	texture: string,
	build: Build,
	size: number
): ParticleEmitter
	local style = LOOKS[texture] or LOOKS.spark
	local item = Instance.new("ParticleEmitter")
	item.Texture = style.texture
	if style.grid ~= nil then
		item.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4
		item.FlipbookMode = Enum.ParticleFlipbookMode.OneShot
		item.FlipbookStartRandom = false
	end
	-- Départ vif, milieu, fin qui refroidit : plus de relief qu'un simple dégradé à deux couleurs.
	item.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, build.color),
		ColorSequenceKeypoint.new(0.4, build.color:Lerp(build.color2, 0.7)),
		ColorSequenceKeypoint.new(1, build.color2:Lerp(Color3.new(0, 0, 0), 0.25)),
	})
	item.LightEmission = style.emission
	item.LightInfluence = 0
	item.Brightness = 2
	item.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, size * 0.5),
		NumberSequenceKeypoint.new(0.3, size),
		NumberSequenceKeypoint.new(1, size * 0.15),
	})
	item.Transparency = fade(0.05)
	item.Squash = NumberSequence.new(style.squash)
	item.Rotation = if style.squash > 1 then NumberRange.new(-30, 30) else NumberRange.new(0, 360)
	item.RotSpeed = NumberRange.new(-style.spin, style.spin)
	item.Acceleration = Vector3.new(0, style.gravity, 0)
	if texture == "bolt" then
		item.Orientation = Enum.ParticleOrientation.VelocityParallel
	end
	item.Rate = 0
	item.Parent = parent
	return item
end

local function glow(parent: Instance, color: Color3, range: number, brightness: number): PointLight
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = math.clamp(range, 4, 40)
	light.Brightness = brightness
	light.Shadows = false
	light.Parent = parent
	return light
end

-- Vrai si le lanceur de l'effet est le personnage du joueur local.
local function isOwn(context: Context): boolean
	local character = Players.LocalPlayer.Character
	local caster = context.caster
	return character ~= nil and caster ~= nil and caster:IsDescendantOf(character)
end

-- Gerbe ponctuelle, aussi utilisée à l'impact des projectiles.
local function burstAt(build: Build, position: Vector3, count: number, spread: number)
	local size = math.clamp(0.35 + build.size * 0.22, 0.4, 2.2)
	local part = hidden(position, Vector3.one * math.clamp(spread * 0.3, 0.2, 5))
	local life = math.clamp(build.duration, 0.25, 1.6)
	local speed = if build.speed > 0 then build.speed else 6 + build.size * 1.5
	local main = emitter(part, build.layer.texture, build, size)
	main.Lifetime = NumberRange.new(life * 0.55, life)
	main.Speed = NumberRange.new(speed * 0.45, speed)
	main.SpreadAngle = Vector2.new(180, 180)
	main.Drag = 4
	main.Shape = Enum.ParticleEmitterShape.Sphere
	-- Gerbe principale puis étincelles : les deux comptent dans le plafond de particules.
	local granted =
		VfxPool.reserveParticles(count + math.ceil(count / 2), life, isOwn(build.context))
	local mainCount = math.min(count, granted)
	if mainCount > 0 then
		main:Emit(mainCount)
	end
	-- Petites étincelles rapides pour le relief.
	local sparks = emitter(part, "spark", build, size * 0.4)
	sparks.Lifetime = NumberRange.new(life * 0.3, life * 0.7)
	sparks.Speed = NumberRange.new(speed, speed * 1.7)
	sparks.SpreadAngle = Vector2.new(180, 180)
	sparks.Drag = 5
	if granted - mainCount > 0 then
		sparks:Emit(granted - mainCount)
	end
	local light = glow(part, build.color, spread * 3, 3)
	animate(0.35, function(alpha)
		light.Brightness = 3 * (1 - alpha)
		return nil
	end)
	build.keep(part, life + 0.2)
end

-- Cercle lumineux lisse : deux faisceaux en demi-cercle (courbes de Bézier).
local function makeRing(
	part: BasePart,
	color: Color3,
	color2: Color3
): (number, number, number) -> ()
	local arcs: { { a: Attachment, b: Attachment, beam: Beam, side: number } } = {}
	for _, side in { 1, -1 } do
		local a = attachment(part, CFrame.new())
		local b = attachment(part, CFrame.new())
		local beam = Instance.new("Beam")
		beam.Attachment0 = a
		beam.Attachment1 = b
		beam.Color = ColorSequence.new(color, color2)
		beam.LightEmission = 1
		beam.LightInfluence = 0
		beam.Brightness = 3
		beam.Segments = 24
		beam.FaceCamera = true
		beam.Parent = part
		table.insert(arcs, { a = a, b = b, beam = beam, side = side })
	end
	return function(radius: number, width: number, transparency: number)
		for _, arc in arcs do
			local side = arc.side
			arc.a.CFrame =
				CFrame.fromMatrix(Vector3.new(radius, 0, 0), Vector3.zAxis * side, Vector3.yAxis)
			arc.b.CFrame =
				CFrame.fromMatrix(Vector3.new(-radius, 0, 0), -Vector3.zAxis * side, Vector3.yAxis)
			arc.beam.CurveSize0 = radius * 4 / 3
			arc.beam.CurveSize1 = radius * 4 / 3
			arc.beam.Width0 = width
			arc.beam.Width1 = width
			arc.beam.Transparency = NumberSequence.new(math.clamp(transparency, 0, 1))
		end
	end
end

local function straightBeam(
	a: Attachment,
	b: Attachment,
	parent: Instance,
	color: Color3,
	color2: Color3,
	texture: string?
): Beam
	local beam = Instance.new("Beam")
	beam.Attachment0 = a
	beam.Attachment1 = b
	beam.Color = ColorSequence.new(color, color2)
	beam.LightEmission = 1
	beam.LightInfluence = 0
	beam.Brightness = 3
	beam.FaceCamera = true
	beam.Segments = 12
	if texture then
		beam.Texture = VfxTexture.forSlot("player", "beam", (LOOKS[texture] or LOOKS.spark).engine)
		beam.TextureLength = 4
		beam.TextureSpeed = 3
		beam.TextureMode = Enum.TextureMode.Wrap
	end
	beam.Parent = parent
	return beam
end

local function addTrail(
	part: BasePart,
	a: Attachment,
	b: Attachment,
	build: Build,
	life: number
): Trail
	local trail = Instance.new("Trail")
	trail.Attachment0 = a
	trail.Attachment1 = b
	trail.Color = ColorSequence.new(build.color, build.color2)
	trail.LightEmission = 1
	trail.LightInfluence = 0
	trail.Brightness = 2.5
	trail.Lifetime = life
	trail.MinLength = 0.05
	trail.FaceCamera = false
	trail.Transparency = NumberSequence.new(0.1, 1)
	trail.WidthScale = NumberSequence.new(1, 0.2)
	-- Traînée dessinée : étirée sur toute la longueur ; sans identifiant, couleur unie comme avant.
	local drawn = VfxTexture.custom(VfxTexture.keyFor("player", "trail"))
	if drawn ~= nil then
		trail.Texture = drawn
		trail.TextureMode = Enum.TextureMode.Stretch
		trail.TextureLength = 1
	end
	trail.Parent = part
	return trail
end

---------------------------------------------------------------------------------------------------
-- Les 12 sortes de couches.

local KINDS: { [string]: (build: Build) -> () } = {}

function KINDS.burst(build: Build)
	local position = anchorOf(build.layer.anchor, build.context)
	if build.layer.anchor == "area" or build.layer.anchor == "ground" then
		position += Vector3.new(0, 1, 0)
	end
	burstAt(build, position, math.max(4, build.count), build.size)
end

function KINDS.aura(build: Build)
	local position, leader = anchorOf(build.layer.anchor, build.context)
	local onWeapon = build.layer.anchor == "weapon" and leader ~= nil
	local box = if onWeapon
		then Vector3.new(0.8, 0.8, 1.8)
		else Vector3.new(3, 4, 3) * math.clamp(build.size, 1, 4)
	if build.layer.anchor == "ground" or build.layer.anchor == "area" then
		box = Vector3.new(math.max(3, build.size), 0.4, math.max(3, build.size))
	end
	local part = hidden(position, box)
	local size = math.clamp(build.size, 0.25, 1.6) * (if onWeapon then 0.75 else 1)
	local particles = emitter(part, build.layer.texture, build, size)
	particles.Shape = Enum.ParticleEmitterShape.Box
	particles.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	particles.Lifetime = NumberRange.new(0.7, 1.4)
	particles.Speed = NumberRange.new(0.4, 1.6)
	particles.EmissionDirection = Enum.NormalId.Top
	particles.SpreadAngle = Vector2.new(25, 25)
	particles.Acceleration = Vector3.new(0, 1.5, 0)
	particles.Rate = math.clamp(build.count, 3, 20)
	glow(part, build.color, if onWeapon then 7 else 9, 0.9)
	if leader then
		follow(part, leader, position - leader.Position)
	end
	if build.loop then
		build.keep(part, math.huge)
	else
		task.delay(build.duration, function()
			particles.Enabled = false
		end)
		build.keep(part, build.duration + 1.5)
	end
end

function KINDS.ring(build: Build)
	local position, leader = anchorOf(build.layer.anchor, build.context)
	if build.layer.anchor == "caster" or build.layer.anchor == "target" then
		position -= Vector3.new(0, 2.2, 0)
	end
	local part = hidden(position)
	local outer = makeRing(part, build.color, build.color2)
	local inner = makeRing(part, build.color2, build.color)
	local radius = math.max(1, build.size / 2)
	local width = math.clamp(radius * 0.12, 0.2, 1)
	if leader then
		follow(part, leader, position - leader.Position)
	end
	if build.loop then
		outer(radius, width, 0.35)
		inner(radius * 0.7, width * 0.5, 0.55)
		build.keep(part, math.huge)
		return
	end
	animate(build.duration, function(alpha)
		local appear = math.min(1, alpha * 5)
		local gone = math.max(0, (alpha - 0.7) / 0.3)
		local pulse = 1 + 0.05 * math.sin(alpha * 20)
		outer(radius * appear * pulse, width, 0.1 + gone)
		inner(radius * 0.7 * appear / pulse, width * 0.5, 0.35 + gone)
		return nil
	end)
	build.keep(part, build.duration + 0.1)
end

function KINDS.shockwave(build: Build)
	local position = anchorOf(build.layer.anchor, build.context)
	if build.layer.anchor ~= "area" and build.layer.anchor ~= "ground" then
		position -= Vector3.new(0, 1.8, 0)
	end
	local part = hidden(position)
	local ring = makeRing(part, build.color, build.color2)
	local echo = makeRing(part, build.color2, build.color)
	local radius = math.max(2, build.size / 2)
	local dust = emitter(part, "smoke", build, math.clamp(radius * 0.15, 0.6, 2))
	dust.Lifetime = NumberRange.new(0.4, 0.8)
	dust.Speed = NumberRange.new(radius * 1.2, radius * 2)
	dust.SpreadAngle = Vector2.new(4, 180)
	dust.EmissionDirection = Enum.NormalId.Front
	dust.Transparency = fade(0.5)
	dust.Drag = 3
	local puffs = VfxRules.scaleCount(14, quality.particleScale * QualityController.particleScale())
	local allowed = VfxPool.reserveParticles(puffs, 0.8, isOwn(build.context))
	if allowed > 0 then
		dust:Emit(allowed)
	end
	local light = glow(part, build.color, radius * 2, 3)
	animate(build.duration, function(alpha)
		local eased = 1 - (1 - alpha) ^ 3
		ring(0.3 + radius * eased, math.max(0.15, (1 - alpha) * 1.6), alpha ^ 2)
		echo(0.2 + radius * eased * 0.72, math.max(0.1, (1 - alpha) * 0.8), 0.3 + alpha * 0.7)
		light.Brightness = 3 * (1 - alpha)
		return nil
	end)
	build.keep(part, build.duration + 0.8)
end

function KINDS.beam(build: Build)
	local from = casterPosition(build.context)
	local to = targetPosition(build.context)
	local start = hidden(from)
	local finish = hidden(to)
	local a = attachment(start, CFrame.new())
	local b = attachment(finish, CFrame.new())
	local width = math.clamp(build.size * 0.35, 0.4, 3)
	local halo = straightBeam(a, b, start, build.color, build.color2, build.layer.texture)
	local core = straightBeam(a, b, start, Color3.new(1, 1, 1), build.color)
	glow(finish, build.color, 14, 3)
	animate(build.duration, function(alpha)
		local swell = math.min(1, alpha * 8) * (1 - alpha ^ 3)
		halo.Width0 = width * swell
		halo.Width1 = width * swell * 1.3
		core.Width0 = width * swell * 0.35
		core.Width1 = width * swell * 0.35
		halo.Transparency = NumberSequence.new(0.15 + alpha * 0.6)
		core.Transparency = NumberSequence.new(alpha ^ 2)
		local caster, target = build.context.caster, build.context.target
		if caster and caster.Parent then
			start.CFrame = CFrame.new(caster.Position)
		end
		if target and target.Parent then
			finish.CFrame = CFrame.new(target.Position)
		end
		return nil
	end)
	burstAt(build, to, math.max(5, math.floor(build.count / 2)), 2)
	build.keep(start, build.duration + 0.1)
	build.keep(finish, build.duration + 0.1)
end

-- Arc balayé devant le lanceur, plus la traînée de l'arme tenue.
-- Couleur de la lame et de la traînée selon la rareté de l'arme tenue (attribut WeaponRarity).
local RARITY_TRAIL: { [string]: Color3 } = {
	commun = Color3.fromRGB(230, 230, 230),
	rare = Color3.fromRGB(90, 150, 255),
	epique = Color3.fromRGB(170, 90, 240),
	legendaire = Color3.fromRGB(255, 205, 60),
}
local function rarityBuild(build: Build, caster: BasePart?): Build
	-- La rareté est publiée sur le personnage, pas sur la pièce qui lance l'effet.
	local character = caster and caster.Parent
	local rarity = if character then character:GetAttribute("WeaponRarity") else nil
	local color = if type(rarity) == "string" then RARITY_TRAIL[rarity] else nil
	if color == nil then
		return build
	end
	local shaded = table.clone(build)
	shaded.color = color
	shaded.color2 = color:Lerp(Color3.new(1, 1, 1), 0.4)
	return shaded
end
function KINDS.trail(build: Build)
	local context = build.context
	local caster = context.caster
	build = rarityBuild(build, caster)
	local origin = casterPosition(context)
	local forward = targetPosition(context) - origin
	forward = Vector3.new(forward.X, 0, forward.Z)
	if forward.Magnitude < 0.1 then
		forward = if caster then caster.CFrame.LookVector else Vector3.new(0, 0, -1)
	end
	local base = CFrame.lookAt(origin, origin + forward.Unit)
	local radius = math.clamp(2.5 + build.size * 0.6, 3, 7)
	local thickness = math.clamp(build.size * 0.5, 0.9, 2.6)
	local swing = math.clamp(build.duration * 0.6, 0.14, 0.35)

	local blade = hidden(origin)
	local inner = attachment(blade, CFrame.new(0, 0, -(radius - thickness)))
	local outer = attachment(blade, CFrame.new(0, 0, -radius))
	addTrail(blade, inner, outer, build, 0.22)
	local sparks =
		emitter(outer, build.layer.texture, build, math.clamp(build.size * 0.18, 0.3, 0.9))
	sparks.Lifetime = NumberRange.new(0.2, 0.45)
	sparks.Speed = NumberRange.new(1, 4)
	sparks.SpreadAngle = Vector2.new(60, 60)
	sparks.Rate = math.clamp(build.count, 6, 40) / swing
	animate(swing, function(alpha)
		local eased = 1 - (1 - alpha) ^ 2
		local center = if caster and caster.Parent then caster.Position else origin
		blade.CFrame = CFrame.new(center + Vector3.new(0, 0.4, 0))
			* base.Rotation
			* CFrame.Angles(0, 0, math.rad(-18))
			* CFrame.Angles(0, math.rad(-85 + 170 * eased), 0)
		if alpha >= 1 then
			sparks.Enabled = false
		end
		return nil
	end)
	build.keep(blade, swing + 0.6)

	local weapon = weaponOf(caster)
	local tip = weapon and weapon:FindFirstChild("TrailTip")
	local foot = weapon and weapon:FindFirstChild("TrailBase")
	if weapon and tip and foot and tip:IsA("Attachment") and foot:IsA("Attachment") then
		local trail = addTrail(weapon, tip, foot, build, 0.3)
		build.keep(trail, build.duration + 0.4)
	end
end

function KINDS.orbit(build: Build)
	local position, leader = anchorOf(build.layer.anchor, build.context)
	local onWeapon = build.layer.anchor == "weapon" and leader ~= nil
	local amount = math.clamp(if build.count > 0 then build.count else 3, 2, 6)
	local diameter = math.clamp(build.size, 0.25, 1.2) * (if onWeapon then 0.6 else 1)
	local radius = if onWeapon then 0.9 else 2.6 + diameter
	local turn = math.clamp(if build.speed > 0 then build.speed * 0.5 else 3.5, 1.5, 9)
	local orbs: { Part } = {}
	for _ = 1, amount do
		local orb = neon(position, Vector3.one * diameter * 0.6, build.color2, 0.15)
		orb.Shape = Enum.PartType.Ball
		local up = attachment(orb, CFrame.new(0, diameter * 0.3, 0))
		local down = attachment(orb, CFrame.new(0, -diameter * 0.3, 0))
		addTrail(orb, up, down, build, 0.28)
		local particles = emitter(orb, build.layer.texture, build, diameter)
		particles.Lifetime = NumberRange.new(0.2, 0.5)
		particles.Speed = NumberRange.new(0, 0.5)
		particles.Rate = 8 * quality.particleScale
		table.insert(orbs, orb)
		build.keep(orb, if build.loop then math.huge else build.duration)
	end
	local started = os.clock()
	local center = position
	local connection: RBXScriptConnection
	connection = RunService.RenderStepped:Connect(function()
		local elapsed = os.clock() - started
		local first: Part? = orbs[1]
		local alive = first ~= nil and first.Parent ~= nil
		if not alive or (not build.loop and elapsed > build.duration) then
			connection:Disconnect()
			return
		end
		if leader and leader.Parent then
			center = leader.Position
		end
		for i, orb in orbs do
			local angle = elapsed * turn + i / amount * math.pi * 2
			local lift = math.sin(elapsed * 2.5 + i * 2) * (if onWeapon then 0.25 else 0.8)
			orb.CFrame = CFrame.new(
				center + Vector3.new(math.cos(angle) * radius, lift, math.sin(angle) * radius)
			)
		end
	end)
end

function KINDS.column(build: Build)
	local position = anchorOf(build.layer.anchor, build.context)
	if build.layer.anchor ~= "area" and build.layer.anchor ~= "ground" then
		position = groundBelow(position, build.context)
	end
	local width = math.clamp(build.size * 0.7, 1.2, 8)
	local height = math.clamp(build.size * 3, 10, 24)
	local part = hidden(position)
	local bottom = attachment(part, CFrame.new())
	local top = attachment(part, CFrame.new(0, height, 0))
	local halo = straightBeam(bottom, top, part, build.color, build.color2)
	local core = straightBeam(bottom, top, part, build.color2, Color3.new(1, 1, 1), "spark")
	local base = hidden(position + Vector3.new(0, 0.3, 0), Vector3.new(width, 0.2, width))
	local rising = emitter(base, build.layer.texture, build, math.clamp(build.size * 0.2, 0.4, 1.4))
	rising.Shape = Enum.ParticleEmitterShape.Box
	rising.EmissionDirection = Enum.NormalId.Top
	rising.Lifetime = NumberRange.new(0.6, 1.1)
	rising.Speed = NumberRange.new(height * 0.5, height * 0.9)
	rising.Acceleration = Vector3.zero
	rising.Rate = math.max(8, build.count) / math.max(0.4, build.duration) * 1.5
	local light = glow(base, build.color, width * 4, 3)
	animate(build.duration, function(alpha)
		local open = math.min(1, alpha * 6)
		local gone = math.max(0, (alpha - 0.55) / 0.45)
		halo.Width0 = width * open * (1 - gone * 0.7)
		halo.Width1 = width * open * 0.6 * (1 - gone * 0.7)
		core.Width0 = width * open * 0.4 * (1 - gone)
		core.Width1 = width * open * 0.2 * (1 - gone)
		halo.Transparency = NumberSequence.new(0.45 + gone * 0.55, 1)
		core.Transparency = NumberSequence.new(0.2 + gone * 0.8, 1)
		light.Brightness = 3 * (1 - alpha)
		if alpha >= 0.8 then
			rising.Enabled = false
		end
		return nil
	end)
	build.keep(part, build.duration + 0.1)
	build.keep(base, build.duration + 1.2)
end

function KINDS.flash(build: Build)
	local position = anchorOf(build.layer.anchor, build.context)
	local part = hidden(position)
	local life = math.clamp(build.duration, 0.1, 1)
	local size = math.clamp(build.size * 1.4, 2, 14)
	local halo = emitter(part, "orb", build, size)
	halo.Lifetime = NumberRange.new(life, life)
	halo.Speed = NumberRange.new(0, 0)
	halo.ZOffset = 1
	halo.Transparency = fade(0.3)
	halo:Emit(2)
	local light = glow(part, build.color, build.size * 5, 6)
	animate(life, function(alpha)
		light.Brightness = 6 * (1 - alpha) ^ 2
		return nil
	end)
	build.keep(part, life + 0.1)
end

function KINDS.sweep(build: Build)
	local ctx = build.context :: any
	local origin = casterPosition(build.context)
	local direction = ctx.direction
	if typeof(direction) ~= "Vector3" or direction.Magnitude < 0.01 then
		direction = Vector3.new(0, 0, -1)
	end
	local flat = Vector3.new(direction.X, 0, direction.Z).Unit
	local range = math.clamp(num(ctx.range, 5), 2, 12)
	local arc = math.rad(math.clamp(num(ctx.angle, 90), 30, 240))
	local segments = 8
	local step = arc / segments
	local blades = {}
	for _i = 1, segments do
		local blade = neon(origin, Vector3.new(0.25, 0.25, range), build.color, 0.7)
		blade.Name = "Sweep"
		table.insert(blades, blade)
		build.keep(blade, build.duration + 0.1)
	end
	animate(build.duration, function(alpha)
		local head = -arc / 2 + arc * alpha
		local left = 1 - alpha ^ 2
		for i, blade in blades do
			local angle = head - (i - 1) * step
			if angle < -arc / 2 or left <= 0 then
				blade.Transparency = 1
			else
				local dir = CFrame.Angles(0, angle, 0):VectorToWorldSpace(flat)
				local mid = origin + dir * (range / 2)
				blade.CFrame = CFrame.lookAt(mid, mid + dir)
				blade.Transparency = math.clamp(0.7 + (i - 1) * 0.04 + (1 - left) * 0.3, 0, 1)
			end
		end
		return nil
	end)
end

function KINDS.projectile(build: Build)
	local from = casterPosition(build.context) + Vector3.new(0, 1, 0)
	local to = targetPosition(build.context)
	local distance = (to - from).Magnitude
	local travel = if build.speed > 0 then distance / build.speed else build.duration
	travel = math.clamp(travel, 0.12, math.max(0.2, build.duration))
	local diameter = math.clamp(build.size * 0.6, 0.35, 2.5)
	local ball = neon(from, Vector3.one * diameter, build.color2, 0.1)
	ball.Shape = Enum.PartType.Ball
	local up = attachment(ball, CFrame.new(0, diameter * 0.45, 0))
	local down = attachment(ball, CFrame.new(0, -diameter * 0.45, 0))
	local trail = addTrail(ball, up, down, build, 0.25)
	trail.FaceCamera = true
	local wake = emitter(ball, build.layer.texture, build, diameter * 1.3)
	wake.Lifetime = NumberRange.new(0.2, 0.45)
	wake.Speed = NumberRange.new(0, 2)
	wake.SpreadAngle = Vector2.new(180, 180)
	wake.Rate = math.max(10, build.count) / travel
	glow(ball, build.color, 12, 2)
	local arc = math.min(4, distance * 0.08)
	animate(travel, function(alpha)
		local target = build.context.target
		if target and target.Parent then
			to = target.Position
		end
		local position = from:Lerp(to, alpha) + Vector3.new(0, math.sin(alpha * math.pi) * arc, 0)
		ball.CFrame = CFrame.new(position)
		if alpha >= 1 then
			ball.Transparency = 1
			wake.Enabled = false
			burstAt(
				build,
				to,
				VfxRules.scaleCount(12, quality.particleScale * QualityController.particleScale()),
				2
			)
		end
		return nil
	end)
	build.keep(ball, travel + 0.6)
end

function KINDS.decal(build: Build)
	local position, leader = anchorOf(build.layer.anchor, build.context)
	if build.layer.anchor == "caster" or build.layer.anchor == "target" then
		position = groundBelow(position, build.context)
	end
	local radius = math.max(1, build.size / 2)
	local disc = neon(position, Vector3.new(0.1, radius * 2, radius * 2), build.color, 1)
	disc.Shape = Enum.PartType.Cylinder
	disc.CFrame = CFrame.new(position) * CFrame.Angles(0, 0, math.pi / 2)
	local edge = hidden(position + Vector3.new(0, 0.15, 0))
	local ring = makeRing(edge, build.color2, build.color)
	local motes =
		hidden(position + Vector3.new(0, 0.3, 0), Vector3.new(radius * 1.4, 0.2, radius * 1.4))
	local particles =
		emitter(motes, build.layer.texture, build, math.clamp(radius * 0.12, 0.35, 1.2))
	particles.Shape = Enum.ParticleEmitterShape.Box
	particles.EmissionDirection = Enum.NormalId.Top
	particles.Lifetime = NumberRange.new(0.6, 1.2)
	particles.Speed = NumberRange.new(0.5, 2.5)
	particles.Acceleration = Vector3.zero
	particles.Rate = math.max(6, build.count) * quality.particleScale
	if leader and build.loop then
		local function offsetFrom(part: BasePart): Vector3
			return part.Position - leader.Position
		end
		follow(edge, leader, offsetFrom(edge))
		follow(motes, leader, offsetFrom(motes))
		disc:Destroy()
	end
	if build.loop then
		ring(radius, 0.25, 0.4)
		build.keep(edge, math.huge)
		build.keep(motes, math.huge)
		if disc.Parent then
			disc.Transparency = 0.82
			build.keep(disc, math.huge)
		end
		return
	end
	animate(build.duration, function(alpha)
		local appear = math.min(1, alpha * 6)
		local gone = math.max(0, (alpha - 0.65) / 0.35)
		disc.Transparency = 1 - 0.22 * appear * (1 - gone)
		ring(radius * (0.6 + 0.4 * appear), math.clamp(radius * 0.07, 0.2, 0.7), 0.15 + gone * 0.85)
		if alpha >= 0.7 then
			particles.Enabled = false
		end
		return nil
	end)
	build.keep(disc, build.duration)
	build.keep(edge, build.duration + 0.1)
	build.keep(motes, build.duration + 1.2)
end

-- Confort : secousse et éclair se coupent avec les attributs VfxShake / VfxFlash du joueur
-- (false = désactivé), et la secousse suit aussi le réglage « réduire les mouvements » de Roblox.
local function comfort(name: string): boolean
	return Players.LocalPlayer:GetAttribute(name) ~= false
end

local shakeUntil, shakeStrength = 0, 0

local function shake(position: Vector3, strength: number, duration: number)
	local character = Players.LocalPlayer.Character
	if character == nil or not comfort("VfxShake") or VfxPool.reducedMotion() then
		return
	end
	local near = (position - character:GetPivot().Position).Magnitude
	if near > 30 then
		return
	end
	local now = os.clock()
	local power = math.clamp(strength, 0.08, 0.5) * (1 - near / 40)
	shakeStrength = if now < shakeUntil then math.max(shakeStrength, power) else power
	shakeUntil = math.max(shakeUntil, now + math.clamp(duration, 0.08, 0.3))
end

local flashEffect: ColorCorrectionEffect? = nil
local flashStarted = 0

-- Connexion du fondu du flash : créée à la demande, coupée dès que le flash est fini.
local flashConnection: RBXScriptConnection? = nil

local function stopFlashFade()
	local connection = flashConnection
	if connection then
		connection:Disconnect()
		flashConnection = nil
	end
end

local function startFlashFade()
	if flashConnection then
		return
	end
	flashConnection = RunService.RenderStepped:Connect(function()
		local current = flashEffect
		if current == nil or current.Parent == nil or not current.Enabled then
			stopFlashFade()
			return
		end
		local alpha = (os.clock() - flashStarted) / 0.18
		if alpha >= 1 then
			current.Enabled = false
			stopFlashFade()
		else
			current.Brightness = 0.14 * (1 - alpha)
		end
	end)
end

-- Drapeau `retoursCombat` : deux éclats d'écran par seconde au plus, tous confondus.
local flashLimiter = RetoursCombat.newLimiter(RetoursCombat.FLASHES_PER_SECOND)

local function retours(): boolean
	return (ServerConfig.features :: any).retoursCombat == true
end

-- Bref éclaircissement de l'écran.
local function screenFlash(color: Color3)
	local camera = Workspace.CurrentCamera
	if camera == nil or not comfort("VfxFlash") or VfxPool.reducedMotion() then
		return
	end
	if retours() and not flashLimiter.allow(os.clock()) then
		return
	end
	local previous = flashEffect
	local current: ColorCorrectionEffect
	if previous and previous.Parent == camera then
		current = previous
	else
		current = Instance.new("ColorCorrectionEffect")
		current.Name = "VfxFlash"
		current.Parent = camera
		flashEffect = current
	end
	flashStarted = os.clock()
	current.TintColor = Color3.new(1, 1, 1):Lerp(color, 0.15)
	current.Brightness = 0.14
	current.Enabled = true
	startFlashFade()
end

local bigEffect: ColorCorrectionEffect? = nil
local bigToken = 0

-- Gros impact (critique fort, arc de boss brisé) : éclat blanc et silhouettes sombres, un dixième de
-- seconde. Coupé par le réglage VfxFlash et en mouvements réduits ; partage le plafond des éclats.
function VfxPlayer.bigImpact()
	local camera = Workspace.CurrentCamera
	if camera == nil or not retours() then
		return
	end
	if not comfort("VfxFlash") or VfxPool.reducedMotion() or not flashLimiter.allow(os.clock()) then
		return
	end
	local previous = bigEffect
	local effect: ColorCorrectionEffect
	if previous and previous.Parent == camera then
		effect = previous
	else
		effect = Instance.new("ColorCorrectionEffect")
		effect.Name = "BigImpact"
		effect.Parent = camera
		bigEffect = effect
	end
	effect.Brightness = 0.22
	effect.Contrast = 0.7
	effect.Saturation = -0.85
	effect.Enabled = true
	bigToken += 1
	local token = bigToken
	task.delay(0.1, function()
		if token == bigToken then
			effect.Enabled = false
		end
	end)
end

-- Secousse et éclair réutilisés par le combat (mêmes réglages de confort).
VfxPlayer.shake = shake
VfxPlayer.flash = screenFlash

function KINDS.shake(build: Build)
	shake(targetPosition(build.context), build.size * 0.4, build.duration)
end

RunService:BindToRenderStep("VfxShake", Enum.RenderPriority.Camera.Value + 1, function()
	local camera = Workspace.CurrentCamera
	local remaining = shakeUntil - os.clock()
	if camera == nil or remaining <= 0 then
		return
	end
	local power = shakeStrength * math.min(1, remaining * 6)
	camera.CFrame *= CFrame.new((math.random() - 0.5) * power, (math.random() - 0.5) * power, 0)
end)

---------------------------------------------------------------------------------------------------

local function run(layer: any, context: Context, keep: (Instance, number) -> (), loop: boolean)
	local kind = KINDS[layer.kind]
	if kind == nil then
		return
	end
	local tint = context.tint
	local color = if typeof(tint) == "Color3"
		then tint
		else toColor(layer.color, Color3.new(1, 1, 1))
	local build: Build = {
		layer = layer,
		context = context,
		color = color,
		color2 = toColor(layer.color2, color:Lerp(Color3.new(1, 1, 1), 0.35)),
		size = num(layer.size, 2),
		duration = math.clamp(num(layer.duration, 0.5), 0.05, 6),
		count = VfxRules.scaleCount(
			num(layer.count, 0),
			quality.particleScale * QualityController.particleScale()
		),
		speed = num(layer.speed, 0),
		loop = loop,
		keep = keep,
	}
	local ok, err = pcall(function(): any
		kind(build)
		return nil
	end)
	if not ok then
		warn(`[RobloxForge] effet « {tostring(layer.kind)} » : {err}`)
	end
end

local function layersOf(effect: any): { any }
	if type(effect) ~= "table" or type(effect.layers) ~= "table" then
		return {}
	end
	return effect.layers
end

local function distanceToCamera(position: Vector3): number
	local camera = Workspace.CurrentCamera
	return if camera then (camera.CFrame.Position - position).Magnitude else 0
end

-- Vrai si le budget et la distance permettent de montrer quelque chose pour ce contexte.
function VfxPlayer.canPlay(context: Context): boolean
	local distance = math.min(
		distanceToCamera(casterPosition(context)),
		distanceToCamera(targetPosition(context))
	)
	return VfxRules.canPlay(quality, distance, active, isOwn(context))
end

-- Joue un effet ponctuel. Sans effet (clé absente), trop loin ou budget plein : ne fait rien.
-- `offset` : attente avant le début (préparation d'une compétence).
function VfxPlayer.play(effect: any, context: Context, offset: number?)
	local layers = layersOf(effect)
	if #layers == 0 or not VfxPlayer.canPlay(context) then
		return
	end
	local motif = effect.motif
	local limit = if motif and motif.ultimate
		then VfxRules.ultimateLimit - VfxRules.windupLimit
		else VfxRules.impactLimit
	local wait = offset or 0
	local longest = 0
	local function keep(instance: Instance, life: number)
		Debris:AddItem(instance, RetoursCombat.debrisLife(life))
	end
	for _, layer in layers do
		if type(layer) ~= "table" then
			continue
		end
		local delay, duration = VfxRules.clampLayer(layer.delay, layer.duration, limit)
		local short = table.clone(layer)
		short.duration = duration
		local start = wait + delay
		longest = math.max(longest, start + duration)
		if start > 0 then
			task.delay(start, run, short, context, keep, false)
		else
			run(short, context, keep, false)
		end
	end
	active += 1
	task.delay(longest + 0.3, function()
		active -= 1
	end)
end

-- Secousse et éclair d'un gros coup. L'éclair est réservé aux coups du joueur lui-même.
function VfxPlayer.heavyImpact(context: Context, position: Vector3, color: Color3, strong: boolean)
	shake(position, if strong then 0.45 else 0.28, if strong then 0.28 else 0.18)
	if isOwn(context) or strong then
		local character = Players.LocalPlayer.Character
		if character and (position - character:GetPivot().Position).Magnitude < 45 then
			screenFlash(color)
		end
	end
end

-- Position au sol sous un point.
function VfxPlayer.ground(position: Vector3, context: Context): Vector3
	return groundBelow(position, context)
end

-- Part de la densité des mises en scène selon l'appareil.
function VfxPlayer.density(): number
	return quality.density
end

-- Attache un effet permanent (aura). Renvoie la fonction qui l'arrête.
function VfxPlayer.attach(effect: any, context: Context): () -> ()
	local owned: { Instance } = {}
	local stopped = false
	local function keep(instance: Instance, life: number)
		if life == math.huge then
			if stopped then
				instance:Destroy()
			else
				table.insert(owned, instance)
			end
		else
			Debris:AddItem(instance, life)
		end
	end
	for _, layer in layersOf(effect) do
		if type(layer) == "table" then
			run(layer, context, keep, true)
		end
	end
	return function()
		stopped = true
		for _, instance in owned do
			instance:Destroy()
		end
		table.clear(owned)
	end
end

function VfxPlayer.auraDistance(): number
	return quality.auraDistance
end

return VfxPlayer
