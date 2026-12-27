--!strict
-- Le ciel fendu : dessine la fêlure d'or en rubans (Beam) posés sur une sphère qui suit la caméra.
-- Calcul dans logic/CielFendu, réglages dans data/CielFenduData. Aucune pièce visible, aucune collision.
--
-- Attributs du joueur local, écrits par le serveur :
--   CielFendu = false   le ciel est encore entier (l'ouverture n'a pas été vécue) ; absent ou vrai : fendu ;
--   CielBranches = "1,3" branches refermées.
-- L'ouverture prend la main avec `setGrowth`, puis la rend avec `setGrowth(nil)`.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Data = require(Shared.data.CielFenduData)
local ForestGlowsData = require(Shared.data.ForestGlowsData)
local LightingData = require(Shared.data.LightingData)
local Trace = require(Shared.data.CielFenduTrace)
local CielFendu = require(Shared.logic.CielFendu)
local QualityController = require(script.Parent.QualitySafe)
local VfxPool = require(script.Parent.VfxPool)

local CielFenduController = {}

-- Après la caméra, pour que la fêlure ne tremble pas quand le joueur court.
local PRIORITY = Enum.RenderPriority.Camera.Value + 5
local RENDER_NAME = "OrrevaneCiel"
local MOVED = 8 -- studs parcourus avant de reprojeter : moins d'un pixel d'écart
local JUMP = 60 -- changement de plan : reprojeté dans l'image
local MIN_SECONDS = 0.4
local GROWTH_SECONDS = 0.05 -- pendant que le ciel se fend
local MAX_SECONDS = 3 -- même immobile : l'heure tourne

type Ribbon = { from: Attachment, to: Attachment, core: Beam, halo: Beam?, at: number }

local started = false
local lines: { CielFendu.Line } = {}
local carrier: Part? = nil
local ribbons: { Ribbon } = {}
local used = 0
local hint: number? = nil
local forced: number? = nil
local lastGrowth = -1
local lastAt = Vector3.zero
local lastTime = -math.huge
local lastLight = -math.huge
local dirty = true
local brightnessCap = 1
local random = Random.new()
local sparks: { [number]: number } = {}
local nextSpark = 0
local connections: { RBXScriptConnection } = {}

local function rgb(c: { number }): Color3
	return Color3.fromRGB(math.round(c[1]), math.round(c[2]), math.round(c[3]))
end

local function tier(): any
	local ok, id = pcall(QualityController.current)
	return Data.tiers[if ok then id else "bas"] or Data.tiers.bas
end

local function growth(): number
	local value = forced
	if value ~= nil then
		return value
	end
	return if Players.LocalPlayer:GetAttribute("CielFendu") == false then 0 else 1
end

local function newBeam(parent: Part, from: Attachment, to: Attachment, name: string): Beam
	local beam = Instance.new("Beam")
	beam.Name = name
	beam.Attachment0, beam.Attachment1 = from, to
	beam.FaceCamera = true
	beam.LightInfluence = 0
	beam.Segments = 1
	beam.CurveSize0, beam.CurveSize1 = 0, 0
	beam.TextureSpeed = 0
	beam.Enabled = false
	beam.Parent = parent
	return beam
end

local function ribbon(index: number, parent: Part): Ribbon
	local found = ribbons[index]
	if found ~= nil then
		return found
	end
	local from, to = Instance.new("Attachment"), Instance.new("Attachment")
	from.Parent, to.Parent = parent, parent
	local created: Ribbon =
		{ from = from, to = to, core = newBeam(parent, from, to, "Trait"), halo = nil, at = 0 }
	ribbons[index] = created
	return created
end

local function haloBeam(target: Ribbon, parent: Part): Beam
	local found = target.halo
	if found ~= nil then
		return found
	end
	local beam = newBeam(parent, target.from, target.to, "Halo")
	beam.TextureMode = Enum.TextureMode.Stretch
	if Data.halo.texture ~= "" then
		beam.Texture = Data.halo.texture
		beam.TextureLength = 1
	else
		beam.Texture = ForestGlowsData.HALO_TEXTURE
		beam.TextureLength = Data.halo.fallbackSlice
		beam:SetTextureOffset(0.5 - Data.halo.fallbackSlice / 2)
	end
	-- Derrière le trait : deux rubans au même endroit se disputeraient l'écran.
	beam.ZOffset = -2
	target.halo = beam
	return beam
end

local function fade(alpha0: number, alpha1: number, opacity: number): NumberSequence
	return NumberSequence.new(1 - alpha0 * opacity, 1 - alpha1 * opacity)
end

-- Reprojette tout le tracé depuis la position de la caméra.
local function project(at: Vector3, open: number, parent: Part)
	local settings = tier()
	local closed = CielFendu.closedOf(Players.LocalPlayer:GetAttribute("CielBranches"))
	local segments, angle = CielFendu.segments(
		lines,
		{ x = at.X, y = at.Y, z = at.Z, growth = open, closed = closed },
		Data,
		Trace.altitude,
		settings,
		hint
	)
	hint = angle
	local light = CielFendu.light(Lighting.ClockTime, math.huge, Data, LightingData.blancMax)
	brightnessCap = light.brightness
	local color, glow =
		ColorSequence.new(rgb(light.color)), ColorSequence.new(rgb(Data.colors.halo))
	local halo: { [number]: boolean } = {}
	for _, index in CielFendu.haloOf(segments, settings.halo) do
		halo[index] = true
	end
	for index, segment in segments do
		local target = ribbon(index, parent)
		target.from.Position = Vector3.new(segment.x0, segment.y0, segment.z0)
		target.to.Position = Vector3.new(segment.x1, segment.y1, segment.z1)
		target.at = segment.at
		local core = target.core
		core.Width0, core.Width1 = segment.width0, segment.width1
		core.Color, core.LightEmission = color, light.emission
		core.Transparency = fade(segment.alpha0, segment.alpha1, light.opacity)
		core.Enabled = true
		if halo[index] then
			local beam = haloBeam(target, parent)
			beam.Width0, beam.Width1 =
				segment.width0 * Data.width.halo, segment.width1 * Data.width.halo
			beam.Color, beam.LightEmission = glow, light.emission
			beam.Transparency =
				fade(segment.alpha0, segment.alpha1, light.opacity * Data.halo.opacity)
			beam.Enabled = true
		elseif target.halo ~= nil then
			(target.halo :: Beam).Enabled = false
		end
	end
	for index = #segments + 1, used do
		ribbons[index].core.Enabled = false
		local beam = ribbons[index].halo
		if beam ~= nil then
			beam.Enabled = false
		end
	end
	used = #segments
end

-- Respiration et éclats : la force seule change.
local function breathe(now: number)
	local settings, calm = tier(), VfxPool.reducedMotion()
	if not calm and settings.sparks > 0 and now >= nextSpark and used > 0 then
		local every = Data.spark.every
		nextSpark = now + random:NextNumber(every[1], every[2])
		local alive = 0
		for index, born in sparks do
			if now - born > Data.spark.life then
				sparks[index] = nil
			else
				alive += 1
			end
		end
		if alive < settings.sparks then
			sparks[random:NextInteger(1, used)] = now
		end
	end
	for index = 1, used do
		local target = ribbons[index]
		local born = sparks[index]
		local force = CielFendu.breath(now, target.at, Data, calm)
			+ (if born ~= nil and not calm then CielFendu.spark(now - born, Data) else 0)
		force = math.min(force, brightnessCap)
		target.core.Brightness = force
		if target.halo ~= nil then
			(target.halo :: Beam).Brightness = force
		end
	end
end

local function step()
	local camera, parent = Workspace.CurrentCamera, carrier
	if camera == nil or parent == nil then
		return
	end
	local at, now = camera.CFrame.Position, os.clock()
	local open = growth()
	if open <= 0 and used == 0 then
		return
	end
	parent.CFrame = CFrame.new(at)
	local moved, waited = (at - lastAt).Magnitude, now - lastTime
	if
		dirty
		or moved > JUMP
		or (open ~= lastGrowth and waited > GROWTH_SECONDS)
		or (moved > MOVED and waited > MIN_SECONDS)
		or waited > MAX_SECONDS
	then
		dirty, lastAt, lastTime, lastGrowth = false, at, now, open
		project(at, open, parent)
	end
	if now - lastLight >= 1 / tier().rate then
		lastLight = now
		breathe(now)
	end
end

-- Ouverture du ciel, 0 (entier) à 1 (fendu jusqu'au bout) ; nil : rend la main à l'attribut du joueur.
function CielFenduController.setGrowth(value: number?)
	forced = if value ~= nil then math.clamp(value, 0, 1) else nil
end

-- Rubans affichés (mesure et essais).
function CielFenduController.count(): number
	return used
end

function CielFenduController.start()
	if started then
		return
	end
	started = true
	lines = CielFendu.compile(Trace, Data)
	local part = Instance.new("Part")
	part.Name = "CielPorteur"
	part.Size = Vector3.new(0.05, 0.05, 0.05)
	part.Transparency = 1
	part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery = true, false, false, false
	part.CastShadow = false
	part.Parent = Workspace
	carrier = part
	local function refresh()
		dirty = true
	end
	local player = Players.LocalPlayer
	table.insert(connections, player:GetAttributeChangedSignal("CielFendu"):Connect(refresh))
	table.insert(connections, player:GetAttributeChangedSignal("CielBranches"):Connect(refresh))
	RunService:BindToRenderStep(RENDER_NAME, PRIORITY, function()
		local ok, message = pcall(step :: any)
		if not ok then
			-- Un ciel sans fêlure vaut mieux qu'une erreur par image.
			warn("[RobloxForge] CielFenduController : " .. tostring(message))
			CielFenduController.stop()
		end
	end)
end

function CielFenduController.stop()
	if not started then
		return
	end
	started = false
	pcall(RunService.UnbindFromRenderStep, RunService, RENDER_NAME)
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
	table.clear(ribbons)
	table.clear(sparks)
	used, dirty, hint = 0, true, nil
	if carrier ~= nil then
		carrier:Destroy()
		carrier = nil
	end
end

return CielFenduController
