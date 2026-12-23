--!strict
-- Mise en scène des finitions. Chaque fonction prépare ses objets dans le dossier de la finition et
-- renvoie une mise à jour appelée à chaque image avec le temps écoulé ; le lecteur détruit tout après.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Finisher = require(Shared.logic.Finisher)
local VfxPool = require(script.Parent.VfxPool)
local VfxTexture = require(Shared.logic.VfxTexture)

local phase = Finisher.phase

export type Piece = {
	part: BasePart,
	-- Position par rapport au centre de la cible.
	offset: CFrame,
	size: Vector3,
	color: Color3,
	transparency: number,
}

export type Context = {
	folder: Folder,
	pieces: { Piece },
	center: Vector3,
	-- Point au sol, sous le centre.
	ground: Vector3,
	height: number,
	-- Demi-largeur de la cible.
	radius: number,
	-- Échelle des décors : 1 pour une cible de taille humaine.
	unit: number,
	particles: number,
	random: Random,
}

type Update = (t: number) -> ()

local UP = Vector3.new(0, 1, 0)

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

local MAGENTA = rgb(255, 30, 200)
local CYAN = rgb(60, 240, 255)
local VIOLET = rgb(130, 20, 255)
local WHITE = rgb(255, 255, 255)

local function make(
	ctx: Context,
	size: Vector3,
	cframe: CFrame,
	color: Color3,
	material: Enum.Material?,
	transparency: number?,
	shape: Enum.PartType?
): Part
	local part = Instance.new("Part")
	if shape then
		part.Shape = shape
	end
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = material or Enum.Material.Neon
	part.Transparency = transparency or 0
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Parent = ctx.folder
	return part
end

-- Étire une pièce entre deux points.
local function between(part: BasePart, a: Vector3, b: Vector3, thickness: number)
	local length = (b - a).Magnitude
	if length < 0.01 then
		part.Size = Vector3.one * 0.01
		part.CFrame = CFrame.new(a)
		return
	end
	part.Size = Vector3.new(thickness, thickness, length)
	part.CFrame = CFrame.lookAt((a + b) / 2, b)
end

-- Gerbe d'étincelles. Courbes : la particule naît petite, gonfle vite, puis s'effile ; elle part
-- éclaircie vers le blanc, passe par la couleur, finit refroidie ; elle s'efface sur la fin de vie.
local BURST_LIFE = 0.8 -- s, durée de vie maximale d'une particule
local BURST_SPARK_SCALE = 0.7 -- diamètre de base, en unités de la cible

local function burst(ctx: Context, position: Vector3, color: Color3, count: number, speed: number)
	local wanted = math.max(1, math.floor(count * ctx.particles + 0.5))
	-- Plafond de particules par qualité : les finitions sont des coups du joueur local.
	local granted = VfxPool.reserveParticles(wanted, BURST_LIFE, true)
	if granted < 1 then
		return
	end
	local holder = make(ctx, Vector3.one * 0.2, CFrame.new(position), color, nil, 1)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture =
		VfxTexture.forSlot("player", "spark", "rbxasset://textures/particles/sparkles_main.dds")
	emitter.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, color:Lerp(Color3.new(1, 1, 1), 0.5)),
		ColorSequenceKeypoint.new(0.35, color),
		ColorSequenceKeypoint.new(1, color:Lerp(Color3.new(0, 0, 0), 0.3)),
	})
	emitter.LightEmission = 0.8
	local unit = BURST_SPARK_SCALE * ctx.unit
	emitter.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, unit * 0.3),
		NumberSequenceKeypoint.new(0.2, unit),
		NumberSequenceKeypoint.new(1, 0),
	})
	emitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.1),
		NumberSequenceKeypoint.new(0.6, 0.25),
		NumberSequenceKeypoint.new(1, 1),
	})
	emitter.Lifetime = NumberRange.new(0.35, BURST_LIFE)
	emitter.Speed = NumberRange.new(speed * 0.5, speed)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Drag = 3
	emitter.Rate = 0
	emitter.Parent = holder
	emitter:Emit(granted)
end

-- Éclair : une boule de lumière qui gonfle et s'efface.
local function flash(ctx: Context, position: Vector3, color: Color3, size: number)
	local ball = make(ctx, Vector3.one, CFrame.new(position), color, nil, 0.1, Enum.PartType.Ball)
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = math.min(60, size * 3)
	light.Brightness = 4
	light.Parent = ball
	local info = TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(ball, info, { Size = Vector3.one * size, Transparency = 1 }):Play()
	TweenService:Create(light, info, { Brightness = 0 }):Play()
end

-- Anneau au sol qui s'élargit.
local function ring(ctx: Context, position: Vector3, color: Color3, size: number)
	local disc = make(
		ctx,
		Vector3.new(0.15, 1, 1),
		CFrame.new(position + UP * 0.15) * CFrame.Angles(0, 0, math.pi / 2),
		color,
		nil,
		0.3,
		Enum.PartType.Cylinder
	)
	local info = TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(disc, info, { Size = Vector3.new(0.15, size, size), Transparency = 1 })
		:Play()
end

-- Pose la cible autour d'un nouveau centre, à une échelle donnée.
local function pose(ctx: Context, center: CFrame, scale: number)
	for _, piece in ctx.pieces do
		local offset = piece.offset
		piece.part.Size = piece.size * math.max(0.02, scale)
		piece.part.CFrame = center * (offset.Rotation + offset.Position * scale)
	end
end

local function hideTarget(ctx: Context)
	for _, piece in ctx.pieces do
		piece.part.Transparency = 1
		for _, child in piece.part:GetChildren() do
			if child:IsA("Decal") then
				child.Transparency = 1
			end
		end
	end
end

-- Retire textures et habits pour que la couleur et la matière se voient.
local function strip(ctx: Context)
	for _, item in ctx.folder:GetDescendants() do
		if
			item:IsA("Clothing")
			or item:IsA("SurfaceAppearance")
			or item:IsA("Decal")
			or item:IsA("ShirtGraphic")
		then
			item:Destroy()
		elseif item:IsA("MeshPart") then
			item.TextureID = ""
		elseif item:IsA("SpecialMesh") then
			item.TextureId = ""
		end
	end
end

type Shard = { part: Part, origin: Vector3, velocity: Vector3, spin: Vector3 }

-- Éclats répartis dans le volume de la cible, projetés vers l'extérieur.
local function shatter(
	ctx: Context,
	count: number,
	colors: { Color3 },
	material: Enum.Material,
	size: number,
	speed: number
): { Shard }
	local shards: { Shard } = {}
	local random = ctx.random
	for i = 1, math.max(8, math.floor(count * ctx.particles)) do
		local spread = Vector3.new(
			random:NextNumber(-1, 1) * ctx.radius,
			random:NextNumber(-0.5, 0.5) * ctx.height,
			random:NextNumber(-1, 1) * ctx.radius
		)
		local origin = ctx.center + spread
		local side = Vector3.new(spread.X, 0, spread.Z)
		local out = if side.Magnitude > 0.05 then side.Unit else Vector3.new(1, 0, 0)
		local velocity = (out * random:NextNumber(0.3, 1) + UP * random:NextNumber(0.1, 1)) * speed
		local part = make(
			ctx,
			Vector3.new(
				random:NextNumber(0.5, 1.2),
				random:NextNumber(0.5, 1.2),
				random:NextNumber(0.3, 0.9)
			)
				* size
				* ctx.unit,
			CFrame.new(origin),
			colors[1 + i % #colors],
			material
		)
		local spin = Vector3.new(
			random:NextNumber(-8, 8),
			random:NextNumber(-8, 8),
			random:NextNumber(-8, 8)
		)
		table.insert(shards, { part = part, origin = origin, velocity = velocity, spin = spin })
	end
	return shards
end

-- Trajectoire des éclats `age` secondes après la rupture ; ils s'arrêtent au sol.
local function fly(ctx: Context, shards: { Shard }, age: number, gravity: number, fade: number)
	for _, shard in shards do
		local position = shard.origin + shard.velocity * age - UP * (gravity * age * age / 2)
		local floor = ctx.ground.Y + shard.part.Size.Y / 2
		local landed = gravity > 0 and position.Y <= floor
		if landed then
			position = Vector3.new(position.X, floor, position.Z)
		end
		local turn = shard.spin * (if landed then 0.4 else age)
		shard.part.CFrame = CFrame.new(position) * CFrame.Angles(turn.X, turn.Y, turn.Z)
		shard.part.Transparency = fade
	end
end

local function once(): (name: string) -> boolean
	local seen: { [string]: boolean } = {}
	return function(name: string): boolean
		if seen[name] then
			return false
		end
		seen[name] = true
		return true
	end
end

---------------------------------------------------------------------------------------------------
-- Givre brisé : des cristaux montent, la cible gèle puis vole en éclats.

local function givre(ctx: Context): Update
	local ice = rgb(165, 225, 255)
	local first = once()
	strip(ctx)
	local crystals = {}
	for i = 1, 9 do
		local angle = i / 9 * math.pi * 2
		local reach = ctx.radius + ctx.random:NextNumber(0.3, 1.2) * ctx.unit
		local base = ctx.ground + Vector3.new(math.cos(angle) * reach, 0, math.sin(angle) * reach)
		local height = ctx.height * ctx.random:NextNumber(0.35, 0.85)
		local part = make(ctx, Vector3.one * 0.1, CFrame.new(base), ice, Enum.Material.Glass, 0.25)
		local lean = Vector3.new(ctx.center.X - base.X, 0, ctx.center.Z - base.Z) * 0.45
		table.insert(crystals, { part = part, base = base, tip = base + UP * height + lean })
	end
	local shards: { Shard } = {}
	return function(t: number)
		local grow = phase(t, 0, 0.8)
		for _, crystal in crystals do
			between(
				crystal.part,
				crystal.base,
				crystal.base:Lerp(crystal.tip, grow),
				0.5 * ctx.unit
			)
		end
		local freeze = phase(t, 0.2, 1)
		if t < 1.35 then
			local shake = phase(t, 1, 1.35) * 0.15
			pose(ctx, CFrame.new(ctx.center + ctx.random:NextUnitVector() * shake), 1)
			for _, piece in ctx.pieces do
				piece.part.Color = piece.color:Lerp(ice, freeze)
				if freeze > 0.6 then
					piece.part.Material = Enum.Material.Ice
				end
			end
		else
			if first("break") then
				hideTarget(ctx)
				for _, crystal in crystals do
					crystal.part.Transparency = 1
				end
				shards = shatter(ctx, 34, { ice, WHITE }, Enum.Material.Glass, 0.8, 18 * ctx.unit)
				flash(ctx, ctx.center, ice, ctx.height * 1.6)
				burst(ctx, ctx.center, WHITE, 40, 20)
				ring(ctx, ctx.ground, ice, ctx.height * 3)
			end
			fly(ctx, shards, t - 1.35, 55, phase(t, 1.8, 2.35))
		end
	end
end

---------------------------------------------------------------------------------------------------
-- Statue d'éboulis : la pierre gagne la cible de bas en haut, qui se fissure et s'effrite.

local function petrification(ctx: Context): Update
	local stone = rgb(128, 124, 116)
	local first = once()
	strip(ctx)
	pose(ctx, CFrame.new(ctx.center), 1)
	local band = make(
		ctx,
		Vector3.new(ctx.radius * 2.6, 0.2, ctx.radius * 2.6),
		CFrame.new(ctx.ground),
		rgb(255, 214, 140),
		nil,
		0.55
	)
	local shards: { Shard } = {}
	return function(t: number)
		local rise = phase(t, 0.1, 1.2)
		local line = ctx.ground.Y + ctx.height * rise
		band.CFrame = CFrame.new(ctx.center.X, line, ctx.center.Z)
		band.Transparency = if rise >= 1 then 1 else 0.55
		if t < 1.8 then
			local shake = phase(t, 1.4, 1.8) * 0.12
			for _, piece in ctx.pieces do
				local bottom = piece.part.Position.Y - piece.size.Y / 2
				if bottom <= line then
					piece.part.Color = stone
					piece.part.Material = Enum.Material.Slate
				end
				piece.part.CFrame = CFrame.new(ctx.random:NextUnitVector() * shake)
					* (CFrame.new(ctx.center) * piece.offset)
			end
		else
			if first("crumble") then
				hideTarget(ctx)
				shards = shatter(
					ctx,
					44,
					{ stone, rgb(98, 94, 88), rgb(150, 145, 134) },
					Enum.Material.Slate,
					1,
					6 * ctx.unit
				)
				burst(ctx, ctx.ground + UP, rgb(190, 180, 160), 30, 12)
				ring(ctx, ctx.ground, rgb(190, 180, 160), ctx.height * 2.4)
			end
			fly(ctx, shards, t - 1.8, 60, phase(t, 2.7, 3.15))
		end
	end
end

---------------------------------------------------------------------------------------------------
-- Étreinte sylvestre : des racines s'enroulent, fleurissent et entraînent la cible sous terre.

local function racines(ctx: Context): Update
	local bark = rgb(92, 62, 36)
	local greens = { rgb(96, 168, 66), rgb(140, 196, 80), rgb(70, 130, 60) }
	local first = once()
	local SEGMENTS = 10
	local roots = {}
	for r = 1, 4 do
		local segments = {}
		for _ = 1, SEGMENTS do
			table.insert(
				segments,
				make(ctx, Vector3.one * 0.1, CFrame.new(ctx.ground), bark, Enum.Material.Wood, 1)
			)
		end
		table.insert(roots, { angle = r / 4 * math.pi * 2, segments = segments })
	end
	local leaves = {}
	for i = 1, math.floor(36 * ctx.particles) do
		local part = make(
			ctx,
			Vector3.new(0.7, 0.08, 0.45) * ctx.unit,
			CFrame.new(ctx.ground),
			if i % 9 == 0 then rgb(255, 190, 215) else greens[1 + i % #greens],
			Enum.Material.Grass,
			1
		)
		table.insert(leaves, {
			part = part,
			angle = ctx.random:NextNumber(0, math.pi * 2),
			level = ctx.random:NextNumber(0.1, 1),
			speed = ctx.random:NextNumber(3, 9),
		})
	end
	return function(t: number)
		local grow = phase(t, 0, 1.3)
		local sink = phase(t, 1.9, 2.8) ^ 2
		local drop = UP * (sink * (ctx.height + 1))
		if t < 2.8 then
			pose(ctx, CFrame.new(ctx.center - drop), 1 - sink * 0.35)
		elseif first("buried") then
			hideTarget(ctx)
			ring(ctx, ctx.ground, greens[2], ctx.height * 2.6)
			burst(ctx, ctx.ground + UP, greens[2], 35, 14)
		end
		local wither = phase(t, 2.8, 3.3)
		for _, root in roots do
			local previous: Vector3? = nil
			for i = 0, SEGMENTS do
				local k = i / SEGMENTS
				local angle = root.angle + k * 4.2
				local reach = (ctx.radius + 0.4 * ctx.unit) * (1.5 - k * 0.7)
				local point = ctx.ground
					+ Vector3.new(
						math.cos(angle) * reach,
						k * ctx.height * 0.95 * (1 - sink),
						math.sin(angle) * reach
					)
				if previous then
					local segment = root.segments[i]
					if k <= grow then
						between(segment, previous, point, (0.65 - k * 0.45) * ctx.unit)
						segment.Transparency = wither
					end
				end
				previous = point
			end
		end
		local scatter = phase(t, 2.7, 3.4)
		for _, leaf in leaves do
			if grow >= leaf.level then
				local angle = leaf.angle + t * 0.8 + scatter * 3
				local reach = ctx.radius * 1.15 + scatter * leaf.speed * ctx.unit
				local y = leaf.level * ctx.height * (1 - sink) + scatter * leaf.speed * 0.4
				leaf.part.CFrame = CFrame.new(
					ctx.ground + Vector3.new(math.cos(angle) * reach, y, math.sin(angle) * reach)
				) * CFrame.Angles(scatter * leaf.speed, angle, 0.5)
				leaf.part.Transparency = phase(t, 3, 3.4)
			end
		end
	end
end

---------------------------------------------------------------------------------------------------
-- Nuée de corbeaux : les oiseaux tournoient, recouvrent la cible et l'emportent en s'envolant.

local function corbeaux(ctx: Context): Update
	local black = rgb(18, 18, 24)
	local first = once()
	local crows = {}
	for i = 1, math.max(8, math.floor(18 * ctx.particles)) do
		local body = make(
			ctx,
			Vector3.new(0.35, 0.35, 1) * ctx.unit,
			CFrame.new(ctx.center),
			black,
			Enum.Material.SmoothPlastic
		)
		local wings = {}
		for _ = 1, 2 do
			table.insert(
				wings,
				make(
					ctx,
					Vector3.new(1, 0.08, 0.55) * ctx.unit,
					body.CFrame,
					black,
					Enum.Material.SmoothPlastic
				)
			)
		end
		local eye = make(ctx, Vector3.one * 0.14 * ctx.unit, body.CFrame, rgb(255, 40, 40))
		table.insert(crows, {
			body = body,
			wings = wings,
			eye = eye,
			angle = i * 2.4,
			level = ctx.random:NextNumber(-0.45, 0.6),
			speed = ctx.random:NextNumber(3.5, 6),
		})
	end
	local function orbit(crow: any, t: number): Vector3
		local close = phase(t, 0.2, 1.4)
		local leave = phase(t, 2.1, 3.2) ^ 2
		local angle = crow.angle + t * crow.speed
		local reach = (ctx.radius + ctx.unit * (9 - 8 * close)) + leave * 22 * ctx.unit
		local y = crow.level * ctx.height * (1 + (1 - close) * 1.5) + leave * 28 * ctx.unit
		return ctx.center + Vector3.new(math.cos(angle) * reach, y, math.sin(angle) * reach)
	end
	return function(t: number)
		local fade = phase(t, 2.8, 3.2)
		local shown = 1 - phase(t, 0, 0.3)
		for _, crow in crows do
			local position = orbit(crow, t)
			local ahead = orbit(crow, t + 0.03)
			local frame = CFrame.lookAt(position, ahead)
			crow.body.CFrame = frame
			crow.eye.CFrame = frame * CFrame.new(0, 0.12 * ctx.unit, -0.5 * ctx.unit)
			local flap = math.sin(t * 22 + crow.angle) * 0.9
			for index, wing in crow.wings do
				local side = if index == 1 then -1 else 1
				wing.CFrame = frame
					* CFrame.Angles(0, 0, side * flap)
					* CFrame.new(side * 0.6 * ctx.unit, 0, 0)
				wing.Transparency = math.max(shown, fade)
			end
			crow.body.Transparency = math.max(shown, fade)
			crow.eye.Transparency = math.max(shown, fade)
		end
		local dissolve = phase(t, 1.3, 2.1)
		local lift = UP * (dissolve * ctx.height * 0.5)
		pose(ctx, CFrame.new(ctx.center + lift), 1 - dissolve * 0.25)
		for _, piece in ctx.pieces do
			piece.part.Color = piece.color:Lerp(black, phase(t, 0.6, 1.5))
			piece.part.Transparency = piece.transparency + (1 - piece.transparency) * dissolve
		end
		if dissolve >= 1 and first("gone") then
			hideTarget(ctx)
			burst(ctx, ctx.center + lift, rgb(60, 40, 80), 40, 16)
			flash(ctx, ctx.center + lift, rgb(70, 30, 100), ctx.height)
		end
	end
end

---------------------------------------------------------------------------------------------------
-- Chaînes de l'Abîme : elles jaillissent du sol, ligotent la cible, la soulèvent et l'engloutissent.

local function chaines(ctx: Context): Update
	local iron = rgb(92, 40, 190)
	local first = once()
	local LINKS = math.max(14, math.floor(24 * ctx.particles))
	local portal = make(
		ctx,
		Vector3.new(0.15, 0.1, 0.1),
		CFrame.new(ctx.ground + UP * 0.1) * CFrame.Angles(0, 0, math.pi / 2),
		rgb(35, 0, 70),
		nil,
		0.1,
		Enum.PartType.Cylinder
	)
	local chains = {}
	for c = 1, 4 do
		local links = {}
		for i = 1, LINKS do
			local link =
				make(ctx, Vector3.one * 0.1, CFrame.new(ctx.ground), iron, Enum.Material.Metal, 1)
			if i % 4 == 0 then
				link.Material = Enum.Material.Neon
				link.Color = VIOLET
			end
			table.insert(links, link)
		end
		local angle = c / 4 * math.pi * 2 + 0.4
		local reach = ctx.radius + 4 * ctx.unit
		local anchor = ctx.ground + Vector3.new(math.cos(angle) * reach, 0, math.sin(angle) * reach)
		local tip = make(
			ctx,
			Vector3.one * 0.7 * ctx.unit,
			CFrame.new(anchor),
			CYAN,
			nil,
			1,
			Enum.PartType.Ball
		)
		table.insert(
			chains,
			{ anchor = anchor, angle = angle, links = links, tip = tip, level = c / 5 }
		)
	end
	return function(t: number)
		local grow = phase(t, 0.1, 1.2)
		local lift = math.sin(phase(t, 1.2, 2) * math.pi / 2) * 3 * ctx.unit
		local drag = phase(t, 2.3, 3) ^ 3
		local struggle = if t > 1 and t < 2.3 then math.sin(t * 34) * 0.12 else 0
		local center = (ctx.center + UP * lift):Lerp(ctx.ground, drag)
		local scale = 1 - drag * 0.9
		local opening = phase(t, 0, 0.5) * (1 - phase(t, 3, 3.25))
		local width = (ctx.radius * 2 + 4 * ctx.unit) * opening
		portal.Size = Vector3.new(0.15, width, width)
		if t < 3 then
			pose(ctx, CFrame.new(center) * CFrame.Angles(0, struggle, struggle * 0.5), scale)
		elseif first("swallowed") then
			hideTarget(ctx)
			flash(ctx, ctx.ground + UP, VIOLET, ctx.height * 1.8)
			burst(ctx, ctx.ground + UP, CYAN, 35, 18)
			ring(ctx, ctx.ground, VIOLET, ctx.height * 3)
		end
		-- La chaîne va de son ancrage à la cible, puis s'enroule autour.
		local function path(chain: any, k: number): Vector3
			local reach = (ctx.radius * 0.9 + 0.35 * ctx.unit) * scale
			local height = (chain.level - 0.5) * ctx.height * scale
			if k < 0.45 then
				local entry = center
					+ Vector3.new(
						math.cos(chain.angle) * reach,
						height,
						math.sin(chain.angle) * reach
					)
				local s = k / 0.45
				return chain.anchor:Lerp(entry, s)
					+ UP * (math.sin(s * math.pi) * 2.5 * ctx.unit * (1 - drag))
			end
			local s = (k - 0.45) / 0.55
			local angle = chain.angle + s * math.pi * 2.2
			return center
				+ Vector3.new(
					math.cos(angle) * reach,
					height + s * 0.25 * ctx.height * scale,
					math.sin(angle) * reach
				)
		end
		for _, chain in chains do
			for i, link in chain.links do
				local k = i / LINKS
				if k <= grow and t < 3 then
					local a = path(chain, k - 1 / LINKS)
					local b = path(chain, k)
					between(link, a, b, 0.1)
					local length = link.Size.Z * 1.15
					local wide, thin = 0.45 * ctx.unit * scale, 0.14 * ctx.unit * scale
					link.Size = if i % 2 == 0
						then Vector3.new(wide, thin, length)
						else Vector3.new(thin, wide, length)
					link.Transparency = 0
				else
					link.Transparency = 1
				end
			end
			chain.tip.CFrame = CFrame.new(path(chain, grow))
			chain.tip.Transparency = if grow > 0 and t < 3 then 0.1 else 1
		end
	end
end

---------------------------------------------------------------------------------------------------
-- Rupture de la trame : un fragment violet tire un rayon, la cible se dérègle puis se décompose.

local function rupture(ctx: Context): Update
	local first = once()
	local source = ctx.ground + Vector3.new(ctx.radius + 7 * ctx.unit, 3.5 * ctx.unit, 3 * ctx.unit)
	local blades = {}
	for i = 1, 4 do
		table.insert(blades, {
			part = make(
				ctx,
				Vector3.new(0.5, 2.4, 0.7) * ctx.unit,
				CFrame.new(source),
				VIOLET,
				nil,
				1
			),
			offset = Vector3.new((i - 2.5) * 0.75, (i % 2) * 0.5 - 0.25, 0) * ctx.unit,
			tilt = if i % 2 == 0 then 0.5 else -0.5,
		})
	end
	local core = make(ctx, Vector3.one * 0.1, CFrame.new(source), CYAN, nil, 0, Enum.PartType.Ball)
	local beam = make(ctx, Vector3.one * 0.1, CFrame.new(source), MAGENTA, nil, 1)
	local halo = make(ctx, Vector3.one * 0.1, CFrame.new(source), WHITE, nil, 1)
	-- Deux doubles décalés, magenta et cyan.
	local doubles = {}
	for _, color in { MAGENTA, CYAN } do
		for _, piece in ctx.pieces do
			local part = make(ctx, piece.size, CFrame.new(ctx.center) * piece.offset, color, nil, 1)
			table.insert(
				doubles,
				{ part = part, piece = piece, side = if color == MAGENTA then -1 else 1 }
			)
		end
	end
	local bars = {}
	for _ = 1, 5 do
		table.insert(bars, make(ctx, Vector3.one * 0.1, CFrame.new(ctx.center), MAGENTA, nil, 1))
	end
	local shards: { Shard } = {}
	local nextGlitch = 0
	return function(t: number)
		local appear = phase(t, 0, 0.4)
		local vanish = phase(t, 2.4, 2.9)
		local aim = CFrame.lookAt(source, ctx.center)
		for _, blade in blades do
			blade.part.CFrame = aim
				* CFrame.new(blade.offset + UP * math.sin(t * 5 + blade.offset.X) * 0.2)
				* CFrame.Angles(0, 0, blade.tilt)
			blade.part.Transparency = math.max(1 - appear, vanish)
		end
		local muzzle = (aim * CFrame.new(0, 0, -1.2 * ctx.unit)).Position
		core.Size = Vector3.one * (phase(t, 0.2, 0.6) * 1.1 * ctx.unit * (1 - vanish) + 0.05)
		core.CFrame = CFrame.new(muzzle)
		if t >= 0.6 and t < 1.6 then
			local pulse = 1 + math.sin(t * 60) * 0.25
			between(beam, muzzle, ctx.center, 0.45 * ctx.unit * pulse)
			between(halo, muzzle, ctx.center, 0.14 * ctx.unit)
			beam.Transparency, halo.Transparency = 0.2, 0
			if first("hit") then
				flash(ctx, ctx.center, MAGENTA, ctx.height * 0.9)
			end
		else
			beam.Transparency, halo.Transparency = 1, 1
		end
		if t >= 0.7 and t < 1.9 then
			if t >= nextGlitch then
				nextGlitch = t + 0.07
				local force = 0.25 + phase(t, 0.7, 1.9) * 0.9
				for _, piece in ctx.pieces do
					local jump = Vector3.new(
						ctx.random:NextNumber(-force, force),
						0,
						ctx.random:NextNumber(-force, force) * 0.4
					)
					piece.part.CFrame = CFrame.new(ctx.center + jump) * piece.offset
					piece.part.Color = if ctx.random:NextNumber() < 0.35
						then (if ctx.random:NextNumber() < 0.5 then MAGENTA else CYAN)
						else piece.color
				end
				for _, double in doubles do
					double.part.CFrame = CFrame.new(
						ctx.center
							+ Vector3.new(double.side * force * ctx.random:NextNumber(0.4, 1), 0, 0)
					) * double.piece.offset
					double.part.Transparency = if ctx.random:NextNumber() < 0.7 then 0.65 else 1
				end
				for _, bar in bars do
					bar.Size = Vector3.new(ctx.random:NextNumber(2, 6) * ctx.unit, 0.07, 0.07)
					bar.CFrame = CFrame.new(
						ctx.center
							+ Vector3.new(
								ctx.random:NextNumber(-1, 1),
								ctx.random:NextNumber(-0.5, 0.5) * ctx.height,
								0
							)
					)
					bar.Color = if ctx.random:NextNumber() < 0.5 then MAGENTA else CYAN
					bar.Transparency = ctx.random:NextNumber(0, 0.8)
				end
			end
		elseif t >= 1.9 then
			if first("break") then
				hideTarget(ctx)
				for _, double in doubles do
					double.part.Transparency = 1
				end
				for _, bar in bars do
					bar.Transparency = 1
				end
				shards = shatter(
					ctx,
					46,
					{ MAGENTA, CYAN, rgb(60, 60, 70) },
					Enum.Material.Neon,
					0.65,
					11 * ctx.unit
				)
				burst(ctx, ctx.center, CYAN, 30, 14)
			end
			-- Les cubes s'éparpillent par saccades.
			local age = math.floor((t - 1.9) * 14) / 14
			fly(ctx, shards, age, 22, phase(t, 2.3, 2.95))
		end
	end
end

---------------------------------------------------------------------------------------------------
-- Cage prismatique : un cube de lumière se forme, tourne de plus en plus vite, puis s'effondre.

local function prisme(ctx: Context): Update
	local first = once()
	local half = math.max(ctx.height, ctx.radius * 2) * 0.8 + ctx.unit
	local corners: { Vector3 } = {}
	for _, x in { -1, 1 } do
		for _, y in { -1, 1 } do
			for _, z in { -1, 1 } do
				table.insert(corners, Vector3.new(x, y, z))
			end
		end
	end
	local edges = {}
	for i = 1, #corners do
		for j = i + 1, #corners do
			-- Deux sommets d'une même arête ne diffèrent que sur un axe.
			if (corners[i] - corners[j]).Magnitude < 2.1 then
				local part = make(ctx, Vector3.one * 0.1, CFrame.new(ctx.center), VIOLET)
				table.insert(edges, { part = part, a = corners[i], b = corners[j] })
			end
		end
	end
	local orbs = {}
	for _, corner in corners do
		local part =
			make(ctx, Vector3.one * 0.1, CFrame.new(ctx.center), CYAN, nil, 0, Enum.PartType.Ball)
		table.insert(orbs, { part = part, corner = corner })
	end
	local panels = {}
	for i = 1, math.max(6, math.floor(14 * ctx.particles)) do
		local part = make(
			ctx,
			Vector3.one * 0.1,
			CFrame.new(ctx.center),
			VIOLET,
			Enum.Material.ForceField,
			1
		)
		table.insert(panels, {
			part = part,
			face = i % 4,
			x = ctx.random:NextNumber(-0.65, 0.65),
			y = ctx.random:NextNumber(-0.65, 0.8),
			size = ctx.random:NextNumber(0.25, 0.5),
		})
	end
	return function(t: number)
		local form = phase(t, 0, 0.8)
		local spin = phase(t, 1, 2.8)
		local collapse = phase(t, 2.8, 3.15) ^ 2
		local scale = (1 - collapse) * half
		local lift = UP * (spin * half * 0.35)
		local frame = CFrame.new(ctx.center + lift)
			* CFrame.Angles(spin ^ 2 * 1.2, spin ^ 2 * 7, spin ^ 2 * 0.7)
		if collapse >= 1 then
			if first("collapse") then
				hideTarget(ctx)
				for _, group in { edges :: { any }, orbs :: { any }, panels :: { any } } do
					for _, item in group do
						item.part.Transparency = 1
					end
				end
				local point = ctx.center + lift
				flash(ctx, point, WHITE, half * 3)
				burst(ctx, point, CYAN, 45, 26)
				ring(ctx, ctx.ground, VIOLET, half * 6)
				for _, axis in { Vector3.xAxis, Vector3.yAxis, Vector3.zAxis } do
					local line = make(ctx, Vector3.one * 0.1, CFrame.new(point), WHITE)
					between(
						line,
						point - axis * half * 2.5,
						point + axis * half * 2.5,
						0.2 * ctx.unit
					)
					TweenService:Create(line, TweenInfo.new(0.4), { Transparency = 1 }):Play()
				end
			end
			return
		end
		for index, edge in edges do
			local grow = phase(form, (index - 1) / 24, (index - 1) / 24 + 0.5)
			local a = frame * (edge.a * scale)
			local b = a:Lerp(frame * (edge.b * scale), grow)
			between(edge.part, a, b, 0.2 * ctx.unit)
			edge.part.Color = if math.floor(t * 8 + index) % 7 == 0 then CYAN else VIOLET
			edge.part.Transparency = if grow > 0 then 0 else 1
		end
		for _, orb in orbs do
			orb.part.Size = Vector3.one * (form * 0.8 * ctx.unit * (1 - collapse) + 0.05)
			orb.part.CFrame = CFrame.new(frame * (orb.corner * scale))
		end
		for index, panel in panels do
			local turn = CFrame.Angles(0, panel.face * math.pi / 2 + t * 0.6, 0)
			local float = math.sin(t * 4 + index) * 0.06
			panel.part.Size = Vector3.new(panel.size * scale, panel.size * scale, 0.1)
			panel.part.CFrame = frame
				* turn
				* CFrame.new(panel.x * scale, (panel.y + float) * scale, -scale * 0.85)
			panel.part.Transparency = 1 - phase(t, 0.5, 1) * 0.8
		end
		local rise = CFrame.new(ctx.center + lift) * CFrame.Angles(0, spin ^ 2 * 5, spin * 0.6)
		pose(ctx, rise, 1 - collapse)
	end
end

---------------------------------------------------------------------------------------------------
-- Étoile effondrée : une étoile naît au-dessus de la cible, l'aspire, implose et explose.

local function etoile(ctx: Context): Update
	local gold = rgb(255, 214, 110)
	local night = rgb(80, 70, 190)
	local first = once()
	local heart = ctx.center + UP * (ctx.height * 0.9 + 2 * ctx.unit)
	local star = make(ctx, Vector3.one * 0.1, CFrame.new(heart), gold, nil, 0, Enum.PartType.Ball)
	local light = Instance.new("PointLight")
	light.Color = gold
	light.Range = 24
	light.Parent = star
	local rays = {}
	for _ = 1, 6 do
		table.insert(rays, {
			part = make(ctx, Vector3.one * 0.1, CFrame.new(heart), WHITE, nil, 0.25),
			axis = ctx.random:NextUnitVector(),
		})
	end
	local motes = {}
	for i = 1, math.floor(32 * ctx.particles) do
		table.insert(motes, {
			part = make(
				ctx,
				Vector3.one * 0.22 * ctx.unit,
				CFrame.new(heart),
				if i % 2 == 0 then gold else night
			),
			direction = ctx.random:NextUnitVector(),
			delay = ctx.random:NextNumber(0, 1),
		})
	end
	return function(t: number)
		local born = phase(t, 0, 0.6)
		local pull = phase(t, 0.7, 2.1) ^ 2
		local implode = phase(t, 2.1, 2.5)
		if t < 2.5 then
			star.Size = Vector3.one * (born * 2.6 * ctx.unit * (1 - implode ^ 3) + 0.1)
			star.Color = gold:Lerp(night, implode)
			for index, ray in rays do
				local axis = CFrame.fromAxisAngle(ray.axis, t * (2 + pull * 10)) * UP
				local length = born * (2.8 + math.sin(t * 9 + index)) * ctx.unit * (1 - implode)
				between(ray.part, heart - axis * length, heart + axis * length, 0.12 * ctx.unit)
			end
			for _, mote in motes do
				local k = (t * 1.1 + mote.delay) % 1
				mote.part.CFrame = CFrame.new(heart + mote.direction * ((1 - k) * 9 * ctx.unit))
				mote.part.Transparency = 1 - born
			end
		elseif first("nova") then
			star.Transparency = 1
			light.Enabled = false
			for _, ray in rays do
				ray.part.Transparency = 1
			end
			for _, mote in motes do
				mote.part.Transparency = 1
			end
			flash(ctx, heart, gold, ctx.height * 3)
			burst(ctx, heart, WHITE, 45, 30)
			burst(ctx, heart, night, 30, 16)
			ring(ctx, ctx.ground, gold, ctx.height * 4)
		end
		if pull < 1 then
			-- Les morceaux de la cible montent en spirale vers l'étoile.
			for index, piece in ctx.pieces do
				local own = math.clamp(pull * 1.35 - (index % 5) * 0.07, 0, 1)
				local from = ctx.center + piece.offset.Position
				local swirl = CFrame.Angles(0, own * math.pi * 4, 0)
				local position = heart + swirl * ((from - heart) * (1 - own))
				piece.part.Size = piece.size * math.max(0.05, 1 - own)
				piece.part.CFrame = CFrame.new(position)
					* piece.offset.Rotation
					* CFrame.Angles(own * 5, own * 7, 0)
				piece.part.Color = piece.color:Lerp(gold, own)
			end
		elseif first("absorbed") then
			hideTarget(ctx)
		end
	end
end

---------------------------------------------------------------------------------------------------

-- Mesure la cible (boîte alignée sur les axes) et prépare le contexte d'une finition.
local function context(folder: Folder, parts: { BasePart }, particles: number): Context
	local low = Vector3.one * math.huge
	local high = Vector3.one * -math.huge
	for _, part in parts do
		local cf, half = part.CFrame, part.Size / 2
		local extent = Vector3.new(
			math.abs(cf.RightVector.X) * half.X
				+ math.abs(cf.UpVector.X) * half.Y
				+ math.abs(cf.LookVector.X) * half.Z,
			math.abs(cf.RightVector.Y) * half.X
				+ math.abs(cf.UpVector.Y) * half.Y
				+ math.abs(cf.LookVector.Y) * half.Z,
			math.abs(cf.RightVector.Z) * half.X
				+ math.abs(cf.UpVector.Z) * half.Y
				+ math.abs(cf.LookVector.Z) * half.Z
		)
		low = low:Min(cf.Position - extent)
		high = high:Max(cf.Position + extent)
	end
	local center = (low + high) / 2
	local size = high - low
	local pieces: { Piece } = {}
	for _, part in parts do
		table.insert(pieces, {
			part = part,
			offset = CFrame.new(-center) * part.CFrame,
			size = part.Size,
			color = part.Color,
			transparency = part.Transparency,
		})
	end
	return {
		folder = folder,
		pieces = pieces,
		center = center,
		ground = Vector3.new(center.X, low.Y, center.Z),
		height = size.Y,
		radius = math.max(size.X, size.Z) / 2,
		unit = math.clamp(math.max(size.X, size.Y, size.Z) / 5, 0.8, 3),
		particles = particles,
		random = Random.new(),
	}
end

local effects: { [string]: (ctx: Context) -> Update } = {
	givre = givre,
	petrification = petrification,
	racines = racines,
	corbeaux = corbeaux,
	chaines = chaines,
	rupture = rupture,
	prisme = prisme,
	etoile = etoile,
}

return { context = context, effects = effects }
