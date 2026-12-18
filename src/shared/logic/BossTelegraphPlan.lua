--!strict
-- Plan d'affichage des télégraphes de boss : transforme une compétence nommée (formes relatives à une
-- ancre), la phase du boss et son préavis en zones au sol prêtes à dessiner, en coordonnées du monde.
-- Logique pure (aucune API Roblox) : positions, orientation du boss et instant de départ sont fournis
-- par l'appelant. Les données (BossPhaseData) ne sont jamais modifiées ici.
--
-- Repère : plan (x, z) vu d'en haut. Le « devant » du boss définit l'axe z des formes relatives, et
-- la « droite » du boss l'axe x : une forme placée en (x, z) à partir de l'ancre A se trouve en
-- A + x * droite + z * devant. Une direction relative (dirX, dirZ) suit la même rotation.

local Telegraph = require("./Telegraph")

export type Point = { x: number, z: number }

-- Une forme de compétence : champs de Telegraph (kind, x, z, radius, ...), plus son ancre et son délai.
export type AnchoredShape = { [string]: any }

export type Attack = {
	id: string,
	name: string?,
	kind: string?,
	windup: number,
	shapes: { AnchoredShape },
}

-- Points de référence au moment de l'annonce. `target` : joueur visé à l'instant t0. `forward` : vecteur
-- « devant » du boss (sa longueur n'a pas d'importance, il est normalisé ici).
export type Anchors = {
	boss: Point,
	target: Point,
	forward: Point,
}

export type Plan = {
	skillId: string,
	name: string,
	duration: number, -- préavis affiché (au moins TELEGRAPH_MIN_TOUCH)
	endsAt: number, -- instant où la dernière zone frappe
	danger: string,
	zones: { Telegraph.Telegraph },
}

-- Plancher du préavis affiché, en secondes. Certains préavis descendent sous 0,9 s, trop court pour
-- être repéré au doigt : on allonge l'affichage (sans toucher aux données) pour rester équitable.
local TELEGRAPH_MIN_TOUCH = 0.9

-- Niveau de danger selon la phase : plus le boss est avancé, plus l'annonce est sévère. Au-delà de la
-- dernière phase connue, on reste sur le niveau le plus élevé.
local DANGER_BY_PHASE: { [number]: string } = {
	[1] = "jaune",
	[2] = "orange",
	[3] = "rouge",
}
local MAX_DANGER = "rouge"

-- En dessous, un vecteur « devant » est trop court pour donner une direction : on suppose l'axe z.
local EPSILON = 1e-9
local FALLBACK_FORWARD: Point = { x = 0, z = 1 }

local BossTelegraphPlan = {}

BossTelegraphPlan.TELEGRAPH_MIN_TOUCH = TELEGRAPH_MIN_TOUCH

local function isFinite(value: any): boolean
	return type(value) == "number" and value == value and value > -math.huge and value < math.huge
end

local function isPoint(value: any): boolean
	return type(value) == "table" and isFinite(value.x) and isFinite(value.z)
end

-- Préavis affiché pour une compétence : jamais en dessous du plancher tactile. Renvoie nil et la raison
-- si le préavis de données n'est pas un nombre strictement positif.
function BossTelegraphPlan.displayDuration(windup: number): (number?, string?)
	if not isFinite(windup) or windup <= 0 then
		return nil, "préavis absent ou non positif : " .. tostring(windup)
	end
	return math.max(windup, TELEGRAPH_MIN_TOUCH), nil
end

-- Niveau de danger d'une phase. Renvoie nil si le numéro de phase n'est pas un entier au moins égal à 1.
function BossTelegraphPlan.dangerForPhase(phase: number): string?
	if not isFinite(phase) or phase < 1 or math.floor(phase) ~= phase then
		return nil
	end
	return DANGER_BY_PHASE[phase] or MAX_DANGER
end

-- Base orthonormée (droite, devant) à partir du vecteur « devant ». La droite est la rotation de 90°
-- du devant (pas de miroir) : les formes gardent leur forme et leur orientation relative.
local function basis(forward: Point): (Point, Point)
	local length = math.sqrt(forward.x * forward.x + forward.z * forward.z)
	local ahead: Point = if length < EPSILON
		then FALLBACK_FORWARD
		else { x = forward.x / length, z = forward.z / length }
	local right: Point = { x = ahead.z, z = -ahead.x }
	return right, ahead
end

-- Convertit une forme relative en forme du monde (origine et direction), sans toucher à la forme d'origine.
local function toWorld(
	shape: AnchoredShape,
	origin: Point,
	right: Point,
	ahead: Point
): AnchoredShape
	local world: AnchoredShape = {}
	for key, value in shape do
		if key ~= "ancre" and key ~= "delay" then
			world[key] = value
		end
	end
	world.x = origin.x + shape.x * right.x + shape.z * ahead.x
	world.z = origin.z + shape.x * right.z + shape.z * ahead.z
	if shape.dirX ~= nil or shape.dirZ ~= nil then
		local dirX = (shape.dirX or 0) :: number
		local dirZ = (shape.dirZ or 0) :: number
		world.dirX = dirX * right.x + dirZ * ahead.x
		world.dirZ = dirX * right.z + dirZ * ahead.z
	end
	return world
end

-- Construit le plan d'une compétence annoncée à l'instant `startedAt`. `danger` est facultatif : par
-- défaut, le niveau de la phase. Renvoie nil et la raison si la compétence ou la phase sont invalides.
function BossTelegraphPlan.build(
	attack: Attack,
	phase: number,
	anchors: Anchors,
	startedAt: number,
	danger: string?
): (Plan?, string?)
	if type(attack) ~= "table" or type(attack.id) ~= "string" or attack.id == "" then
		return nil, "compétence sans identifiant"
	end
	local duration, durationProblem = BossTelegraphPlan.displayDuration(attack.windup)
	if duration == nil then
		return nil, durationProblem
	end
	local level = danger or BossTelegraphPlan.dangerForPhase(phase)
	if level == nil then
		return nil, "phase invalide : " .. tostring(phase)
	end
	if not isFinite(startedAt) then
		return nil, "instant de début non fini"
	end
	if type(attack.shapes) ~= "table" or #attack.shapes == 0 then
		return nil, "compétence sans forme : " .. attack.id
	end
	if type(anchors) ~= "table" or not isPoint(anchors.boss) or not isPoint(anchors.target) then
		return nil, "ancres du boss ou du joueur absentes"
	end
	local forward: Point = if isPoint(anchors.forward) then anchors.forward else FALLBACK_FORWARD
	local right, ahead = basis(forward)

	local zones: { Telegraph.Telegraph } = {}
	local endsAt = startedAt
	for index, shape in attack.shapes do
		local origin: Point
		if shape.ancre == "joueur" then
			origin = anchors.target
		elseif shape.ancre == "boss" then
			origin = anchors.boss
		else
			return nil, `forme {index} : ancre inconnue {tostring(shape.ancre)}`
		end
		local delay = shape.delay or 0
		if not isFinite(delay) or delay < 0 then
			return nil, `forme {index} : décalage invalide`
		end
		local world = toWorld(shape, origin, right, ahead)
		local kind = world.kind
		world.kind = nil
		-- Une zone est validée par Telegraph (forme, durée, niveau) ; une erreur devient une raison.
		local ok, zoneOrError = pcall(
			Telegraph.make,
			kind,
			world,
			duration,
			{ startedAt = startedAt + delay, danger = level }
		)
		if not ok then
			return nil, `forme {index} : {tostring(zoneOrError)}`
		end
		local zone = zoneOrError :: Telegraph.Telegraph
		table.insert(zones, zone)
		endsAt = math.max(endsAt, zone.startedAt + duration)
	end

	local plan: Plan = {
		skillId = attack.id,
		name = attack.name or attack.id,
		duration = duration,
		endsAt = endsAt,
		danger = level,
		zones = zones,
	}
	return plan, nil
end

return BossTelegraphPlan
