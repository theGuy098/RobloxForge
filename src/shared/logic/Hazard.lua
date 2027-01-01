--!strict
-- Règle des régions (logique pure) : une jauge par joueur, mise à jour à partir de ce qui l'entoure. Elle
-- ralentit et essouffle, prévient toujours avant de gêner, et ne fait jamais de dégât.

local HazardData = (require :: any)(
	if game ~= nil then script.Parent.Parent.data.HazardData else "../data/HazardData"
)
local Tides = (require :: any)(if game ~= nil then script.Parent.Tides else "./Tides")
local Wind = (require :: any)(if game ~= nil then script.Parent.Wind else "./Wind")
local Seeded = (require :: any)(if game ~= nil then script.Parent.Seeded else "./Seeded")

export type Context = {
	-- Heure partagée (secondes depuis 1970).
	now: number,
	isNight: boolean?,
	weather: string?,
	altitude: number?,
	-- Déplacement horizontal actuel (vent).
	moveX: number?,
	moveZ: number?,
	shelter: boolean?,
	nearFire: boolean?,
	othersAtFire: number?,
	onPath: boolean?,
	onPontoon: boolean?,
	inTidalZone: boolean?,
	aloft: boolean?,
	nearLava: boolean?,
	inFracture: boolean?,
}

export type State = { gauge: number, stage: string }

export type Result = {
	state: State,
	-- "calme", "alerte" (prévenu, légère gêne) ou "epuise" (jauge pleine).
	stage: string,
	kind: string?,
	ratio: number,
	-- Secondes avant la jauge pleine au rythme actuel (nil si elle ne monte pas).
	secondsToFull: number?,
	moveSpeed: number,
	staminaRegen: number,
	-- Clé de texte à montrer une fois, quand le joueur passe un seuil.
	message: string?,
	flags: { [string]: boolean },
}

local Hazard = {}

local MAX = HazardData.GAUGE_MAX

local function number(value: any, fallback: number): number
	if type(value) ~= "number" or value ~= value or math.abs(value) == math.huge then
		return fallback
	end
	return value
end

-- Ensemble { [id] = true } à partir d'une liste ou d'un ensemble ; les entrées abîmées sont ignorées.
local function owned(items: any): { [string]: boolean }
	local set: { [string]: boolean } = {}
	if type(items) ~= "table" then
		return set
	end
	for key, value in items do
		if type(value) == "string" then
			set[value] = true
		elseif value == true and type(key) == "string" then
			set[key] = true
		end
	end
	return set
end

-- Réduction cumulée (0 à MAX_REDUCTION) : chaque objet retire sa part de ce qui reste.
function Hazard.reduction(regionId: string?, items: any): number
	local rule = if regionId ~= nil then HazardData.rules[regionId] else nil
	if rule == nil then
		return 0
	end
	local have = owned(items)
	local left = 1
	for _, entry in rule.items do
		if have[entry.id] then
			left *= 1 - entry.reduction
		end
	end
	return math.min(1 - left, HazardData.MAX_REDUCTION)
end

-- Intensité de la condition (0 = rien ne remplit la jauge), avant les objets.
local function intensity(kind: string, ctx: Context): number
	local now = number(ctx.now, 0)
	local night = ctx.isNight == true
	if kind == "brume" then
		if ctx.onPath == true then
			return 0
		end
		return (if night then 1.4 else 1) * (if ctx.weather == "brouillard" then 1.2 else 1)
	elseif kind == "marees" then
		return if ctx.inTidalZone == true and Tides.isCovering(now) then 1.2 else 0
	elseif kind == "vase" then
		-- Les vapeurs : fortes la nuit, faibles le jour, absentes sur les pontons.
		if ctx.onPontoon == true then
			return 0
		end
		return if night then 1.3 else 0.6
	elseif kind == "vent" then
		local angle, force = Wind.at(now)
		local face = -Wind.alignment(angle, number(ctx.moveX, 0), number(ctx.moveZ, 0))
		return if face > 0.3 then face * force * 1.3 else 0
	elseif kind == "chaleur" then
		local base = if night then 0.8 else 1
		return base * (if Wind.storm(now) then 1.5 else 1)
	elseif kind == "froid" then
		local _, force = Wind.at(now)
		local high = if number(ctx.altitude, 0) > 400 then 1.3 else 1
		return high * (if force > 0.75 then 1.15 else 1) * (if night then 1.1 else 1)
	elseif kind == "hauteur" then
		if ctx.weather ~= "pluie" and ctx.weather ~= "orage" then
			return 0
		end
		return if ctx.aloft == true then 1.3 else 1
	elseif kind == "air_brulant" then
		return if ctx.nearLava == true then 1.4 else 0.6
	elseif kind == "fractures" then
		return if ctx.inFracture == true then 1.5 else 0
	end
	return 0
end

-- Vitesse de remplissage (points par seconde), objets compris. 0 à l'abri.
function Hazard.fillRate(regionId: string?, ctx: Context, items: any): number
	local rule = if regionId ~= nil then HazardData.rules[regionId] else nil
	if rule == nil or ctx.shelter == true or ctx.nearFire == true and rule.kind == "froid" then
		return 0
	end
	local raw = math.min(HazardData.BASE_FILL * intensity(rule.kind, ctx), HazardData.MAX_FILL)
	return raw * (1 - Hazard.reduction(regionId, items))
end

local function drainRate(regionId: string?, ctx: Context): number
	local rule = if regionId ~= nil then HazardData.rules[regionId] else nil
	if rule ~= nil and rule.kind == "froid" and ctx.nearFire == true then
		return if number(ctx.othersAtFire, 0) >= 1
			then HazardData.SHARED_FIRE_DRAIN
			else HazardData.SHELTER_DRAIN
	end
	return if ctx.shelter == true then HazardData.SHELTER_DRAIN else HazardData.IDLE_DRAIN
end

-- Centre de la poche de fracture de la case qui contient (x, z), ou nil.
function Hazard.fractureOfCell(cellX: number, cellZ: number): (number?, number?)
	local config = HazardData.fracture
	local random = Seeded.new(`fracture|{cellX}|{cellZ}`)
	if random() >= config.chance then
		return nil, nil
	end
	local room = config.cell - 2 * config.radius
	local x = cellX * config.cell + config.radius + random() * room
	local z = cellZ * config.cell + config.radius + random() * room
	return x, z
end

function Hazard.inFracture(x: number, z: number): boolean
	local size = HazardData.fracture.cell
	local px, pz = number(x, 0), number(z, 0)
	local cx, cz = Hazard.fractureOfCell(math.floor(px / size), math.floor(pz / size))
	if cx == nil or cz == nil then
		return false
	end
	return (px - cx) ^ 2 + (pz - cz) ^ 2 <= HazardData.fracture.radius ^ 2
end

-- Ce que le serveur a relevé autour du joueur.
export type Probe = {
	x: number,
	z: number,
	-- Hauteur des pieds au-dessus de la mer.
	height: number,
	ground: string?, -- nom de la matière sous les pieds
	onRoad: boolean?,
	covered: boolean?, -- quelque chose au-dessus de la tête
	inWater: boolean?,
	fire: boolean?,
	lava: boolean?,
	othersAtFire: number?,
	aloft: boolean?, -- en l'air ou en train de grimper
}

-- Traduit un relevé en drapeaux de contexte : chaque région a ainsi une parade qui marche dans le monde.
-- brume : un chemin ; marées : monter ; vase : ponton ou chaussée ; vent : un toit (ou tourner le dos) ;
-- chaleur : l'ombre ou l'eau ; froid : un feu ou un toit ; hauteur : à couvert ; air brûlant : sous la
-- pierre, loin de la lave ; fractures : sortir de la poche.
function Hazard.zoneFlags(regionId: string?, probe: Probe): { [string]: any }
	local rule = if regionId ~= nil then HazardData.rules[regionId] else nil
	if rule == nil then
		return {}
	end
	local config = HazardData.probe
	local ground = probe.ground or ""
	local onPontoon = config.pontoonMaterials[ground] == true or probe.onRoad == true
	local flags: { [string]: any } = {
		onPath = probe.onRoad == true or config.pathMaterials[ground] == true,
		onPontoon = onPontoon,
		inTidalZone = number(probe.height, 0) < config.tidalHeight,
		nearFire = probe.fire == true,
		othersAtFire = number(probe.othersAtFire, 0),
		nearLava = probe.lava == true or config.lavaMaterials[ground] == true,
		aloft = probe.aloft == true,
		inFracture = rule.kind == "fractures" and Hazard.inFracture(probe.x, probe.z),
	}
	if rule.kind == "vent" or rule.kind == "froid" or rule.kind == "hauteur" then
		if probe.covered == true then
			flags.shelter = true
		end
	elseif rule.kind == "chaleur" then
		if probe.covered == true or probe.inWater == true then
			flags.shelter = true
		end
	elseif rule.kind == "air_brulant" then
		if probe.covered == true and flags.nearLava ~= true then
			flags.shelter = true
		end
	end
	return flags
end

-- Places à l'écran (repère de l'interface, sous la barre Roblox) : la jauge tient entre le nom de zone et le
-- joystick, la phrase d'alerte dans la bande des bandeaux (voir HudLayout). Vérifiées à 640 x 360.
Hazard.layout = {
	gauge = { x = 12, y = 143, w = 178, h = 18 },
	message = { x = 199, y = 8, w = 200, h = 62 },
}

function Hazard.newState(): State
	return { gauge = 0, stage = "calme" }
end

local function stageOf(gauge: number): string
	if gauge >= MAX then
		return "epuise"
	elseif gauge >= HazardData.WARN_AT then
		return "alerte"
	end
	return "calme"
end

-- Avance la jauge de `dt` secondes. Ne modifie pas `state` : le nouvel état est dans le résultat.
function Hazard.step(state: State?, regionId: string?, ctx: Context, items: any, dt: number): Result
	local rule = if regionId ~= nil then HazardData.rules[regionId] else nil
	local gauge = math.clamp(number(state and state.gauge, 0), 0, MAX)
	local before = if state ~= nil then state.stage else "calme"
	local seconds = math.clamp(number(dt, 0), 0, HazardData.MAX_STEP_SECONDS)
	local rate = Hazard.fillRate(regionId, ctx, items)
	if rate > 0 then
		gauge = math.min(MAX, gauge + rate * seconds)
	else
		gauge = math.max(0, gauge - drainRate(regionId, ctx) * seconds)
	end
	local stage = stageOf(gauge)
	local message: string? = nil
	if rule ~= nil and stage ~= before then
		if stage == "epuise" then
			message = `monde_{rule.kind}_plein`
		elseif stage == "alerte" and before == "calme" then
			message = `monde_{rule.kind}_alerte`
		end
	end

	-- Gêne progressive de l'alerte (moitié de jauge) au plein.
	local weight = math.clamp((gauge - HazardData.WARN_AT) / (MAX - HazardData.WARN_AT), 0, 1)
	local moveSpeed, staminaRegen = 1, 1
	local flags: { [string]: boolean } = {}
	if rule ~= nil then
		moveSpeed = 1 + (rule.fullMoveSpeed - 1) * weight
		staminaRegen = 1 + (rule.fullStaminaRegen - 1) * weight
		if rule.kind == "brume" then
			flags.compassLost = ctx.onPath ~= true and ctx.shelter ~= true
		elseif rule.kind == "vase" then
			if ctx.onPontoon ~= true and ctx.shelter ~= true then
				local mud = HazardData.MUD_SPEED
				for id in owned(items) do
					mud += HazardData.MUD_ITEM_RELIEF[id] or 0
				end
				moveSpeed *= math.min(1, mud)
			end
			flags.blurred = ctx.isNight == true and stage ~= "calme"
		elseif rule.kind == "vent" then
			local angle = Wind.at(number(ctx.now, 0))
			if ctx.shelter ~= true then
				moveSpeed *= Wind.speedFactor(angle, number(ctx.moveX, 0), number(ctx.moveZ, 0))
			end
		elseif rule.kind == "chaleur" then
			flags.blinded = Wind.storm(number(ctx.now, 0)) and ctx.shelter ~= true
			flags.buriedPlacesShown = Wind.storm(number(ctx.now, 0))
		elseif rule.kind == "marees" then
			flags.passagesOpen = Tides.isOpen(number(ctx.now, 0))
			flags.tideBell = Tides.bellRings(number(ctx.now, 0))
		elseif rule.kind == "hauteur" then
			local wet = ctx.weather == "pluie" or ctx.weather == "orage"
			flags.slippery = wet
			flags.waterfallsOpen = wet
		elseif rule.kind == "fractures" then
			flags.weightless = ctx.inFracture == true
		end
	end

	return {
		state = { gauge = gauge, stage = stage },
		stage = stage,
		kind = if rule ~= nil then rule.kind else nil,
		ratio = gauge / MAX,
		secondsToFull = if rate > 0 then (MAX - gauge) / rate else nil,
		moveSpeed = moveSpeed,
		staminaRegen = staminaRegen,
		message = message,
		flags = flags,
	}
end

return Hazard
