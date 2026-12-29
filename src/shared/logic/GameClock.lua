--!strict
-- Heure du jeu côté serveur (logique pure). Seul le client avance Lighting.ClockTime (AtmosphereController, drapeau
-- ServerConfig.features.dayNightWeather) : sur le serveur, cette propriété reste à sa valeur fixe. Tout code serveur
-- qui a besoin de l'heure (emplois du temps des PNJ, faune de nuit) passe donc par ici : avec le cycle actif, l'heure
-- se déduit de l'heure serveur, exactement comme le fait le client ; sinon c'est l'heure fixe du lieu.
--
-- Attention : c'est l'HEURE DE JEU (DayNight.clockTime), pas l'heure du soleil que le client écrit dans
-- Lighting.ClockTime (DayNight.sunClock : décalée pour caler le soleil sur les phases du jeu).

-- Chargement d'un module voisin, dans Roblox comme dans les tests Lune.
local function load(group: string, name: string): any
	if game ~= nil then
		return (require :: any)((script :: any).Parent.Parent[group][name])
	end
	return (require :: any)("../" .. group .. "/" .. name)
end

local DayNight = load("logic", "DayNight")
local ServerConfig = load("data", "ServerConfig")

local GameClock = {}

-- Réglage du cycle d'un profil de démarrage, comme le pose init.client.lua sur le client. Sans durée propre au
-- profil : nil, donc DayNight.DEFAULT_CONFIG.
local function cycleOf(profile: any): any
	if profile.cycleSeconds == nil then
		return nil
	end
	local config = table.clone(DayNight.DEFAULT_CONFIG)
	config.cycleSeconds = profile.cycleSeconds
	config.daySeconds, config.dayFrom, config.dayTo =
		profile.daySeconds, profile.dayFrom, profile.dayTo
	return config
end

-- Heure de jeu dans [0, 24[. `cycleActive` : ServerConfig.features.dayNightWeather ; `serverNow` :
-- Workspace:GetServerTimeNow() ; `lightingClock` : Lighting.ClockTime, utilisée seulement sans cycle. Une valeur
-- non finie (NaN, infini) retombe sur minuit plutôt que de propager l'erreur. `profile` : par défaut le profil de
-- démarrage en cours, pour que le serveur et le client lisent la même heure.
function GameClock.hour(
	cycleActive: boolean,
	serverNow: number,
	lightingClock: number,
	profile: any?
): number
	local hour
	if cycleActive then
		hour = DayNight.clockTime(
			serverNow,
			cycleOf(profile or ServerConfig.profiles[ServerConfig.profile])
		)
	else
		hour = lightingClock
	end
	if hour ~= hour or hour == math.huge or hour == -math.huge then
		return 0
	end
	return hour % 24
end

return GameClock
