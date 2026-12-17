--!strict
-- Construction procédurale (en Parts) des lieux à explorer. Chaque lieu est bâti autour de l'origine locale,
-- sol à Y = 0, entrée côté -Z (devant). Renvoie le modèle et les points utiles (coffres, gardes, boss) en
-- coordonnées locales ; le serveur pose l'ensemble avec un CFrame (position + orientation).

local Seeded = require("./Seeded")

local PoiBuilder = {}

export type Built = {
	model: Model,
	chestSpots: { Vector3 },
	guardSpots: { Vector3 },
	bossSpot: Vector3?,
}

local function rgb(c: { number }): Color3
	return Color3.fromRGB(c[1], c[2], c[3])
end

local function part(
	parent: Instance,
	shape: Enum.PartType,
	cf: CFrame,
	size: Vector3,
	color: Color3,
	material: Enum.Material
): Part
	local p = Instance.new("Part")
	p.Shape = shape
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = material
	p.Color = color
	p.Size = size
	p.CFrame = cf
	p.Parent = parent
	return p
end

local function block(
	parent: Instance,
	cf: CFrame,
	size: Vector3,
	color: Color3,
	material: Enum.Material
): Part
	return part(parent, Enum.PartType.Block, cf, size, color, material)
end

local function ball(
	parent: Instance,
	position: Vector3,
	diameter: Vector3,
	color: Color3,
	material: Enum.Material
): Part
	return part(parent, Enum.PartType.Ball, CFrame.new(position), diameter, color, material)
end

-- Cylindre debout (l'axe du cylindre Roblox est X : on le tourne autour de Z).
local function column(
	parent: Instance,
	base: Vector3,
	height: number,
	diameter: number,
	color: Color3,
	material: Enum.Material
): Part
	return part(
		parent,
		Enum.PartType.Cylinder,
		CFrame.new(base + Vector3.new(0, height / 2, 0)) * CFrame.Angles(0, 0, math.pi / 2),
		Vector3.new(height, diameter, diameter),
		color,
		material
	)
end

local function glow(parent: Instance, cf: CFrame, size: Vector3, color: Color3): Part
	local p = block(parent, cf, size, color, Enum.Material.Neon)
	p.CanCollide = false
	return p
end

local function light(parent: Part, color: Color3, range: number, brightness: number)
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = range
	l.Brightness = brightness
	l.Parent = parent
end

local function sparkles(parent: Part, color: Color3, rate: number, spread: number)
	local e = Instance.new("ParticleEmitter")
	e.Color = ColorSequence.new(color)
	e.Rate = rate
	e.Lifetime = NumberRange.new(2, 4)
	e.Speed = NumberRange.new(0.5, 2)
	e.Size = NumberSequence.new(0.35)
	e.LightEmission = 1
	e.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.2, 0.2),
		NumberSequenceKeypoint.new(1, 1),
	})
	e.SpreadAngle = Vector2.new(spread, spread)
	e.Parent = parent
end

-- Socle : disque de terre sous le lieu, pour cacher les pentes du terrain.
local function pad(parent: Instance, radius: number, color: Color3, material: Enum.Material)
	local p = part(
		parent,
		Enum.PartType.Cylinder,
		CFrame.new(0, -7.5, 0) * CFrame.Angles(0, 0, math.pi / 2),
		Vector3.new(16, radius * 2, radius * 2),
		color,
		material
	)
	p.Name = "Pad"
end

local function polar(radius: number, angle: number, y: number): Vector3
	return Vector3.new(math.cos(angle) * radius, y, math.sin(angle) * radius)
end

-- Angle -90° = devant (-Z). Vrai si l'angle est dans l'ouverture d'entrée.
local FRONT = -math.pi / 2
local function inGap(angle: number, half: number): boolean
	local d = (angle - FRONT + math.pi) % (2 * math.pi) - math.pi
	return math.abs(d) < half
end

local builders: { [string]: (Model, () -> number, any) -> Built } = {}

builders.grotte = function(model, rng, palette)
	local stone, dark, accent, lit =
		rgb(palette[1]), rgb(palette[2]), rgb(palette[3]), rgb(palette[4])
	pad(model, 27, dark, Enum.Material.Rock)
	-- Sol de la chambre.
	local floor = column(model, Vector3.new(0, -0.2, 0), 0.8, 30, dark, Enum.Material.Slate)
	floor.Name = "Floor"
	-- Rangée basse de murs, rangée haute, puis voûte ; l'entrée reste ouverte.
	for i = 0, 15 do
		local a = i / 16 * math.pi * 2
		if not inGap(a, 0.5) then
			local d = 17 + rng() * 5
			ball(
				model,
				polar(23, a, 6),
				Vector3.new(d, d * (0.8 + rng() * 0.3), d),
				stone,
				Enum.Material.Slate
			)
		end
	end
	for i = 0, 9 do
		local a = i / 10 * math.pi * 2 + 0.2
		if not inGap(a, 0.45) then
			local d = 17 + rng() * 4
			ball(model, polar(15, a, 15), Vector3.new(d, d * 0.8, d), stone, Enum.Material.Rock)
		end
	end
	ball(model, Vector3.new(0, 21, 3), Vector3.new(26, 18, 26), dark, Enum.Material.Rock)
	-- Entrée : deux piliers et un linteau.
	for _, side in { -1, 1 } do
		block(
			model,
			CFrame.new(side * 7.5, 6, -22) * CFrame.Angles(0, side * 0.2, 0),
			Vector3.new(6, 12, 7),
			stone,
			Enum.Material.Slate
		)
	end
	block(model, CFrame.new(0, 12.5, -22), Vector3.new(22, 4, 8), dark, Enum.Material.Slate)
	-- Éboulis et rochers autour.
	for _ = 1, 10 do
		local a = rng() * math.pi * 2
		local r = 28 + rng() * 6
		local d = 3 + rng() * 5
		ball(model, polar(r, a, d / 4), Vector3.new(d, d * 0.7, d), stone, Enum.Material.Slate)
	end
	-- Cristaux lumineux et stalagmites.
	local lamp = block(model, CFrame.new(0, 2, 0), Vector3.new(1, 1, 1), lit, Enum.Material.Neon)
	lamp.Transparency = 1
	lamp.CanCollide = false
	light(lamp, lit, 36, 1.6)
	sparkles(lamp, lit, 6, 180)
	for i = 1, 7 do
		local a = i / 7 * math.pi * 2 + rng()
		local r = 7 + rng() * 5
		local h = 2 + rng() * 4
		local cf = CFrame.new(polar(r, a, h / 2)) * CFrame.Angles(rng() * 0.5, a, rng() * 0.5)
		glow(model, cf, Vector3.new(1.2, h, 1.2), if i % 2 == 0 then accent else lit)
	end
	for i = 1, 5 do
		local a = i / 5 * math.pi * 2 + 0.6
		column(model, polar(9 + rng() * 3, a, 0), 3 + rng() * 3, 2, dark, Enum.Material.Slate)
	end
	return {
		model = model,
		chestSpots = { Vector3.new(0, 0, 9) },
		guardSpots = { Vector3.new(-7, 0, 2), Vector3.new(7, 0, 2), Vector3.new(0, 0, -5) },
		bossSpot = nil,
	}
end

builders.bosquet = function(model, rng, palette)
	local leaf, deep, bloom, lit =
		rgb(palette[1]), rgb(palette[2]), rgb(palette[3]), rgb(palette[4])
	pad(model, 48, deep, Enum.Material.Grass)
	local lawn = column(
		model,
		Vector3.new(0, -0.2, 0),
		0.8,
		80,
		Color3.fromRGB(96, 168, 98),
		Enum.Material.LeafyGrass
	)
	lawn.Name = "Lawn"
	-- Deux couronnes d'arbres (le tronc et la cime) et une haie dense au sol : une seule entrée.
	for ringIndex, radius in { 41, 47 } do
		local count = if ringIndex == 1 then 24 else 28
		for i = 0, count - 1 do
			local a = i / count * math.pi * 2 + ringIndex * 0.11
			if not inGap(a, 0.2) then
				local h = 22 + rng() * 12
				local base = polar(radius, a, 0)
				column(model, base, h, 3.6, Color3.fromRGB(96, 70, 54), Enum.Material.Wood)
				local c = if rng() < 0.5 then leaf else deep
				ball(
					model,
					base + Vector3.new(0, h, 0),
					Vector3.new(19, 15, 19),
					c,
					Enum.Material.LeafyGrass
				)
				ball(
					model,
					base + Vector3.new(rng() * 4 - 2, h + 6, rng() * 4 - 2),
					Vector3.new(13, 11, 13),
					leaf,
					Enum.Material.Grass
				)
				if rng() < 0.4 then
					glow(
						model,
						CFrame.new(base + Vector3.new(0, h * 0.5, 0)),
						Vector3.new(0.5, h * 0.7, 0.5),
						bloom
					)
				end
			end
		end
	end
	for i = 0, 47 do
		local a = i / 48 * math.pi * 2
		if not inGap(a, 0.19) then
			ball(model, polar(43.5, a, 4), Vector3.new(11, 11, 11), deep, Enum.Material.Grass)
		end
	end
	-- Arche d'entrée : deux grands arbres et une guirlande lumineuse.
	for _, side in { -1, 1 } do
		local base = Vector3.new(side * 8.5, 0, -44)
		column(model, base, 34, 5, Color3.fromRGB(110, 78, 58), Enum.Material.Wood)
		ball(
			model,
			base + Vector3.new(-side * 4, 34, 0),
			Vector3.new(22, 14, 22),
			leaf,
			Enum.Material.LeafyGrass
		)
		glow(
			model,
			CFrame.new(base + Vector3.new(-side * 3, 22, -2.6)),
			Vector3.new(0.5, 24, 0.5),
			lit
		)
	end
	glow(model, CFrame.new(0, 24, -44.5), Vector3.new(17, 0.6, 0.6), bloom)
	-- Champignons lumineux et lucioles.
	for _ = 1, 16 do
		local a = rng() * math.pi * 2
		local r = 6 + rng() * 30
		local p = polar(r, a, 0)
		local h = 1.5 + rng() * 3
		column(model, p, h, 0.9, Color3.fromRGB(240, 232, 214), Enum.Material.SmoothPlastic)
		local cap = ball(
			model,
			p + Vector3.new(0, h, 0),
			Vector3.new(h * 1.5, h * 0.8, h * 1.5),
			if rng() < 0.5 then bloom else lit,
			Enum.Material.Neon
		)
		cap.CanCollide = false
	end
	local fog = block(model, CFrame.new(0, 5, 0), Vector3.new(2, 2, 2), lit, Enum.Material.Neon)
	fog.Transparency = 1
	fog.CanCollide = false
	light(fog, lit, 40, 1.2)
	sparkles(fog, lit, 14, 180)
	-- Autel central.
	column(
		model,
		Vector3.new(0, 0, 0),
		1.5,
		14,
		Color3.fromRGB(170, 170, 176),
		Enum.Material.Marble
	)
	column(
		model,
		Vector3.new(0, 1.5, 0),
		1.2,
		10,
		Color3.fromRGB(190, 190, 196),
		Enum.Material.Marble
	)
	for i = 0, 3 do
		local a = i / 4 * math.pi * 2 + math.pi / 4
		column(model, polar(8.5, a, 0), 7, 1.6, Color3.fromRGB(200, 200, 206), Enum.Material.Marble)
		glow(model, CFrame.new(polar(8.5, a, 7.6)), Vector3.new(1.2, 1.2, 1.2), lit)
	end
	local guards = {}
	for i = 0, 3 do
		table.insert(guards, polar(20, i / 4 * math.pi * 2 + 0.4, 0))
	end
	return {
		model = model,
		chestSpots = { Vector3.new(0, 2.7, 0) },
		guardSpots = guards,
		bossSpot = nil,
	}
end

builders.forteresse = function(model, rng, palette)
	local stone, dark, banner, ember =
		rgb(palette[1]), rgb(palette[2]), rgb(palette[3]), rgb(palette[4])
	local H, T, HALF = 24, 6, 58
	pad(model, 74, Color3.fromRGB(90, 76, 64), Enum.Material.Ground)
	local yard = block(
		model,
		CFrame.new(0, -0.3, 0),
		Vector3.new(HALF * 2, 1, HALF * 2),
		Color3.fromRGB(110, 100, 92),
		Enum.Material.Cobblestone
	)
	yard.Name = "Yard"
	local function wall(center: Vector3, length: number, alongX: boolean)
		local size = if alongX then Vector3.new(length, H, T) else Vector3.new(T, H, length)
		block(
			model,
			CFrame.new(center + Vector3.new(0, H / 2, 0)),
			size,
			stone,
			Enum.Material.Brick
		)
		-- Créneaux.
		local n = math.floor(length / 5)
		for i = 0, n - 1 do
			local offset = (i + 0.5) / n * length - length / 2
			local at = if alongX
				then Vector3.new(offset, H + 1.5, 0)
				else Vector3.new(0, H + 1.5, offset)
			if i % 2 == 0 then
				block(
					model,
					CFrame.new(center + at),
					if alongX then Vector3.new(3, 3, T) else Vector3.new(T, 3, 3),
					dark,
					Enum.Material.Brick
				)
			end
		end
	end
	-- Murs : le mur avant garde une porte de 16.
	wall(Vector3.new(0, 0, HALF), HALF * 2, true)
	wall(Vector3.new(-HALF, 0, 0), HALF * 2, false)
	wall(Vector3.new(HALF, 0, 0), HALF * 2, false)
	wall(Vector3.new(-(HALF + 8) / 2 - 4, 0, -HALF), HALF - 8, true)
	wall(Vector3.new((HALF + 8) / 2 + 4, 0, -HALF), HALF - 8, true)
	-- Tours d'angle et de porte, avec toit en cône empilé.
	local function tower(p: Vector3, height: number, radius: number)
		column(model, p, height, radius * 2, stone, Enum.Material.Brick)
		column(model, p + Vector3.new(0, height, 0), 2, radius * 2 + 2, dark, Enum.Material.Brick)
		for k = 0, 3 do
			local r = radius * (1.8 - k * 0.4)
			column(
				model,
				p + Vector3.new(0, height + 2 + k * 3, 0),
				3,
				math.max(r, 1),
				banner,
				Enum.Material.Slate
			)
		end
		local torch = glow(
			model,
			CFrame.new(p + Vector3.new(0, height - 4, -radius - 0.5)),
			Vector3.new(1, 1.4, 1),
			ember
		)
		light(torch, ember, 28, 1.4)
	end
	tower(Vector3.new(-HALF, 0, HALF), 38, 9)
	tower(Vector3.new(HALF, 0, HALF), 38, 9)
	tower(Vector3.new(-HALF, 0, -HALF), 38, 9)
	tower(Vector3.new(HALF, 0, -HALF), 38, 9)
	tower(Vector3.new(-10, 0, -HALF), 32, 6)
	tower(Vector3.new(10, 0, -HALF), 32, 6)
	-- Bannières et herses.
	for _, side in { -1, 1 } do
		block(
			model,
			CFrame.new(side * 10, 22, -HALF - 6.5),
			Vector3.new(3, 12, 0.4),
			banner,
			Enum.Material.Fabric
		)
	end
	for i = -3, 3 do
		block(
			model,
			CFrame.new(i * 2.2, 14, -HALF - 1),
			Vector3.new(0.6, 10, 0.6),
			Color3.fromRGB(50, 50, 56),
			Enum.Material.Metal
		).CanCollide =
			false
	end
	-- Donjon central : porte vers l'avant, toit plat, coffres au fond.
	local K, KH = 15, 20
	block(model, CFrame.new(-K, KH / 2, 22), Vector3.new(3, KH, 30), stone, Enum.Material.Brick)
	block(model, CFrame.new(K, KH / 2, 22), Vector3.new(3, KH, 30), stone, Enum.Material.Brick)
	block(
		model,
		CFrame.new(0, KH / 2, 37),
		Vector3.new(K * 2 + 3, KH, 3),
		stone,
		Enum.Material.Brick
	)
	block(
		model,
		CFrame.new(-(K / 2 + 4.5), KH / 2, 7),
		Vector3.new(K - 9, KH, 3),
		stone,
		Enum.Material.Brick
	)
	block(
		model,
		CFrame.new((K / 2 + 4.5), KH / 2, 7),
		Vector3.new(K - 9, KH, 3),
		stone,
		Enum.Material.Brick
	)
	block(model, CFrame.new(0, KH - 2, 7), Vector3.new(10, 4, 3), dark, Enum.Material.Brick)
	block(
		model,
		CFrame.new(0, KH + 1.5, 22),
		Vector3.new(K * 2 + 6, 3, 36),
		dark,
		Enum.Material.Slate
	)
	local brazier = glow(model, CFrame.new(0, 2, 22), Vector3.new(3, 2, 3), ember)
	light(brazier, ember, 40, 2)
	sparkles(brazier, ember, 10, 40)
	-- Palissades à pointes devant l'entrée et feux de camp dans la cour.
	for i = 0, 13 do
		local x = -34 + i * 5
		if math.abs(x) > 14 then
			column(
				model,
				Vector3.new(x, 0, -HALF - 9),
				7 + rng() * 2,
				1.2,
				Color3.fromRGB(104, 78, 56),
				Enum.Material.Wood
			)
		end
	end
	for _, spot in
		{
			Vector3.new(-30, 0, -22),
			Vector3.new(30, 0, -22),
			Vector3.new(-34, 0, 30),
			Vector3.new(34, 0, 30),
		}
	do
		block(
			model,
			CFrame.new(spot + Vector3.new(0, 0.4, 0)),
			Vector3.new(3, 0.8, 3),
			Color3.fromRGB(60, 48, 40),
			Enum.Material.Wood
		)
		local fire = glow(
			model,
			CFrame.new(spot + Vector3.new(0, 1.8, 0)),
			Vector3.new(1.6, 2.2, 1.6),
			ember
		)
		light(fire, ember, 26, 1.4)
		sparkles(fire, ember, 8, 30)
	end
	local guards = {}
	for _, p in
		{ { -28, -10 }, { 28, -10 }, { -22, 12 }, { 22, 12 }, { -38, 38 }, { 38, 38 }, { 0, -36 } }
	do
		table.insert(guards, Vector3.new(p[1], 0, p[2]))
	end
	return {
		model = model,
		chestSpots = { Vector3.new(-6, 0, 32), Vector3.new(6, 0, 32) },
		guardSpots = guards,
		bossSpot = Vector3.new(0, 0, 14),
	}
end

builders.ruines = function(model, rng, palette)
	local stone, dark, moss, lit =
		rgb(palette[1]), rgb(palette[2]), rgb(palette[3]), rgb(palette[4])
	pad(model, 36, moss, Enum.Material.Grass)
	local slab = column(model, Vector3.new(0, -0.2, 0), 0.8, 44, dark, Enum.Material.Cobblestone)
	slab.Name = "Slab"
	-- Colonnes brisées en cercle : hauteurs variées, certaines renversées.
	for i = 0, 9 do
		local a = i / 10 * math.pi * 2
		local r = 22
		local h = 4 + rng() * 11
		local base = polar(r, a, 0)
		if i % 4 == 3 then
			part(
				model,
				Enum.PartType.Cylinder,
				CFrame.new(base + Vector3.new(0, 1.2, 0)) * CFrame.Angles(0, a + 0.7, 0),
				Vector3.new(h, 2.6, 2.6),
				stone,
				Enum.Material.Marble
			)
		else
			column(model, base, h, 2.8, stone, Enum.Material.Marble)
			if h > 11 then
				block(
					model,
					CFrame.new(base + Vector3.new(0, h + 0.6, 0)),
					Vector3.new(4, 1.2, 4),
					dark,
					Enum.Material.Marble
				)
			end
		end
	end
	-- Pan d'arche à l'entrée.
	for _, side in { -1, 1 } do
		column(model, Vector3.new(side * 5, 0, -24), 13, 3, stone, Enum.Material.Marble)
	end
	block(
		model,
		CFrame.new(0, 14, -24) * CFrame.Angles(0, 0, 0.04),
		Vector3.new(14, 2.4, 3.4),
		stone,
		Enum.Material.Marble
	)
	-- Dalles éparses, herbe, gravats.
	for _ = 1, 14 do
		local p = polar(rng() * 20, rng() * math.pi * 2, 0.3)
		block(
			model,
			CFrame.new(p) * CFrame.Angles(0, rng() * 3, 0),
			Vector3.new(3 + rng() * 4, 0.6, 3 + rng() * 4),
			if rng() < 0.5 then stone else dark,
			Enum.Material.Slate
		)
	end
	for _ = 1, 8 do
		local p = polar(8 + rng() * 22, rng() * math.pi * 2, 0.6)
		ball(
			model,
			p,
			Vector3.new(2 + rng() * 3, 1.4 + rng() * 2, 2 + rng() * 3),
			moss,
			Enum.Material.Grass
		)
	end
	-- Autel central avec braise lumineuse.
	block(model, CFrame.new(0, 1, 0), Vector3.new(9, 2, 9), dark, Enum.Material.Marble)
	block(model, CFrame.new(0, 2.4, 0), Vector3.new(6, 1.2, 6), stone, Enum.Material.Marble)
	local flame = glow(model, CFrame.new(0, 6, 4.2), Vector3.new(0.8, 0.8, 0.8), lit)
	light(flame, lit, 30, 1.2)
	sparkles(flame, lit, 5, 120)
	return {
		model = model,
		chestSpots = { Vector3.new(0, 3, 0) },
		guardSpots = { Vector3.new(-12, 0, 6), Vector3.new(12, 0, 6) },
		bossSpot = nil,
	}
end

function PoiBuilder.build(kind: string, seed: number, palettes: any): Built
	local model = Instance.new("Model")
	model.Name = "Poi_" .. kind
	local anchor = Instance.new("Part")
	anchor.Name = "Anchor"
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.Transparency = 1
	anchor.Size = Vector3.new(1, 1, 1)
	anchor.CFrame = CFrame.new()
	anchor.Parent = model
	model.PrimaryPart = anchor
	local built = builders[kind](model, Seeded.new(`build:{kind}:{seed}`), palettes[kind])
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d.Name ~= "Anchor" then
			d.CastShadow = d.Size.Magnitude > 2
		end
	end
	return built
end

return PoiBuilder
