--!strict
-- Particules et éclairs de lumière des effets de combat, avec les seules textures livrées avec le
-- moteur (rbxasset://textures/particles). Émetteurs recyclés : un émetteur n'est repris qu'une fois
-- toutes ses particules mortes, sinon sa nouvelle couleur repeindrait les anciennes.

local VfxPool = require(script.Parent.Parent.VfxPool)

local PATH = "rbxasset://textures/particles/"
-- Au-delà, le moteur peut tronquer la taille d'une particule : on borne nous-mêmes.
local MAX_SPRITE = 10
local MAX_HOSTS = 16 -- émetteurs gardés par style
local MAX_LIGHTS = 4

export type Kind =
	"flash"
	| "ring"
	| "groundRing"
	| "axisRing"
	| "sigil"
	| "spark"
	| "glint"
	| "mote"
	| "dust"
	| "fire"
	| "chip"
	| "gather"

export type Options = {
	position: Vector3,
	color: Color3,
	color2: Color3?, -- couleur de fin de vie
	size: number, -- diamètre maximal en studs
	life: number,
	opacity: number?, -- 0 à 1
	direction: Vector3?,
	speed: number?,
	spread: number?, -- degrés
	gravity: number?, -- positif : retombe ; négatif : monte
	box: Vector3?, -- volume d'émission
}

type Style = {
	texture: string,
	glow: number, -- LightEmission
	lit: number, -- LightInfluence
	size: { number }, -- paires (instant, part de la taille maximale)
	fade: { number }, -- paires (instant, part de l'opacité)
	orientation: Enum.ParticleOrientation?,
	squash: number?,
	drag: number?,
	turn: number?, -- vitesse de rotation propre (degrés par seconde)
	upright: boolean?, -- pas de rotation de départ aléatoire
}

local STYLES: { [string]: Style } = {
	flash = {
		texture = "explosion01_implosion_main.dds",
		glow = 1,
		lit = 0,
		size = { 0, 0.45, 0.18, 1, 1, 0.7 },
		fade = { 0, 1, 0.3, 0.85, 1, 0 },
	},
	ring = {
		texture = "explosion01_shockwave_main.dds",
		glow = 0.8,
		lit = 0,
		size = { 0, 0.15, 0.25, 0.62, 0.6, 0.9, 1, 1 },
		fade = { 0, 1, 0.45, 0.75, 1, 0 },
	},
	groundRing = {
		texture = "explosion01_shockwave_main.dds",
		glow = 0.8,
		lit = 0,
		size = { 0, 0.15, 0.25, 0.65, 0.6, 0.92, 1, 1 },
		fade = { 0, 1, 0.5, 0.7, 1, 0 },
		orientation = Enum.ParticleOrientation.VelocityPerpendicular,
	},
	axisRing = {
		texture = "explosion01_shockwave_main.dds",
		glow = 0.9,
		lit = 0,
		size = { 0, 0.3, 0.3, 0.8, 1, 1 },
		fade = { 0, 1, 0.5, 0.6, 1, 0 },
		orientation = Enum.ParticleOrientation.VelocityPerpendicular,
	},
	sigil = {
		texture = "forcefield_vortex_main.dds",
		glow = 1,
		lit = 0,
		size = { 0, 0.55, 0.15, 1, 0.85, 1, 1, 1.05 },
		fade = { 0, 0, 0.15, 1, 0.75, 0.85, 1, 0 },
		orientation = Enum.ParticleOrientation.VelocityPerpendicular,
		turn = 55,
	},
	spark = {
		texture = "sparkles_main.dds",
		glow = 1,
		lit = 0,
		size = { 0, 1, 0.55, 0.65, 1, 0.1 },
		fade = { 0, 1, 0.65, 1, 1, 0 },
		orientation = Enum.ParticleOrientation.VelocityParallel,
		squash = 1.6,
		drag = 4,
		upright = true,
	},
	glint = {
		texture = "sparkles_main.dds",
		glow = 1,
		lit = 0,
		size = { 0, 0.1, 0.25, 1, 0.55, 0.45, 0.75, 0.75, 1, 0 },
		fade = { 0, 1, 0.8, 1, 1, 0 },
		drag = 3,
		turn = 60,
	},
	mote = {
		texture = "explosion01_implosion_main.dds",
		glow = 1,
		lit = 0,
		size = { 0, 0.4, 0.2, 1, 1, 0.1 },
		fade = { 0, 0.6, 0.15, 1, 0.7, 0.8, 1, 0 },
		drag = 1.5,
	},
	dust = {
		texture = "smoke_main.dds",
		glow = 0,
		lit = 0.55,
		size = { 0, 0.35, 0.3, 0.75, 1, 1 },
		fade = { 0, 0, 0.12, 1, 0.55, 0.6, 1, 0 },
		drag = 4,
		turn = 35,
	},
	fire = {
		texture = "explosion01_core_main.dds",
		glow = 1,
		lit = 0,
		size = { 0, 0.4, 0.35, 1, 1, 0.55 },
		fade = { 0, 1, 0.45, 0.8, 1, 0 },
		drag = 3,
		turn = 80,
	},
	chip = {
		texture = "SquareParticle.png",
		glow = 0,
		lit = 0.8,
		size = { 0, 1, 0.75, 0.85, 1, 0 },
		fade = { 0, 1, 0.8, 1, 1, 0 },
		turn = 420,
	},
	-- Aspiration : naît sur une sphère et file vers le centre.
	gather = {
		texture = "sparkles_main.dds",
		glow = 1,
		lit = 0,
		size = { 0, 0, 0.3, 1, 1, 0.25 },
		fade = { 0, 0, 0.35, 1, 1, 0.7 },
		orientation = Enum.ParticleOrientation.VelocityParallel,
		squash = 0.9,
		upright = true,
	},
}

type Host = { part: Part, emitter: ParticleEmitter, free: number }

local FxParticles = {}

local hosts: { [string]: { Host } } = {}

local function hiddenPart(): Part
	local part = Instance.new("Part")
	part.Name = "FxHost"
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Transparency = 1
	part.Size = Vector3.one * 0.05
	part.Parent = VfxPool.folder()
	return part
end

local function createHost(kind: Kind, style: Style): Host
	local part = hiddenPart()
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = PATH .. style.texture
	emitter.LightEmission = style.glow
	emitter.LightInfluence = style.lit
	emitter.Brightness = if style.glow > 0 then 2 else 1
	emitter.Orientation = style.orientation or Enum.ParticleOrientation.FacingCamera
	emitter.Drag = style.drag or 0
	emitter.Rate = 0
	emitter.Enabled = false
	emitter.LockedToPart = false
	emitter.WindAffectsDrag = false
	if style.squash then
		emitter.Squash = NumberSequence.new(style.squash)
	end
	if not style.upright then
		emitter.Rotation = NumberRange.new(0, 360)
	end
	local turn = style.turn or 0
	emitter.RotSpeed = NumberRange.new(-turn, turn)
	if kind == "sigil" then
		emitter.RotSpeed = NumberRange.new(turn)
	elseif kind == "gather" then
		emitter.Shape = Enum.ParticleEmitterShape.Sphere
		emitter.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
		emitter.ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward
	end
	emitter.Parent = part
	return { part = part, emitter = emitter, free = 0 }
end

-- Un émetteur dont plus aucune particule n'est en vie, ou rien si le style est saturé.
local function acquire(kind: Kind): Host?
	local list = hosts[kind]
	if list == nil then
		list = {}
		hosts[kind] = list
	end
	local now = os.clock()
	for i = #list, 1, -1 do
		local host = list[i]
		if host.part.Parent == nil then
			table.remove(list, i)
		elseif host.free <= now then
			return host
		end
	end
	if #list >= MAX_HOSTS then
		return nil
	end
	local created = createHost(kind, STYLES[kind])
	table.insert(list, created)
	return created
end

local function configure(host: Host, kind: Kind, options: Options)
	local style = STYLES[kind]
	local emitter = host.emitter
	local size = math.min(MAX_SPRITE, options.size)
	local opacity = math.clamp(options.opacity or 1, 0, 1)
	local sizes, fades = {}, {}
	for i = 1, #style.size, 2 do
		table.insert(sizes, NumberSequenceKeypoint.new(style.size[i], style.size[i + 1] * size))
	end
	for i = 1, #style.fade, 2 do
		table.insert(
			fades,
			NumberSequenceKeypoint.new(style.fade[i], 1 - style.fade[i + 1] * opacity)
		)
	end
	emitter.Size = NumberSequence.new(sizes)
	emitter.Transparency = NumberSequence.new(fades)
	emitter.Color = ColorSequence.new(options.color, options.color2 or options.color)
	emitter.Lifetime = NumberRange.new(options.life * 0.75, options.life)
	local flat = kind == "groundRing" or kind == "sigil" or kind == "axisRing"
	-- Un disque à plat doit garder une vitesse infime : c'est elle qui l'oriente.
	local speed = if flat then 0.02 else options.speed or 0
	emitter.Speed = NumberRange.new(speed * (if flat then 1 else 0.6), speed)
	local spread = options.spread or 0
	emitter.SpreadAngle = Vector2.new(spread, spread)
	emitter.Acceleration = Vector3.new(0, -(options.gravity or 0), 0)

	local position = options.position
	local part = host.part
	part.Size = options.box or Vector3.one * 0.05
	local direction = options.direction
	if direction and direction.Magnitude > 0.001 then
		emitter.EmissionDirection = Enum.NormalId.Front
		part.CFrame = CFrame.lookAlong(position, direction.Unit)
	else
		emitter.EmissionDirection = Enum.NormalId.Top
		part.CFrame = CFrame.new(position)
	end
end

function FxParticles.burst(kind: Kind, count: number, options: Options)
	if count < 1 then
		return
	end
	local host = acquire(kind)
	if not host then
		return
	end
	configure(host, kind, options)
	host.free = os.clock() + options.life + 0.15
	host.emitter:Emit(math.floor(count))
end

-- Émission continue qui suit `at` pendant `duration` secondes, puis laisse mourir les particules.
function FxParticles.stream(
	kind: Kind,
	rate: number,
	duration: number,
	options: Options,
	at: (() -> Vector3)?
)
	local host = acquire(kind)
	if not host then
		return
	end
	configure(host, kind, options)
	host.free = os.clock() + duration + options.life + 0.2
	local emitter = host.emitter
	local part = host.part
	emitter.Rate = rate
	emitter.Enabled = true
	if at then
		VfxPool.group(duration + 0.2).tween(0, duration, function()
			part.CFrame = part.CFrame.Rotation + at()
		end)
	end
	task.delay(duration, function()
		emitter.Enabled = false
	end)
end

---------------------------------------------------------------------------------------------------
-- Éclair de lumière bref, réservé aux gros impacts : l'appelant filtre sur le niveau 3.

type Lamp = { part: Part, light: PointLight, free: number }

local lamps: { Lamp } = {}

function FxParticles.light(
	position: Vector3,
	color: Color3,
	range: number,
	brightness: number,
	duration: number
)
	local now = os.clock()
	local found: Lamp? = nil
	for i = #lamps, 1, -1 do
		local lamp = lamps[i]
		if lamp.part.Parent == nil then
			table.remove(lamps, i)
		elseif lamp.free <= now then
			found = lamp
			break
		end
	end
	if not found then
		if #lamps >= MAX_LIGHTS then
			return
		end
		local part = hiddenPart()
		local light = Instance.new("PointLight")
		light.Shadows = false
		light.Enabled = false
		light.Parent = part
		local created: Lamp = { part = part, light = light, free = 0 }
		table.insert(lamps, created)
		found = created
	end
	local lamp = found :: Lamp
	lamp.free = now + duration + 0.05
	lamp.part.CFrame = CFrame.new(position)
	local light = lamp.light
	light.Color = color
	light.Range = range
	light.Brightness = brightness
	light.Enabled = true
	VfxPool.group(duration + 0.2).tween(0, duration, function(alpha)
		light.Brightness = brightness * (1 - alpha) * (1 - alpha)
		if alpha >= 1 then
			light.Enabled = false
		end
	end)
	-- Filet : éteinte même si l'animation n'a pas pu s'achever.
	task.delay(duration + 0.02, function()
		if lamp.free <= os.clock() + 0.05 then
			light.Enabled = false
		end
	end)
end

return FxParticles
