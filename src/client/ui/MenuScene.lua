--!strict
-- Décor 3D de l'écran d'accueil, construit côté client très au-dessus du monde : grand arbre, falaise
-- et cascade, feu de camp, personnage, feuilles volantes et herbes floues au premier plan.

local MenuCharacter = require(script.Parent.MenuCharacter)

local MenuScene = {}

local ORIGIN = Vector3.new(0, 5000, 0)
local SPARKLE = "rbxasset://textures/particles/sparkles_main.dds"
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local FIRE = "rbxasset://textures/particles/fire_main.dds"
local FIRE_AT = ORIGIN + Vector3.new(2.9, 0, 0.6)

export type Scene = {
	fieldOfView: number,
	-- Cadrage au repos et cadrage rapproché sur le personnage (départ de la transition).
	camera: (now: number, parallax: Vector2) -> CFrame,
	closeUp: () -> CFrame,
	update: (now: number) -> (),
	setQuality: (low: boolean) -> (),
	destroy: () -> (),
}

type Blade = { parts: { BasePart }, offsets: { CFrame }, base: CFrame, phase: number, amp: number }
type Leaf = { part: BasePart, start: Vector3, phase: number, speed: number, spin: number }

local function at(x: number, y: number, z: number): Vector3
	return ORIGIN + Vector3.new(x, y, z)
end

local function sequence(points: { { number } }): NumberSequence
	local keys = {}
	for _, point in points do
		table.insert(keys, NumberSequenceKeypoint.new(point[1], point[2]))
	end
	return NumberSequence.new(keys)
end

function MenuScene.build(): Scene
	local random = Random.new(7)
	local folder = Instance.new("Folder")
	folder.Name = "MenuScene"

	local function between(a: number, b: number): number
		return random:NextNumber(a, b)
	end

	local function setup(part: BasePart, size: Vector3, frame: CFrame, color: Color3): BasePart
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.Material = Enum.Material.SmoothPlastic
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		part.Size = size
		part.CFrame = frame
		part.Color = color
		part.Parent = folder
		return part
	end
	local function block(
		size: Vector3,
		frame: CFrame,
		color: Color3,
		material: Enum.Material?
	): Part
		local part = Instance.new("Part")
		setup(part, size, frame, color)
		part.Material = material or Enum.Material.SmoothPlastic
		return part
	end
	local function blob(size: Vector3, frame: CFrame, color: Color3, material: Enum.Material?): Part
		local part = block(size, frame, color, material)
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = part
		return part
	end
	-- Cylindre tendu entre deux points.
	local function limb(
		a: Vector3,
		b: Vector3,
		width: number,
		color: Color3,
		material: Enum.Material
	)
		local length = (b - a).Magnitude
		local frame = CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, math.rad(90), 0)
		local part = block(Vector3.new(length + width * 0.25, width, width), frame, color, material)
		part.Shape = Enum.PartType.Cylinder
		return part
	end

	-- Sol : prairie, terre battue autour du feu, buttes.
	block(
		Vector3.new(220, 4, 140),
		CFrame.new(at(0, -2, -20)),
		Color3.fromRGB(78, 102, 40),
		Enum.Material.Grass
	)
	for _ = 1, 14 do
		blob(
			Vector3.new(between(7, 14), between(0.8, 2), between(5, 10)),
			CFrame.new(at(between(-32, 32), -0.2, between(-20, -7))),
			Color3.fromRGB(86, 112, 40):Lerp(Color3.fromRGB(122, 126, 42), between(0, 1)),
			Enum.Material.Grass
		)
	end
	blob(
		Vector3.new(13, 0.3, 9),
		CFrame.new(at(1, 0.02, 1)),
		Color3.fromRGB(108, 74, 48),
		Enum.Material.Ground
	)

	-- Falaise : strates de blocs, haute à gauche, plus basse à droite pour laisser voir le ciel.
	local rock = Color3.fromRGB(88, 76, 94)
	local rockLight = Color3.fromRGB(124, 104, 112)
	for column = -9, 9 do
		local x = column * 5.5
		local top = if x < 3
			then between(22, 28)
			elseif x < 20 then between(10.5, 13)
			else between(14, 20)
		local y = 0
		while y < top do
			local height = math.min(between(3, 5.5), top - y + 1)
			local z = -27 - y * 0.35 + between(-1.6, 1.6)
			block(
				Vector3.new(between(6, 8.5), height, between(5, 8)),
				CFrame.new(at(x + between(-1, 1), y + height / 2, z))
					* CFrame.Angles(between(-0.08, 0.08), between(-0.3, 0.3), between(-0.07, 0.07)),
				rock:Lerp(rockLight, between(0, 1)),
				Enum.Material.Slate
			)
			y += height * 0.92
		end
		local crest = -27 - top * 0.35
		blob(
			Vector3.new(8, 1.8, 7),
			CFrame.new(at(x, y + 0.2, crest)),
			Color3.fromRGB(80, 108, 46),
			Enum.Material.Grass
		)
	end
	for _ = 1, 22 do
		local wedge = Instance.new("WedgePart")
		setup(
			wedge,
			Vector3.new(between(2, 5), between(1.5, 4), between(2, 4)),
			CFrame.new(at(between(-34, 34), between(0.6, 1.4), between(-24, -19)))
				* CFrame.Angles(0, between(-3.14, 3.14), 0),
			rock:Lerp(rockLight, between(0, 1))
		)
		wedge.Material = Enum.Material.Slate
	end
	-- Montagnes lointaines.
	for index = -4, 4 do
		blob(
			Vector3.new(46, between(24, 46), 20),
			CFrame.new(at(index * 30 + between(-8, 8), 0, -88)),
			Color3.fromRGB(112, 112, 146),
			Enum.Material.Slate
		)
	end

	local emitters: { { emitter: ParticleEmitter, rate: number } } = {}
	local function emitter(parent: Instance, rate: number, properties: { [string]: any })
		local particles = Instance.new("ParticleEmitter")
		for name, value in properties do
			(particles :: any)[name] = value
		end
		particles.Rate = rate
		particles.Parent = parent
		table.insert(emitters, { emitter = particles, rate = rate })
	end
	local function marker(size: Vector3, position: Vector3): Part
		local part = block(size, CFrame.new(position), Color3.new(1, 1, 1))
		part.Transparency = 1
		return part
	end

	-- Cascade : nappes translucides, faisceaux qui défilent, écume et brume.
	local fallX, fallZ, fallTop = 13, -25.5, 11.5
	for index = -2, 2 do
		local x = fallX + index * 0.75
		local sheet = block(
			Vector3.new(0.85, fallTop, 0.3),
			CFrame.new(at(x, fallTop / 2, fallZ - math.abs(index) * 0.15)),
			Color3.fromRGB(150, 208, 232),
			Enum.Material.Glass
		)
		sheet.Transparency = 0.35
		local top, bottom = Instance.new("Attachment"), Instance.new("Attachment")
		top.Position = Vector3.new(0, fallTop / 2, 0.4)
		bottom.Position = Vector3.new(0, -fallTop / 2, 0.4)
		top.Parent = sheet
		bottom.Parent = sheet
		local beam = Instance.new("Beam")
		beam.Attachment0 = top
		beam.Attachment1 = bottom
		beam.Width0 = 1.1
		beam.Width1 = 1.5
		beam.Texture = SMOKE
		beam.TextureMode = Enum.TextureMode.Static
		beam.TextureLength = between(2.5, 4)
		beam.TextureSpeed = between(1.4, 2.2)
		beam.Color = ColorSequence.new(Color3.fromRGB(225, 244, 255))
		beam.Transparency = NumberSequence.new(0.15)
		beam.LightEmission = 0.4
		beam.FaceCamera = true
		beam.Parent = sheet
	end
	emitter(marker(Vector3.new(4, 0.2, 0.5), at(fallX, fallTop, fallZ + 0.6)), 34, {
		Texture = SMOKE,
		Color = ColorSequence.new(Color3.fromRGB(235, 248, 255)),
		Size = sequence({ { 0, 0.5 }, { 1, 1.2 } }),
		Transparency = sequence({ { 0, 0.5 }, { 1, 0.85 } }),
		Lifetime = NumberRange.new(1, 1.2),
		Speed = NumberRange.new(1),
		EmissionDirection = Enum.NormalId.Bottom,
		Acceleration = Vector3.new(0, -16, 0),
	})
	emitter(marker(Vector3.new(6, 0.5, 2), at(fallX, 0.6, fallZ + 2)), 16, {
		Texture = SMOKE,
		Color = ColorSequence.new(Color3.fromRGB(230, 242, 250)),
		Size = sequence({ { 0, 1 }, { 1, 3.5 } }),
		Transparency = sequence({ { 0, 1 }, { 0.2, 0.65 }, { 1, 1 } }),
		Lifetime = NumberRange.new(1.5, 2.5),
		Speed = NumberRange.new(0.5, 1.8),
		SpreadAngle = Vector2.new(50, 50),
	})
	local pool = blob(
		Vector3.new(12, 0.35, 8),
		CFrame.new(at(fallX, 0.1, -21.5)),
		Color3.fromRGB(92, 168, 190),
		Enum.Material.Glass
	)
	pool.Transparency = 0.2

	-- Arbres.
	local bark = Color3.fromRGB(128, 72, 40)
	local greens = {
		Color3.fromRGB(48, 94, 38),
		Color3.fromRGB(68, 116, 40),
		Color3.fromRGB(96, 134, 42),
	}
	local function foliage(center: Vector3, spread: Vector3, size: number, count: number)
		for _ = 1, count do
			local offset = Vector3.new(between(-1, 1), between(-1, 1), between(-1, 1)) * spread
			local width = size * between(0.7, 1.25)
			blob(
				Vector3.new(width, width * 0.72, width),
				CFrame.new(center + offset)
					* CFrame.Angles(between(-0.3, 0.3), between(0, 6), between(-0.3, 0.3)),
				greens[random:NextInteger(1, #greens)],
				Enum.Material.Grass
			)
		end
	end
	local trunk = {
		at(-6.4, -0.5, 0),
		at(-5.9, 3, -0.2),
		at(-5.1, 7, -0.4),
		at(-4.6, 11, -0.6),
		at(-4.5, 16, -1),
	}
	local widths = { 2.5, 2.05, 1.75, 1.5 }
	for index, width in widths do
		limb(trunk[index], trunk[index + 1], width, bark, Enum.Material.Wood)
		-- Veines d'écorce.
		for side = -1, 1, 2 do
			local shift = Vector3.new(side * width * 0.22, 0, width * 0.4)
			limb(
				trunk[index] + shift,
				trunk[index + 1] + shift,
				width * 0.25,
				bark:Lerp(Color3.new(0, 0, 0), 0.3),
				Enum.Material.Wood
			)
		end
	end
	for _, end_ in
		{ Vector3.new(-9.4, 0, 1.2), Vector3.new(-4, 0, 1.6), Vector3.new(-7.5, 0, -2.4) }
	do
		limb(at(-6.2, 1.1, 0), ORIGIN + end_, 0.8, bark, Enum.Material.Wood)
	end
	limb(trunk[3], at(-0.5, 11.5, -1.5), 0.7, bark, Enum.Material.Wood)
	limb(trunk[3], at(-10.5, 11, -0.5), 0.8, bark, Enum.Material.Wood)
	foliage(at(-5, 15.5, -1.5), Vector3.new(6, 1.5, 2.5), 5, 24)
	foliage(at(-12, 13, -1), Vector3.new(3, 1.5, 2), 4.5, 10)
	foliage(at(0, 14, -3), Vector3.new(2.5, 0.8, 1.5), 3.5, 7)
	for _, spot in { Vector3.new(19, 0, -12), Vector3.new(-23, 0, -15), Vector3.new(28, 0, -18) } do
		local foot = ORIGIN + spot
		limb(foot, foot + Vector3.new(-0.5, 7, 0), 1.2, bark, Enum.Material.Wood)
		foliage(foot + Vector3.new(-0.5, 8.5, 0), Vector3.new(2.5, 1.6, 2), 4, 10)
	end

	-- Feu de camp.
	for index = 1, 10 do
		local angle = index / 10 * math.pi * 2
		blob(
			Vector3.new(between(0.65, 0.95), between(0.45, 0.65), between(0.65, 0.95)),
			CFrame.new(FIRE_AT + Vector3.new(math.cos(angle) * 1.25, 0.25, math.sin(angle) * 1.25))
				* CFrame.Angles(0, angle, 0),
			Color3.fromRGB(104, 94, 94),
			Enum.Material.Slate
		)
	end
	for index = 1, 5 do
		local angle = index / 5 * math.pi * 2 + 0.3
		limb(
			FIRE_AT + Vector3.new(math.cos(angle) * 1.05, 0.2, math.sin(angle) * 1.05),
			FIRE_AT + Vector3.new(-math.cos(angle) * 0.15, 1.7, -math.sin(angle) * 0.15),
			0.3,
			Color3.fromRGB(62, 36, 22),
			Enum.Material.Wood
		)
	end
	blob(
		Vector3.new(1.7, 0.35, 1.7),
		CFrame.new(FIRE_AT + Vector3.new(0, 0.2, 0)),
		Color3.fromRGB(255, 108, 30),
		Enum.Material.Neon
	)
	local hearth = marker(Vector3.new(0.9, 0.3, 0.9), FIRE_AT + Vector3.new(0, 0.5, 0))
	emitter(hearth, 38, {
		Texture = FIRE,
		Color = ColorSequence.new(Color3.fromRGB(255, 196, 80), Color3.fromRGB(255, 68, 12)),
		Size = sequence({ { 0, 1.25 }, { 0.4, 0.95 }, { 1, 0.1 } }),
		Transparency = sequence({ { 0, 0.15 }, { 0.7, 0.4 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.5, 0.9),
		Speed = NumberRange.new(2, 3.4),
		SpreadAngle = Vector2.new(9, 9),
		Rotation = NumberRange.new(-25, 25),
		LightEmission = 0.85,
		LightInfluence = 0,
		LockedToPart = true,
	})
	emitter(hearth, 14, {
		Texture = SPARKLE,
		Color = ColorSequence.new(Color3.fromRGB(255, 176, 60), Color3.fromRGB(255, 80, 20)),
		Size = sequence({ { 0, 0.2 }, { 1, 0 } }),
		Lifetime = NumberRange.new(1.8, 3.6),
		Speed = NumberRange.new(2, 4.5),
		SpreadAngle = Vector2.new(28, 28),
		Acceleration = Vector3.new(-0.9, 0.5, 0.3),
		Drag = 0.6,
		LightEmission = 1,
		LightInfluence = 0,
		Brightness = 4,
	})
	emitter(marker(Vector3.new(0.5, 0.2, 0.5), FIRE_AT + Vector3.new(0, 2.6, 0)), 4, {
		Texture = SMOKE,
		Color = ColorSequence.new(Color3.fromRGB(92, 80, 82)),
		Size = sequence({ { 0, 0.5 }, { 1, 2.8 } }),
		Transparency = sequence({ { 0, 0.85 }, { 1, 1 } }),
		Lifetime = NumberRange.new(3, 4.5),
		Speed = NumberRange.new(1.2, 2),
		Acceleration = Vector3.new(-0.5, 0.3, 0),
	})
	local fireLight = Instance.new("PointLight")
	fireLight.Color = Color3.fromRGB(255, 142, 54)
	fireLight.Range = 22
	fireLight.Brightness = 3
	fireLight.Shadows = true
	local lightHolder = marker(Vector3.new(0.2, 0.2, 0.2), FIRE_AT + Vector3.new(0, 1.9, 0.3))
	fireLight.Parent = lightHolder
	-- Contre-jour doux qui détache le tronc et le personnage de la falaise.
	local rim = Instance.new("PointLight")
	rim.Color = Color3.fromRGB(255, 190, 120)
	rim.Range = 18
	rim.Brightness = 1.2
	rim.Parent = marker(Vector3.new(0.2, 0.2, 0.2), at(-2, 6, -5))

	-- Poussières dorées.
	emitter(marker(Vector3.new(30, 8, 12), at(0, 5, 3)), 8, {
		Texture = SPARKLE,
		Color = ColorSequence.new(Color3.fromRGB(255, 222, 140)),
		Size = sequence({ { 0, 0 }, { 0.5, 0.13 }, { 1, 0 } }),
		Lifetime = NumberRange.new(4, 7),
		Speed = NumberRange.new(0.2, 0.7),
		SpreadAngle = Vector2.new(180, 180),
		LightEmission = 1,
		Shape = Enum.ParticleEmitterShape.Box,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
	})

	-- Herbes : deux coins mis dos à dos forment un brin pointu.
	local swaying: { Blade } = {}
	local extras: { BasePart } = {}
	local function blade(
		foot: Vector3,
		height: number,
		width: number,
		color: Color3,
		lean: number,
		amp: number
	)
		local base = CFrame.new(foot) * CFrame.Angles(0, between(-0.35, 0.35), lean)
		local parts: { BasePart } = {}
		local offsets: { CFrame } = {}
		for side = -1, 1, 2 do
			local wedge = Instance.new("WedgePart")
			local offset = CFrame.new(side * width / 4, height / 2, 0)
				* CFrame.Angles(0, math.rad(-90 * side), 0)
			setup(wedge, Vector3.new(0.05, height, width / 2), base * offset, color)
			wedge.CastShadow = false
			table.insert(parts, wedge)
			table.insert(offsets, offset)
		end
		if amp > 0 then
			table.insert(swaying, {
				parts = parts,
				offsets = offsets,
				base = base,
				phase = foot.X * 0.35 + between(0, 1.5),
				amp = amp,
			})
		end
		return parts
	end
	local straw = Color3.fromRGB(226, 184, 52)
	local olive = Color3.fromRGB(128, 140, 34)
	-- Premier plan, volontairement flou.
	for index = 1, 80 do
		local x = between(-9, 11)
		local parts = blade(
			at(x, between(-0.4, 0.5), between(12.5, 17)),
			between(1.2, 3),
			between(0.18, 0.38),
			olive:Lerp(straw, between(0.2, 1)),
			between(-0.45, 0.45),
			between(0.07, 0.15)
		)
		if index % 2 == 0 then
			for _, part in parts do
				table.insert(extras, part)
			end
		end
	end
	-- Trois longues tiges qui traversent le cadre.
	blade(at(6.4, -0.5, 13), 8.5, 0.45, straw, 0.26, 0.05)
	blade(at(7.4, -0.5, 13.6), 5.6, 0.4, straw, 0.4, 0.07)
	blade(at(-7.6, -0.5, 13.2), 4.4, 0.4, olive, -0.4, 0.07)
	-- Touffes de la prairie.
	for index = 1, 120 do
		local center = at(between(-24, 24), 0, between(-17, 9))
		local nearFire = (center - FIRE_AT).Magnitude < 5.5
			or (center - at(-1.5, 0, 1)).Magnitude < 4
		if not nearFire then
			for _ = 1, 3 do
				local parts = blade(
					center + Vector3.new(between(-0.6, 0.6), -0.1, between(-0.6, 0.6)),
					between(0.6, 1.6),
					between(0.18, 0.32),
					olive:Lerp(straw, between(0, 0.7)),
					between(-0.5, 0.5),
					0
				)
				if index % 2 == 0 then
					for _, part in parts do
						table.insert(extras, part)
					end
				end
			end
		end
	end

	-- Feuilles volantes.
	local leaves: { Leaf } = {}
	for index = 1, 34 do
		local size = if index <= 3 then 0.85 else between(0.25, 0.5)
		local part = blob(
			Vector3.new(size, 0.05, size * 0.45),
			CFrame.new(ORIGIN),
			Color3.fromRGB(222, 176, 40):Lerp(Color3.fromRGB(112, 152, 40), between(0, 1))
		)
		part.CastShadow = false
		table.insert(leaves, {
			part = part :: BasePart,
			start = Vector3.new(
				between(0, 34),
				between(0, 13),
				if index <= 3 then between(9, 13) else between(-8, 9)
			),
			phase = between(0, 6.28),
			speed = between(0.7, 1.4),
			spin = between(1.2, 3.2),
		})
	end

	folder.Parent = workspace

	-- Personnage assis, tourné vers le feu.
	local seat = at(-1.5, 2, 1.1)
	local facing = CFrame.lookAt(seat, seat + Vector3.new(1, 0, 0.45))
	local alive = true
	local character = MenuCharacter.build(folder, facing, ORIGIN.Y, false)
	if character == nil then
		task.spawn(function()
			local deadline = os.clock() + 8
			while alive and character == nil do
				task.wait(0.4)
				if alive then
					character = MenuCharacter.build(folder, facing, ORIGIN.Y, os.clock() > deadline)
				end
			end
		end)
	end

	local low = false
	local leafCount = #leaves

	local function update(now: number)
		local flicker = math.noise(now * 6, 0.5)
		fireLight.Brightness = 3 + flicker * 1.6 + math.noise(now * 17, 3.1) * 0.6
		fireLight.Range = 22 + flicker * 4
		lightHolder.Position = FIRE_AT
			+ Vector3.new(math.noise(now * 5, 7) * 0.2, 1.9, 0.3 + math.noise(now * 5, 11) * 0.2)

		local parts: { BasePart } = {}
		local frames: { CFrame } = {}
		local gust = 0.7 + math.noise(now * 0.35, 2) * 0.8
		for _, item in swaying do
			local wave = math.sin(now * 1.7 + item.phase)
				+ math.sin(now * 3.1 + item.phase * 2) * 0.3
			local bent = item.base * CFrame.Angles(0, 0, wave * item.amp * gust)
			for index, part in item.parts do
				table.insert(parts, part)
				table.insert(frames, bent * item.offsets[index])
			end
		end
		for index = 1, leafCount do
			local leaf = leaves[index]
			local travel = (leaf.start.X + now * leaf.speed * 1.9) % 34
			local height = (leaf.start.Y - now * leaf.speed * 0.65) % 13
			local drift = math.sin(now * leaf.speed * 1.6 + leaf.phase)
			local turn = now * leaf.spin + leaf.phase
			table.insert(parts, leaf.part)
			table.insert(
				frames,
				CFrame.new(at(17 - travel, height + drift * 0.5, leaf.start.Z + drift * 0.8))
					* CFrame.Angles(turn, turn * 0.7, drift)
			)
		end
		workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end

	return {
		fieldOfView = 42,
		camera = function(now: number, parallax: Vector2): CFrame
			local eye = at(
				0.4 + math.sin(now * 0.21) * 0.35 + parallax.X * 0.5,
				4.5 + math.sin(now * 0.55) * 0.12 - parallax.Y * 0.3,
				24 + math.sin(now * 0.33) * 0.3
			)
			return CFrame.lookAt(
				eye,
				at(0.4 + math.sin(now * 0.17) * 0.15, 4.9 + math.sin(now * 0.55) * 0.05, 0)
			)
		end,
		closeUp = function(): CFrame
			return CFrame.lookAt(at(1.2, 3.4, 9), at(-1.5, 2.4, 1))
		end,
		update = update,
		setQuality = function(value: boolean)
			if value == low then
				return
			end
			low = value
			for _, item in emitters do
				item.emitter.Rate = item.rate * (if low then 0.45 else 1)
			end
			for _, part in extras do
				part.LocalTransparencyModifier = if low then 1 else 0
			end
			leafCount = if low then 14 else #leaves
			for index = 15, #leaves do
				leaves[index].part.LocalTransparencyModifier = if low then 1 else 0
			end
			fireLight.Shadows = not low
		end,
		destroy = function()
			alive = false
			folder:Destroy()
		end,
	}
end

return MenuScene
