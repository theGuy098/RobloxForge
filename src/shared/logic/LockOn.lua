--!strict
-- Verrouillage de cible (lock-on) : choix, conservation, basculement et relâchement de la cible,
-- plus l'assistance de visée sur mobile. Logique pure dans le plan horizontal (x, z) : le moteur
-- fournit la position, l'état vivant/ennemi et la ligne de vue ; rien n'est lu depuis Roblox.
--
-- Repère : la direction « droite » est celle de la caméra quand elle regarde vers l'avant
-- (vecteur droit = (-fz, fx) pour une direction de regard (fx, fz), comme Hitbox).
-- Un angle positif est donc à droite, un angle négatif à gauche.
--
-- Principes :
--  * une cible est un ennemi vivant, visible, dans la portée et dans le cône de vision ;
--  * un boss à portée l'emporte toujours sur les autres cibles ;
--  * l'hystérésis évite de changer de cible pour un gain de score marginal ;
--  * l'assistance mobile ne vise jamais parfaitement : elle ne corrige que la moitié de l'écart,
--    et jamais plus de 15°, pour que le joueur garde la main.

export type Point = { x: number, z: number }

-- `visible` : ligne de vue dégagée, calculée par le moteur. `occludedSeconds` : durée passée derrière
-- un obstacle, utilisée par `shouldRelease`. `boss` : prioritaire à portée.
export type Candidate = {
	id: string,
	x: number,
	z: number,
	hostile: boolean,
	alive: boolean,
	boss: boolean?,
	visible: boolean,
	occludedSeconds: number?,
}

-- Réglages facultatifs : chaque champ absent prend la valeur de DEFAULTS.
export type Config = {
	range: number?,
	coneDegrees: number?,
	releaseDistance: number?,
	occlusionGraceSeconds: number?,
	switchFactor: number?,
	assistMaxDegrees: number?,
}

type Settings = {
	range: number,
	cosHalfCone: number,
	releaseDistance: number,
	occlusionGraceSeconds: number,
	switchFactor: number,
	assistMaxDegrees: number,
}

local LockOn = {}

-- Valeurs de jeu, justifiées dans docs/gameplay_divers.md.
local DEFAULTS = {
	-- Portée d'acquisition : la moitié de l'écran de combat à la caméra par défaut.
	range = 60,
	-- Ouverture totale du cône de vision : 70°, soit ±35° autour du regard.
	coneDegrees = 70,
	-- Au-delà, la cible est lâchée : le joueur s'est clairement éloigné.
	releaseDistance = 90,
	-- Un obstacle passager (un arbre, un pilier) ne fait pas perdre la cible.
	occlusionGraceSeconds = 1.5,
	-- Le meilleur score doit dépasser la cible actuelle de 25 % pour la remplacer.
	switchFactor = 1.25,
	-- Correction maximale de l'assistance mobile, en degrés.
	assistMaxDegrees = 15,
}

-- Part de l'écart angulaire corrigée par l'assistance à force maximale : jamais la totalité.
local ASSIST_SHARE = 0.5

-- Tolérance angulaire (radians) pour départager les cibles au même angle.
local ANGLE_EPSILON = 1e-6

-- Réglages par défaut, réutilisés tels quels pour éviter une allocation à chaque appel.
local defaultSettings: Settings = {
	range = DEFAULTS.range,
	cosHalfCone = math.cos(math.rad(DEFAULTS.coneDegrees / 2)),
	releaseDistance = DEFAULTS.releaseDistance,
	occlusionGraceSeconds = DEFAULTS.occlusionGraceSeconds,
	switchFactor = DEFAULTS.switchFactor,
	assistMaxDegrees = DEFAULTS.assistMaxDegrees,
}

local function orDefault(value: number?, default: number): number
	if value == nil then
		return default
	end
	return value
end

-- Fusionne la configuration avec les défauts. Une configuration absurde est une erreur de
-- programmation : on échoue au démarrage plutôt que de viser avec des seuils faux.
local function resolve(config: Config?): Settings
	if config == nil then
		return defaultSettings
	end
	local range = orDefault(config.range, DEFAULTS.range)
	local cone = orDefault(config.coneDegrees, DEFAULTS.coneDegrees)
	local release = orDefault(config.releaseDistance, DEFAULTS.releaseDistance)
	local grace = orDefault(config.occlusionGraceSeconds, DEFAULTS.occlusionGraceSeconds)
	local switch = orDefault(config.switchFactor, DEFAULTS.switchFactor)
	local assist = orDefault(config.assistMaxDegrees, DEFAULTS.assistMaxDegrees)
	assert(range > 0, "LockOn : la portée doit être strictement positive")
	assert(cone > 0 and cone <= 180, "LockOn : le cône doit être dans ]0 ; 180] degrés")
	assert(
		release >= range,
		"LockOn : la distance de relâchement ne peut pas être sous la portée"
	)
	assert(grace >= 0, "LockOn : la tolérance d'obstacle ne peut pas être négative")
	assert(switch >= 1, "LockOn : le facteur d'hystérésis doit être au moins 1")
	assert(assist >= 0 and assist <= 180, "LockOn : l'assistance doit être entre 0 et 180°")
	return {
		range = range,
		cosHalfCone = math.cos(math.rad(cone / 2)),
		releaseDistance = release,
		occlusionGraceSeconds = grace,
		switchFactor = switch,
		assistMaxDegrees = assist,
	}
end

local function isFinite(value: number): boolean
	return value == value and value ~= math.huge and value ~= -math.huge
end

-- Direction de regard normalisée, ou nil si elle est nulle ou invalide (pas de visée possible).
local function unitFacing(facing: Point): (number?, number?)
	if not isFinite(facing.x) or not isFinite(facing.z) then
		return nil, nil
	end
	local length = math.sqrt(facing.x * facing.x + facing.z * facing.z)
	if length < ANGLE_EPSILON then
		return nil, nil
	end
	return facing.x / length, facing.z / length
end

-- Angle signé (radians) entre le regard (fx, fz) unitaire et le vecteur (dx, dz). Positif = droite.
local function signedAngle(fx: number, fz: number, dx: number, dz: number): number
	local forward = fx * dx + fz * dz
	local lateral = -dx * fz + dz * fx
	return math.atan2(lateral, forward)
end

local function distanceTo(origin: Point, x: number, z: number): number
	local dx, dz = x - origin.x, z - origin.z
	return math.sqrt(dx * dx + dz * dz)
end

-- Score d'une cible éligible (nil si elle ne peut pas être choisie). Le score est positif ; un boss
-- vaut au moins 2 et tout autre ennemi au plus 1, donc un boss à portée passe toujours devant.
local function scoreOf(
	origin: Point,
	fx: number,
	fz: number,
	candidate: Candidate,
	settings: Settings
): number?
	if not candidate.hostile or not candidate.alive or not candidate.visible then
		return nil
	end
	if not isFinite(candidate.x) or not isFinite(candidate.z) then
		return nil
	end
	local distance = distanceTo(origin, candidate.x, candidate.z)
	if distance > settings.range then
		return nil
	end
	-- Une cible exactement sur le lanceur n'a pas de direction : elle est considérée dans l'axe.
	local alignment = 1
	if distance > ANGLE_EPSILON then
		local dx, dz = candidate.x - origin.x, candidate.z - origin.z
		local cosine = (fx * dx + fz * dz) / distance
		if cosine < settings.cosHalfCone - 1e-9 then
			return nil
		end
		-- Ramené sur [0 ; 1] : 1 = pile dans l'axe, 0 = au bord du cône.
		alignment = math.clamp((cosine - settings.cosHalfCone) / (1 - settings.cosHalfCone), 0, 1)
	end
	local proximity = math.clamp(1 - distance / settings.range, 0, 1)
	local bossBonus = if candidate.boss then 2 else 0
	return bossBonus + 0.5 * proximity + 0.5 * alignment
end

-- Choisit la cible à verrouiller. `current` (facultatif) : la cible déjà verrouillée, conservée
-- tant qu'une autre ne la dépasse pas de `switchFactor`. Renvoie nil s'il n'y a rien à viser.
-- À égalité, la première cible de la liste l'emporte : le résultat est déterministe.
function LockOn.pick(
	origin: Point,
	facing: Point,
	candidates: { Candidate },
	config: Config?,
	current: string?
): string?
	local settings = resolve(config)
	local fx, fz = unitFacing(facing)
	if fx == nil or fz == nil then
		return nil
	end
	local bestId: string? = nil
	local bestScore = -math.huge
	local currentScore: number? = nil
	for _, candidate in candidates do
		local score = scoreOf(origin, fx, fz, candidate, settings)
		if score ~= nil then
			if candidate.id == current then
				currentScore = score
			end
			if score > bestScore then
				bestId, bestScore = candidate.id, score
			end
		end
	end
	if bestId == nil then
		return nil
	end
	-- Hystérésis : sans gain net, on garde la cible actuelle.
	if
		current ~= nil
		and current ~= bestId
		and currentScore ~= nil
		and bestScore < currentScore * settings.switchFactor
	then
		return current
	end
	return bestId
end

-- Bascule vers la cible voisine à gauche (`"left"`) ou à droite (`"right"`) de la cible actuelle,
-- par angle autour du regard. Sans cible actuelle, la référence est le regard lui-même. En bout de
-- liste, le basculement revient à l'autre extrémité. Les cibles mortes, alliées ou masquées sont
-- ignorées ; le cône de vision n'est pas exigé, le joueur regarde précisément ailleurs.
function LockOn.cycle(
	origin: Point,
	facing: Point,
	current: string?,
	candidates: { Candidate },
	direction: string,
	config: Config?
): string?
	local settings = resolve(config)
	local fx, fz = unitFacing(facing)
	if fx == nil or fz == nil then
		return current
	end
	if direction ~= "left" and direction ~= "right" then
		return current
	end

	-- Référence : l'angle de la cible actuelle si elle est encore dans la liste, sinon le regard.
	local referenceAngle = 0
	for _, candidate in candidates do
		if candidate.id == current and isFinite(candidate.x) and isFinite(candidate.z) then
			referenceAngle = signedAngle(fx, fz, candidate.x - origin.x, candidate.z - origin.z)
			break
		end
	end

	local nextId: string? = nil
	local nextAngle = 0
	local wrapId: string? = nil
	local wrapAngle = 0
	local goingRight = direction == "right"
	for _, candidate in candidates do
		if
			not candidate.hostile
			or not candidate.alive
			or not candidate.visible
			or not isFinite(candidate.x)
			or not isFinite(candidate.z)
			or distanceTo(origin, candidate.x, candidate.z) > settings.range
		then
			continue
		end
		local angle = signedAngle(fx, fz, candidate.x - origin.x, candidate.z - origin.z)
		-- Cible la plus proche dans le sens demandé.
		if goingRight then
			if angle > referenceAngle + ANGLE_EPSILON and (nextId == nil or angle < nextAngle) then
				nextId, nextAngle = candidate.id, angle
			end
			if wrapId == nil or angle < wrapAngle then
				wrapId, wrapAngle = candidate.id, angle
			end
		else
			if angle < referenceAngle - ANGLE_EPSILON and (nextId == nil or angle > nextAngle) then
				nextId, nextAngle = candidate.id, angle
			end
			if wrapId == nil or angle > wrapAngle then
				wrapId, wrapAngle = candidate.id, angle
			end
		end
	end
	return nextId or wrapId or current
end

-- Faut-il lâcher la cible ? Renvoie (vrai, raison) si oui. Raisons : `no_target`, `dead`,
-- `not_hostile`, `too_far`, `occluded` (derrière un obstacle plus longtemps que la tolérance).
function LockOn.shouldRelease(
	origin: Point,
	target: Candidate?,
	config: Config?
): (boolean, string?)
	if target == nil then
		return true, "no_target"
	end
	local settings = resolve(config)
	if not target.alive then
		return true, "dead"
	end
	if not target.hostile then
		return true, "not_hostile"
	end
	if distanceTo(origin, target.x, target.z) > settings.releaseDistance then
		return true, "too_far"
	end
	if not target.visible and (target.occludedSeconds or 0) > settings.occlusionGraceSeconds then
		return true, "occluded"
	end
	return false, nil
end

-- Assistance de visée mobile. Renvoie la correction à appliquer au regard, en degrés, signée
-- (positive = tourner à droite). `strength` (0 à 1) règle l'intensité ; la correction est au plus
-- la moitié de l'écart réel et ne dépasse jamais `assistMaxDegrees` (15° par défaut).
function LockOn.assistAim(
	origin: Point,
	facing: Point,
	target: Candidate?,
	strength: number,
	config: Config?
): number
	if target == nil or not isFinite(target.x) or not isFinite(target.z) then
		return 0
	end
	local fx, fz = unitFacing(facing)
	if fx == nil or fz == nil then
		return 0
	end
	if distanceTo(origin, target.x, target.z) < ANGLE_EPSILON then
		return 0
	end
	local settings = resolve(config)
	local amount = if strength == strength then math.clamp(strength, 0, 1) else 0
	local offset = signedAngle(fx, fz, target.x - origin.x, target.z - origin.z)
	local limit = math.rad(settings.assistMaxDegrees)
	local correction = math.clamp(offset * amount * ASSIST_SHARE, -limit, limit)
	return math.deg(correction)
end

LockOn.DEFAULTS = DEFAULTS

return LockOn
