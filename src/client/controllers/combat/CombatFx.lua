--!strict
-- Effets de combat : arcs en croissant, traînées, impacts en couches, débris, ondes, projectiles,
-- cercles. Tout est local, pioché dans VfxPool et FxParticles, et dosé par trois niveaux de qualité
-- selon l'appareil, la fluidité mesurée et la distance à la caméra.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AnimDef = require(Shared.logic.combat.AnimDef)
local Ik = require(Shared.logic.combat.Ik)
local Vec = require(Shared.logic.combat.Vec)
local Profiles = require(Shared.logic.combat.Profiles)
local VfxRules = require(Shared.logic.VfxRules)
local MaitriseArmesData = require(Shared.data.MaitriseArmesData)
local VfxTexture = require(Shared.logic.VfxTexture)
local VfxPool = require(script.Parent.Parent.VfxPool)
local FxParticles = require(script.Parent.FxParticles)

export type Palette = { primary: Color3, secondary: Color3, glow: Color3 }
export type Look = Palette & { trail: string, arc: string, impact: string, scale: number }

local CombatFx = {}

local UP = Vector3.yAxis
local WHITE = Color3.new(1, 1, 1)
local BLACK = Color3.new(0, 0, 0)
local random = Random.new()

---------------------------------------------------------------------------------------------------
-- Qualité

local level = 3
local base = 3
local slow, fast = 0, 0
local average = 1 / 60

local function detectBase(): number
	return if UserInputService.PreferredInput == Enum.PreferredInput.Touch then 2 else 3
end

-- Baisse d'un cran après trois secondes sous 30 images/s, remonte après dix secondes au-dessus de 55.
RunService.Heartbeat:Connect(function(dt: number)
	base = detectBase()
	average += (dt - average) * 0.05
	slow = if average > 1 / 30 then slow + dt else 0
	fast = if average < 1 / 55 then fast + dt else 0
	if slow > 3 then
		level = math.max(1, level - 1)
		slow = 0
	elseif fast > 10 then
		level = level + 1
		fast = 0
	end
	level = math.min(level, base)
end)

-- Niveau de détail à cet endroit : 0 (rien), 1, 2 ou 3. Les effets du joueur ignorent la distance.
function CombatFx.detail(position: Vector3, own: boolean?): number
	local player = Players.LocalPlayer
	local forced = player:GetAttribute("VfxQuality")
	local quality = if type(forced) == "number" then math.clamp(math.floor(forced), 1, 3) else level
	-- Réglage « Qualité des effets : Basse » du menu (par défaut sur mobile : niveau moyen).
	if player:GetAttribute("QualiteEffets") == "basse" then
		quality = math.min(quality, if base == 2 then 2 else 1)
	end
	local camera = Workspace.CurrentCamera
	if own or camera == nil then
		return quality
	end
	local distance = (camera.CFrame.Position - position).Magnitude
	if distance > 220 then
		return 0
	elseif distance > 90 then
		return 1
	elseif distance > 50 then
		return math.min(2, quality)
	end
	return quality
end

-- Palette d'une arme. La catégorie (donnée, ou déduite de l'arme du profil) impose la couleur de
-- signature du skin « Animation » : coup normal en couleur principale, compétence en accent.
function CombatFx.palette(profile: any, category: string?): Look
	local function rgb(value: { number }): Color3
		return Color3.fromRGB(value[1], value[2], value[3])
	end
	local weapon = Profiles.weapon(profile.id or "")
	local main, accent, glow = VfxRules.signedPalette(
		category or (weapon and weapon.category),
		profile.theme,
		profile.primary,
		profile.secondary,
		profile.glow
	)
	return {
		primary = rgb(main),
		secondary = rgb(accent),
		glow = rgb(glow),
		trail = profile.trail,
		arc = profile.arc,
		impact = profile.impact,
		scale = profile.scale,
	}
end

---------------------------------------------------------------------------------------------------
-- Briques de base

type Group = VfxPool.Group

local function piece(
	group: Group,
	shape: string,
	color: Color3,
	transparency: number,
	size: Vector3,
	cf: CFrame
): BasePart?
	local part = group.part(shape, color, transparency)
	if part then
		part.Size = size
		part.CFrame = cf
	end
	return part
end

local function fade(group: Group, part: BasePart, delay: number, duration: number, from: number)
	group.tween(delay, duration, function(alpha)
		part.Transparency = from + (1 - from) * alpha
	end)
end

-- Triangle quelconque fait de deux WedgePart, ajoutés à `made`.
local function triangle(
	group: Group,
	a: Vector3,
	b: Vector3,
	c: Vector3,
	color: Color3,
	transparency: number,
	made: { BasePart }
)
	local ab, ac, bc = b - a, c - a, c - b
	local abd, acd, bcd = ab:Dot(ab), ac:Dot(ac), bc:Dot(bc)
	if abd > acd and abd > bcd then
		c, a = a, c
	elseif acd > bcd and acd > abd then
		a, b = b, a
	end
	ab, ac, bc = b - a, c - a, c - b
	local normal = ac:Cross(ab)
	if normal.Magnitude < 0.004 then
		return
	end
	local right = normal.Unit
	local up = bc:Cross(right).Unit
	local back = bc.Unit
	local height = math.abs(ab:Dot(up))
	local first = piece(
		group,
		"Wedge",
		color,
		transparency,
		Vector3.new(0.05, height, math.abs(ab:Dot(back))),
		CFrame.fromMatrix((a + b) / 2, right, up, back)
	)
	local second = piece(
		group,
		"Wedge",
		color,
		transparency,
		Vector3.new(0.05, height, math.abs(ac:Dot(back))),
		CFrame.fromMatrix((a + c) / 2, -right, up, -back)
	)
	if first then
		table.insert(made, first)
	end
	if second then
		table.insert(made, second)
	end
end

-- Particule balistique : position = départ + v t + g t² / 2, avec rotation et fondu en fin de vie.
-- `floor` : hauteur du sol, pour un rebond amorti au lieu de traverser la carte.
local function fling(
	group: Group,
	part: BasePart,
	velocity: Vector3,
	gravity: number,
	life: number,
	spin: Vector3?,
	shrink: boolean?,
	floor: number?
)
	local start = part.CFrame
	local size = part.Size
	local from = part.Transparency
	local ground = floor or -math.huge
	local hit = math.huge
	if floor and gravity > 0 then
		local drop = math.max(0, start.Position.Y - floor)
		hit = (velocity.Y + math.sqrt(velocity.Y * velocity.Y + 2 * gravity * drop)) / gravity
	end
	local flat = Vector3.new(velocity.X, 0, velocity.Z)
	local bounce = if hit < math.huge then math.max(0, gravity * hit - velocity.Y) * 0.3 else 0
	group.tween(0, life, function(alpha)
		local t = alpha * life
		local position: Vector3
		local turning = t
		if t <= hit then
			position = start.Position + velocity * t + Vector3.new(0, -gravity * t * t / 2, 0)
		else
			local after = t - hit
			local air = 2 * bounce / gravity
			local height = if after < air then bounce * after - gravity * after * after / 2 else 0
			local slide = flat * hit + flat * 0.35 * math.min(after, air)
			position = Vector3.new(start.X + slide.X, ground + height, start.Z + slide.Z)
			turning = hit + math.min(after, air) * 0.5
		end
		local rotation = start.Rotation
		if spin then
			rotation = rotation
				* CFrame.Angles(spin.X * turning, spin.Y * turning, spin.Z * turning)
		end
		part.CFrame = CFrame.new(position) * rotation
		if shrink then
			part.Size = size * (1 - alpha * alpha * 0.85)
		end
		part.Transparency = from + (1 - from) * math.clamp((alpha - 0.6) / 0.4, 0, 1)
	end)
end

local function unit(): Vector3
	local v =
		Vector3.new(random:NextNumber(-1, 1), random:NextNumber(-1, 1), random:NextNumber(-1, 1))
	return if v.Magnitude > 0.05 then v.Unit else UP
end

---------------------------------------------------------------------------------------------------
-- Sol

local groundParams = RaycastParams.new()
groundParams.FilterType = Enum.RaycastFilterType.Exclude

-- Point, couleur et matière du sol sous une position.
function CombatFx.ground(position: Vector3): (Vector3, Color3, Enum.Material)
	local ignored: { Instance } = { VfxPool.folder() }
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(ignored, player.Character)
		end
	end
	for _, name in { "Greybox", "MonsterVisuals" } do
		local folder = Workspace:FindFirstChild(name)
		if folder then
			table.insert(ignored, folder)
		end
	end
	groundParams.FilterDescendantsInstances = ignored
	local hit =
		Workspace:Raycast(position + Vector3.new(0, 6, 0), Vector3.new(0, -40, 0), groundParams)
	if not hit then
		return position - Vector3.new(0, 3, 0), Color3.fromRGB(120, 110, 100), Enum.Material.Slate
	end
	if hit.Instance:IsA("Terrain") then
		local ok, color = pcall(function()
			return Workspace.Terrain:GetMaterialColor(hit.Material)
		end)
		return hit.Position, if ok then color else Color3.fromRGB(110, 100, 85), hit.Material
	end
	return hit.Position, (hit.Instance :: BasePart).Color, hit.Material
end

---------------------------------------------------------------------------------------------------
-- Arc en croissant, calculé sur la trajectoire réelle de la lame de l'animation

function CombatFx.arc(
	character: Model,
	def: AnimDef.AnimDef,
	from: number,
	to: number,
	look: Look,
	side: string,
	length: number,
	heavy: boolean
)
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local own = character == Players.LocalPlayer.Character
	local detail = CombatFx.detail(root.Position, own)
	if detail == 0 or to <= from then
		return
	end
	debug.profilebegin("CombatFx.arc")
	-- Peu d'échantillons de l'animation, puis une courbe de Catmull-Rom entre eux : arc lisse.
	local samples = ({ 5, 5, 8 })[detail]
	local steps = if detail >= 2 then 2 else 1
	local segments = samples * steps
	local reach = length * look.scale * (if heavy then 1.15 else 1)
	local jagged = look.arc == "dechire"

	local hands: { Vector3 }, blades: { Vector3 } = {}, {}
	local sample: AnimDef.Sample = {}
	for i = 0, samples do
		local pose = AnimDef.sample(def, from + (to - from) * i / samples, sample)
		local hand = Ik.solve(pose)[side .. "Hand"]
		local forward = Vec.apply(hand.rot, vector.create(0, 0, -1))
		hands[i + 1] = Vector3.new(hand.pos.x, hand.pos.y, hand.pos.z)
		blades[i + 1] = Vector3.new(forward.x, forward.y, forward.z)
	end

	local function spline(points: { Vector3 }, i: number, u: number): Vector3
		local p0, p1 = points[math.max(1, i - 1)], points[i]
		local p2, p3 = points[i + 1], points[math.min(#points, i + 2)]
		return (
			p1 * 2
			+ (p2 - p0) * u
			+ (p0 * 2 - p1 * 5 + p2 * 4 - p3) * (u * u)
			+ (p1 * 3 - p0 - p2 * 3 + p3) * (u * u * u)
		) * 0.5
	end

	-- Croissant : pointu en queue et en tête, le plus large aux deux tiers.
	local inner: { Vector3 }, outer: { Vector3 }, widths: { number } = {}, {}, {}
	local frame = root.CFrame
	for i = 0, segments do
		local index = math.min(samples, i // steps + 1)
		local u = (i - (index - 1) * steps) / steps
		local hand = spline(hands, index, u)
		local blade = spline(blades, index, u)
		blade = if blade.Magnitude > 0.01 then blade.Unit else blades[index]
		local along = i / segments
		local width = math.max(0, math.sin(math.pi * along ^ 1.5)) ^ 0.8
		local radius = reach * (0.86 + 0.14 * math.min(1, along * 2.2))
		if jagged and i > 0 and i < segments then
			radius *= 1 + (if i % 2 == 0 then 0.11 else -0.07) * width
		end
		widths[i + 1] = width
		inner[i + 1] = frame:PointToWorldSpace(hand + blade * (radius - reach * 0.6 * width))
		outer[i + 1] = frame:PointToWorldSpace(hand + blade * radius)
	end

	local group = VfxPool.group(0.6)
	local duration = if heavy then 0.28 else 0.2
	-- Une seule animation pour tout l'arc : la queue se dissout avant la tête.
	local parts: { BasePart }, starts: { number }, alongs: { number } = {}, {}, {}
	local edges: { BasePart }, thickness: { Vector3 } = {}, {}
	local function keep(part: BasePart, along: number)
		table.insert(parts, part)
		table.insert(starts, part.Transparency)
		table.insert(alongs, along)
	end
	for i = 1, segments do
		if look.arc == "eclats" and i % 4 == 0 then
			continue
		end
		local along = i / segments
		local transparency = 0.22 + (1 - along) * 0.55
		local color = if jagged and i % 2 == 0 then look.secondary else look.primary
		local made: { BasePart } = {}
		triangle(group, inner[i], outer[i], outer[i + 1], color, transparency, made)
		triangle(group, inner[i], outer[i + 1], inner[i + 1], color, transparency, made)
		for _, part in made do
			keep(part, along)
		end
		-- Tranchant lumineux sur le bord extérieur, effilé aux extrémités.
		local a, b = outer[i], outer[i + 1]
		if (b - a).Magnitude > 0.05 then
			local thick = 0.02 + 0.14 * (widths[i] + widths[i + 1]) / 2
			local edge = piece(
				group,
				"Block",
				look.glow,
				(1 - along) * 0.5,
				Vector3.new(thick, thick, (b - a).Magnitude + thick * 0.5),
				CFrame.lookAt((a + b) / 2, b)
			)
			if edge then
				keep(edge, along)
				table.insert(edges, edge)
				table.insert(thickness, edge.Size)
			end
		end
		if look.arc == "onde" and detail >= 2 then
			local c = inner[i] + (outer[i] - inner[i]) * 1.28
			local d = inner[i + 1] + (outer[i + 1] - inner[i + 1]) * 1.28
			if (d - c).Magnitude > 0.05 then
				local ripple = piece(
					group,
					"Block",
					look.secondary,
					0.55 + (1 - along) * 0.3,
					Vector3.new(0.05, 0.05, (d - c).Magnitude),
					CFrame.lookAt((c + d) / 2, d)
				)
				if ripple then
					keep(ripple, along)
				end
			end
		end
	end
	group.tween(0, duration, function(alpha)
		for i, part in parts do
			local k = math.clamp((alpha - alongs[i] * 0.38) / 0.62, 0, 1)
			part.Transparency = starts[i] + (1 - starts[i]) * k
		end
		local thin = 1 - 0.8 * alpha
		for i, edge in edges do
			local size = thickness[i]
			edge.Size = Vector3.new(size.X * thin, size.Y * thin, size.Z)
		end
	end)

	-- Gerbe au bout de la lame, loin du corps : éclats du thème et scintillements.
	local tip = outer[segments]
	local sweep = tip - outer[segments - 1]
	if detail >= 2 and sweep.Magnitude > 0.05 then
		local shards = look.arc == "eclats"
		if shards then
			-- Gerbe d'éclats pointus (texture dessinée seulement).
			FxParticles.burst("shards", 1, {
				position = tip,
				color = look.glow,
				color2 = look.primary,
				size = 1.8,
				life = 0.28,
				box = Vector3.one * 0.4,
			})
		end
		FxParticles.burst("spark", (if heavy then 4 else 2) * (if shards then 2 else 1), {
			position = tip,
			color = look.glow,
			color2 = look.primary,
			size = 0.7,
			life = 0.22,
			direction = sweep,
			speed = 24,
			spread = if shards then 40 else 18,
			gravity = 20,
		})
		if heavy or detail == 3 then
			FxParticles.burst("glint", if heavy then 3 else 1, {
				position = tip,
				color = look.glow,
				size = 0.8,
				life = 0.25,
				box = Vector3.one * 0.8,
			})
		end
	end
	debug.profileend()
end

---------------------------------------------------------------------------------------------------
-- Traînée attachée à l'arme

local TRAILS: { [string]: { life: number, start: number, emission: number } } = {
	fine = { life = 0.11, start = 0.35, emission = 1 },
	large = { life = 0.22, start = 0.3, emission = 0.9 },
	double = { life = 0.16, start = 0.25, emission = 1 },
	braise = { life = 0.2, start = 0.2, emission = 1 },
	givre = { life = 0.18, start = 0.3, emission = 0.9 },
	lumiere = { life = 0.15, start = 0.15, emission = 1 },
	fumee = { life = 0.3, start = 0.4, emission = 0.2 },
}

local function weaponCore(character: Model): BasePart?
	for _, child in character:GetChildren() do
		if child:IsA("Model") then
			local core = child:FindFirstChild("Core")
			if core and core:IsA("BasePart") and core:FindFirstChild("TrailTip") then
				return core
			end
		end
	end
	return nil
end

function CombatFx.trail(character: Model, look: Look, on: boolean)
	local core = weaponCore(character)
	if not core then
		return
	end
	local existing = core:FindFirstChild("CombatTrail")
	local trail = if existing and existing:IsA("Trail") then existing else nil
	if not on then
		if trail then
			trail.Enabled = false
		end
		return
	end
	if not trail then
		local base0 = core:FindFirstChild("TrailBase")
		local tip = core:FindFirstChild("TrailTip")
		if not base0 or not tip then
			return
		end
		local created = Instance.new("Trail")
		created.Name = "CombatTrail"
		created.Attachment0 = base0 :: Attachment
		created.Attachment1 = tip :: Attachment
		created.LightInfluence = 0
		created.Parent = core
		trail = created
	end
	local style = TRAILS[look.trail] or TRAILS.fine
	local active = trail :: Trail
	-- Traînée choisie par la maîtrise d'arme (drapeau `maitriseArmes`) ; sans l'attribut : celle de l'arme.
	local glow, primary, secondary = look.glow, look.primary, look.secondary
	local chosen = character:GetAttribute(MaitriseArmesData.trailAttribute)
	if type(chosen) == "string" then
		for _, entry in MaitriseArmesData.trails do
			local colors = entry.colors
			if entry.id == chosen and colors ~= nil then
				glow = Color3.fromRGB(colors[1][1], colors[1][2], colors[1][3])
				primary = Color3.fromRGB(colors[2][1], colors[2][2], colors[2][3])
				secondary = Color3.fromRGB(colors[3][1], colors[3][2], colors[3][3])
			end
		end
	end
	active.Lifetime = style.life
	active.LightEmission = style.emission
	active.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, glow),
		ColorSequenceKeypoint.new(0.35, primary),
		ColorSequenceKeypoint.new(1, secondary),
	})
	active.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, style.start),
		NumberSequenceKeypoint.new(0.45, style.start + (1 - style.start) * 0.4),
		NumberSequenceKeypoint.new(1, 1),
	})
	-- La traînée s'effile au lieu de finir par un bord droit.
	active.WidthScale = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.6, 0.6),
		NumberSequenceKeypoint.new(1, 0),
	})
	active.MinLength = 0.04
	active.Brightness = if style.emission > 0.5 then 1.6 else 1
	-- Traînée dessinée (croissant selon le nom de traînée du thème) ; sans identifiant : couleur
	-- unie, comme avant. Le nom de traînée suit la catégorie d'arme (Themes), donc sa signature.
	local drawn = VfxTexture.custom(VfxTexture.keyFor("trail", look.trail))
	active.Texture = drawn or ""
	if drawn ~= nil then
		active.TextureMode = Enum.TextureMode.Stretch
		active.TextureLength = 1
	end
	active.Enabled = true
end

---------------------------------------------------------------------------------------------------
-- Impacts en couches : éclat, anneau, étincelles, puis la matière du thème

-- Anneau de segments : donne le rayon exact d'une zone. Une seule animation pour tout l'anneau.
local function ring(
	group: Group,
	frame: CFrame,
	from: number,
	to: number,
	duration: number,
	color: Color3,
	count: number,
	thickness: number,
	transparency: number,
	delay: number?
)
	local parts: { BasePart }, offsets: { CFrame } = {}, {}
	for i = 1, count do
		local part = piece(group, "Block", color, 1, Vector3.new(0.1, thickness, 0.1), frame)
		if part then
			table.insert(parts, part)
			table.insert(offsets, CFrame.Angles(0, i / count * math.pi * 2, 0))
		end
	end
	group.tween(delay or 0, duration, function(alpha)
		local eased = 1 - (1 - alpha) ^ 3
		local radius = from + (to - from) * eased
		local size = Vector3.new(
			2 * radius * math.sin(math.pi / count) + 0.03,
			thickness * (1 - alpha * 0.85),
			thickness * (1 - alpha * 0.7)
		)
		local see = transparency + (1 - transparency) * alpha * alpha
		for i, part in parts do
			part.Size = size
			part.CFrame = frame * offsets[i] * CFrame.new(0, 0, -radius)
			part.Transparency = see
		end
	end)
end

local function themeBurst(
	group: Group,
	position: Vector3,
	look: Look,
	detail: number,
	heavy: boolean
)
	local amount = detail * (if heavy then 3 else 2)
	local kind = look.impact
	if kind == "flammeches" then
		FxParticles.burst("fire", if heavy then 3 else 2, {
			position = position,
			color = WHITE:Lerp(look.glow, 0.4),
			color2 = look.primary,
			size = (if heavy then 2.6 else 1.6) * look.scale,
			life = 0.26,
			speed = 5,
			spread = 180,
		})
		FxParticles.burst("mote", amount * 2, {
			position = position,
			color = look.glow,
			color2 = look.secondary,
			size = 0.34,
			life = 0.7,
			speed = 10,
			spread = 70,
			gravity = -9,
		})
	elseif kind == "glace" then
		for i = 1, amount do
			local direction = unit()
			local part = piece(
				group,
				"Wedge",
				if i % 2 == 0 then look.glow else look.primary,
				0.15,
				Vector3.new(0.09, random:NextNumber(0.2, 0.45), random:NextNumber(0.35, 0.75)),
				CFrame.lookAt(position, position + direction)
			)
			if part then
				part.Material = Enum.Material.Glass
				fling(group, part, direction * random:NextNumber(10, 20), 40, 0.45, unit() * 12)
			end
		end
		FxParticles.burst("dust", detail, {
			position = position,
			color = look.glow,
			color2 = look.primary,
			size = 2.2,
			life = 0.45,
			opacity = 0.35,
			speed = 4,
			spread = 180,
		})
		FxParticles.burst("glint", detail * 2, {
			position = position,
			color = look.glow,
			size = 0.6,
			life = 0.45,
			speed = 8,
			spread = 180,
			gravity = 8,
		})
	elseif kind == "ombres" then
		-- Volutes transparentes et basses, pour ne jamais masquer le personnage.
		FxParticles.burst("dust", detail + (if heavy then 3 else 1), {
			position = position,
			color = look.secondary:Lerp(look.primary, 0.3),
			color2 = look.secondary,
			size = if heavy then 2.6 else 1.9,
			life = 0.5,
			opacity = 0.55,
			speed = 6,
			spread = 180,
		})
		FxParticles.burst("mote", amount, {
			position = position,
			color = look.glow,
			color2 = look.primary,
			size = 0.4,
			life = 0.55,
			speed = 7,
			spread = 180,
			gravity = -6,
		})
	elseif kind == "poussiere" then
		local _, ground = CombatFx.ground(position)
		FxParticles.burst("dust", detail * (if heavy then 3 else 2), {
			position = position,
			color = ground:Lerp(look.glow, 0.45),
			size = if heavy then 2.8 else 1.9,
			life = 0.5,
			opacity = 0.5,
			speed = 11,
			spread = 180,
		})
		FxParticles.burst("chip", amount, {
			position = position,
			color = ground:Lerp(BLACK, 0.2),
			size = 0.18,
			life = 0.45,
			speed = 18,
			spread = 90,
			gravity = 55,
		})
	elseif kind == "foudre" then
		for _ = 1, amount do
			local direction = unit()
			local from = position
			for step = 1, 3 do
				local to = from + (direction + unit() * 0.7).Unit * random:NextNumber(0.7, 1.4)
				local width = 0.14 - step * 0.033
				local part = piece(
					group,
					"Block",
					if step == 1 then look.glow else look.primary,
					0,
					Vector3.new(width, width, (to - from).Magnitude),
					CFrame.lookAt((from + to) / 2, to)
				)
				if part then
					fade(group, part, 0.04, 0.12, 0)
				end
				from = to
			end
		end
		FxParticles.burst("glint", detail * 2, {
			position = position,
			color = look.secondary,
			size = 0.9,
			life = 0.22,
			box = Vector3.one * 2,
		})
	elseif kind == "feuilles" then
		for i = 1, amount do
			local direction = unit()
			local part = piece(
				group,
				"Block",
				if i % 2 == 0 then look.primary else look.secondary,
				0.05,
				Vector3.new(0.4, 0.03, 0.18),
				CFrame.new(position)
			)
			if part then
				part.Material = Enum.Material.SmoothPlastic
				fling(
					group,
					part,
					direction * random:NextNumber(5, 11) + UP * 4,
					16,
					random:NextNumber(0.5, 0.8),
					unit() * 9
				)
			end
		end
		FxParticles.burst("mote", amount, {
			position = position,
			color = look.glow,
			color2 = look.primary,
			size = 0.3,
			life = 0.6,
			speed = 8,
			spread = 180,
			gravity = -3,
		})
	else
		FxParticles.burst("glint", detail * (if heavy then 3 else 2), {
			position = position,
			color = look.glow,
			color2 = look.primary,
			size = if heavy then 0.95 else 0.65,
			life = 0.35,
			speed = 13,
			spread = 180,
			gravity = 14,
		})
	end
end

-- Couches : lumière, cœur et halo, onde d'air, étincelles, fumée, puis la matière du thème.
function CombatFx.impact(position: Vector3, look: Look, heavy: boolean, own: boolean?)
	local detail = CombatFx.detail(position, own)
	if detail == 0 then
		return
	end
	debug.profilebegin("CombatFx.impact")
	local group = VfxPool.group(0.9)
	local big = (if heavy then 3.4 else 1.9) * look.scale
	FxParticles.burst("flash", 1, {
		position = position,
		color = WHITE:Lerp(look.glow, 0.5),
		size = big * 1.2,
		life = 0.12,
	})
	local core = piece(group, "Ball", look.glow, 0.05, Vector3.one * 0.3, CFrame.new(position))
	if core then
		group.tween(0, 0.09, function(alpha)
			core.Size = Vector3.one * (0.3 + big * 0.3 * (1 - (1 - alpha) * (1 - alpha)))
			core.Transparency = 0.05 + 0.95 * alpha * alpha
		end)
	end
	if detail >= 2 then
		FxParticles.burst("flash", 1, {
			position = position,
			color = look.primary,
			size = big * 1.8,
			life = 0.2,
			opacity = 0.45,
		})
		-- L'anneau n'occupe qu'environ 55 % de sa texture.
		FxParticles.burst("ring", 1, {
			position = position,
			color = look.glow,
			color2 = look.primary,
			size = big * (if heavy then 2.6 else 2),
			life = if heavy then 0.24 else 0.18,
			opacity = 0.8,
		})
	end
	FxParticles.burst("spark", detail * (if heavy then 7 else 4), {
		position = position,
		color = look.glow,
		color2 = look.primary,
		size = if heavy then 1.15 else 0.8,
		life = if heavy then 0.32 else 0.24,
		speed = if heavy then 40 else 30,
		spread = 180,
		gravity = 30,
	})
	-- Quelques traits nets en plus des particules.
	local hot = look.primary:Lerp(look.glow, 0.5)
	for _ = 1, detail * (if heavy then 2 else 1) do
		local direction = unit()
		local speed = random:NextNumber(20, 34) * (if heavy then 1.25 else 1)
		local spark = piece(
			group,
			"Block",
			hot,
			0,
			Vector3.new(0.05, 0.05, random:NextNumber(0.5, 1.1)),
			CFrame.lookAt(position, position + direction)
		)
		if spark then
			fling(group, spark, direction * speed, 45, random:NextNumber(0.13, 0.24), nil, true)
		end
	end
	if heavy and detail >= 2 then
		FxParticles.burst("dust", detail + 1, {
			position = position,
			color = look.secondary:Lerp(WHITE, 0.35),
			size = 2.4,
			life = 0.5,
			opacity = 0.3,
			speed = 8,
			spread = 180,
			gravity = -2,
		})
		if detail == 3 then
			FxParticles.light(position, look.primary:Lerp(look.glow, 0.4), 14 * look.scale, 3, 0.18)
		end
	end
	themeBurst(group, position, look, detail, heavy)
	debug.profileend()
end

---------------------------------------------------------------------------------------------------
-- Effets au sol

function CombatFx.shockwave(
	center: Vector3,
	radius: number,
	look: Look,
	own: boolean?,
	delay: number?
)
	local detail = CombatFx.detail(center, own)
	if detail == 0 then
		return
	end
	local point, ground = CombatFx.ground(center)
	local group = VfxPool.group(0.9 + (delay or 0))
	local frame = CFrame.new(point + Vector3.new(0, 0.25, 0))
	ring(group, frame, 1, radius, 0.34, look.glow, ({ 12, 20, 28 })[detail], 0.45, 0.2, delay)
	if detail >= 2 then
		ring(
			group,
			frame,
			0.5,
			radius * 0.75,
			0.44,
			look.primary,
			({ 10, 14, 20 })[detail],
			0.16,
			0.4,
			(delay or 0) + 0.05
		)
	end
	local function swell()
		FxParticles.burst("groundRing", 1, {
			position = point + Vector3.new(0, 0.3, 0),
			color = look.glow,
			color2 = look.primary,
			size = radius * 2.8,
			life = 0.4,
			opacity = 0.75,
		})
		-- Fissures rayonnantes à plat (texture dessinée seulement).
		FxParticles.burst("crack", 1, {
			position = point + Vector3.new(0, 0.28, 0),
			color = look.secondary:Lerp(look.glow, 0.3),
			color2 = look.primary,
			size = radius * 2.2,
			life = 0.9,
			opacity = 0.7,
		})
		if detail < 2 then
			return
		end
		-- Couronne de poussière chassée vers l'extérieur, au ras du sol.
		local puffs = if detail == 3 then 8 else 5
		local tint = ground:Lerp(WHITE, 0.3)
		for i = 1, puffs do
			local angle = (i + random:NextNumber(-0.3, 0.3)) / puffs * math.pi * 2
			local out = Vector3.new(math.cos(angle), 0, math.sin(angle))
			FxParticles.burst("dust", 2, {
				position = point + out * radius * 0.3 + Vector3.new(0, 0.5, 0),
				color = tint,
				size = math.clamp(radius * 0.4, 1.4, 3.6),
				life = 0.55,
				opacity = 0.45,
				direction = out + UP * 0.12,
				speed = radius * 3,
				spread = 22,
			})
		end
	end
	if delay and delay > 0 then
		task.delay(delay, swell)
	else
		swell()
	end
end

function CombatFx.debris(center: Vector3, count: number, power: number, own: boolean?)
	local detail = CombatFx.detail(center, own)
	if detail == 0 then
		return
	end
	local point, color, material = CombatFx.ground(center)
	local group = VfxPool.group(1.3)
	for _ = 1, math.floor(count * ({ 0.4, 0.7, 1 })[detail] + 0.5) do
		local size = random:NextNumber(0.25, 0.75)
		local offset = Vector3.new(random:NextNumber(-1.5, 1.5), 0.2, random:NextNumber(-1.5, 1.5))
		local chunk = piece(
			group,
			if random:NextNumber() < 0.4 then "Wedge" else "Block",
			color:Lerp(BLACK, random:NextNumber(0, 0.25)),
			0,
			Vector3.new(size, size * random:NextNumber(0.55, 1), size * random:NextNumber(0.7, 1.2)),
			CFrame.new(point + offset)
				* CFrame.Angles(random:NextNumber(0, 6), random:NextNumber(0, 6), 0)
		)
		if chunk then
			chunk.Material = material
			local out = Vector3.new(offset.X, 0, offset.Z)
			out = if out.Magnitude > 0.1 then out.Unit else Vector3.xAxis
			fling(
				group,
				chunk,
				out * random:NextNumber(3, 9) * power + UP * random:NextNumber(12, 24) * power,
				70,
				random:NextNumber(0.7, 1.1),
				unit() * 9,
				false,
				point.Y + size * 0.3
			)
		end
	end
	FxParticles.burst("chip", math.floor(count * detail * 1.2), {
		position = point + Vector3.new(0, 0.4, 0),
		color = color:Lerp(BLACK, 0.2),
		size = 0.22,
		life = 0.6,
		speed = 26 * power + 6,
		spread = 55,
		gravity = 65,
		box = Vector3.new(2, 0.2, 2),
	})
	if detail >= 2 then
		FxParticles.burst("dust", math.floor(3 + 4 * power), {
			position = point + Vector3.new(0, 0.6, 0),
			color = color:Lerp(WHITE, 0.3),
			size = 1.6 + 2 * power,
			life = 0.7,
			opacity = 0.45,
			speed = 6 * power + 2,
			spread = 75,
			box = Vector3.new(3, 0.3, 3),
		})
	end
end

-- Trace au sol qui s'estompe, au bord adouci, avec quelques filets de fumée.
function CombatFx.scorch(center: Vector3, radius: number, look: Look, own: boolean?)
	local detail = CombatFx.detail(center, own)
	if detail < 2 then
		return
	end
	local point, color = CombatFx.ground(center)
	local group = VfxPool.group(2.2)
	local dark = color:Lerp(look.secondary:Lerp(BLACK, 0.6), 0.6)
	local function disc(scale: number, shade: Color3, transparency: number, lift: number)
		local part = piece(
			group,
			"Cylinder",
			shade,
			transparency,
			Vector3.new(0.05, radius * 2 * scale, radius * 2 * scale),
			CFrame.new(point + Vector3.new(0, lift, 0)) * CFrame.Angles(0, 0, math.rad(90))
		)
		if part then
			part.Material = Enum.Material.SmoothPlastic
			fade(group, part, 0.9, 1.2, transparency)
		end
	end
	disc(1.15, color:Lerp(dark, 0.7), 0.72, 0.04)
	disc(0.72, dark, 0.45, 0.05)
	FxParticles.stream("dust", 4 * detail, 0.7, {
		position = point + Vector3.new(0, 0.3, 0),
		color = dark:Lerp(WHITE, 0.25),
		size = 1.6,
		life = 1,
		opacity = 0.25,
		speed = 2.5,
		spread = 12,
		box = Vector3.new(radius * 1.3, 0.1, radius * 1.3),
	})
	FxParticles.stream("mote", 5 * detail, 0.8, {
		position = point + Vector3.new(0, 0.2, 0),
		color = look.glow,
		color2 = look.primary,
		size = 0.22,
		life = 0.8,
		speed = 3,
		spread = 20,
		box = Vector3.new(radius * 1.4, 0.1, radius * 1.4),
	})
end

function CombatFx.fissure(
	origin: Vector3,
	direction: Vector3,
	length: number,
	branches: number,
	look: Look,
	own: boolean?
)
	local detail = CombatFx.detail(origin, own)
	if detail == 0 then
		return
	end
	local point, color = CombatFx.ground(origin)
	local group = VfxPool.group(2.4)
	local dark = color:Lerp(BLACK, 0.65)
	local count = math.max(1, math.floor(branches * ({ 0.4, 0.7, 1 })[detail] + 0.5))
	local cracks: { BasePart }, glows: { BasePart }, delays: { number } = {}, {}, {}
	local function crackle(from: Vector3, to: Vector3, width: number, delay: number)
		local cf = CFrame.lookAt((from + to) / 2, to)
		-- Léger recouvrement : pas de trou aux cassures.
		local size = (to - from).Magnitude + width * 0.6
		local crack = piece(group, "Block", dark, 1, Vector3.new(width, 0.07, size), cf)
		local glow = piece(group, "Block", look.glow, 1, Vector3.new(width * 0.34, 0.09, size), cf)
		if crack then
			crack.Material = Enum.Material.SmoothPlastic
			table.insert(cracks, crack)
			group.tween(delay, 0.01, function()
				crack.Transparency = 0.1
			end)
		end
		if glow then
			table.insert(glows, glow)
			table.insert(delays, delay)
		end
	end
	local function puff(at: Vector3, delay: number)
		task.delay(delay, function()
			FxParticles.burst("dust", 2, {
				position = at + Vector3.new(0, 0.3, 0),
				color = color:Lerp(WHITE, 0.3),
				size = 1.5,
				life = 0.55,
				opacity = 0.4,
				speed = 5,
				spread = 35,
			})
			FxParticles.burst("mote", 3, {
				position = at,
				color = look.glow,
				color2 = look.primary,
				size = 0.3,
				life = 0.5,
				speed = 8,
				spread = 30,
				gravity = 6,
			})
		end)
	end
	for branch = 1, count do
		local spread = if count == 1 then 0 else (branch - 1) / (count - 1) * 2 - 1
		local heading = CFrame.lookAt(Vector3.zero, direction)
			* CFrame.Angles(0, spread * math.rad(70), 0)
		local from = point + Vector3.new(0, 0.08, 0)
		local steps = if detail >= 2 then 5 else 3
		for i = 1, steps do
			local turn = CFrame.Angles(0, math.rad(random:NextNumber(-32, 32)), 0)
			local to = from
				+ (heading * turn).LookVector
					* (length / steps)
					* (if branch == 1 then 1 else 0.7)
			local delay = (i - 1) * 0.025
			crackle(from, to, 0.55 * (1 - (i - 0.5) / steps) + 0.04, delay)
			if detail == 3 and i == 3 then
				local lean = CFrame.Angles(0, math.rad(if branch % 2 == 0 then 52 else -52), 0)
				local twig = from + (heading * lean).LookVector * (length / steps) * 0.7
				crackle(from, twig, 0.13, delay + 0.02)
			end
			if detail >= 2 and i % 2 == 0 then
				puff(to, delay)
			end
			from = to
		end
	end
	-- La lueur naît claire, refroidit vers la teinte du thème puis s'éteint.
	group.tween(0, 1.1, function(alpha)
		local elapsed = alpha * 1.1
		for i, glow in glows do
			local age = elapsed - delays[i]
			if age >= 0 then
				glow.Color = look.glow:Lerp(look.primary, math.clamp(age / 0.3, 0, 1))
				glow.Transparency = 0.05 + 0.95 * math.clamp((age - 0.3) / 0.65, 0, 1)
			end
		end
	end)
	for _, crack in cracks do
		fade(group, crack, 1.2, 1, 0.1)
	end
end

-- Cercle magique : deux anneaux qui tournent en sens contraires, des runes et un glyphe.
function CombatFx.circle(
	center: Vector3,
	radius: number,
	duration: number,
	look: Look,
	own: boolean?
)
	local detail = CombatFx.detail(center, own)
	if detail == 0 then
		return
	end
	local point = CombatFx.ground(center)
	local group = VfxPool.group(duration + 0.5)
	local frame = CFrame.new(point + Vector3.new(0, 0.18, 0))
	type Mark = { part: BasePart, place: CFrame, angle: number, speed: number, opacity: number }
	local marks: { Mark } = {}
	local function add(
		color: Color3,
		size: Vector3,
		angle: number,
		speed: number,
		opacity: number,
		place: CFrame
	)
		local part = piece(group, "Block", color, 1, size, frame)
		if part then
			table.insert(
				marks,
				{ part = part, place = place, angle = angle, speed = speed, opacity = opacity }
			)
		end
	end
	local function band(
		r: number,
		count: number,
		speed: number,
		color: Color3,
		width: number,
		gap: number
	)
		for i = 1, count do
			local size = Vector3.new(2 * r * math.sin(math.pi / count) * gap, 0.05, width)
			add(color, size, i / count * math.pi * 2, speed, 0.85, CFrame.new(0, 0, -r))
		end
	end
	band(radius, ({ 14, 24, 32 })[detail], 0.9, look.primary, 0.16, 0.9)
	band(radius * 0.68, ({ 8, 14, 20 })[detail], -1.5, look.glow, 0.09, 0.65)
	if detail >= 2 then
		-- Runes : petits traits radiaux entre les deux anneaux.
		for i = 1, 8 do
			local long = if i % 2 == 0 then 0.22 else 0.12
			local size = Vector3.new(0.09, 0.05, radius * long)
			local place = CFrame.new(0, 0, -radius * 0.84)
			add(look.glow, size, i / 8 * math.pi * 2, 0.45, 0.75, place)
		end
		for i = 0, 5 do
			local a = i / 6 * math.pi * 2
			local b = (i + 2) / 6 * math.pi * 2
			local from = Vector3.new(math.sin(a), 0, math.cos(a)) * radius * 0.68
			local to = Vector3.new(math.sin(b), 0, math.cos(b)) * radius * 0.68
			add(
				look.secondary:Lerp(look.glow, 0.3),
				Vector3.new(0.07, 0.04, (to - from).Magnitude),
				0,
				-0.7,
				0.7,
				CFrame.lookAt((from + to) / 2, to)
			)
		end
	end
	group.tween(0, duration, function(alpha)
		-- Ouverture avec léger dépassement, fermeture en se resserrant.
		local appear = math.min(1, alpha * 5)
		local back = 1 + 2.7 * (appear - 1) ^ 3 + 1.7 * (appear - 1) ^ 2
		local leave = math.clamp((alpha - 0.8) / 0.2, 0, 1)
		local grow = (0.5 + 0.5 * back) * (1 - 0.15 * leave * leave)
		local visible = appear * (1 - leave)
		for _, mark in marks do
			local place = mark.place
			mark.part.CFrame = frame
				* CFrame.Angles(0, mark.angle + mark.speed * alpha * duration, 0)
				* (place.Rotation + place.Position * grow)
			mark.part.Transparency = 1 - mark.opacity * visible
		end
	end)
	FxParticles.burst("sigil", 1, {
		position = point + Vector3.new(0, 0.22, 0),
		color = look.glow,
		color2 = look.primary,
		size = radius * 2.1,
		life = duration * 1.1,
		opacity = 0.6,
	})
	if detail == 3 then
		-- Tourbillon posé dans le cercle (texture dessinée seulement).
		FxParticles.burst("vortex", 1, {
			position = point + Vector3.new(0, 0.3, 0),
			color = look.primary,
			color2 = look.glow,
			size = radius * 1.4,
			life = duration * 1.05,
			opacity = 0.5,
		})
	end
	if detail >= 2 then
		FxParticles.stream("mote", 9 * detail, duration * 0.8, {
			position = point + Vector3.new(0, 0.3, 0),
			color = look.glow,
			color2 = look.primary,
			size = 0.28,
			life = 0.7,
			speed = 4,
			spread = 6,
			box = Vector3.new(radius * 1.4, 0.1, radius * 1.4),
		})
	end
end

---------------------------------------------------------------------------------------------------
-- Projectiles et effets à distance

function CombatFx.projectile(
	from: Vector3,
	to: Vector3,
	kind: string,
	speed: number,
	look: Look,
	heavy: boolean,
	own: boolean?,
	onArrive: (() -> ())?
)
	local distance = (to - from).Magnitude
	local duration = math.max(0.04, distance / speed)
	local detail = CombatFx.detail(from, own)
	if detail == 0 or distance < 0.1 then
		if onArrive then
			task.delay(duration, onArrive)
		end
		return
	end
	local group = VfxPool.group(duration + 0.6)
	local scale = (if heavy then 1.7 else 1) * look.scale
	local arc = if kind == "magic" then 0 else distance * 0.015
	local function at(alpha: number): Vector3
		return from:Lerp(to, alpha) + Vector3.new(0, math.sin(alpha * math.pi) * arc, 0)
	end
	local head: BasePart?
	local shaft: BasePart?
	local streak: BasePart?
	-- Position courante, suivie par les particules du sillage.
	local current = from
	local function follow(): Vector3
		return current
	end
	group.tween(0, duration, function(alpha)
		current = at(alpha)
	end)
	if kind == "magic" then
		head = piece(group, "Ball", look.glow, 0, Vector3.one * 0.6 * scale, CFrame.new(from))
		shaft =
			piece(group, "Ball", look.primary, 0.65, Vector3.one * 1.15 * scale, CFrame.new(from))
		-- Comète : halo continu et scintillements laissés en route.
		FxParticles.stream("mote", ({ 40, 60, 80 })[detail], duration, {
			position = from,
			color = look.glow,
			color2 = look.primary,
			size = 1.35 * scale,
			life = 0.18,
			opacity = 0.75,
		}, follow)
		if detail >= 2 then
			FxParticles.stream("glint", 14 * detail, duration, {
				position = from,
				color = look.glow,
				color2 = look.primary,
				size = 0.55 * scale,
				life = 0.35,
				speed = 4,
				spread = 180,
			}, follow)
		end
	else
		local length = (if kind == "bolt" then 1.3 else 2.3) * (if heavy then 1.3 else 1)
		head = piece(
			group,
			"Wedge",
			look.glow,
			0,
			Vector3.new(0.14, 0.26, 0.5) * scale,
			CFrame.new(from)
		)
		shaft = piece(
			group,
			"Block",
			Color3.fromRGB(150, 116, 78),
			0,
			Vector3.new(0.12, 0.12, length),
			CFrame.new(from)
		)
		if shaft then
			shaft.Material = Enum.Material.Wood
		end
		streak = piece(group, "Block", look.glow, 1, Vector3.one * 0.1, CFrame.new(from))
		if heavy and detail >= 2 then
			FxParticles.stream("glint", 40, duration, {
				position = from,
				color = look.glow,
				color2 = look.primary,
				size = 0.7 * scale,
				life = 0.25,
			}, follow)
		end
	end
	group.tween(0, duration, function(alpha)
		local position = at(alpha)
		local ahead = at(math.min(1, alpha + 0.02))
		local face = if (ahead - position).Magnitude > 0.001
			then CFrame.lookAt(position, ahead)
			else CFrame.lookAt(position, to)
		if kind == "magic" then
			if head then
				head.CFrame = face
			end
			if shaft then
				shaft.CFrame = face
			end
		else
			if shaft then
				shaft.CFrame = face
			end
			if head then
				head.CFrame = face * CFrame.new(0, 0, -(if kind == "bolt" then 0.8 else 1.3))
			end
			if streak then
				local long = math.min(distance * alpha, if heavy then 9 else 6)
				streak.Size = Vector3.new(0.06 * scale, 0.06 * scale, math.max(0.05, long))
				streak.CFrame = face * CFrame.new(0, 0, long / 2 + 0.6)
				streak.Transparency = 0.45
			end
		end
		if alpha >= 1 then
			if head then
				head.Transparency = 1
			end
			if shaft then
				shaft.Transparency = 1
			end
			if streak then
				streak.Transparency = 1
			end
		end
	end)
	if onArrive then
		task.delay(duration, onArrive)
	end
end

-- Gerbe de traits dans un cône (souffle d'une frappe d'estoc ou d'un tir lourd).
function CombatFx.cone(
	origin: Vector3,
	direction: Vector3,
	length: number,
	angle: number,
	look: Look,
	own: boolean?
)
	local detail = CombatFx.detail(origin, own)
	if detail == 0 then
		return
	end
	local group = VfxPool.group(0.5)
	FxParticles.burst("spark", detail * 6, {
		position = origin,
		color = look.glow,
		color2 = look.primary,
		size = 0.8,
		life = 0.22,
		direction = direction,
		speed = length * 4.5,
		spread = angle / 2,
	})
	for _ = 1, detail * 3 do
		local spread = CFrame.lookAt(Vector3.zero, direction)
			* CFrame.Angles(
				math.rad(random:NextNumber(-angle, angle) / 2),
				math.rad(random:NextNumber(-angle, angle) / 2),
				0
			)
		local heading = spread.LookVector
		local streak = piece(
			group,
			"Block",
			look.primary:Lerp(look.glow, random:NextNumber()),
			0.2,
			Vector3.new(0.05, 0.05, random:NextNumber(1, 2.4)),
			CFrame.lookAt(origin + heading, origin + heading * 2)
		)
		if streak then
			fling(group, streak, heading * length / 0.18, 0, 0.18, nil, true)
		end
	end
end

function CombatFx.beam(
	from: Vector3,
	to: Vector3,
	width: number,
	duration: number,
	look: Look,
	own: boolean?
)
	local detail = CombatFx.detail(from, own)
	if detail == 0 or (to - from).Magnitude < 0.5 then
		return
	end
	local group = VfxPool.group(duration + 0.4)
	local length = (to - from).Magnitude
	local cf = CFrame.lookAt((from + to) / 2, to) * CFrame.Angles(0, math.rad(90), 0)
	local layers = {
		{ color = look.glow, width = width * 0.35, transparency = 0 },
		{ color = look.primary, width = width * 0.75, transparency = 0.45 },
		{ color = look.secondary, width = width * 1.15, transparency = 0.75 },
	}
	for index = 1, if detail >= 2 then 3 else 2 do
		local layer = layers[index]
		local part = piece(
			group,
			"Cylinder",
			layer.color,
			layer.transparency,
			Vector3.new(length, 0.1, 0.1),
			cf
		)
		if part then
			group.tween(0, duration, function(alpha)
				local swell = math.min(1, alpha * 5) * (1 - alpha * alpha * alpha)
				local pulse = 1 + 0.1 * math.sin(alpha * 40 + index)
				local d = math.max(0.02, layer.width * swell * pulse)
				part.Size = Vector3.new(length, d, d)
			end)
		end
	end
	for _, spot in { from, to } do
		FxParticles.burst("flash", 1, {
			position = spot,
			color = look.glow,
			color2 = look.primary,
			size = width * 2.2,
			life = duration,
			opacity = 0.65,
		})
	end
	if detail >= 2 then
		for i = 1, 4 do
			task.delay(i * 0.04, function()
				FxParticles.burst("axisRing", 1, {
					position = from:Lerp(to, i / 5),
					color = look.glow,
					color2 = look.primary,
					size = width * 3.2,
					life = 0.26,
					opacity = 0.7,
					direction = to - from,
				})
			end)
		end
		FxParticles.burst("glint", 8 * detail, {
			position = (from + to) / 2,
			color = look.glow,
			color2 = look.primary,
			size = 0.55,
			life = 0.4,
			speed = 5,
			spread = 180,
			box = Vector3.new(width, width, length),
			direction = to - from,
		})
	end
end

function CombatFx.meteor(target: Vector3, radius: number, fall: number, look: Look, own: boolean?)
	local detail = CombatFx.detail(target, own)
	if detail == 0 then
		return
	end
	local point = CombatFx.ground(target)
	local group = VfxPool.group(fall + 0.6)
	local from = point + Vector3.new(random:NextNumber(-8, 8), 34, random:NextNumber(-8, 8))
	local core = piece(group, "Ball", look.glow, 0, Vector3.one * radius * 0.35, CFrame.new(from))
	local shell =
		piece(group, "Ball", look.primary, 0.4, Vector3.one * radius * 0.55, CFrame.new(from))
	local tail = piece(
		group,
		"Cylinder",
		look.secondary,
		0.55,
		Vector3.new(7, radius * 0.3, radius * 0.3),
		CFrame.new(from)
	)
	local head = from
	local function follow(): Vector3
		return head
	end
	group.tween(0, fall, function(alpha)
		head = from:Lerp(point, alpha * alpha)
	end)
	FxParticles.stream("mote", 30 * detail, fall, {
		position = from,
		color = look.glow,
		color2 = look.secondary,
		size = radius * 0.5,
		life = 0.3,
		opacity = 0.7,
		speed = 2,
		spread = 180,
	}, follow)
	if detail >= 2 then
		FxParticles.stream("dust", 10 * detail, fall, {
			position = from,
			color = look.secondary:Lerp(BLACK, 0.4),
			size = radius * 0.45,
			life = 0.6,
			opacity = 0.35,
			speed = 1,
			spread = 180,
		}, follow)
	end
	group.tween(0, fall, function(alpha)
		local position = from:Lerp(point, alpha * alpha)
		if core then
			core.Position = position
			core.Transparency = if alpha >= 1 then 1 else 0
		end
		if shell then
			shell.Position = position
			shell.Transparency = if alpha >= 1 then 1 else 0.4
		end
		if tail then
			tail.CFrame = CFrame.lookAt(position + (from - point).Unit * 3.5, position)
				* CFrame.Angles(0, math.rad(90), 0)
			tail.Transparency = if alpha >= 1 then 1 else 0.7
		end
	end)
	task.delay(fall, function()
		CombatFx.impact(point + Vector3.new(0, 1, 0), look, true, own)
		FxParticles.burst("fire", 2 + detail, {
			position = point + Vector3.new(0, 1, 0),
			color = WHITE:Lerp(look.glow, 0.5),
			color2 = look.primary,
			size = radius * 0.8,
			life = 0.35,
			speed = radius,
			spread = 90,
		})
		if detail == 3 then
			FxParticles.light(point + Vector3.new(0, 3, 0), look.primary, radius * 3, 4, 0.3)
		end
		CombatFx.shockwave(point, radius, look, own)
		CombatFx.debris(point, 7, 0.8, own)
		CombatFx.scorch(point, radius * 0.55, look, own)
	end)
end

function CombatFx.rain(center: Vector3, radius: number, count: number, look: Look, own: boolean?)
	local detail = CombatFx.detail(center, own)
	if detail == 0 then
		return
	end
	local point = CombatFx.ground(center)
	CombatFx.circle(point, radius, 1, look, own)
	for i = 1, math.floor(count * ({ 0.5, 0.75, 1 })[detail] + 0.5) do
		local angle = random:NextNumber(0, math.pi * 2)
		local distance = math.sqrt(random:NextNumber()) * radius
		local land = point
			+ Vector3.new(math.cos(angle) * distance, 0.6, math.sin(angle) * distance)
		task.delay(i * 0.025, function()
			CombatFx.projectile(
				land + Vector3.new(3, 28, 2),
				land,
				"arrow",
				150,
				look,
				false,
				own,
				function()
					if i % 3 == 0 then
						CombatFx.impact(land, look, false, own)
					end
				end
			)
		end)
	end
end

function CombatFx.nova(center: Vector3, radius: number, theme: string, look: Look, own: boolean?)
	local detail = CombatFx.detail(center, own)
	if detail == 0 then
		return
	end
	local point = CombatFx.ground(center)
	local group = VfxPool.group(1.5)
	-- Coque en champ de force : on voit le bord, le personnage reste lisible au travers.
	local shell = piece(
		group,
		"Ball",
		look.primary,
		0.25,
		Vector3.one,
		CFrame.new(point + Vector3.new(0, 2, 0))
	)
	if shell then
		shell.Material = Enum.Material.ForceField
		group.tween(0, 0.35, function(alpha)
			local eased = 1 - (1 - alpha) ^ 3
			shell.Size = Vector3.one * (1 + radius * 1.8 * eased)
			shell.Transparency = 0.25 + 0.75 * alpha * alpha
		end)
	end
	CombatFx.shockwave(point, radius, look, own)
	CombatFx.impact(point + Vector3.new(0, 2.5, 0), look, true, own)
	FxParticles.burst("spark", 14 * detail, {
		position = point + Vector3.new(0, 1, 0),
		color = look.glow,
		color2 = look.primary,
		size = 1.3,
		life = 0.4,
		speed = radius * 6,
		spread = 180,
		gravity = 15,
	})
	FxParticles.burst("mote", 12 * detail, {
		position = point + Vector3.new(0, 0.5, 0),
		color = look.glow,
		color2 = look.primary,
		size = 0.4,
		life = 1,
		speed = 7,
		spread = 12,
		box = Vector3.new(radius * 1.4, 0.1, radius * 1.4),
	})
	local spikes = ({ 8, 12, 16 })[detail]
	for i = 1, spikes do
		local angle = i / spikes * math.pi * 2
		local spot = point
			+ Vector3.new(math.cos(angle), 0, math.sin(angle))
				* radius
				* random:NextNumber(0.6, 0.92)
		local height = random:NextNumber(1.8, 3.6)
		local lean = CFrame.lookAt(spot, Vector3.new(point.X, spot.Y, point.Z))
			* CFrame.Angles(math.rad(random:NextNumber(12, 30)), 0, 0)
		local color = if i % 2 == 0 then look.glow else look.primary
		-- Deux biseaux dos à dos : une pointe effilée.
		for half = 1, 2 do
			local shift = CFrame.new(0, 0, if half == 1 then -0.2 else 0.2)
				* CFrame.Angles(0, if half == 1 then 0 else math.pi, 0)
			local spike = piece(
				group,
				"Wedge",
				color,
				0.15,
				Vector3.new(0.45, height, 0.4),
				lean * CFrame.new(0, -height, 0) * shift
			)
			if spike then
				spike.Material = if theme == "givre"
					then Enum.Material.Glass
					else Enum.Material.Neon
				group.tween(0.04, 0.16, function(alpha)
					local back = 1 + 2.7 * (alpha - 1) ^ 3 + 1.7 * (alpha - 1) ^ 2
					spike.CFrame = lean * CFrame.new(0, -height + height * 1.5 * back, 0) * shift
				end)
				fade(group, spike, 0.8, 0.5, 0.15)
			end
		end
	end
end

function CombatFx.summon(center: Vector3, radius: number, count: number, look: Look, own: boolean?)
	local detail = CombatFx.detail(center, own)
	if detail == 0 then
		return
	end
	local point = CombatFx.ground(center)
	local group = VfxPool.group(1.8)
	for i = 1, math.floor(count * ({ 0.6, 0.8, 1 })[detail] + 0.5) do
		local angle = i / count * math.pi * 2
		local spot = point + Vector3.new(math.cos(angle), 0, math.sin(angle)) * radius * 0.75
		local upright = CFrame.new(spot) * CFrame.Angles(0, 0, math.rad(90))
		local body = piece(group, "Cylinder", look.secondary, 0.35, Vector3.new(0.2, 1, 1), upright)
		local eye = piece(group, "Ball", look.glow, 1, Vector3.one * 0.5, CFrame.new(spot))
		local delay = i * 0.04
		if detail >= 2 then
			task.delay(delay, function()
				FxParticles.burst("dust", 3, {
					position = spot + Vector3.new(0, 0.5, 0),
					color = look.secondary,
					size = 2.6,
					life = 0.9,
					opacity = 0.55,
					speed = 4,
					spread = 70,
				})
				FxParticles.burst("mote", 5, {
					position = spot,
					color = look.glow,
					color2 = look.primary,
					size = 0.35,
					life = 0.9,
					speed = 6,
					spread = 14,
					box = Vector3.new(1.4, 0.1, 1.4),
				})
			end)
		end
		if body then
			body.Material = Enum.Material.ForceField
			group.tween(delay, 0.3, function(alpha)
				body.Size = Vector3.new(0.2 + 4.2 * alpha, 1.1, 1.1)
				body.CFrame = CFrame.new(spot + Vector3.new(0, 2.1 * alpha, 0))
					* CFrame.Angles(0, 0, math.rad(90))
			end)
			fade(group, body, delay + 0.8, 0.5, 0.1)
		end
		if eye then
			group.tween(delay + 0.2, 0.9, function(alpha)
				eye.Position = spot + Vector3.new(0, 4 + math.sin(alpha * 9) * 0.3, 0)
				eye.Transparency = math.clamp((alpha - 0.6) / 0.4, 0, 1)
			end)
		end
	end
end

-- Croissant qui file au ras du sol (lames d'onde).
function CombatFx.wave(
	origin: Vector3,
	direction: Vector3,
	range: number,
	width: number,
	speed: number,
	cross: boolean,
	look: Look,
	own: boolean?
)
	local detail = CombatFx.detail(origin, own)
	if detail == 0 then
		return
	end
	local duration = range / speed
	local group = VfxPool.group(duration + 0.3)
	local count = ({ 6, 9, 12 })[detail]
	local tilts: { number } = if cross then { 40, -40 } else { 8 }
	local face = CFrame.lookAt(origin, origin + direction)
	type Slice = { part: BasePart, offset: CFrame, start: number, lag: number }
	local slices: { Slice } = {}
	-- Croissant net, suivi d'un écho plus pâle et plus petit.
	for layer = 1, if detail >= 2 then 2 else 1 do
		local shrink = if layer == 1 then 1 else 0.82
		for _, tilt in tilts do
			for i = 0, count - 1 do
				local a = i / count * 2 - 1
				local b = (i + 1) / count * 2 - 1
				local function shape(u: number): Vector3
					return CFrame.Angles(0, 0, math.rad(tilt)):PointToWorldSpace(
						Vector3.new(u * width / 2 * shrink, 0, u * u * width * 0.45)
					)
				end
				local from, to = shape(a), shape(b)
				local middle = (a + b) / 2
				local thickness = (0.7 * (1 - middle * middle) + 0.04) * shrink
				local transparency = if layer == 1 then 0.12 else 0.6
				local part = piece(
					group,
					"Block",
					if layer == 1
						then look.primary:Lerp(look.glow, 1 - math.abs(a))
						else look.secondary,
					transparency,
					Vector3.new(thickness, 0.1, (to - from).Magnitude + 0.05),
					face
				)
				if part then
					table.insert(slices, {
						part = part,
						offset = CFrame.lookAt((from + to) / 2, to),
						start = transparency,
						lag = (layer - 1) * 1.6,
					})
				end
			end
		end
	end
	local travel = origin
	group.tween(0, duration, function(alpha)
		travel = origin + direction * range * alpha
		local out = math.clamp((alpha - 0.65) / 0.35, 0, 1)
		for _, slice in slices do
			local gone = math.max(0, range * alpha - slice.lag)
			slice.part.CFrame = (face + direction * gone) * slice.offset
			slice.part.Transparency = slice.start + (1 - slice.start) * out
		end
	end)
	local function follow(): Vector3
		return travel
	end
	FxParticles.stream("glint", 25 * detail, duration, {
		position = origin,
		color = look.glow,
		color2 = look.primary,
		size = 0.6,
		life = 0.3,
		speed = 4,
		spread = 180,
		box = Vector3.new(width * 0.6, 0.4, 0.4),
	}, follow)
	if detail >= 2 then
		FxParticles.stream("dust", 9 * detail, duration, {
			position = origin,
			color = look.secondary:Lerp(WHITE, 0.4),
			size = 1.8,
			life = 0.45,
			opacity = 0.3,
			speed = 2,
			spread = 90,
		}, follow)
	end
end

-- Silhouettes laissées par une ruée ou une esquive.
local SPEED_LINES_SIZE = 7 -- studs, diamètre des lignes de vitesse d'une esquive
local SPEED_LINES_LIFE = 0.3 -- s

function CombatFx.afterimage(character: Model, look: Look, own: boolean?)
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root or CombatFx.detail(root.Position, own) < 2 then
		return
	end
	-- Lignes de vitesse autour du corps (texture dessinée seulement ; rien sous « réduire les
	-- mouvements »).
	if not VfxPool.reducedMotion() then
		FxParticles.burst("speed", 1, {
			position = root.Position,
			color = look.glow,
			color2 = look.primary,
			size = SPEED_LINES_SIZE,
			life = SPEED_LINES_LIFE,
			opacity = 0.65,
			own = own,
		})
	end
	local group = VfxPool.group(0.4)
	for _, child in character:GetChildren() do
		if child:IsA("BasePart") and child.Transparency < 0.5 then
			local ghost = piece(group, "Block", look.primary, 0.2, child.Size * 0.9, child.CFrame)
			if ghost then
				ghost.Material = Enum.Material.ForceField
				fade(group, ghost, 0, 0.3, 0.2)
			end
		end
	end
end

-- Énergie qui converge vers l'arme pendant une charge.
function CombatFx.charge(at: () -> Vector3, duration: number, look: Look, own: boolean?)
	local detail = CombatFx.detail(at(), own)
	if detail == 0 then
		return
	end
	local group = VfxPool.group(duration + 0.2)
	local core = piece(group, "Ball", look.glow, 0.25, Vector3.one * 0.15, CFrame.new(at()))
	if core then
		group.tween(0, duration, function(alpha)
			local tremble = 1 + 0.12 * math.sin(alpha * 46) * alpha
			core.Position = at()
			core.Size = Vector3.one * (0.15 + alpha * 0.6) * tremble
			core.Transparency = if alpha >= 1 then 1 else 0.25
		end)
	end
	-- L'énergie converge depuis une sphère, le halo grossit à l'arme.
	FxParticles.stream("gather", 16 * detail, math.max(0.05, duration - 0.22), {
		position = at(),
		color = look.primary,
		color2 = look.glow,
		size = 0.6,
		life = 0.24,
		speed = 11,
		box = Vector3.one * 5,
	}, at)
	FxParticles.stream("mote", 14, duration, {
		position = at(),
		color = look.glow,
		color2 = look.primary,
		size = 1.5,
		life = 0.2,
		opacity = 0.45,
	}, at)
	task.delay(duration, function()
		FxParticles.burst("glint", 2 * detail, {
			position = at(),
			color = look.glow,
			color2 = look.primary,
			size = 0.9,
			life = 0.3,
			speed = 9,
			spread = 180,
		})
	end)
end

---------------------------------------------------------------------------------------------------
-- Flèche encochée : de la main qui tire à travers l'arc, le temps de bander.

function CombatFx.nock(character: Model, duration: number, look: Look, own: boolean?)
	local right = character:FindFirstChild("RightHand")
	local left = character:FindFirstChild("LeftHand")
	if not right or not left or not right:IsA("BasePart") or not left:IsA("BasePart") then
		return
	end
	if CombatFx.detail(right.Position, own) < 2 then
		return
	end
	local group = VfxPool.group(duration)
	local shaft = group.part("Block", Color3.fromRGB(120, 88, 56), 0)
	local head = group.part("Block", look.secondary, 0)
	if not shaft or not head then
		group.release()
		return
	end
	shaft.Material = Enum.Material.Wood
	head.Material = Enum.Material.Metal
	group.tween(0, duration, function()
		if not right.Parent or not left.Parent then
			group.release()
			return
		end
		local nock, rest = right.Position, left.Position
		local span = rest - nock
		if span.Magnitude < 0.2 then
			return
		end
		local direction = span.Unit
		local length = math.clamp(span.Magnitude + 0.9, 1.4, 3.2)
		local tip = nock + direction * length
		shaft.Size = Vector3.new(0.07, 0.07, length)
		shaft.CFrame = CFrame.lookAlong(nock + direction * (length / 2), direction)
		head.Size = Vector3.new(0.18, 0.06, 0.34)
		head.CFrame = CFrame.lookAlong(tip, direction)
	end)
end

---------------------------------------------------------------------------------------------------
-- Chiffres de dégâts

local numbers = 0

function CombatFx.damage(position: Vector3, amount: number, critical: boolean)
	local detail = CombatFx.detail(position, false)
	if detail == 0 or numbers >= detail * 8 then
		return
	end
	numbers += 1
	local group = VfxPool.group(0.8, true)
	local anchor = piece(
		group,
		"Block",
		Color3.new(1, 1, 1),
		1,
		Vector3.one * 0.2,
		CFrame.new(
			position + Vector3.new(random:NextNumber(-1.2, 1.2), 1, random:NextNumber(-1.2, 1.2))
		)
	)
	if not anchor then
		numbers -= 1
		return
	end
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(140, 36)
	gui.AlwaysOnTop = true
	gui.Adornee = anchor
	local text = Instance.new("TextLabel")
	text.BackgroundTransparency = 1
	text.Size = UDim2.fromScale(1, 1)
	text.Font = Enum.Font.FredokaOne
	text.Text = tostring(math.floor(amount + 0.5)) .. (if critical then " !" else "")
	text.TextSize = if critical then 30 else 21
	text.TextColor3 = if critical
		then Color3.fromRGB(255, 196, 66)
		else Color3.fromRGB(255, 250, 240)
	text.TextStrokeTransparency = 0.25
	text.Parent = gui
	gui.Parent = anchor
	local from = anchor.Position
	local points = text.TextSize
	group.tween(0, 0.75, function(alpha)
		local pop = math.max(0, 1 - alpha * 7)
		text.TextSize = math.floor(points * (1 + (if critical then 0.7 else 0.45) * pop) + 0.5)
		local rise = 1 - (1 - alpha) * (1 - alpha)
		anchor.Position = from + Vector3.new(0, rise * 2.6, 0)
		local out = math.clamp((alpha - 0.6) / 0.4, 0, 1)
		text.TextTransparency = out
		text.TextStrokeTransparency = 0.25 + 0.75 * out
		if alpha >= 1 then
			gui:Destroy()
		end
	end)
	task.delay(0.75, function()
		numbers -= 1
		gui:Destroy()
	end)
end

return CombatFx
