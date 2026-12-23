--!strict
-- Primitives d'effets ajoutées pour les mises en scène de FxDirector : traits de lame, croix,
-- éclairs, traits de vitesse, éclats rayonnants, et retours d'écran (champ de vision, teinte,
-- vignette). Même principe que CombatFx : pièces de VfxPool, une seule boucle d'animation, trois
-- niveaux de détail. Tout est de la géométrie néon ; seul l'éclair y ajoute, quand une texture
-- d'éclair dessinée est en place (data/VfxTextures.lua), un faisceau texturé par-dessus.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local VfxTexture = require(ReplicatedStorage:WaitForChild("Shared").logic.VfxTexture)
local VfxPool = require(script.Parent.Parent.VfxPool)
local CombatFx = require(script.Parent.CombatFx)

local FxKit = {}

local UP = Vector3.yAxis
local WHITE = Color3.new(1, 1, 1)
local random = Random.new()
-- Faisceau d'éclair dessiné : largeur en part de la longueur, bornée en studs.
local BOLT_BEAM_RATIO = 0.4
local BOLT_BEAM_MIN = 2 -- studs
local BOLT_BEAM_MAX = 14 -- studs
local BOLT_BEAM_HOLD = 0.5 -- part de la durée où le faisceau reste net avant de s'effacer

local function perpendicular(direction: Vector3): Vector3
	local side = direction:Cross(UP)
	if side.Magnitude < 0.01 then
		side = direction:Cross(Vector3.xAxis)
	end
	return side.Unit
end

-- Trait de lame : fin ruban néon (cœur blanc + halo teinté) qui s'étire d'un coup depuis son
-- centre puis s'effile et s'efface. `roll` incline le trait autour de l'axe de la direction.
function FxKit.slash(
	center: Vector3,
	direction: Vector3,
	length: number,
	width: number,
	roll: number,
	color: Color3,
	core: Color3,
	life: number,
	own: boolean?
)
	local detail = CombatFx.detail(center, own)
	if detail == 0 then
		return
	end
	local forward = direction.Magnitude > 0.01 and direction.Unit or Vector3.zAxis
	local frame = CFrame.lookAt(center, center + forward) * CFrame.Angles(0, 0, math.rad(roll))
	local group = VfxPool.group(life + 0.15)
	local halo = group.part("Block", color, 0.35)
	local bright = group.part("Block", core, 0)
	if not halo or not bright then
		-- Budget de pièces plein : la pièce obtenue est rendue tout de suite, pas à l'expiration.
		group.release()
		return
	end
	group.tween(0, life, function(alpha)
		-- Sort vite (ease-out), s'amincit sur la fin : l'oeil lit un coup net, pas un nuage.
		local grow = 1 - (1 - math.min(1, alpha * 3.2)) ^ 3
		local thin = (1 - alpha) ^ 1.5
		local l = length * (0.25 + 0.75 * grow)
		halo.Size = Vector3.new(width * 2.4 * thin + 0.02, width * 0.5 * thin + 0.02, l)
		bright.Size = Vector3.new(width * 0.9 * thin + 0.01, width * 0.22 * thin + 0.01, l * 0.96)
		local pushed = frame * CFrame.new(0, 0, -length * 0.12 * grow)
		halo.CFrame = pushed
		bright.CFrame = pushed
		halo.Transparency = 0.35 + 0.65 * alpha * alpha
		bright.Transparency = alpha * alpha * alpha
	end)
end

-- Deux traits croisés en X (Void Rend) : le second arrive un souffle après le premier.
function FxKit.cross(
	center: Vector3,
	direction: Vector3,
	length: number,
	width: number,
	color: Color3,
	core: Color3,
	life: number,
	own: boolean?
)
	FxKit.slash(center, direction, length, width, 40, color, core, life, own)
	task.delay(0.04, function()
		FxKit.slash(center, direction, length, width, -40, color, core, life, own)
	end)
end

-- Éclair : ligne brisée de petits blocs néon entre deux points, clignotante, avec bifurcations
-- au niveau de détail 3.
local function boltPath(from: Vector3, to: Vector3, jitter: number, segments: number): { Vector3 }
	local points = { from }
	local axis = to - from
	local forward = axis.Unit
	local side = perpendicular(forward)
	local other = forward:Cross(side)
	for i = 1, segments - 1 do
		local along = from + axis * (i / segments)
		local push = jitter * axis.Magnitude / segments
		table.insert(
			points,
			along + side * random:NextNumber(-push, push) + other * random:NextNumber(-push, push)
		)
	end
	table.insert(points, to)
	return points
end

function FxKit.bolt(
	from: Vector3,
	to: Vector3,
	jitter: number,
	width: number,
	color: Color3,
	core: Color3,
	life: number,
	own: boolean?
)
	local detail = CombatFx.detail(from, own)
	if detail == 0 or (to - from).Magnitude < 0.5 then
		return
	end
	local group = VfxPool.group(life + 0.2)
	local segments = ({ 5, 8, 11 })[detail]
	local paths = { boltPath(from, to, jitter, segments) }
	if detail == 3 then
		-- Une branche partie du milieu.
		local path = paths[1]
		local mid = path[math.ceil(#path / 2)]
		local offset = (to - from).Magnitude * 0.35
		table.insert(
			paths,
			boltPath(
				mid,
				mid + (perpendicular((to - from).Unit) + (to - from).Unit * 0.6).Unit * offset,
				jitter * 1.4,
				5
			)
		)
	end
	local drawn = VfxTexture.boltTexture(random:NextNumber())
	if drawn ~= nil then
		local head = group.part("Ball", color, 1)
		local tail = group.part("Ball", color, 1)
		if head and tail then
			head.Size = Vector3.one * 0.1
			tail.Size = Vector3.one * 0.1
			head.CFrame = CFrame.new(from)
			tail.CFrame = CFrame.new(to)
			local first = Instance.new("Attachment")
			first.Parent = head
			local last = Instance.new("Attachment")
			last.Parent = tail
			local beam = Instance.new("Beam")
			beam.Attachment0 = first
			beam.Attachment1 = last
			beam.Texture = drawn
			beam.TextureMode = Enum.TextureMode.Stretch
			beam.FaceCamera = true
			beam.Segments = 1
			beam.LightEmission = 1
			beam.LightInfluence = 0
			beam.Color = ColorSequence.new(core, color)
			local across =
				math.clamp((to - from).Magnitude * BOLT_BEAM_RATIO, BOLT_BEAM_MIN, BOLT_BEAM_MAX)
			beam.Width0 = across
			beam.Width1 = across
			beam.Parent = head
			group.tween(0, life, function(alpha)
				local fadeOut = math.clamp((alpha - BOLT_BEAM_HOLD) / (1 - BOLT_BEAM_HOLD), 0, 1)
				beam.Transparency = NumberSequence.new(0.1 + 0.9 * fadeOut)
			end)
		end
	end
	for _, path in paths do
		for i = 1, #path - 1 do
			local a, b = path[i], path[i + 1]
			local glow = group.part("Block", color, 0.3)
			local hot = group.part("Block", core, 0)
			if glow and hot then
				local length = (b - a).Magnitude
				local cf = CFrame.lookAt(a, b) * CFrame.new(0, 0, -length / 2)
				glow.CFrame = cf
				hot.CFrame = cf
				group.tween(0, life, function(alpha)
					-- Scintillement : le trait s'éteint et se rallume deux fois avant de mourir.
					local blink = if math.floor(alpha * 7) % 2 == 0 then 1 else 0.45
					local fadeOut = 1 - alpha * alpha
					glow.Size = Vector3.new(
						width * 2.2 * fadeOut * blink,
						width * 2.2 * fadeOut * blink,
						length
					)
					hot.Size = Vector3.new(width * 0.8 * fadeOut, width * 0.8 * fadeOut, length)
					glow.Transparency = 0.3 + 0.7 * alpha
					hot.Transparency = alpha ^ 3
				end)
			end
		end
	end
end

-- Traits de vitesse : fines aiguilles néon qui fusent dans un cône autour de `direction`.
function FxKit.streaks(
	origin: Vector3,
	direction: Vector3,
	count: number,
	length: number,
	spread: number,
	speed: number,
	life: number,
	color: Color3,
	own: boolean?
)
	local detail = CombatFx.detail(origin, own)
	if detail == 0 then
		return
	end
	local forward = direction.Magnitude > 0.01 and direction.Unit or Vector3.zAxis
	local group = VfxPool.group(life + 0.1)
	local total = math.floor(count * ({ 0.4, 0.7, 1 })[detail] + 0.5)
	for _ = 1, total do
		local tilt = CFrame.lookAt(Vector3.zero, forward)
			* CFrame.Angles(
				math.rad(random:NextNumber(-spread, spread)),
				math.rad(random:NextNumber(-spread, spread)),
				0
			)
		local dir = tilt.LookVector
		local start = origin
			+ (
					perpendicular(forward) * random:NextNumber(-1, 1)
					+ UP * random:NextNumber(-0.5, 1.2)
				)
				* 1.2
		local piece = group.part("Block", if random:NextNumber() < 0.35 then WHITE else color, 0)
		if piece then
			local l = length * random:NextNumber(0.6, 1.3)
			local v = speed * random:NextNumber(0.7, 1.2)
			group.tween(0, life, function(alpha)
				local travelled = v * alpha * life
				piece.Size = Vector3.new(0.07, 0.07, l * (1 - alpha * 0.8))
				piece.CFrame = CFrame.lookAt(start + dir * travelled, start + dir * (travelled + 1))
				piece.Transparency = alpha * alpha
			end)
		end
	end
end

-- Éclats rayonnants : fines pointes (WedgePart) projetées dans toutes les directions, retombent.
function FxKit.shards(
	center: Vector3,
	count: number,
	length: number,
	speed: number,
	life: number,
	color: Color3,
	own: boolean?
)
	local detail = CombatFx.detail(center, own)
	if detail == 0 then
		return
	end
	local group = VfxPool.group(life + 0.1)
	local total = math.floor(count * ({ 0.4, 0.7, 1 })[detail] + 0.5)
	for _ = 1, total do
		local dir = Vector3.new(
			random:NextNumber(-1, 1),
			random:NextNumber(-0.2, 1),
			random:NextNumber(-1, 1)
		)
		dir = if dir.Magnitude > 0.05 then dir.Unit else UP
		local piece = group.part("Wedge", if random:NextNumber() < 0.3 then WHITE else color, 0)
		if piece then
			local l = length * random:NextNumber(0.5, 1.2)
			local v = speed * random:NextNumber(0.6, 1.2)
			local spin = random:NextNumber(-6, 6)
			group.tween(0, life, function(alpha)
				local t = alpha * life
				local position = center
					+ dir * v * t * (1 - alpha * 0.5)
					+ Vector3.new(0, -12 * t * t, 0)
				piece.Size = Vector3.new(0.06, 0.5 * (1 - alpha * 0.7), l * (1 - alpha * 0.6))
				piece.CFrame = CFrame.lookAt(position, position + dir)
					* CFrame.Angles(0, 0, spin * t)
				piece.Transparency = math.clamp((alpha - 0.5) / 0.5, 0, 1)
			end)
		end
	end
end

---------------------------------------------------------------------------------------------------
-- Retours d'écran (joueur local seulement)

local function camera(): Camera?
	return Workspace.CurrentCamera
end

local fovToken = 0

-- Le champ de vision monte (ou descend) d'un coup puis revient en douceur.
function FxKit.fov(amount: number, life: number)
	local cam = camera()
	-- « Réduire les mouvements » : pas de pulsation du champ de vision.
	if not cam or VfxPool.reducedMotion() then
		return
	end
	fovToken += 1
	local token = fovToken
	local base = cam.FieldOfView
	local peak = math.clamp(base + amount, 40, 110)
	cam.FieldOfView = peak
	local info = TweenInfo.new(life, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local tween = TweenService:Create(cam, info, { FieldOfView = base })
	tween:Play()
	tween.Completed:Connect(function()
		if token == fovToken then
			cam.FieldOfView = base
		end
	end)
end

local tintEffect: ColorCorrectionEffect? = nil
local tintToken = 0

-- Teinte d'écran brève : le monde vire vers `color` puis redevient normal.
function FxKit.tint(color: Color3, strength: number, life: number)
	if VfxPool.reducedMotion() then
		return
	end
	local effect = tintEffect
	if effect == nil or effect.Parent == nil then
		local created = Instance.new("ColorCorrectionEffect")
		created.Name = "CombatTint"
		created.Parent = Lighting
		tintEffect = created
		effect = created
	end
	local live = effect :: ColorCorrectionEffect
	tintToken += 1
	local token = tintToken
	live.TintColor = WHITE:Lerp(color, strength)
	live.Contrast = strength * 0.5
	live.Brightness = strength * 0.12
	local tween = TweenService:Create(
		live,
		TweenInfo.new(life, Enum.EasingStyle.Sine, Enum.EasingDirection.Out),
		{ TintColor = WHITE, Contrast = 0, Brightness = 0 }
	)
	tween:Play()
	tween.Completed:Connect(function()
		if token == tintToken then
			live.TintColor = WHITE
			live.Contrast = 0
			live.Brightness = 0
		end
	end)
end

local vignetteGui: ScreenGui? = nil
local vignetteFrame: Frame? = nil
local vignetteToken = 0

-- Assombrissement des bords de l'écran (coups très lourds, ultimes).
function FxKit.vignette(strength: number, life: number)
	if VfxPool.reducedMotion() then
		return
	end
	local player = Players.LocalPlayer
	local gui = vignetteGui
	if gui == nil or gui.Parent == nil then
		local created = Instance.new("ScreenGui")
		created.Name = "CombatVignette"
		created.IgnoreGuiInset = true
		created.DisplayOrder = 40
		created.ResetOnSpawn = false
		local frame = Instance.new("Frame")
		frame.Size = UDim2.fromScale(1, 1)
		frame.BackgroundColor3 = Color3.new(0, 0, 0)
		frame.BackgroundTransparency = 1
		frame.BorderSizePixel = 0
		frame.Active = false
		frame.Parent = created
		local gradient = Instance.new("UIGradient")
		gradient.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.2),
			NumberSequenceKeypoint.new(0.35, 1),
			NumberSequenceKeypoint.new(0.65, 1),
			NumberSequenceKeypoint.new(1, 0.2),
		})
		gradient.Parent = frame
		created.Parent = player:FindFirstChildOfClass("PlayerGui")
		vignetteGui = created
		vignetteFrame = frame
		gui = created
	end
	local frame = vignetteFrame :: Frame
	vignetteToken += 1
	local token = vignetteToken
	frame.BackgroundTransparency = 1 - strength
	local tween = TweenService:Create(
		frame,
		TweenInfo.new(life, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ BackgroundTransparency = 1 }
	)
	tween:Play()
	tween.Completed:Connect(function()
		if token == vignetteToken then
			frame.BackgroundTransparency = 1
		end
	end)
end

return FxKit
