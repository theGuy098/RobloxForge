--!strict
-- Ambiance des grottes côté client : détecte l'entrée dans une grotte (CavePlan), puis applique la
-- teinte et le scintillement des cristaux. Le calcul vit dans src/shared/logic/CaveAmbience ; ce
-- contrôleur n'écrit que pendant qu'on est dans la grotte (ou qu'on en sort), et restaure ensuite.
--
-- Cohabitation avec la météo et le jour/nuit (AtmosphereController) :
--   - nous n'écrivons jamais Lighting.Ambient, Atmosphere ni le brouillard ;
--   - nous posons une ColorCorrectionEffect à nous (« AmbianceGrotte ») qui se superpose à l'image ;
--   - nous publions deux facteurs sur Lighting (attributs « GrotteFacteurAmbiance » et
--     « GrotteFacteurBrouillard ») qu'AtmosphereController peut multiplier à ses valeurs ; absents,
--     ils valent 1 et ne changent rien.
--   - à la sortie, l'effet est désactivé et les attributs sont retirés.

local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local PlateauData = require(Shared.data.PlateauData)
local CaveAmbience = require(Shared.logic.CaveAmbience)
local CavePlan = require(Shared.logic.CavePlan)
local QualityController = require(script.Parent.QualityController)
local SfxController = require(script.Parent.SfxController)

local CaveAmbienceController = {}

-- Mise à jour à 5 Hz : assez pour un fondu de 25 studs, sans coût sensible sur mobile.
local TICK_SECONDS = 0.2
-- Recherche des cristaux proches : une fois toutes les deux secondes, pas à chaque tick.
local RESCAN_SECONDS = 2
local PULSE_RADIUS = 80 -- seuls les cristaux à portée du joueur scintillent
local CRYSTAL_NAME = "CristalGrotte" -- nom posé par CaveService
local EFFECT_NAME = "AmbianceGrotte"
local FACTOR_AMBIANCE = "GrotteFacteurAmbiance"
local FACTOR_BROUILLARD = "GrotteFacteurBrouillard"

local enabled = true
local effect: ColorCorrectionEffect? = nil
local lastWeight = 0
local elapsed = TICK_SECONDS
local sinceScan = RESCAN_SECONDS
local crystals: { PointLight } = {}
-- Luminosité de départ de chaque cristal, relevée une fois : la pulsation s'y applique en facteur.
local baseBrightness: { [PointLight]: number } = {}
local echoIndex = 0
local nextEchoAt = 0

-- Position Roblox convertie en table simple, pour la logique pure.
local function vec(position: Vector3): { x: number, y: number, z: number }
	return { x = position.X, y = position.Y, z = position.Z }
end

local function ensureEffect(): ColorCorrectionEffect
	if effect == nil or effect.Parent == nil then
		local created = Instance.new("ColorCorrectionEffect")
		created.Name = EFFECT_NAME
		created.Enabled = false
		created.Parent = Lighting
		effect = created
	end
	return effect :: ColorCorrectionEffect
end

local function rescanCrystals()
	crystals = {}
	local caves = Workspace:FindFirstChild("Caves")
	if caves == nil then
		return
	end
	for _, descendant in caves:GetDescendants() do
		if
			descendant:IsA("PointLight")
			and descendant.Parent
			and descendant.Parent.Name == CRYSTAL_NAME
		then
			table.insert(crystals, descendant)
			if baseBrightness[descendant] == nil then
				baseBrightness[descendant] = descendant.Brightness
			end
		end
	end
end

-- Remet chaque cristal à sa luminosité de départ.
local function resetCrystals()
	for _, light in crystals do
		local base = baseBrightness[light]
		if base ~= nil and light.Parent ~= nil then
			light.Brightness = base
		end
	end
end

local function applyCrystals(position: Vector3, scale: number, now: number)
	local pulseOn = QualityController.current() ~= "tres_bas"
	for _, light in crystals do
		local part = light.Parent
		local base = baseBrightness[light]
		if part and part:IsA("BasePart") and base ~= nil then
			if (part.Position - position).Magnitude <= PULSE_RADIUS then
				local pulse = if pulseOn
					then CaveAmbience.crystalPulse(now, vec(part.Position))
					else 1
				light.Brightness = base * scale * pulse
			else
				-- Hors de portée : pas de calcul, mais on ne laisse pas une valeur périmée.
				light.Brightness = base
			end
		end
	end
end

-- Remet la grotte à zéro : effet désactivé, facteurs retirés, cristaux de nouveau normaux.
local function restore()
	if effect then
		effect.Enabled = false
	end
	Lighting:SetAttribute(FACTOR_AMBIANCE, nil)
	Lighting:SetAttribute(FACTOR_BROUILLARD, nil)
	resetCrystals()
end

local function tick(now: number)
	local character = Players.LocalPlayer and Players.LocalPlayer.Character
	if not enabled or character == nil then
		if lastWeight > 0 then
			restore()
			lastWeight = 0
		end
		return
	end
	local position = character:GetPivot().Position
	local v = vec(position)
	local inside = CaveAmbience.isInside(v, CavePlan)
	local depth = if inside then CaveAmbience.depth(v) else nil
	local kind = CaveAmbience.roomKind(v)
	local params = CaveAmbience.blend(depth, kind, v, PlateauData.caves.entrances)

	if params.weight <= 0 then
		if lastWeight > 0 then
			restore()
		end
		lastWeight = 0
		return
	end

	-- Hors d'une entrée ou d'une grotte, on n'écrit rien ; ici on est dans la transition ou au cœur.
	local fx = ensureEffect()
	fx.Enabled = true
	fx.Brightness = params.brightness
	fx.Contrast = params.contrast
	fx.Saturation = params.saturation
	fx.TintColor = Color3.new(params.tint[1], params.tint[2], params.tint[3])
	Lighting:SetAttribute(FACTOR_AMBIANCE, params.ambientFactor)
	Lighting:SetAttribute(FACTOR_BROUILLARD, params.fogFactor)

	sinceScan += TICK_SECONDS
	if sinceScan >= RESCAN_SECONDS then
		sinceScan = 0
		rescanCrystals()
	end
	applyCrystals(position, params.crystalScale, now)

	-- Échos : seulement au cœur de la grotte, et hors qualité « très bas » (téléphones modestes).
	if params.weight >= 0.5 and QualityController.current() ~= "tres_bas" and now >= nextEchoAt then
		local delay, sound = CaveAmbience.echoAt(echoIndex, kind)
		SfxController.custom(sound, position, true, 0.5)
		echoIndex += 1
		nextEchoAt = now + delay
	end

	lastWeight = params.weight
end

-- Active ou coupe l'ambiance grotte. Coupée, elle se restaure tout de suite.
function CaveAmbienceController.setEnabled(on: boolean)
	enabled = on
	if not on and lastWeight > 0 then
		restore()
		lastWeight = 0
	end
end

function CaveAmbienceController.start()
	RunService.Heartbeat:Connect(function(dt: number)
		elapsed += dt
		if elapsed < TICK_SECONDS then
			return
		end
		elapsed = 0
		if not pcall(tick, os.clock()) then
			warn("[Grottes] ambiance impossible ce tick")
		end
	end)
end

return CaveAmbienceController
