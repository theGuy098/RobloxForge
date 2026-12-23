--!strict
-- Météo par région (logique pure, sans API Roblox).
-- Le temps est découpé en tranches de 10 minutes de jeu. Chaque tranche tire son état avec une graine
-- stable (région, tranche, graine du serveur) : la même heure donne le même temps, et les tests Lune
-- reproduisent exactement ce que voit le joueur. Chaque changement de tranche est un fondu de 60 s.

local WeatherData = (require :: any)(
	if game ~= nil
		then game:GetService("ReplicatedStorage")
			:WaitForChild("Shared")
			:WaitForChild("data")
			:WaitForChild("WeatherData")
		else "../data/WeatherData"
)
local Seeded = (require :: any)(
	if game ~= nil
		then game:GetService("ReplicatedStorage")
			:WaitForChild("Shared")
			:WaitForChild("logic")
			:WaitForChild("Seeded")
		else "./Seeded"
)

export type Weather = {
	state: string,
	-- Intensité dans [0, 1] ; 0 pour le ciel clair et pendant le milieu d'un fondu.
	intensity: number,
}

export type Effects = {
	visibility: number,
	moveSpeed: number,
	particle: string?,
}

local Weather = {}

local SLOT = WeatherData.SLOT_SECONDS
local TRANSITION = WeatherData.TRANSITION_SECONDS

local function isFinite(n: number): boolean
	return n == n and n ~= math.huge and n ~= -math.huge
end

local function clamp(n: number, low: number, high: number): number
	return math.max(low, math.min(high, n))
end

-- Nombre dans [0, 1[ propre à (région, tranche, usage). Le texte de graine évite toute collision entre tirages.
local function draw(seed: string, regionId: string, slot: number, usage: string): number
	return Seeded.new(`{seed}|{regionId}|{slot}|{usage}`)()
end

local function isExtreme(state: string): boolean
	local def = WeatherData.states[state]
	return def ~= nil and def.extreme
end

-- Tirage brut pondéré par les poids de la région, sans aucune contrainte de suite.
local function rawState(regionId: string, seed: string, slot: number): string?
	local list = WeatherData.weights[regionId]
	if list == nil then
		return nil
	end
	local total = 0
	for _, entry in list do
		total += entry[2]
	end
	local pick = draw(seed, regionId, slot, "etat") * total
	local accumulated = 0
	for _, entry in list do
		accumulated += entry[2]
		if pick < accumulated then
			return entry[1]
		end
	end
	return list[#list][1]
end

-- Même tirage pondéré, mais en écartant les états extrêmes (remplacement d'un extrême en double).
local function nonExtremeState(regionId: string, seed: string, slot: number): string
	local list = WeatherData.weights[regionId]
	local total = 0
	for _, entry in list do
		if not isExtreme(entry[1]) then
			total += entry[2]
		end
	end
	if total <= 0 then
		return "clair"
	end
	local pick = draw(seed, regionId, slot, "remplacement") * total
	local accumulated = 0
	for _, entry in list do
		if not isExtreme(entry[1]) then
			accumulated += entry[2]
			if pick < accumulated then
				return entry[1]
			end
		end
	end
	return "clair"
end

-- État définitif d'une tranche. Règle : un état extrême ne peut pas suivre un autre état extrême.
-- Seules les deux tranches voisines sont lues, donc le calcul ne remonte jamais plus loin :
-- si la tranche précédente est extrême, la courante est remplacée seulement quand elle l'est aussi.
local function finalState(regionId: string, seed: string, slot: number): string
	local current = rawState(regionId, seed, slot) or "clair"
	if isExtreme(current) and isExtreme(rawState(regionId, seed, slot - 1) or "clair") then
		return nonExtremeState(regionId, seed, slot)
	end
	return current
end

-- Intensité d'un épisode : entre MIN_INTENSITY et 1, tirée par tranche ; le ciel clair n'a pas d'intensité.
local function intensityOf(regionId: string, seed: string, slot: number, state: string): number
	if state == "clair" then
		return 0
	end
	local low = WeatherData.MIN_INTENSITY
	return low + (1 - low) * draw(seed, regionId, slot, "intensite")
end

-- Météo d'une région à une heure serveur donnée. `seed` identifie le serveur : deux serveurs peuvent
-- avoir un temps différent, mais tous les joueurs d'un même serveur voient le même temps.
-- Région inconnue : ciel clair, sans erreur, pour que l'interface reste affichable.
function Weather.at(regionId: string, serverTimeSeconds: number, seed: string): Weather
	if WeatherData.weights[regionId] == nil then
		return { state = "clair", intensity = 0 }
	end
	local time = if isFinite(serverTimeSeconds) then math.max(0, serverTimeSeconds) else 0
	local slot = math.floor(time / SLOT)
	local elapsed = time - slot * SLOT

	local currentState = finalState(regionId, seed, slot)
	local currentIntensity = intensityOf(regionId, seed, slot, currentState)
	if elapsed >= TRANSITION then
		return { state = currentState, intensity = currentIntensity }
	end

	-- Fondu : on part de la tranche précédente et on arrive à la courante, sans saut à la frontière.
	local previousState = finalState(regionId, seed, slot - 1)
	local previousIntensity = intensityOf(regionId, seed, slot - 1, previousState)
	local k = elapsed / TRANSITION
	if previousState == currentState then
		return {
			state = currentState,
			intensity = previousIntensity + (currentIntensity - previousIntensity) * k,
		}
	end
	-- États différents : l'ancien s'éteint jusqu'à 0 à mi-fondu, puis le nouveau monte.
	if k < 0.5 then
		return { state = previousState, intensity = previousIntensity * (1 - 2 * k) }
	end
	return { state = currentState, intensity = currentIntensity * (2 * k - 1) }
end

-- Effets sur le jeu à une intensité donnée : interpolation depuis le ciel clair (aucun effet).
-- Les particules n'apparaissent qu'à partir d'une intensité de 0,25 pour ne pas scintiller au début d'un fondu.
function Weather.effects(state: string, intensity: number): Effects
	local def = WeatherData.states[state] or WeatherData.states.clair
	local k = clamp(if isFinite(intensity) then intensity else 0, 0, 1)
	return {
		visibility = 1 - (1 - def.visibility) * k,
		moveSpeed = 1 - (1 - def.moveSpeed) * k,
		particle = if k >= 0.25 then def.particle else nil,
	}
end

-- Cadence d'émission (particules par seconde) d'un type de météo à une intensité, bornée pour que les
-- particules vivantes ne dépassent pas WeatherData.PARTICLE_SHARE du plafond `cap` (VfxPool.particleCap).
-- Particules vivantes = cadence x durée de vie moyenne. Type inconnu ou plafond nul : 0.
function Weather.particleRate(kind: string, intensity: number, cap: number): number
	local def = WeatherData.particles[kind]
	if def == nil or not isFinite(cap) or cap <= 0 then
		return 0
	end
	local k = clamp(if isFinite(intensity) then intensity else 0, 0, 1)
	local rate = def.rate * k
	local meanLife = (def.lifeMin + def.lifeMax) / 2
	local limit = math.floor(cap * WeatherData.PARTICLE_SHARE)
	return math.min(rate, limit / meanLife)
end

-- Particules vivantes attendues pour une cadence donnée (estimation : cadence x durée de vie moyenne).
function Weather.liveParticles(kind: string, rate: number): number
	local def = WeatherData.particles[kind]
	if def == nil then
		return 0
	end
	return rate * (def.lifeMin + def.lifeMax) / 2
end

-- Liste des régions connues : utile aux tests et aux outils, dans l'ordre des données.
function Weather.regions(): { string }
	local list = {}
	for regionId in WeatherData.weights do
		table.insert(list, regionId)
	end
	table.sort(list)
	return list
end

return Weather
