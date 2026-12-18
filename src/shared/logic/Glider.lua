--!strict
-- Planeur : freine la chute et permet d'avancer en vol. Cas d'usage : les falaises du plateau
-- (120 studs) qu'un joueur ne peut pas descendre sans dégâts de chute.
-- Logique pure : `Glider.step` fait avancer un état de `dt` secondes ; rien n'est lu depuis Roblox,
-- le sol et le temps sont fournis par l'appelant.
--
-- Repère : axes (x, y, z) de Roblox, y vertical. La direction de vol (hx, hz) est unitaire.
-- Une vitesse verticale négative descend.
-- `groundY` doit être tenu à jour par l'appelant avec le sol sous le joueur (une falaise, un toit,
-- le sol de la vallée) : c'est lui qui décide de l'atterrissage et de la hauteur de déploiement.

-- Réglages en tête de module : chaque valeur est expliquée et reste à valider en Studio.
local CONFIG = {
	-- Vitesse de chute maximale en vol plané (studs/s). Le planeur n'empêche pas la chute, il la freine.
	maxFallSpeed = 18,
	-- Accélération de la chute libre : la valeur par défaut de Workspace.Gravity (196,2 studs/s²).
	gravity = 196.2,
	-- Avance en vol (studs/s) : 24 à l'horizontale, 40 en piqué (inclinaison maximale).
	forwardMin = 24,
	forwardMax = 40,
	-- Endurance du planeur : 100 unités, drainées par seconde de vol (de 8 à 16 selon l'inclinaison).
	enduranceMax = 100,
	drainBase = 8,
	drainTilt = 8,
	-- Conditions de déploiement : dans les airs depuis au moins 0,4 s (un saut normal ne l'ouvre pas)
	-- et à au moins 12 studs du sol (inutile près du sol).
	minAirSeconds = 0.4,
	minHeight = 12,
	-- Plafond d'altitude relative : le planeur ne peut pas monter de plus de 30 studs au-dessus du
	-- point de déploiement (seuls les courants ascendants font monter).
	ceilingRise = 30,
	-- Impact jusqu'à cette vitesse : atterrissage sans dégât (égal à la chute freinée).
	safeLandingSpeed = 18,
	-- Impact à cette vitesse ou au-delà : dégât plein. Entre les deux, dégât proportionnel.
	fatalLandingSpeed = 180,
	-- Plafond de vitesse du joueur en vol : transmis au détecteur d'AntiCheat (course : 26).
	maxSpeedStudsPerSecond = 40,
	-- Grâce accordée au déploiement, pour que le saut de position ne soit pas pris pour une triche.
	graceSeconds = 0.5,
}

-- Pas maximal d'intégration : au-delà, le pas est découpé pour rester stable et déterministe.
local MAX_STEP = 1 / 30

export type Config = typeof(CONFIG)

-- `airborne` : secondes passées hors du sol. `vy` : vitesse verticale. `launchY` : altitude de
-- déploiement (sert au plafond). `landed` : vrai seulement sur le pas où le sol est touché.
export type State = {
	x: number,
	y: number,
	z: number,
	groundY: number,
	hx: number,
	hz: number,
	vy: number,
	airborne: number,
	gliding: boolean,
	endurance: number,
	launchY: number,
	landed: boolean,
	impactSpeed: number,
}

-- `tilt` : inclinaison vers l'avant, entre 0 (à plat) et 1 (piqué). `deploy` : demande d'ouverture.
-- `updraft` : courant ascendant en studs/s, nul par défaut.
export type Input = {
	tilt: number,
	deploy: boolean,
	updraft: number?,
}

local Glider = {}

Glider.CONFIG = CONFIG

local function isFiniteNumber(value: any): boolean
	return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

-- Inclinaison ramenée sur [0 ; 1] ; une valeur invalide donne l'horizontale.
local function normalizedTilt(value: number): number
	if not isFiniteNumber(value) then
		return 0
	end
	return math.clamp(value, 0, 1)
end

-- Le planeur peut-il s'ouvrir maintenant ? Renvoie (vrai, nil) ou (faux, raison).
function Glider.canDeploy(state: State, config: Config?): (boolean, string?)
	local c = config or CONFIG
	if state.gliding then
		return false, "already_gliding"
	end
	if state.airborne < c.minAirSeconds then
		return false, "too_soon"
	end
	if state.y - state.groundY < c.minHeight then
		return false, "too_low"
	end
	if state.endurance <= 0 then
		return false, "no_endurance"
	end
	return true, nil
end

-- Un pas d'au plus MAX_STEP secondes. Interne : l'appelant passe par `Glider.step`.
local function integrate(state: State, input: Input, dt: number, c: Config): State
	local tilt = normalizedTilt(input.tilt)
	local next: State = table.clone(state)
	next.landed = false

	if not next.gliding then
		if next.y > next.groundY then
			next.airborne += dt
		else
			next.airborne = 0
		end
		next.vy -= c.gravity * dt
		next.y += next.vy * dt
		if input.deploy then
			local ok = Glider.canDeploy(next, c)
			if ok then
				next.gliding = true
				next.launchY = next.y
			end
		end
	else
		-- Vitesse de chute limitée : l'inclinaison règle la limite entre la moitié et la totalité.
		local terminal = c.maxFallSpeed * (0.5 + 0.5 * tilt)
		next.vy = math.max(next.vy - c.gravity * dt, -terminal)
		local forward = c.forwardMin + (c.forwardMax - c.forwardMin) * tilt
		next.x += next.hx * forward * dt
		next.z += next.hz * forward * dt
		next.y += next.vy * dt
		next.airborne += dt
		-- Un courant ascendant ne fait pas monter au-delà du plafond relatif.
		local updraft: number = input.updraft or 0
		if isFiniteNumber(updraft) and updraft > 0 then
			next.y += updraft * dt
		end
		local ceiling = next.launchY + c.ceilingRise
		if next.y > ceiling then
			next.y = ceiling
		end
		next.endurance = math.max(0, next.endurance - (c.drainBase + c.drainTilt * tilt) * dt)
		-- Endurance épuisée : le planeur décroche et l'on retombe en chute libre.
		if next.endurance <= 0 then
			next.gliding = false
		end
	end

	if next.y <= next.groundY then
		next.landed = true
		next.impactSpeed = math.max(0, -next.vy)
		next.y = next.groundY
		next.vy = 0
		next.gliding = false
		next.airborne = 0
	end
	return next
end

-- Fait avancer l'état de `dt` secondes. Renvoie un nouvel état ; l'ancien n'est jamais modifié.
-- Un `dt` invalide ou nul ne change rien. Un `dt` long est découpé en pas de 1/30 s, et l'intégration
-- s'arrête au premier contact avec le sol.
function Glider.step(state: State, input: Input, dt: number, config: Config?): State
	if not isFiniteNumber(dt) or dt <= 0 then
		return state
	end
	local c = config or CONFIG
	local steps = math.ceil(dt / MAX_STEP)
	local subDt = dt / steps
	local current = state
	for _ = 1, steps do
		current = integrate(current, input, subDt, c)
		if current.landed then
			break
		end
	end
	return current
end

-- Classe un atterrissage à partir de la vitesse d'impact. Renvoie (genre, fraction de dégât) avec
-- genre « soft » (sans dégât) ou « hard », et une fraction entre 0 et 1 que le jeu convertit en
-- dégâts de chute. Un planeur ouvert garde l'impact sous `safeLandingSpeed`.
function Glider.landing(impactSpeed: number, config: Config?): (string, number)
	local c = config or CONFIG
	if not isFiniteNumber(impactSpeed) or impactSpeed <= c.safeLandingSpeed then
		return "soft", 0
	end
	if impactSpeed >= c.fatalLandingSpeed then
		return "hard", 1
	end
	local span = c.fatalLandingSpeed - c.safeLandingSpeed
	return "hard", (impactSpeed - c.safeLandingSpeed) / span
end

-- État initial d'un joueur au sol, au point (x, y, z), orienté vers (hx, hz).
function Glider.new(x: number, y: number, z: number, hx: number, hz: number, config: Config?): State
	local c = config or CONFIG
	local length = math.sqrt(hx * hx + hz * hz)
	local ux, uz = 0, -1
	if isFiniteNumber(length) and length > 1e-6 then
		ux, uz = hx / length, hz / length
	end
	return {
		x = x,
		y = y,
		z = z,
		groundY = y,
		hx = ux,
		hz = uz,
		vy = 0,
		airborne = 0,
		gliding = false,
		endurance = c.enduranceMax,
		launchY = y,
		landed = false,
		impactSpeed = 0,
	}
end

return Glider
