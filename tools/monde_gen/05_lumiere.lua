local function _generer()
	--@file world/05_lumiere.luau
	-- Réglage de lumière du monde dans Studio : Lighting, ciel, Atmosphere, étalonnage, bloom, rayons,
	-- flou de profondeur (éteint), nuages, couleurs du terrain et de l'eau.
	-- Source unique : LightingData + DayNight, appliqués par LightingRig, exactement comme SceneryStyle au
	-- démarrage serveur et AtmosphereController en jeu. Les modules sont lus dans ReplicatedStorage.Shared
	-- et ServerScriptService.Server : synchroniser Rojo avant de lancer ce script.
	-- Relançable sans doublon (les objets existants sont retrouvés, jamais recréés).
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local ServerScriptService = game:GetService("ServerScriptService")
	local Lighting = game:GetService("Lighting")

	local shared = ReplicatedStorage:FindFirstChild("Shared")
	local server = ServerScriptService:FindFirstChild("Server")
	local scenery = server
		and server:FindFirstChild("services")
		and server.services:FindFirstChild("SceneryStyle")
	local data = shared
		and shared:FindFirstChild("data")
		and shared.data:FindFirstChild("LightingData")
	if not (scenery and data) then
		error("05_lumiere : LightingData ou SceneryStyle absent, synchroniser Rojo d'abord")
	end

	-- Terrain, slots de matériau, eau, puis lumière : le même appel que le serveur.
	require(scenery).apply(nil)

	-- Style d'éclairage (LightingStyle, qualité prioritaire, tonemapper) : posé par LightingRig.applyStatic.
	Lighting.GlobalShadows = true
	-- L'heure reste celle de LightingData.BASE_HOUR (appliquée par SceneryStyle).
	return "ok"
end
local _r = _generer()
return _r
