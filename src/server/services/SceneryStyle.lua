--!strict
-- Ambiance du monde appliquée par code au démarrage : terrain sobre, eau, ciel, atmosphère, étalonnage.
-- Toutes les valeurs viennent de LightingData (source unique, voir LightingRig).

local MaterialService = game:GetService("MaterialService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local DayNight = require(Shared.logic.DayNight)
local LightingData = require(Shared.data.LightingData)
local LightingRig = require(Shared.logic.LightingRig)
local TerrainStyle = require(Shared.data.TerrainStyle)

local SceneryStyle = {}

-- Lumière, ciel, atmosphère, effets d'écran et nuages à l'heure de base de LightingData. C'est exactement
-- ce que tools/monde_gen/05_lumiere.lua écrit dans Studio : une seule source (LightingData + DayNight).
-- Relançable sans doublon ; le cycle jour/nuit du client (AtmosphereController) prend ensuite le relais.
function SceneryStyle.applyLighting()
	local rig = LightingRig.ensure()
	LightingRig.applyStatic(rig)
	LightingRig.apply(rig, DayNight.lighting(LightingData.BASE_HOUR), {
		tier = { bloomScale = 1, rays = true, dof = false, clouds = true, shadows = true },
	})
end

-- Terrain (couleurs, slots de matériau, eau) puis lumière. `style` (ContinentData.style) n'est plus lu :
-- couleurs, eau et heure viennent de LightingData.
function SceneryStyle.apply(_style: any)
	local terrain = Workspace.Terrain
	LightingRig.applyTerrain(terrain)
	-- Slots de matériau du terrain : le relief est écrit par index de slot (voir TerrainService).
	-- Chaque slot porte la teinte de LightingData et, quand elle existe, la variante stylisée.
	for _, entry in TerrainStyle.slots do
		local material = (Enum.Material :: any)[entry.material]
		local variant = entry.variant
		-- Variante stylisée absente (pas encore téléversée : voir art/materials) : rendu de base teinté, sans
		-- avertissement, c'est un état normal tant que le pilote n'a pas créé les MaterialVariant.
		if variant ~= "" and not MaterialService:FindFirstChild(variant) then
			variant = ""
		end
		terrain:SetMaterialSlot(
			entry.slot,
			material,
			variant,
			LightingRig.materialTint(entry.material)
		)
	end
	-- Herbe animée : la propriété n'est pas toujours modifiable par un script.
	pcall(function()
		(terrain :: any).Decoration = true
	end)
	SceneryStyle.applyLighting()
end

return SceneryStyle
