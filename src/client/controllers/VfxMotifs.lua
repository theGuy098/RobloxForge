--!strict
-- Mises en scène des attaques : 15 familles de mouvements construits en pièces néon, chacune avec
-- ses variantes. Chaque mise en scène commence à l'impact, remplit la zone réellement touchée et
-- se termine en `tempo` secondes.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local VfxZone = require(ReplicatedStorage:WaitForChild("Shared").logic.VfxZone)
local VfxPool = require(script.Parent.VfxPool)

export type Stage = {
	area: VfxZone.Zone,
	-- Repère au sol de la zone (regard = avant).
	frame: CFrame,
	-- Centre du lanceur et de la cible.
	caster: Vector3,
	target: Vector3,
	color: Color3,
	color2: Color3,
	variant: string,
	tempo: number,
	-- 1 sur ordinateur, réduit sur mobile.
	density: number,
}

-- Outils d'une mise en scène : les instants sont des fractions de `tempo`.
type Kit = {
	stage: Stage,
	-- Rayon utile de la zone (au moins 3 pour rester visible sur une cible seule).
	reach: number,
	at: (x: number, y: number, z: number) -> Vector3,
	count: (base: number) -> number,
	piece: (shape: string, color: Color3, transparency: number) -> BasePart?,
	anim: (from: number, to: number, step: (alpha: number) -> ()) -> (),
}

local UP = Vector3.yAxis

local function easeOut(alpha: number): number
	return 1 - (1 - alpha) ^ 3
end

-- Opaque puis disparition sur la fin.
local function vanish(alpha: number, base: number): number
	return base + (1 - base) * math.max(0, (alpha - 0.6) / 0.4)
end

local function ring(angle: number, radius: number): Vector3
	return Vector3.new(math.sin(angle) * radius, 0, -math.cos(angle) * radius)
end

local function line(part: BasePart, a: Vector3, b: Vector3, thickness: number)
	local length = (b - a).Magnitude
	if length < 0.02 then
		part.Transparency = 1
		return
	end
	part.Size = Vector3.new(thickness, thickness, length)
	part.CFrame = CFrame.lookAt((a + b) / 2, b)
end

-- Cylindre debout (l'axe d'un cylindre Roblox est X).
local function upright(part: BasePart, base: Vector3, height: number, diameter: number)
	part.Size = Vector3.new(math.max(0.05, height), diameter, diameter)
	part.CFrame = CFrame.new(base + UP * (height / 2)) * CFrame.Angles(0, 0, math.pi / 2)
end

---------------------------------------------------------------------------------------------------
-- Briques animées.

-- Croissant de lame : `plane` oriente l'arc, qui se dessine de `a0` à `a1` puis s'efface.
local function crescent(
	kit: Kit,
	plane: CFrame,
	radius: number,
	a0: number,
	a1: number,
	thickness: number,
	from: number,
	to: number,
	color: Color3
)
	local segments = kit.count(14)
	for i = 1, segments do
		local part = kit.piece("Block", color, 1)
		if part then
			local s0, s1 = (i - 1) / segments, i / segments
			local a = plane:PointToWorldSpace(ring(a0 + (a1 - a0) * s0, radius))
			local b = plane:PointToWorldSpace(ring(a0 + (a1 - a0) * s1, radius))
			-- Épais au milieu, effilé aux extrémités.
			local taper = math.sin(math.pi * (s0 + s1) / 2) * 0.85 + 0.15
			part.Size = Vector3.new(thickness * taper, 0.12, (b - a).Magnitude * 1.12)
			part.CFrame = CFrame.lookAt((a + b) / 2, b, plane.UpVector)
			kit.anim(from, to, function(alpha)
				local head = alpha / 0.45
				local tail = (alpha - 0.35) / 0.65
				part.Transparency = if s0 > head
					then 1
					else math.clamp((tail - s0) * 1.8 + 0.05, 0.05, 1)
			end)
		end
	end
end

-- Anneau qui s'ouvre (ou se referme) à plat.
local function wave(
	kit: Kit,
	center: Vector3,
	r0: number,
	r1: number,
	thickness: number,
	height: number,
	from: number,
	to: number,
	color: Color3
)
	local segments = math.max(8, kit.count(22))
	local parts: { BasePart } = {}
	for _ = 1, segments do
		local part = kit.piece("Block", color, 1)
		if part then
			table.insert(parts, part)
		end
	end
	kit.anim(from, to, function(alpha)
		local radius = r0 + (r1 - r0) * easeOut(alpha)
		for i, part in parts do
			local a = center + ring((i - 1) / segments * math.pi * 2, radius)
			local b = center + ring(i / segments * math.pi * 2, radius)
			local length = (b - a).Magnitude
			if length > 0.02 then
				part.Size = Vector3.new(thickness, height * (1 - alpha * 0.7), length + 0.1)
				part.CFrame = CFrame.lookAt((a + b) / 2, b)
				part.Transparency = vanish(alpha, 0.15)
			end
		end
	end)
end

-- Boule qui gonfle (ou implose) et s'efface.
local function orb(
	kit: Kit,
	center: Vector3,
	d0: number,
	d1: number,
	from: number,
	to: number,
	color: Color3,
	transparency: number
)
	local part = kit.piece("Ball", color, 1)
	if part then
		kit.anim(from, to, function(alpha)
			part.Size = Vector3.one * math.max(0.1, d0 + (d1 - d0) * easeOut(alpha))
			part.CFrame = CFrame.new(center)
			part.Transparency = vanish(alpha, transparency)
		end)
	end
end

-- Objet qui file d'un point à un autre ; `spin` en tours, `linger` = part du temps plantée au bout.
local function fly(
	kit: Kit,
	shape: string,
	size: Vector3,
	a: Vector3,
	b: Vector3,
	from: number,
	to: number,
	color: Color3,
	spin: number,
	linger: number?
)
	if (b - a).Magnitude < 0.05 then
		return
	end
	local part = kit.piece(shape, color, 1)
	if part == nil then
		return
	end
	local facing = CFrame.lookAt(a, b).Rotation
	local stay = linger or 0
	kit.anim(from, to, function(alpha)
		local travel = math.min(1, alpha / (1 - stay))
		part.Size = size
		part.CFrame = CFrame.new(a:Lerp(b, travel))
			* facing
			* CFrame.Angles(0, 0, spin * travel * math.pi * 2)
		part.Transparency = if stay > 0
			then vanish(alpha, 0.05)
			else (if alpha >= 1 then 1 else 0.05)
	end)
end

-- Pic triangulaire (deux coins accolés) qui jaillit de `base` puis rentre.
local function spike(
	kit: Kit,
	base: CFrame,
	height: number,
	width: number,
	from: number,
	to: number,
	color: Color3
)
	for _, yaw in { 0, math.pi } do
		local part = kit.piece("Wedge", color, 1)
		if part then
			kit.anim(from, to, function(alpha)
				local grow = math.min(1, alpha / 0.18)
				local sink = math.max(0, (alpha - 0.75) / 0.25)
				local h = math.max(0.1, height * grow * (1 - sink))
				part.Size = Vector3.new(width * 0.45, h, width / 2)
				part.CFrame = base * CFrame.Angles(0, yaw, 0) * CFrame.new(0, h / 2, -width / 4)
				part.Transparency = vanish(alpha, 0.15)
			end)
		end
	end
end

-- Colonne de lumière qui s'ouvre puis s'amincit.
local function pillar(
	kit: Kit,
	base: Vector3,
	height: number,
	diameter: number,
	from: number,
	to: number,
	color: Color3,
	transparency: number
)
	local part = kit.piece("Cylinder", color, 1)
	if part then
		kit.anim(from, to, function(alpha)
			local open = math.min(1, alpha * 6)
			local thin = 1 - math.max(0, (alpha - 0.4) / 0.6)
			upright(part, base, height, math.max(0.05, diameter * open * thin))
			part.Transparency = vanish(alpha, transparency)
		end)
	end
end

-- Ligne brisée (éclair, fissure) entre deux points, qui clignote.
local function jagged(
	kit: Kit,
	a: Vector3,
	b: Vector3,
	jitter: number,
	thickness: number,
	from: number,
	to: number,
	color: Color3
)
	local steps = math.max(4, kit.count(7))
	local random = Random.new()
	local previous = a
	for i = 1, steps do
		local point = a:Lerp(b, i / steps)
		if i < steps then
			point += Vector3.new(
				random:NextNumber(-jitter, jitter),
				random:NextNumber(-jitter, jitter) * 0.3,
				random:NextNumber(-jitter, jitter)
			)
		end
		local part = kit.piece("Block", color, 1)
		if part then
			local p0, p1 = previous, point
			kit.anim(from, to, function(alpha)
				line(part, p0, p1, thickness * (1 - alpha * 0.75))
				local blink = if alpha > 0.25 and alpha < 0.38 then 0.8 else 0
				part.Transparency = math.max(blink, vanish(alpha, 0))
			end)
		end
		previous = point
	end
end

-- Éclats projetés en cloche depuis un point.
local function debris(
	kit: Kit,
	center: Vector3,
	amount: number,
	spread: number,
	size: number,
	from: number,
	to: number,
	color: Color3
)
	for i = 1, amount do
		local part = kit.piece("Block", color, 1)
		if part then
			local angle = i / amount * math.pi * 2 + i
			local distance = spread * (0.45 + (i % 3) * 0.25)
			local lift = 2 + (i % 4)
			kit.anim(from, to, function(alpha)
				local offset = ring(angle, distance * alpha)
					+ UP * (math.sin(alpha * math.pi) * lift)
				part.Size = Vector3.one * size * (1 - alpha * 0.5)
				part.CFrame = CFrame.new(center + offset)
					* CFrame.Angles(alpha * 6, angle, alpha * 4)
				part.Transparency = vanish(alpha, 0)
			end)
		end
	end
end

-- Pièce dont la taille est fixe et la position suit une fonction du temps.
local function shard(
	kit: Kit,
	size: Vector3,
	place: (alpha: number) -> CFrame,
	from: number,
	to: number,
	color: Color3,
	transparency: number
)
	local part = kit.piece("Block", color, 1)
	if part then
		kit.anim(from, to, function(alpha)
			part.Size = size
			part.CFrame = place(alpha)
			part.Transparency = vanish(alpha, transparency)
		end)
	end
end

-- Point au sol sous la cible (ou centre de la zone).
local function footOf(kit: Kit): Vector3
	local stage = kit.stage
	if stage.area.anchor == "target" then
		return Vector3.new(stage.target.X, stage.frame.Y + 0.2, stage.target.Z)
	end
	return kit.at(0, 0.2, 0)
end

---------------------------------------------------------------------------------------------------
-- Les familles.

local FAMILIES: { [string]: (kit: Kit) -> () } = {}

function FAMILIES.taille(kit: Kit)
	local stage = kit.stage
	local variant = stage.variant
	local single = stage.area.anchor == "target"
	local radius = if single then 3.5 else kit.reach * 0.9
	-- Les coups sur une cible tournent autour d'elle ; les arcs larges partent du lanceur.
	local center = if single
		then CFrame.lookAt(stage.target, stage.target + stage.frame.LookVector) * CFrame.new(
			0,
			0,
			radius * 0.6
		)
		else stage.frame * CFrame.new(0, 2.4, 0)
	local half = if stage.area.kind == "cone" then math.rad(stage.area.angle / 2) else math.rad(80)
	local thick = math.clamp(radius * 0.22, 0.8, 2.8)
	if variant == "diagonale" then
		local plane = center * CFrame.Angles(0, 0, math.rad(35))
		crescent(kit, plane, radius, -half, half, thick, 0, 0.8, stage.color2)
		crescent(kit, plane, radius * 0.8, -half, half, thick * 0.5, 0.1, 0.95, stage.color)
	elseif variant == "croix" then
		for i, tilt in { 45, -45 } do
			local plane = center * CFrame.Angles(0, 0, math.rad(tilt))
			local start = (i - 1) * 0.25
			crescent(kit, plane, radius, -half, half, thick, start, start + 0.7, stage.color2)
		end
		orb(kit, stage.target, 0.5, 3, 0.35, 0.7, stage.color, 0.2)
	elseif variant == "triple" then
		for i, tilt in { 20, -30, 70 } do
			local start = (i - 1) * 0.22
			local side = if i % 2 == 0 then -1 else 1
			crescent(
				kit,
				center * CFrame.Angles(0, 0, math.rad(tilt)),
				radius * (0.7 + i * 0.12),
				-half * side,
				half * side,
				thick * 0.7,
				start,
				start + 0.55,
				if i == 3 then stage.color2 else stage.color
			)
		end
	elseif variant == "verticale" then
		local plane = center * CFrame.Angles(0, 0, math.rad(90))
		local top, bottom = math.rad(-100), math.rad(30)
		crescent(kit, plane, radius * 1.15, top, bottom, thick * 1.3, 0, 0.7, stage.color2)
		local foot = footOf(kit)
		wave(kit, foot, 0.5, 5, 0.5, 0.4, 0.3, 0.9, stage.color)
		debris(kit, foot, kit.count(8), 4, 0.5, 0.3, 1, stage.color)
	elseif variant == "large" then
		for i = 1, 3 do
			crescent(
				kit,
				stage.frame * CFrame.new(0, 0.8 + i * 0.8, 0),
				kit.reach * (1.02 - i * 0.13),
				-half,
				half,
				thick * 0.6,
				(i - 1) * 0.12,
				0.65 + i * 0.1,
				if i == 1 then stage.color2 else stage.color
			)
		end
	else -- cercle
		for i = 1, 2 do
			local turn = if i == 1 then math.pi else -math.pi
			local start = (i - 1) * 0.28
			crescent(
				kit,
				center * CFrame.Angles(math.rad(if i == 1 then 8 else -8), 0, 0),
				radius * (if i == 1 then 1 else 0.68),
				-turn,
				turn,
				thick * 0.8,
				start,
				start + 0.72,
				if i == 1 then stage.color2 else stage.color
			)
		end
	end
end

function FAMILIES.seisme(kit: Kit)
	local stage = kit.stage
	local ground = footOf(kit)
	local rock = stage.color:Lerp(Color3.new(0, 0, 0), 0.35)
	local function stone(position: Vector3, size: number, from: number)
		local base = CFrame.new(position) * CFrame.Angles(0.15, position.X + position.Z, 0.12)
		spike(kit, base, size * 1.6, size * 1.4, from, math.min(1, from + 0.65), rock)
	end
	local points = VfxZone.scatter(stage.area, kit.count(16))
	if stage.variant == "faille" then
		-- Des fissures courent vers l'avant et soulèvent la roche sur leur passage.
		local length = VfxZone.extent(stage.area)
		for _, side in { -0.8, 0, 0.8 } do
			local tip: Vector3
			if stage.area.kind == "cone" then
				local angle = side * math.rad(stage.area.angle / 2)
				tip = kit.at(math.sin(angle) * length, 0.25, math.cos(angle) * length)
			else
				tip = kit.at(side * stage.area.width * 0.45, 0.25, length)
			end
			jagged(kit, kit.at(0, 0.25, 0), tip, 1, 0.55, 0, 0.9, stage.color2)
		end
		for _, point in points do
			local delay = math.min(0.35, math.abs(point.z) / math.max(1, length) * 0.35)
			stone(kit.at(point.x, 0, point.z), 1.5, delay)
		end
	elseif stage.variant == "pas" then
		for i = 1, 3 do
			local start = (i - 1) * 0.22
			local color = if i == 3 then stage.color2 else stage.color
			wave(kit, ground, 0.5, kit.reach * i / 3, 0.9, 1.9 - i * 0.3, start, start + 0.5, color)
		end
		for i, point in VfxZone.rim(stage.area, kit.count(10)) do
			stone(kit.at(point.x * 0.9, 0, point.z * 0.9), 1.4, 0.35 + (i % 2) * 0.05)
		end
	elseif stage.variant == "ecroulement" then
		-- Des blocs tombent du ciel puis éclatent.
		for i, point in points do
			local landing = kit.at(point.x, 0.8, point.z)
			local start = (i % 5) * 0.06
			local size = Vector3.one * (1.2 + (i % 3) * 0.6)
			local sky = landing + UP * (14 + i % 4 * 2)
			fly(kit, "Block", size, sky, landing, start, start + 0.35, rock, 0.7)
			if i % 3 == 0 then
				debris(kit, landing, 4, 3, 0.5, start + 0.35, 1, stage.color)
			end
		end
		wave(kit, ground, 1, kit.reach, 1.2, 0.8, 0.35, 0.95, stage.color2)
	else -- cratère
		local radius = math.max(4, kit.reach)
		orb(kit, ground, 1, radius * 0.7, 0, 0.4, stage.color2, 0.25)
		local cracks = kit.count(7)
		for i = 1, cracks do
			local angle = i / cracks * math.pi * 2 + 0.4
			jagged(kit, ground, ground + ring(angle, radius), 0.8, 0.45, 0.05, 0.95, stage.color)
			stone(ground + ring(angle + 0.45, radius * 0.6), 1.6, 0.05)
		end
		wave(kit, ground, 0.5, radius, 1, 1, 0, 0.6, stage.color2)
		debris(kit, ground, kit.count(10), radius, 0.7, 0, 0.9, rock)
	end
end

function FAMILIES.foudre(kit: Kit)
	local stage = kit.stage
	local function bolt(position: Vector3, from: number, size: number)
		local sky = position + UP * 24
		local stop = math.min(1, from + 0.55)
		jagged(kit, sky, position, 1.8, size, from, stop, stage.color2)
		local aside = sky + Vector3.new(0.8, 0, 0.8)
		jagged(kit, aside, position, 2.6, size * 0.4, from + 0.05, stop, stage.color)
		orb(kit, position, 0.5, size * 6, from, from + 0.3, stage.color2, 0.2)
		wave(kit, position, 0.3, size * 5, 0.25, 0.2, from, from + 0.45, stage.color)
	end
	if stage.variant == "chaine" then
		-- La foudre part du lanceur et court jusqu'au bout de la zone, avec des fourches.
		local finish = if stage.area.anchor == "target"
			then stage.target
			else kit.at(0, 2.5, VfxZone.extent(stage.area))
		jagged(kit, stage.caster, finish, 1.4, 0.8, 0, 0.7, stage.color2)
		jagged(kit, stage.caster, finish, 2.4, 0.3, 0.1, 0.85, stage.color)
		for i = 1, 3 do
			local point = stage.caster:Lerp(finish, i / 3.5)
			local side = if i % 2 == 0 then 1 else -1
			local fork = point + stage.frame.RightVector * side * 3 - UP * 2.5
			jagged(kit, point, fork, 0.6, 0.25, 0.15 + i * 0.08, 0.8, stage.color)
		end
		orb(kit, finish, 1, 6, 0.2, 0.7, stage.color2, 0.25)
	elseif stage.variant == "couronne" then
		for i, point in VfxZone.rim(stage.area, math.max(5, kit.count(8))) do
			bolt(kit.at(point.x * 0.8, 0.2, point.z * 0.8), (i % 4) * 0.1, 0.5)
		end
		bolt(footOf(kit), 0.4, 1)
	else
		bolt(footOf(kit), 0, 1.1)
		bolt(footOf(kit), 0.35, 0.5)
	end
end

function FAMILIES.pluie(kit: Kit)
	local stage = kit.stage
	local variant = stage.variant
	local amount = kit.count(if variant == "meteores" then 9 else 22)
	local slant = stage.frame.LookVector * 5
	for i, point in VfxZone.scatter(stage.area, amount) do
		local landing = kit.at(point.x, 0.3, point.z)
		local start = ((i * 7) % amount) / amount * 0.45
		local stop = start + 0.3
		if variant == "fleches" then
			local size = Vector3.new(0.15, 0.15, 3.2)
			local sky = landing + UP * 18 - slant
			fly(kit, "Block", size, sky, landing + UP, start, stop + 0.25, stage.color2, 0, 0.45)
			wave(kit, landing, 0.1, 1.2, 0.15, 0.15, stop, stop + 0.2, stage.color)
		elseif variant == "eclats" then
			local size = Vector3.new(0.7, 0.7, 1.8)
			fly(kit, "Block", size, landing + UP * 20, landing, start, stop, stage.color2, 1)
			orb(kit, landing, 0.4, 3.2, stop, stop + 0.22, stage.color, 0.2)
			spike(kit, CFrame.new(landing), 1.8, 1, stop, math.min(1, stop + 0.28), stage.color2)
		elseif variant == "pages" then
			local size = Vector3.new(1.5, 0.08, 1.9)
			local sky = landing + UP * 14 + ring(i, 4)
			local color = if i % 3 == 0 then stage.color else stage.color2
			fly(kit, "Block", size, sky, landing, start, stop + 0.22, color, 2.5, 0.35)
			if i % 4 == 0 then
				wave(kit, landing, 0.2, 1.8, 0.15, 0.15, stop, stop + 0.25, stage.color)
			end
		elseif variant == "meteores" then
			local sky = landing + UP * 22 - slant * 2
			fly(kit, "Ball", Vector3.one * 2, sky, landing, start, stop, stage.color, 0)
			local tail = Vector3.new(0.7, 0.7, 5)
			local above = landing:Lerp(sky, 0.12)
			fly(kit, "Block", tail, sky:Lerp(landing, -0.12), above, start, stop, stage.color2, 0)
			orb(kit, landing, 1, 5.5, stop, stop + 0.25, stage.color2, 0.2)
			debris(kit, landing, 3, 3, 0.45, stop, 1, stage.color)
		elseif variant == "lames" then
			local size = Vector3.new(0.18, 0.7, 4)
			local sky = landing + UP * 16
			fly(kit, "Block", size, sky, landing + UP, start, stop + 0.28, stage.color2, 0.5, 0.5)
			wave(kit, landing, 0.2, 1.4, 0.12, 0.15, stop, stop + 0.2, stage.color)
		else -- cendres : flocons lents qui se consument
			local dark = stage.color:Lerp(Color3.new(0, 0, 0), 0.4)
			local sky = landing + UP * (7 + i % 4) + ring(i, 2)
			local color = if i % 2 == 0 then stage.color2 else dark
			fly(kit, "Ball", Vector3.one * 0.8, sky, landing, start, start + 0.45, color, 0)
			orb(kit, landing, 0.4, 3, start + 0.45, math.min(1, start + 0.65), dark, 0.45)
		end
	end
end

function FAMILIES.colonne(kit: Kit)
	local stage = kit.stage
	local center = footOf(kit)
	local function halo(position: Vector3, radius: number, from: number)
		for i = 1, 3 do
			local start = from + (i - 1) * 0.12
			local high = position + UP * (7 - i * 2)
			wave(
				kit,
				high,
				radius * 1.4,
				radius * 0.7,
				0.25,
				0.2,
				start,
				start + 0.45,
				stage.color2
			)
		end
	end
	local function holy(position: Vector3, width: number, from: number)
		local stop = math.min(1, from + 0.65)
		pillar(kit, position, 28, width, from, stop, stage.color, 0.45)
		pillar(kit, position, 28, width * 0.4, from, stop, stage.color2, 0.1)
		wave(kit, position, width * 0.3, width * 1.2, 0.4, 0.3, from, from + 0.45, stage.color2)
	end
	if stage.variant == "couronne" then
		for i, point in VfxZone.rim(stage.area, math.max(5, kit.count(8))) do
			holy(kit.at(point.x * 0.8, 0.1, point.z * 0.8), 2, (i - 1) * 0.04)
		end
		holy(center, math.max(4, kit.reach * 0.5), 0.35)
		halo(center, math.max(3, kit.reach * 0.5), 0.1)
	elseif stage.variant == "aurore" then
		-- Rideaux de lumière qui montent en vague du centre vers le bord.
		for step = 1, 3 do
			local amount = kit.count(4 + step * 3)
			for i = 1, amount do
				local angle = i / amount * math.pi * 2 + step
				local position = center + ring(angle, kit.reach * step / 3.2)
				local color = if i % 2 == 0 then stage.color else stage.color2
				local start = (step - 1) * 0.18
				pillar(kit, position, 6 + step * 2, 0.8, start, 0.55 + step * 0.15, color, 0.4)
			end
		end
		orb(kit, center + UP * 4, 1, 7, 0, 0.7, stage.color2, 0.4)
	elseif stage.variant == "chute" then
		-- Une masse de lumière s'abat sur la cible.
		local head = Vector3.new(4.5, 4.5, 2.4)
		fly(kit, "Block", head, center + UP * 18, center + UP * 1.4, 0, 0.45, stage.color, 0, 0.35)
		local haft = Vector3.new(1.4, 1.4, 6)
		fly(kit, "Block", haft, center + UP * 22, center + UP * 5, 0, 0.45, stage.color2, 0, 0.35)
		wave(kit, center, 1, 7, 0.9, 0.9, 0.3, 0.85, stage.color2)
		debris(kit, center, kit.count(10), 6, 0.7, 0.3, 1, stage.color)
	else
		holy(center, math.clamp(kit.reach * 1.1, 3, 6), 0)
		halo(center, 3, 0)
	end
end

function FAMILIES.givre(kit: Kit)
	local stage = kit.stage
	local function ice(x: number, z: number, height: number, from: number, lean: number)
		local base = CFrame.new(kit.at(x, 0, z)) * CFrame.Angles(0, x * 7 + z * 3, lean)
		local color = if height > 3.5 then stage.color2 else stage.color
		spike(kit, base, height, height * 0.5, from, math.min(1, from + 0.7), color)
	end
	if stage.variant == "couronne" then
		for i, point in VfxZone.rim(stage.area, kit.count(20)) do
			ice(point.x * 0.93, point.z * 0.93, 4 + (i % 3), 0.1 + (i % 2) * 0.08, 0.15)
			ice(point.x * 0.55, point.z * 0.55, 2.2, 0, 0.25)
		end
		wave(kit, kit.at(0, 1.5, 0), 1, kit.reach, 0.6, 1.5, 0, 0.55, stage.color2)
	elseif stage.variant == "ligne" then
		local length = VfxZone.extent(stage.area)
		local amount = kit.count(14)
		for i = 1, amount do
			local along = i / amount
			local side = if i % 2 == 0 then 1.2 else -1.2
			ice(side, along * length, 2 + along * 4, along * 0.3, 0.3)
		end
	else -- champ : les pics jaillissent en vague depuis le centre
		for i, point in VfxZone.scatter(stage.area, kit.count(26)) do
			local distance = math.sqrt(point.x ^ 2 + point.z ^ 2) / math.max(1, kit.reach)
			local delay = math.min(0.35, distance * 0.35)
			ice(point.x, point.z, 2 + (i % 4) * 0.9, delay, (i % 3 - 1) * 0.25)
		end
		wave(kit, kit.at(0, 0.4, 0), 0.5, kit.reach, 0.8, 0.4, 0, 0.6, stage.color2)
	end
end

function FAMILIES.flammes(kit: Kit)
	local stage = kit.stage
	-- Langue de feu : deux blocs emboîtés qui montent en vacillant.
	local function tongue(
		position: Vector3,
		height: number,
		width: number,
		from: number,
		to: number
	)
		for index, color in { stage.color, stage.color2 } do
			local part = kit.piece("Block", color, 1)
			if part then
				kit.anim(from, to, function(alpha)
					local rise = math.sin(math.min(1, alpha * 1.1) * math.pi * 0.85)
					local h = math.max(0.1, height * rise * (if index == 1 then 1 else 0.7))
					local w = width * (if index == 1 then 1 else 0.55) * (1 - alpha * 0.6)
					part.Size = Vector3.new(w, h, w)
					part.CFrame = CFrame.new(position + UP * (h / 2 + alpha * 1.5))
						* CFrame.Angles(
							math.sin(alpha * 14 + position.X) * 0.18,
							alpha * 5 + index,
							0.1
						)
					part.Transparency = vanish(alpha, if index == 1 then 0.35 else 0.2)
				end)
			end
		end
	end
	if stage.variant == "explosion" then
		local center = kit.at(0, 2, 0)
		orb(kit, center, 2, kit.reach * 1.1, 0, 0.4, stage.color2, 0.35)
		orb(kit, center, 1, kit.reach * 2, 0.08, 0.65, stage.color, 0.7)
		wave(kit, kit.at(0, 0.5, 0), 1, kit.reach, 1.4, 1.2, 0, 0.6, stage.color2)
		for i, point in VfxZone.rim(stage.area, kit.count(16)) do
			tongue(kit.at(point.x * 0.85, 0, point.z * 0.85), 4 + (i % 3), 1.2, 0.2, 1)
		end
		debris(kit, center, kit.count(12), kit.reach, 0.6, 0, 0.8, stage.color2)
	elseif stage.variant == "souffle" then
		-- Les flammes avancent depuis le lanceur jusqu'au bout de la zone.
		local length = math.max(1, VfxZone.extent(stage.area))
		for i, point in VfxZone.scatter(stage.area, kit.count(24)) do
			local along = math.min(1, math.sqrt(point.x ^ 2 + point.z ^ 2) / length)
			local start = along * 0.4
			tongue(kit.at(point.x, 0, point.z), 2 + along * 3.5, 0.8 + along, start, start + 0.55)
			if i % 3 == 0 then
				local goal = kit.at(point.x, 1.5, point.z)
				fly(
					kit,
					"Ball",
					Vector3.one * 1.1,
					stage.caster,
					goal,
					0,
					0.15 + start,
					stage.color2,
					0
				)
			end
		end
	elseif stage.variant == "poing" then
		local center = stage.target
		orb(kit, center, 1, 6, 0, 0.55, stage.color2, 0.25)
		for i = 1, 6 do
			local direction = CFrame.Angles(0, i / 6 * math.pi * 2, 0).LookVector + UP * 0.4
			local size = Vector3.new(0.7, 0.7, 2.6)
			fly(kit, "Block", size, center, center + direction * 5, 0.05, 0.55, stage.color, 1)
		end
		tongue(footOf(kit), 7, 2.2, 0.1, 1)
	else -- brasier
		for i, point in VfxZone.scatter(stage.area, kit.count(24)) do
			local start = (i % 6) * 0.06
			local position = kit.at(point.x, 0, point.z)
			tongue(position, 2.5 + (i % 4), 1 + (i % 2) * 0.5, start, start + 0.65)
		end
	end
end

function FAMILIES.vide(kit: Kit)
	local stage = kit.stage
	local dark = stage.color:Lerp(Color3.new(0, 0, 0), 0.65)
	local center = if stage.area.anchor == "target" then stage.target else kit.at(0, 2.5, 0)
	local radius = math.max(4, kit.reach)
	if stage.variant == "siphon" then
		-- Des filaments arrachés à la cible reviennent vers le lanceur.
		orb(kit, center, 5, 0.5, 0, 0.5, dark, 0.15)
		for i = 1, kit.count(10) do
			local middle = center:Lerp(stage.caster, 0.5) + ring(i * 2.4, 3) + UP * (i % 4 - 1)
			local start = i * 0.04
			fly(kit, "Ball", Vector3.one * 0.9, center, middle, start, start + 0.25, stage.color, 0)
			local back = stage.caster
			fly(
				kit,
				"Ball",
				Vector3.one * 0.7,
				middle,
				back,
				start + 0.25,
				start + 0.5,
				stage.color2,
				0
			)
		end
		orb(kit, stage.caster, 1, 5, 0.65, 1, stage.color2, 0.5)
	elseif stage.variant == "nuee" then
		for i, point in VfxZone.scatter(stage.area, kit.count(18)) do
			local position = kit.at(point.x, 1 + (i % 3), point.z)
			local spark = i % 4 == 0
			local part = kit.piece("Ball", if spark then stage.color2 else dark, 1)
			if part then
				local start = (i % 5) * 0.05
				kit.anim(start, start + 0.75, function(alpha)
					local size = math.sin(alpha * math.pi) * (if spark then 1 else 3.4)
					part.Size = Vector3.one * math.max(0.1, size)
					part.CFrame = CFrame.new(position + ring(alpha * 5 + i, 1.5) + UP * alpha)
					part.Transparency = vanish(alpha, if spark then 0.05 else 0.3)
				end)
			end
		end
	elseif stage.variant == "griffes" then
		-- Des crocs jaillissent en cercle et se referment sur la cible.
		local ground = footOf(kit)
		for i = 1, 7 do
			local position = ground + ring(i / 7 * math.pi * 2, 3.8)
			local base = CFrame.lookAt(position, ground) * CFrame.Angles(math.rad(-32), 0, 0)
			spike(kit, base, 6.5, 1.8, i * 0.025, 0.85, if i % 2 == 0 then stage.color else dark)
		end
		orb(kit, center, 6, 0.5, 0.15, 0.5, dark, 0.2)
		orb(kit, center, 0.5, 5, 0.5, 0.85, stage.color2, 0.3)
	else -- implosion
		orb(kit, center, radius * 1.6, 1, 0, 0.45, dark, 0.35)
		for i = 1, kit.count(14) do
			local from = center + ring(i * 2.4, radius) + UP * (i % 5 - 2)
			local size = Vector3.new(0.25, 0.25, 3)
			fly(kit, "Block", size, from, center, (i % 4) * 0.04, 0.45, stage.color2, 0)
		end
		orb(kit, center, 1, radius, 0.45, 0.85, stage.color, 0.25)
		wave(kit, center, 0.5, radius, 0.6, 0.3, 0.45, 1, stage.color2)
	end
end

function FAMILIES.vent(kit: Kit)
	local stage = kit.stage
	local length = VfxZone.extent(stage.area)
	if stage.variant == "tornade" then
		for i = 1, 6 do
			local plane = CFrame.new(kit.at(0, i * 1.1, 0)) * CFrame.Angles(0, i * 1.3, math.rad(7))
			local turn = math.rad(if i % 2 == 0 then 290 else -290)
			local color = if i % 2 == 0 then stage.color2 else stage.color
			local radius = kit.reach * (0.25 + i * 0.125)
			crescent(kit, plane, radius, 0, turn, 0.8, (i - 1) * 0.08, 0.55 + i * 0.07, color)
		end
	elseif stage.variant == "rafale" then
		for i = 1, kit.count(9) do
			local plane = CFrame.new(stage.target + Vector3.new(0, (i % 3) - 1, 0))
				* CFrame.Angles(i * 1.1, i * 2.3, i * 0.7)
			local start = (i - 1) * 0.07
			local color = if i % 2 == 0 then stage.color2 else stage.color
			crescent(kit, plane, 2.5 + (i % 3), -1.4, 1.4, 0.45, start, start + 0.35, color)
		end
	elseif stage.variant == "ruee" then
		-- Traînées et arceaux qui filent tout le long de la ligne.
		local half = math.max(1.5, stage.area.width / 2)
		for i = 1, kit.count(10) do
			local x = (i % 5 - 2) / 2 * half
			local y = 0.8 + (i % 3) * 1.2
			local start = (i % 4) * 0.07
			local color = if i % 2 == 0 then stage.color2 else stage.color
			local goal = kit.at(x, y, math.max(1, length - 3.5))
			local size = Vector3.new(0.18, 0.18, 7)
			fly(kit, "Block", size, kit.at(x, y, 0), goal, start, start + 0.4, color, 0)
		end
		for i = 1, 4 do
			local plane = stage.frame
				* CFrame.new(0, 2.4, -length * i / 4.3)
				* CFrame.Angles(math.rad(90), 0, 0)
			crescent(kit, plane, half, -math.pi, math.pi, 0.6, i * 0.1, i * 0.1 + 0.5, stage.color2)
		end
	else -- éventail : croissants qui partent vers l'avant et s'élargissent
		local half = if stage.area.kind == "cone"
			then math.rad(stage.area.angle / 2)
			else math.rad(60)
		local segments = kit.count(12)
		for index = 1, 3 do
			local parts: { BasePart } = {}
			for _ = 1, segments do
				local color = if index == 1 then stage.color2 else stage.color
				local part = kit.piece("Block", color, 1)
				if part then
					table.insert(parts, part)
				end
			end
			local start = (index - 1) * 0.18
			local height = 0.6 + index * 0.8
			kit.anim(start, start + 0.6, function(alpha)
				local radius = 1 + (length - 1) * easeOut(alpha)
				for i, part in parts do
					local a = -half + half * 2 * (i - 1) / segments
					local b = -half + half * 2 * i / segments
					local p0 = stage.frame:PointToWorldSpace(ring(a, radius) + UP * height)
					local p1 = stage.frame:PointToWorldSpace(ring(b, radius) + UP * height)
					local taper = math.sin(math.pi * (i - 0.5) / segments)
					part.Size = Vector3.new(0.2 + taper * 1.1, 0.12, (p1 - p0).Magnitude + 0.1)
					part.CFrame = CFrame.lookAt((p0 + p1) / 2, p1)
					part.Transparency = vanish(alpha, 0.2)
				end
			end)
		end
	end
end

function FAMILIES.soin(kit: Kit)
	local stage = kit.stage
	local ground = footOf(kit)
	local function plus(position: Vector3, size: number, from: number, rise: number)
		for _, bar in { Vector3.new(1, 0.32, 0.2), Vector3.new(0.32, 1, 0.2) } do
			shard(kit, bar * size, function(alpha)
				return CFrame.new(position + UP * (alpha * rise)) * CFrame.Angles(0, alpha * 4, 0)
			end, from, math.min(1, from + 0.65), stage.color2, 0.1)
		end
	end
	if stage.variant == "spirale" then
		local amount = kit.count(12)
		for strand = 0, 1 do
			for i = 1, amount do
				local ratio = i / amount
				local angle = ratio * math.pi * 3 + strand * math.pi
				local position = ground + ring(angle, 2.4) + UP * ratio * 6
				local color = if strand == 0 then stage.color else stage.color2
				orb(kit, position, 0.3, 0.9, ratio * 0.45, ratio * 0.45 + 0.5, color, 0.1)
			end
		end
		plus(ground + UP * 5, 2.4, 0.35, 2)
	elseif stage.variant == "vague" then
		for i = 1, 3 do
			local start = (i - 1) * 0.2
			local color = if i == 2 then stage.color2 else stage.color
			wave(kit, ground + UP * (i * 0.5), 0.5, kit.reach, 0.7, 1.4, start, start + 0.55, color)
		end
		for i, point in VfxZone.scatter(stage.area, kit.count(9)) do
			plus(ground + Vector3.new(point.x, 0.5, point.z), 1.1, (i % 4) * 0.08, 3)
		end
	else -- croix
		plus(ground + UP * 3.5, 3.6, 0, 2)
		for i = 1, kit.count(6) do
			plus(ground + ring(i * 1.05, 2.2) + UP * 0.5, 1, i * 0.05, 4)
		end
		pillar(kit, ground, 10, 3.5, 0, 0.8, stage.color, 0.7)
		wave(kit, ground, 3.5, 1.5, 0.35, 0.3, 0, 0.6, stage.color2)
	end
end

function FAMILIES.trait(kit: Kit)
	local stage = kit.stage
	local from, to = stage.caster + UP, stage.target
	if (to - from).Magnitude < 1 then
		to = from + stage.frame.LookVector * 10
	end
	local direction = (to - from).Unit
	local variant = stage.variant
	-- Instant de l'impact du projectile.
	local hit = 0.3
	local function travel(
		shape: string,
		size: Vector3,
		color: Color3,
		spin: number,
		delay: number,
		offset: Vector3?
	)
		local shift = offset or Vector3.zero
		fly(kit, shape, size, from + shift, to + shift * 0.2, delay, hit + delay, color, spin)
	end
	-- Sillage commun, d'épaisseur propre à la variante.
	local function wake(width: number)
		local part = kit.piece("Block", stage.color, 1)
		if part then
			kit.anim(0, 0.75, function(alpha)
				local head = from:Lerp(to, math.min(1, alpha / 0.4))
				local tail = from:Lerp(to, math.clamp((alpha - 0.2) / 0.55, 0, 1))
				line(part, tail, head, width * (1 - alpha * 0.7))
				if (head - tail).Magnitude >= 0.02 then
					part.Transparency = vanish(alpha, 0.35)
				end
			end)
		end
	end
	-- Étoile d'impact.
	local function star(amount: number, length: number, color: Color3)
		for i = 1, amount do
			local out = CFrame.Angles(i * 2.4, i * 1.7, 0).LookVector
			local size = Vector3.new(0.2, 0.2, length)
			fly(
				kit,
				"Block",
				size,
				to + out * 0.5,
				to + out * (length + 1),
				hit,
				hit + 0.4,
				color,
				0
			)
		end
	end
	if variant == "fleche" then
		travel("Block", Vector3.new(0.2, 0.2, 4), stage.color2, 0, 0)
		travel("Block", Vector3.new(0.9, 0.1, 0.9), stage.color, 0, 0.03)
		wake(0.25)
		star(kit.count(5), 1.6, stage.color2)
	elseif variant == "carreau" then
		travel("Block", Vector3.new(0.5, 0.5, 2.2), stage.color2, 2, 0)
		wake(0.45)
		wave(kit, to, 0.3, 3.5, 0.3, 0.3, hit, hit + 0.35, stage.color2)
		debris(kit, to, kit.count(6), 3, 0.4, hit, 0.9, stage.color)
	elseif variant == "javelot" then
		travel("Block", Vector3.new(0.35, 0.35, 7), stage.color2, 0, 0)
		travel("Block", Vector3.new(1.1, 0.2, 1.6), stage.color, 0, 0.02, direction * 2.5)
		wake(0.6)
		spike(kit, CFrame.new(to.X, stage.frame.Y, to.Z), 4.5, 2.2, hit, 1, stage.color)
		star(3, 2.4, stage.color2)
	elseif variant == "orbe" then
		travel("Ball", Vector3.one * 2.2, stage.color, 0, 0)
		travel("Ball", Vector3.one * 1.3, stage.color2, 0, 0.06)
		travel("Ball", Vector3.one * 0.8, stage.color2, 0, 0.12)
		orb(kit, to, 1.5, 6.5, hit, 0.9, stage.color, 0.3)
		debris(kit, to, kit.count(7), 3.5, 0.55, hit, 1, stage.color2)
	elseif variant == "lame" then
		travel("Block", Vector3.new(3.6, 0.15, 0.6), stage.color2, 3, 0)
		travel("Block", Vector3.new(0.6, 0.15, 3.6), stage.color, 3, 0)
		wake(0.2)
		local plane = CFrame.new(to) * CFrame.Angles(0.8, 0.4, 0.6)
		crescent(kit, plane, 2.8, -2, 2, 0.8, hit, 0.85, stage.color2)
	elseif variant == "prisme" then
		local side = CFrame.lookAt(from, to).RightVector
		for i = 1, 3 do
			local color = if i == 2 then stage.color2 else stage.color
			local size = Vector3.new(0.7, 0.7, 1.6)
			travel("Block", size, color, i, (i - 1) * 0.05, side * (i - 2) * 2.2)
		end
		wake(0.2)
		for i = 1, 5 do
			local base = CFrame.new(to) * CFrame.Angles(i * 1.3, i * 0.9, i * 2.1)
			spike(kit, base, 3.6, 1.1, hit, 0.95, if i % 2 == 0 then stage.color2 else stage.color)
		end
	else -- lourd
		travel("Block", Vector3.new(1.3, 1.3, 4.5), stage.color2, 1.5, 0)
		wake(1.4)
		orb(kit, to, 2, 7, hit, 0.85, stage.color2, 0.4)
		wave(kit, to, 0.5, 6, 0.7, 0.5, hit, 0.9, stage.color)
		wave(kit, to, 0.5, 4, 0.4, 0.4, hit + 0.15, 1, stage.color2)
		star(kit.count(8), 2.8, stage.color)
	end
end

function FAMILIES.egide(kit: Kit)
	local stage = kit.stage
	local center = stage.caster
	local ground = Vector3.new(center.X, stage.frame.Y + 0.1, center.Z)
	local function plate(cframe: CFrame, size: Vector3, from: number, color: Color3)
		local part = kit.piece("Block", color, 1)
		if part then
			kit.anim(from, math.min(1, from + 0.8), function(alpha)
				part.Size = size * math.min(1, 0.3 + alpha * 4)
				part.CFrame = cframe
				part.Transparency = vanish(alpha, 0.45)
			end)
		end
	end
	if stage.variant == "dome" then
		-- Tuiles qui ferment un dôme, du sol au sommet.
		for level, setup in { { 0, 8 }, { 35, 7 }, { 65, 5 } } do
			local amount = setup[2]
			for i = 1, amount do
				local cframe = CFrame.new(center)
					* CFrame.Angles(0, (i + level * 0.5) / amount * math.pi * 2, 0)
					* CFrame.Angles(math.rad(setup[1]), 0, 0)
					* CFrame.new(0, 0, -4)
				local color = if (i + level) % 2 == 0 then stage.color else stage.color2
				plate(cframe, Vector3.new(2.6, 2.2, 0.15), (level - 1) * 0.1, color)
			end
		end
	elseif stage.variant == "plaques" then
		for i = 1, 3 do
			local function orbiting(offset: number): (number) -> CFrame
				return function(alpha: number): CFrame
					return CFrame.new(center)
						* CFrame.Angles(0, i / 3 * math.pi * 2 + easeOut(alpha) * 5, 0)
						* CFrame.new(0, 0, offset)
				end
			end
			shard(kit, Vector3.new(2.2, 3.2, 0.25), orbiting(-3.4), 0, 1, stage.color, 0.3)
			shard(kit, Vector3.new(0.6, 2.2, 0.4), orbiting(-3.55), 0, 1, stage.color2, 0.05)
		end
		wave(kit, ground, 1, 4, 0.3, 0.2, 0, 0.7, stage.color2)
	elseif stage.variant == "mur" then
		for i = -2, 2 do
			local base = stage.frame
				* CFrame.new(i * 1.9, 0, -4 + math.abs(i) * 0.6)
				* CFrame.Angles(0, -i * 0.28, 0)
			local height = 5.5 - math.abs(i) * 0.7
			local start = math.abs(i) * 0.08
			local body = base * CFrame.new(0, height / 2, 0)
			plate(body, Vector3.new(1.7, height, 0.35), start, stage.color)
			local crest = base * CFrame.new(0, height + 0.2, 0)
			plate(crest, Vector3.new(1.7, 0.3, 0.5), start + 0.05, stage.color2)
		end
	elseif stage.variant == "sceaux" then
		for i = 1, 4 do
			local base = CFrame.new(center)
				* CFrame.Angles(0, i / 4 * math.pi * 2, 0)
				* CFrame.new(0, 0, -3.2)
			local start = (i - 1) * 0.1
			plate(base, Vector3.new(2, 2, 0.1), start, stage.color)
			plate(
				base * CFrame.Angles(0, 0, math.pi / 4),
				Vector3.new(2, 2, 0.12),
				start,
				stage.color2
			)
		end
		wave(kit, ground, 4.5, 2, 0.4, 0.3, 0, 0.8, stage.color2)
	else -- aura : flammes de puissance qui montent
		for i = 1, kit.count(12) do
			local position = ground + ring(i * 2.4, 1.5 + (i % 3) * 0.7)
			local start = (i % 6) * 0.08
			local color = if i % 2 == 0 then stage.color2 else stage.color
			local size = Vector3.new(0.25, 0.25, 3)
			fly(kit, "Block", size, position, position + UP * 8, start, start + 0.5, color, 0)
		end
		wave(kit, ground, 6, 1, 0.5, 0.4, 0, 0.45, stage.color)
		orb(kit, center, 1, 8, 0.35, 0.9, stage.color2, 0.65)
	end
end

function FAMILIES.chaines(kit: Kit)
	local stage = kit.stage
	local function links(amount: number): { BasePart }
		local list: { BasePart } = {}
		for i = 1, amount do
			local part = kit.piece("Block", if i % 2 == 0 then stage.color2 else stage.color, 1)
			if part then
				table.insert(list, part)
			end
		end
		return list
	end
	if stage.variant == "fouet" then
		-- La chaîne claque du lanceur vers la cible en ondulant, puis s'enroule.
		local list = links(kit.count(18))
		local from, to = stage.caster, stage.target
		if (to - from).Magnitude < 1 then
			to = from + stage.frame.LookVector * 8
		end
		local facing = CFrame.lookAt(from, to)
		kit.anim(0, 0.75, function(alpha)
			local head = easeOut(math.min(1, alpha / 0.45))
			for i, part in list do
				local t = i / #list * head
				local bend = math.sin(t * math.pi) * math.cos(alpha * 9) * 4 * (1 - alpha)
				part.Size = if i % 2 == 0
					then Vector3.new(0.6, 0.2, 1)
					else Vector3.new(0.2, 0.6, 1)
				part.CFrame = facing.Rotation + (from:Lerp(to, t) + facing.RightVector * bend)
				part.Transparency = vanish(alpha, 0)
			end
		end)
		for i = 1, 2 do
			local plane = CFrame.new(to + UP * (i - 1.5) * 1.6) * CFrame.Angles(0.2 * i, i, 0)
			crescent(kit, plane, 2.2, 0, math.rad(330), 0.4, 0.35 + i * 0.08, 1, stage.color2)
		end
	else -- cyclone : bras de chaînes qui tournoient jusqu'au bord de la zone
		local arms = 3
		local per = kit.count(9)
		local list = links(arms * per)
		local center = kit.at(0, 2, 0)
		kit.anim(0, 1, function(alpha)
			local spread = easeOut(math.min(1, alpha * 2.2))
			for i, part in list do
				local arm = (i - 1) % arms
				local rank = math.floor((i - 1) / arms) + 1
				local step = rank / per
				local angle = arm / arms * math.pi * 2 + alpha * 9 - step * 1.5
				if rank == per then
					part.Size = Vector3.one * 1.5
				else
					part.Size = if rank % 2 == 0
						then Vector3.new(1.3, 0.3, 0.7)
						else Vector3.new(0.3, 1, 0.7)
				end
				part.CFrame = CFrame.new(center + ring(angle, kit.reach * step * spread))
					* CFrame.Angles(0, -angle, 0)
				part.Transparency = vanish(alpha, 0)
			end
		end)
		wave(kit, kit.at(0, 0.4, 0), 1, kit.reach, 0.4, 0.3, 0.2, 0.8, stage.color2)
	end
end

function FAMILIES.estoc(kit: Kit)
	local stage = kit.stage
	local single = stage.area.anchor == "target"
	local from = stage.caster
	local to = if single then stage.target else kit.at(0, 2.8, VfxZone.extent(stage.area))
	if (to - from).Magnitude < 1 then
		to = from + stage.frame.LookVector * 8
	end
	local facing = CFrame.lookAt(from, to)
	local function lance(a: Vector3, b: Vector3, width: number, start: number, color: Color3)
		local part = kit.piece("Block", color, 1)
		if part then
			kit.anim(start, math.min(1, start + 0.6), function(alpha)
				local head = a:Lerp(b, easeOut(math.min(1, alpha * 3)))
				local tail = a:Lerp(b, math.clamp((alpha - 0.3) / 0.7, 0, 0.95))
				part.Transparency = vanish(alpha, 0.1)
				line(part, tail, head, width * (1 - alpha * 0.8))
			end)
		end
	end
	local function rings(position: Vector3, radius: number, start: number)
		local plane = CFrame.lookAt(position, position + facing.LookVector)
			* CFrame.Angles(math.rad(90), 0, 0)
		local stop = math.min(1, start + 0.45)
		crescent(kit, plane, radius, -math.pi, math.pi, 0.35, start, stop, stage.color2)
	end
	if stage.variant == "triple" then
		local offsets =
			{ Vector3.new(-1.6, 0.5, 0), Vector3.new(1.5, -0.4, 0), Vector3.new(0, 1.4, 0) }
		for i, offset in offsets do
			local shift = facing:VectorToWorldSpace(offset)
			local start = (i - 1) * 0.2
			local color = if i == 3 then stage.color2 else stage.color
			lance(from + shift, to + shift * 0.15, 0.55, start, color)
			rings(to + shift * 0.4, 1.3, start + 0.15)
		end
	elseif stage.variant == "ligne" then
		local half = stage.area.width / 2
		for _, x in { -half * 0.8, 0, half * 0.8 } do
			local shift = facing.RightVector * x
			local color = if x == 0 then stage.color2 else stage.color
			lance(from + shift, to + shift, if x == 0 then 1.2 else 0.35, 0, color)
		end
		for i = 1, 3 do
			rings(from:Lerp(to, i / 3), math.max(1.5, half), i * 0.13)
		end
	elseif stage.variant == "perce" then
		-- Le trait traverse la cible et ressort derrière.
		lance(from, to + facing.LookVector * 9, 1.1, 0, stage.color2)
		lance(from + facing.UpVector * 0.9, to + facing.LookVector * 5, 0.3, 0.08, stage.color)
		lance(from - facing.UpVector * 0.9, to + facing.LookVector * 5, 0.3, 0.08, stage.color)
		rings(to, 3.5, 0.15)
		rings(to + facing.LookVector * 4, 2, 0.3)
		orb(kit, to, 1, 4, 0.15, 0.6, stage.color, 0.25)
	elseif stage.variant == "eventail" then
		local half = math.rad((if stage.area.kind == "cone" then stage.area.angle else 90) / 2)
		local length = VfxZone.extent(stage.area)
		for i = 1, 7 do
			local angle = -half * 0.9 + half * 1.8 * (i - 1) / 6
			local tip = kit.at(math.sin(angle) * length, 2.4, math.cos(angle) * length)
			lance(from, tip, 0.45, (i - 1) * 0.05, if i % 2 == 0 then stage.color2 else stage.color)
		end
	else -- simple
		lance(from, to + facing.LookVector * 2, 0.9, 0, stage.color2)
		rings(from:Lerp(to, 0.65), 1.2, 0.05)
		rings(to, 2.4, 0.18)
		debris(kit, to, kit.count(5), 3, 0.35, 0.2, 0.9, stage.color)
	end
end

function FAMILIES.runes(kit: Kit)
	local stage = kit.stage
	local single = stage.area.anchor == "target"
	local ground = footOf(kit)
	local radius = if single then 4 else kit.reach
	if stage.variant == "brise" then
		-- Un sceau dressé devant la cible vole en éclats.
		local center = if single then stage.target else ground + UP * 4
		local size = math.min(4.5, radius * 0.6)
		local face = CFrame.new(center) * stage.frame.Rotation
		for i = 1, 8 do
			local angle = i / 8 * math.pi * 2
			shard(kit, Vector3.new(size * 0.8, 0.3, 0.2), function(alpha)
				local burst = math.max(0, alpha - 0.35) / 0.65
				return face
					* CFrame.Angles(0, 0, angle + alpha * 1.5)
					* CFrame.new(0, size * (1 + burst * 1.8), -burst * (i % 3) * 2)
					* CFrame.Angles(burst * i, burst * 3, 0)
			end, 0, 1, if i % 2 == 0 then stage.color2 else stage.color, 0.1)
		end
		orb(kit, center, 0.5, size * 2, 0.3, 0.7, stage.color2, 0.35)
	elseif stage.variant == "orbite" then
		local amount = kit.count(10)
		local spread = if single then 3 else radius * 0.6
		for i = 1, amount do
			local angle = i / amount * math.pi * 2
			shard(kit, Vector3.new(0.9, 1.4, 0.15), function(alpha)
				local turned = angle + alpha * 5
				local lift = UP * (1 + alpha * 5 + (i % 2))
				return CFrame.new(ground + ring(turned, spread * (1 - alpha * 0.4)) + lift)
					* CFrame.Angles(0, -turned, 0.3)
			end, 0, 1, if i % 2 == 0 then stage.color2 else stage.color, 0.1)
		end
		wave(kit, ground, radius, 1, 0.4, 0.3, 0.1, 0.9, stage.color2)
	else -- sceau : un grand cercle gravé au sol tourne puis s'élève
		for index, scale in { 1, 0.65 } do
			local amount = kit.count(if index == 1 then 16 else 10)
			local turn = if index == 1 then 1.6 else -2.4
			for i = 1, amount do
				local angle = i / amount * math.pi * 2
				shard(kit, Vector3.new(radius * 0.22, 0.15, 0.4), function(alpha)
					local turned = angle + alpha * turn
					local lift = UP * math.max(0, alpha - 0.55) * 8
					local out = radius * scale * math.min(1, alpha * 4)
					return CFrame.new(ground + ring(turned, out) + lift)
						* CFrame.Angles(0, -turned, 0)
				end, 0, 1, if index == 1 then stage.color else stage.color2, 0.1)
			end
		end
		for i = 1, 3 do
			shard(kit, Vector3.new(radius * 1.3, 0.12, 0.35), function(alpha)
				return CFrame.new(ground) * CFrame.Angles(0, i * math.pi / 3 + alpha * 1.6, 0)
			end, 0.1, 0.85, stage.color2, 0.2)
		end
	end
end

---------------------------------------------------------------------------------------------------

local VfxMotifs = {}

-- Joue la famille demandée ; ne fait rien si elle est inconnue.
function VfxMotifs.play(family: string, stage: Stage)
	local build = FAMILIES[family]
	if build == nil then
		return
	end
	local group = VfxPool.group(stage.tempo + 0.05)
	local kit: Kit = {
		stage = stage,
		reach = math.max(3, VfxZone.extent(stage.area)),
		at = function(x: number, y: number, z: number): Vector3
			return stage.frame:PointToWorldSpace(Vector3.new(x, y, -z))
		end,
		count = function(base: number): number
			return math.max(3, math.floor(base * stage.density + 0.5))
		end,
		piece = group.part,
		anim = function(from: number, to: number, step: (alpha: number) -> ())
			local start = math.clamp(from, 0, 0.9)
			local stop = math.clamp(to, start + 0.1, 1)
			group.tween(start * stage.tempo, (stop - start) * stage.tempo, step)
		end,
	}
	local ok, err = pcall(function(): any
		build(kit)
		return nil
	end)
	if not ok then
		warn(`[RobloxForge] mise en scène « {family} » : {err}`)
	end
end

return VfxMotifs
