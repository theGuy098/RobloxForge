--!strict
-- Ambiance des grottes du plateau (logique pure, sans API Roblox, déterministe). Calcule les poids et
-- les facteurs à appliquer : CaveAmbienceController les applique côté client.
--
-- Composition avec la météo et le jour/nuit : rien n'est écrit ici en valeur absolue sur l'ambiance.
-- Le module renvoie des FACTEURS multiplicatifs (ambiance, brouillard) que AtmosphereController peut
-- multiplier à ses propres valeurs, et des réglages propres à la ColorCorrection de la grotte, qui se
-- superpose à l'image déjà éclairée.
--
-- Repère : x et z horizontaux, y vertical, comme CavePlan. La profondeur se mesure depuis le bord du
-- dessus (PlateauData.topRadius) vers le centre : 0 à la bouche, environ 7000 au centre de la chambre.

local PlateauData = (require :: any)(
	if game ~= nil
		then game:GetService("ReplicatedStorage")
			:WaitForChild("Shared")
			:WaitForChild("data")
			:WaitForChild("PlateauData")
		else "../data/PlateauData"
)
local CaveAmbienceData = (require :: any)(
	if game ~= nil
		then game:GetService("ReplicatedStorage")
			:WaitForChild("Shared")
			:WaitForChild("data")
			:WaitForChild("CaveAmbienceData")
		else "../data/CaveAmbienceData"
)
local Seeded = (require :: any)(
	if game ~= nil
		then game:GetService("ReplicatedStorage")
			:WaitForChild("Shared")
			:WaitForChild("logic")
			:WaitForChild("Seeded")
		else "./Seeded"
)

export type Vec = { x: number, y: number, z: number }

-- Réglages résolus pour une position. `weight` = 0 hors grotte, 1 en plein cœur.
export type Params = {
	weight: number,
	kind: string,
	ambientFactor: number, -- à multiplier par l'ambiance d'AtmosphereController
	fogFactor: number, -- à multiplier par la distance de brouillard
	brightness: number, -- ColorCorrection de la grotte (0 hors grotte)
	contrast: number,
	saturation: number,
	tint: { number }, -- RGB 0..1, blanc hors grotte
	crystalScale: number, -- à multiplier par la luminosité des cristaux
	echoes: { string },
}

local CaveAmbience = {}

local function clamp01(v: number): number
	return math.clamp(v, 0, 1)
end

-- Courbe en S : pente nulle aux deux bouts, pour une transition sans à-coup.
local function smooth(t: number): number
	local c = clamp01(t)
	return c * c * (3 - 2 * c)
end

local function lerp(a: number, b: number, w: number): number
	return a + (b - a) * w
end

local function neutral(kind: string): Params
	return {
		weight = 0,
		kind = kind,
		ambientFactor = 1,
		fogFactor = 1,
		brightness = 0,
		contrast = 0,
		saturation = 0,
		tint = { 1, 1, 1 },
		crystalScale = 1,
		echoes = {},
	}
end

-- Profondeur dans la roche : distance du point au bord du dessus, vers l'intérieur. 0 sur le bord
-- et au-delà (sur le plateau ou dehors), jusqu'à topRadius au centre.
function CaveAmbience.depth(position: Vec): number
	local r = math.sqrt(position.x * position.x + position.z * position.z)
	return math.max(0, PlateauData.topRadius - r)
end

-- Type de salle : « chambre » près du centre de la chambre du boss, sinon « couloir ».
-- La marge de 30 studs couvre la chambre et sa voûte, sans empiéter sur les tunnels qui y arrivent.
function CaveAmbience.roomKind(position: Vec): string
	local chamber = PlateauData.caves.chamber
	local dx, dz = position.x - chamber.x, position.z - chamber.z
	if math.sqrt(dx * dx + dz * dz) <= chamber.radius + 30 then
		return "chambre"
	end
	return "couloir"
end

-- Vrai si la position est dans un vide creusé. `plan` est le module CavePlan (ou tout objet exposant
-- contains(x, y, z)) : la logique des grottes reste dans CavePlan, celle-ci ne fait que la lire.
function CaveAmbience.isInside(position: Vec, plan: any): boolean
	return plan.contains(position.x, position.y, position.z) == true
end

-- Poids de l'entrée : 0 à la bouche, 1 à TRANSITION_STUDS studs (horizontaux) de la plus proche.
-- Sans entrée connue, le poids vaut 1 : aucune transition n'est attendue.
function CaveAmbience.entranceWeight(position: Vec, caveEntrances: { any }): number
	local best = math.huge
	for _, entrance in caveEntrances do
		local dx, dz = position.x - entrance.x, position.z - entrance.z
		best = math.min(best, math.sqrt(dx * dx + dz * dz))
	end
	if best == math.huge then
		return 1
	end
	return smooth(best / CaveAmbienceData.TRANSITION_STUDS)
end

-- Bande de profondeur qui s'applique à `depth` : la dernière dont le seuil est atteint.
function CaveAmbience.bandFor(depth: number): any
	local chosen = CaveAmbienceData.bands[1]
	for _, band in CaveAmbienceData.bands do
		if depth >= band.from then
			chosen = band
		end
	end
	return chosen
end

-- Réglages à appliquer. `depth` = nil signifie « hors grotte » (voir CaveAmbience.depth) : le poids
-- vaut alors zéro et tous les facteurs sont neutres. Sinon, le poids monte doucement près de
-- l'entrée (TRANSITION_STUDS), ce qui évite un saut d'éclairage en franchissant la bouche.
function CaveAmbience.blend(
	depth: number?,
	kind: string,
	playerPosition: Vec,
	caveEntrances: { any }
): Params
	if depth == nil then
		return neutral(kind)
	end
	local data = CaveAmbienceData.kinds[kind] or CaveAmbienceData.kinds.couloir
	local band = CaveAmbience.bandFor(depth)
	local w = CaveAmbience.entranceWeight(playerPosition, caveEntrances)
	local tint = {
		lerp(1, data.tint[1], w),
		lerp(1, data.tint[2], w),
		lerp(1, data.tint[3], w),
	}
	return {
		weight = w,
		kind = kind,
		ambientFactor = lerp(1, data.ambient * band.ambient, w),
		fogFactor = lerp(1, data.fog * band.fog, w),
		brightness = data.brightness * w,
		contrast = data.contrast * w,
		saturation = data.saturation * w,
		tint = tint,
		crystalScale = lerp(1, data.crystal * band.crystal, w),
		echoes = if w > 0 then data.echoes else {},
	}
end

-- Facteur de luminosité d'un cristal à l'instant `time` (secondes). Pulsation sinusoïdale dont la
-- phase dépend de la position : chaque cristal bat à son rythme, sans aléa d'exécution.
-- Renvoie une valeur entre 1 - PULSE_AMPLITUDE et 1 + PULSE_AMPLITUDE.
function CaveAmbience.crystalPulse(time: number, position: Vec): number
	local seedPhase = (position.x * 0.6180339 + position.z * 0.4142136) % 1
	local phase = seedPhase * 2 * math.pi
	local wave = math.sin(2 * math.pi * CaveAmbienceData.PULSE_HZ * time + phase)
	return 1 + CaveAmbienceData.PULSE_AMPLITUDE * wave
end

-- Écho numéro `index` pour un type de salle : délai (secondes) et identifiant logique du son.
-- Déterministe : même index et même type, même écho, sur tous les clients.
function CaveAmbience.echoAt(index: number, kind: string): (number, string)
	local data = CaveAmbienceData.kinds[kind] or CaveAmbienceData.kinds.couloir
	local rng = Seeded.new(`cave:echo:{kind}:{index}`)
	local span = CaveAmbienceData.ECHO_MAX_SECONDS - CaveAmbienceData.ECHO_MIN_SECONDS
	local delay = CaveAmbienceData.ECHO_MIN_SECONDS + span * rng()
	local sound = data.echoes[math.floor(rng() * #data.echoes) + 1]
	return delay, sound
end

return CaveAmbience
