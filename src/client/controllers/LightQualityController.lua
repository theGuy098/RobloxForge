--!strict
-- Paliers de qualité de la lumière : rayons de soleil, bloom, flou de profondeur léger et nuages suivent
-- le préréglage de QualityController (tres_bas, bas, moyen, haut) et l'attribut « QualiteEffets » du menu.
-- Les changements restent locaux au client.
--
-- Deux modes :
--   - AtmosphereController actif (cycle jour/nuit) : il règle toutes les intensités à chaque mise à jour ;
--     ce contrôleur ne fait que lui fournir le palier (`tier`) et le prévenir d'un changement ;
--   - sinon : il applique lui-même le palier au réglage statique (heure de base de LightingData).

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local DayNight = require(Shared.logic.DayNight)
local LightingData = require(Shared.data.LightingData)
local LightingRig = require(Shared.logic.LightingRig)
local QualityController = require(script.Parent.QualitySafe)

-- Quand le menu ou l'appareil demande « basse » : bloom réduit à ce plafond, ni rayons ni flou.
local BLOOM_SCALE_BASSE = 0.5

local LightQualityController = {}

local started = false
local driven = false
local currentTier: LightingRig.Tier = LightingRig.tierOf(nil)
local presetTier: LightingRig.Tier = LightingRig.tierOf(nil)
local listeners: { (LightingRig.Tier) -> () } = {}
local connections: { RBXScriptConnection } = {}
local unsubscribePreset: (() -> ())? = nil

-- Palier effectif : celui du préréglage, abaissé si l'attribut « QualiteEffets » vaut « basse ».
local function effectiveTier(): LightingRig.Tier
	local player = Players.LocalPlayer
	local low = player ~= nil and player:GetAttribute("QualiteEffets") == "basse"
	if not low then
		return presetTier
	end
	return {
		bloomScale = math.min(presetTier.bloomScale, BLOOM_SCALE_BASSE),
		rays = false,
		dof = false,
		clouds = presetTier.clouds,
		shadows = presetTier.shadows,
	}
end

-- Applique le palier au monde quand AtmosphereController ne le fait pas.
local function applyStatic(tier: LightingRig.Tier)
	local rays = LightingRig.findWorld(Lighting, "SunRaysEffect")
	local bloom = LightingRig.findWorld(Lighting, "BloomEffect")
	local dof = LightingRig.findWorld(Lighting, "DepthOfFieldEffect")
	local base = LightingRig.goals(DayNight.lighting(LightingData.BASE_HOUR), { tier = tier })
	if rays and rays:IsA("SunRaysEffect") then
		rays.Enabled = tier.rays
		rays.Intensity = base.rays.Intensity :: number
	end
	if bloom and bloom:IsA("BloomEffect") then
		bloom.Intensity = base.bloom.Intensity :: number
	end
	if dof and dof:IsA("DepthOfFieldEffect") then
		dof.Enabled = tier.dof
	end
end

local function refresh()
	currentTier = effectiveTier()
	if not driven then
		applyStatic(currentTier)
	end
	for _, listener in listeners do
		listener(currentTier)
	end
end

-- Palier courant (copie non modifiable par l'appelant : les champs sont lus, jamais écrits).
function LightQualityController.tier(): LightingRig.Tier
	return currentTier
end

-- Abonne `listener(tier)` aux changements de palier. Renvoie la fonction qui désabonne.
function LightQualityController.onTierChanged(listener: (LightingRig.Tier) -> ()): () -> ()
	table.insert(listeners, listener)
	return function()
		local index = table.find(listeners, listener)
		if index ~= nil then
			table.remove(listeners, index)
		end
	end
end

-- AtmosphereController (cycle jour/nuit) prend ou rend la main sur les intensités.
function LightQualityController.setDriven(value: boolean)
	driven = value
	if not value and started then
		applyStatic(currentTier)
	end
end

function LightQualityController.start()
	if started then
		return
	end
	started = true
	local player = Players.LocalPlayer
	-- Palier du préréglage : appelé tout de suite si le préréglage est déjà appliqué, puis à chaque changement.
	if type((QualityController :: any).onChanged) == "function" then
		unsubscribePreset = QualityController.onChanged(function(_id: string, preset: any)
			presetTier = LightingRig.tierOf(preset)
			refresh()
		end)
	end
	table.insert(connections, player:GetAttributeChangedSignal("QualiteEffets"):Connect(refresh))
	-- SceneryStyle crée les effets côté serveur au démarrage : les retrouver dès qu'ils arrivent.
	table.insert(
		connections,
		Lighting.ChildAdded:Connect(function(child)
			if
				child:IsA("SunRaysEffect")
				or child:IsA("BloomEffect")
				or child:IsA("DepthOfFieldEffect")
			then
				task.defer(refresh)
			end
		end)
	)
	refresh()
end

-- Arrête les écoutes (tests, rechargement) ; le monde garde le dernier réglage appliqué.
function LightQualityController.stop()
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
	if unsubscribePreset then
		unsubscribePreset()
		unsubscribePreset = nil
	end
	started = false
end

return LightQualityController
