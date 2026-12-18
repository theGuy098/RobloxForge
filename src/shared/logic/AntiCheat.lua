--!strict
-- Détecteur de mouvement côté serveur. Logique pure : aucun service Roblox, l'horloge et les
-- positions sont fournies par l'appelant. Les positions sont des tables { x, y, z } en studs.
--
-- Principe : chaque anomalie (téléportation, vitesse soutenue, vol soutenu) ajoute un poids à un
-- score de suspicion qui décroît avec le temps. Un seul échantillon douteux ne sanctionne donc
-- jamais : il faut une anomalie répétée (snapback) ou une récidive forte (kick).
--
-- Repères de jeu (src/client/controllers/MovementController.lua et shared/data/combat/Balance.lua) :
-- marche 16 studs/s, course 26 studs/s, esquive 70 studs/s pendant 0,2 s (16 studs au plus).

export type Position = { x: number, y: number, z: number }

export type Verdict = {
	ok: boolean,
	reason: string?,
	suspicion: number,
	action: string,
}

export type Options = {
	maxSpeed: number?,
	tolerance: number?,
	windowSeconds: number?,
	minWindowSeconds: number?,
	latencySeconds: number?,
	teleportDistance: number?,
	maxFallSpeed: number?,
	maxAscentSeconds: number?,
	risingEpsilon: number?,
	maxGraceSeconds: number?,
	weightSpeed: number?,
	weightFlight: number?,
	weightTeleport: number?,
	snapbackAt: number?,
	kickAt: number?,
	decayPerSecond: number?,
}

-- Réglages par défaut. Chaque valeur est justifiée ci-dessous ; les valeurs sont à valider en Studio.
local DEFAULTS = {
	-- Course maximale du jeu (26) : plafond de la vitesse moyenne sur la fenêtre.
	maxSpeed = 26,
	-- Marge de 25 % pour les accélérations, pentes et arrondis de la physique.
	tolerance = 1.25,
	-- Vitesse mesurée sur une seconde : lisse une esquive (16 studs) sans masquer une vraie triche.
	windowSeconds = 1.0,
	-- Pas d'évaluation avant 0,5 s de données : évite qu'un seul échantillon déclenche une règle.
	minWindowSeconds = 0.5,
	-- Un lag de 0,75 s est absorbé : le client rattrape ses positions d'un coup après une coupure.
	latencySeconds = 0.75,
	-- Plus de 34 studs en 0,25 s : au-delà de l'esquive (16) et de la course (6,5) plus une marge.
	teleportDistance = 34,
	-- Chute libre : une chute de 300 studs atteint environ 340 studs/s. Le plafond reste large.
	maxFallSpeed = 400,
	-- Une montée continue sans sol de plus de 2,5 s n'est pas un saut (un saut dure environ 0,5 s).
	maxAscentSeconds = 2.5,
	-- En dessous de 0,05 stud par échantillon, la position ne monte pas (bruit de la physique).
	risingEpsilon = 0.05,
	-- Une grâce serveur (voyage, réapparition) ne peut pas dépasser 3 s, même si elle est demandée.
	maxGraceSeconds = 3,
	weightSpeed = 1,
	weightFlight = 1,
	-- Une téléportation pèse 3 : elle déclenche un retour en arrière dès le premier échantillon.
	weightTeleport = 3,
	-- Retour en arrière dès 3 points de suspicion, expulsion à partir de 8 (récidive forte).
	snapbackAt = 3,
	kickAt = 8,
	-- Un point de suspicion s'efface en 2 s environ : un lag isolé ne compte pas durablement.
	decayPerSecond = 0.5,
}

local AntiCheat = {}

AntiCheat.DEFAULTS = DEFAULTS

-- État de vitesse d'un joueur, fourni par le service à partir de ses attributs. Tous les champs sont
-- optionnels : un joueur sans information est jugé au plafond de base (course, 26 studs/s).
export type SpeedState = {
	-- Vitesse maximale de la monture montée (studs/s). nil à pied.
	mountSpeed: number?,
	-- Vrai pendant un vol au planeur.
	gliding: boolean?,
	-- Multiplicateur accordé par un autre système (1 = aucun). Borné : un boost ne lève jamais le contrôle.
	speedBoost: number?,
}

-- Vitesse maximale du planeur (studs/s), alignée sur Glider.CONFIG.maxSpeedStudsPerSecond (40).
local GLIDE_SPEED = 40
-- Une vitesse de monture au-delà de ce seuil est une erreur de configuration : elle est bornée ici,
-- pour qu'une valeur aberrante ne désactive pas la détection.
local MAX_MOUNT_SPEED = 50
-- Un boost ne peut pas multiplier le plafond au-delà de 50 %, quelle que soit la valeur demandée.
local MAX_SPEED_BOOST = 1.5

local function isFiniteNumber(value: any): boolean
	return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

local function isPosition(value: any): boolean
	return type(value) == "table"
		and isFiniteNumber(value.x)
		and isFiniteNumber(value.y)
		and isFiniteNumber(value.z)
end

local function copyPosition(position: Position): Position
	return { x = position.x, y = position.y, z = position.z }
end

-- Fusionne les options fournies avec les valeurs par défaut. Une option invalide est une erreur de
-- configuration : mieux vaut échouer au démarrage que surveiller avec des seuils absurdes.
local function mergeOptions(options: Options?): { [string]: number }
	local merged = table.clone(DEFAULTS) :: { [string]: number }
	if options ~= nil then
		for key, value in options :: any do
			assert(DEFAULTS[key] ~= nil, "option anti-triche inconnue : " .. tostring(key))
			assert(isFiniteNumber(value) and value >= 0, "option anti-triche invalide : " .. key)
			merged[key] = value
		end
	end
	assert(merged.maxSpeed > 0, "maxSpeed doit être strictement positif")
	assert(merged.tolerance >= 1, "tolerance doit être au moins 1")
	assert(merged.windowSeconds > 0, "windowSeconds doit être strictement positif")
	assert(
		merged.snapbackAt <= merged.kickAt,
		"snapbackAt doit être inférieur ou égal à kickAt"
	)
	return merged
end

type Track = {
	lastPos: Position?,
	lastValid: Position?,
	lastTime: number,
	windowStart: number,
	samples: { { t: number, d: number } },
	ascent: number,
	suspicion: number,
	graceLeft: number,
}

export type Detector = {
	check: (
		self: Detector,
		userId: number,
		now: number,
		position: Position,
		grounded: boolean,
		sampleDt: number,
		speedCap: number?
	) -> Verdict,
	grantGrace: (self: Detector, userId: number, seconds: number) -> boolean,
	reset: (self: Detector, userId: number) -> (),
	forget: (self: Detector, userId: number) -> (),
	lastValid: (self: Detector, userId: number) -> Position?,
	suspicion: (self: Detector, userId: number) -> number,
}

-- Détecteur pour un serveur : un état par identifiant de joueur (UserId).
function AntiCheat.new(options: Options?): Detector
	local config = mergeOptions(options)
	local tracks: { [number]: Track } = {}
	local detector = {} :: Detector

	local function newTrack(now: number, previous: Track?): Track
		return {
			lastPos = nil,
			lastValid = nil,
			lastTime = now,
			windowStart = now,
			samples = {},
			ascent = 0,
			suspicion = if previous then previous.suspicion else 0,
			graceLeft = if previous then previous.graceLeft else 0,
		}
	end

	local function trackOf(userId: number, now: number): Track
		local track = tracks[userId]
		if track == nil then
			track = newTrack(now, nil)
			tracks[userId] = track
		end
		return track
	end

	-- Fenêtre glissante : déplacement horizontal cumulé sur `windowSeconds` (rafales de lag comprises).
	-- Un saut de position (`jumped`, admis ou non) ne compte jamais dans la vitesse : il repart la fenêtre.
	-- `cap` est le plafond du joueur pour ce pas (studs/s), sans effet sur la logique de fenêtre.
	local function evaluateSpeed(
		track: Track,
		now: number,
		hDist: number,
		jumped: boolean,
		cap: number
	): boolean
		if jumped then
			track.samples = {}
			track.windowStart = now
			return false
		end
		table.insert(track.samples, { t = now, d = hDist })
		local kept = {}
		for _, sample in track.samples do
			if sample.t > now - config.windowSeconds then
				table.insert(kept, sample)
			end
		end
		track.samples = kept
		local windowTime = math.min(config.windowSeconds, now - track.windowStart)
		if windowTime < config.minWindowSeconds then
			return false
		end
		local total = 0
		for _, sample in kept do
			total += sample.d
		end
		local allowed = cap * config.tolerance * windowTime + cap * config.latencySeconds
		return total > allowed
	end

	function detector.check(
		_: Detector,
		userId: number,
		now: number,
		position: Position,
		grounded: boolean,
		sampleDt: number,
		speedCap: number?
	): Verdict
		local track = trackOf(userId, if isFiniteNumber(now) then now else 0)
		if
			not isFiniteNumber(now)
			or not isFiniteNumber(sampleDt)
			or sampleDt <= 0
			or not isPosition(position)
			or type(grounded) ~= "boolean"
		then
			return {
				ok = false,
				reason = "invalid_input",
				suspicion = track.suspicion,
				action = "none",
			}
		end

		-- Premier échantillon : rien à comparer, la position devient la référence.
		if track.lastPos == nil then
			track.lastPos = copyPosition(position)
			track.lastValid = copyPosition(position)
			track.lastTime = now
			track.windowStart = now
			track.samples = {}
			track.ascent = 0
			return { ok = true, suspicion = track.suspicion, action = "none" }
		end

		local previous = track.lastPos :: Position
		track.suspicion = math.max(0, track.suspicion - config.decayPerSecond * sampleDt)
		track.graceLeft = math.max(0, track.graceLeft - sampleDt)

		local dx = position.x - previous.x
		local dz = position.z - previous.z
		local dy = position.y - previous.y
		local hDist = math.sqrt(dx * dx + dz * dz)
		local verticalLimit = config.maxFallSpeed
			* config.tolerance
			* (sampleDt + config.latencySeconds)

		-- Saut de position : variation impossible en un échantillon (téléportation, réapparition).
		-- Il n'est une faute que s'il n'est pas couvert par une grâce accordée par le serveur.
		local jumped = hDist > config.teleportDistance or math.abs(dy) > verticalLimit
		local teleported = jumped and track.graceLeft <= 0

		local violations: { { reason: string, weight: number } } = {}
		if teleported then
			table.insert(violations, { reason = "teleport", weight = config.weightTeleport })
		end

		-- Plafond du joueur pour ce pas : celui fourni par l'appelant (voir speedCapFor), sinon le plafond
		-- de base. Une valeur absente ou invalide retombe sur le plafond de base, jamais sur l'infini.
		local cap = config.maxSpeed
		if speedCap ~= nil and isFiniteNumber(speedCap) and speedCap > 0 then
			cap = speedCap
		end
		if evaluateSpeed(track, now, hDist, jumped, cap) then
			table.insert(violations, { reason = "speed", weight = config.weightSpeed })
		end

		-- Vol : monter sans toucher le sol plus longtemps que le temps d'un saut.
		if grounded or dy <= config.risingEpsilon or jumped then
			track.ascent = 0
		else
			track.ascent += sampleDt
		end
		if track.ascent > config.maxAscentSeconds then
			table.insert(violations, { reason = "flight", weight = config.weightFlight })
		end

		local action = "none"
		local reason: string? = nil
		if #violations > 0 then
			reason = violations[1].reason
			for _, violation in violations do
				track.suspicion += violation.weight
			end
			if track.suspicion >= config.kickAt then
				action = "kick"
			elseif track.suspicion >= config.snapbackAt then
				action = "snapback"
			end
		end

		if action == "snapback" then
			-- Le serveur ramène le joueur à sa dernière position valide : on repart de là.
			track.lastPos = if track.lastValid
				then copyPosition(track.lastValid :: Position)
				else copyPosition(position)
			track.samples = {}
			track.windowStart = now
			track.ascent = 0
		else
			track.lastPos = copyPosition(position)
			if #violations == 0 then
				track.lastValid = copyPosition(position)
			end
		end
		track.lastTime = now

		return {
			ok = #violations == 0,
			reason = reason,
			suspicion = track.suspicion,
			action = action,
		}
	end

	-- Accorde une grâce de `seconds` secondes de jeu pendant lesquelles une téléportation est admise.
	-- Appelée par le serveur uniquement (voyage, réapparition) ; le client ne peut pas l'obtenir.
	function detector.grantGrace(_: Detector, userId: number, seconds: number): boolean
		if not isFiniteNumber(seconds) or seconds <= 0 then
			return false
		end
		local track = trackOf(userId, 0)
		track.graceLeft = math.max(track.graceLeft, math.min(seconds, config.maxGraceSeconds))
		return true
	end

	-- Réapparition : la position de référence n'a plus de sens, mais le score et la grâce restent.
	function detector.reset(_: Detector, userId: number)
		local track = tracks[userId]
		if track == nil then
			return
		end
		tracks[userId] = newTrack(track.lastTime, track)
	end

	-- Joueur parti : tout l'état est effacé.
	function detector.forget(_: Detector, userId: number)
		tracks[userId] = nil
	end

	function detector.lastValid(_: Detector, userId: number): Position?
		local track = tracks[userId]
		if track == nil or track.lastValid == nil then
			return nil
		end
		return copyPosition(track.lastValid :: Position)
	end

	function detector.suspicion(_: Detector, userId: number): number
		local track = tracks[userId]
		return if track then track.suspicion else 0
	end

	return detector
end

-- Plafond de vitesse (studs/s) d'un joueur, à passer au détecteur. Sans information (nil, ou aucun
-- champ), c'est le plafond de base. Une monture ou le planeur relèvent le plafond ; un boost le multiplie.
-- Une valeur absente ou invalide (non finie, nulle ou négative) est ignorée : elle ne peut jamais
-- ouvrir le plafond au-delà de ce que la monture ou le planeur permet.
function AntiCheat.speedCapFor(state: SpeedState?): number
	local cap: number = DEFAULTS.maxSpeed
	if state == nil then
		return cap
	end

	local mountSpeed = state.mountSpeed
	if mountSpeed ~= nil and isFiniteNumber(mountSpeed) and mountSpeed > 0 then
		-- Le plafond ne descend jamais sous la course : une monture plus lente ne rend pas le joueur suspect.
		cap = math.max(cap, math.min(mountSpeed, MAX_MOUNT_SPEED))
	end

	-- Le vol au planeur autorise la vitesse de piqué, au plus haut de ce que le planeur produit.
	if state.gliding == true then
		cap = math.max(cap, GLIDE_SPEED)
	end

	local boost = state.speedBoost
	if boost ~= nil and isFiniteNumber(boost) then
		-- Un boost inférieur à 1 (ralentissement) ne baisse pas le plafond : il reste au niveau de base.
		cap *= math.clamp(boost, 1, MAX_SPEED_BOOST)
	end

	return cap
end

export type CooldownGuard = {
	check: (self: CooldownGuard, now: number) -> boolean,
	reset: (self: CooldownGuard) -> (),
}

-- Cadence d'une compétence côté serveur : une action n'est acceptée que si `minInterval` secondes se
-- sont écoulées depuis la dernière action acceptée. Une action refusée ne repousse pas le délai.
function AntiCheat.cooldownGuard(minInterval: number): CooldownGuard
	assert(
		isFiniteNumber(minInterval) and minInterval >= 0,
		"minInterval doit être positif ou nul"
	)
	local lastAccepted: number? = nil
	local guard = {} :: CooldownGuard

	function guard.check(_: CooldownGuard, now: number): boolean
		if not isFiniteNumber(now) then
			return false
		end
		local last = lastAccepted
		-- Petite tolérance flottante : deux appels espacés exactement de minInterval sont acceptés.
		if last ~= nil and now - last < minInterval - 1e-9 then
			return false
		end
		lastAccepted = now
		return true
	end

	function guard.reset(_: CooldownGuard)
		lastAccepted = nil
	end

	return guard
end

return AntiCheat
