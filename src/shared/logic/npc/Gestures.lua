--!strict
-- Gestes de métier et regard des PNJ au repos (pur, déterministe). Les angles sont en degrés, comme les poses de
-- Marche : on ajoute des écarts à une pose de repos ; rien n'est écrit sur le corps ici.

local Gestures = {}

export type Pose = { [string]: number }

-- Famille de geste de chaque métier de NpcLook. Un métier absent reste immobile (garde, voyageur...).
local FAMILY_OF: { [string]: string } = {
	forgeron = "marteau",
	scribe = "ecriture",
	cartographe = "ecriture",
	boulanger = "petrissage",
	potier = "petrissage",
	tisserand = "petrissage",
	couturier = "petrissage",
	vannier = "petrissage",
	pecheur = "canne",
	epicier = "presentation",
	quincaillier = "presentation",
	colporteur = "presentation",
	apothicaire = "presentation",
	herboriste = "presentation",
	drapier = "presentation",
	fourreur = "presentation",
	poissonnier = "presentation",
	chandelier = "presentation",
	aubergiste = "presentation",
	crieur = "presentation",
	conteur = "presentation",
}

-- Marteau : période d'un cycle (s), part levée lentement, part de la frappe ; le reste est la pause sur l'enclume.
local HAMMER_PERIOD = 1.5
local HAMMER_RAISE = 0.55
local HAMMER_STRIKE = 0.12
local HAMMER_UP_SHOULDER = 100
local HAMMER_DOWN_SHOULDER = 28
local HAMMER_UP_ELBOW = 95
local HAMMER_DOWN_ELBOW = 25
local HAMMER_LEAN = 7

-- Présentation : un geste d'accueil, toutes les PRESENT_PERIOD secondes, pendant PRESENT_LENGTH.
local PRESENT_PERIOD = 9
local PRESENT_LENGTH = 2.4
local PRESENT_SHOULDER = 38
local PRESENT_OUT = 28
local PRESENT_ELBOW = 28

-- Regard : portée (studs), tête au plus de GAZE_MAX_YAW degrés, au-delà de GAZE_BEHIND (dos tourné) on ne suit plus.
Gestures.gaze = { range = 14, maxYaw = 55, behind = 110, smooth = 5, bodyShare = 0.25 }

function Gestures.family(trade: string): string?
	return FAMILY_OF[trade]
end

local function smooth(x: number): number
	return x * x * (3 - 2 * x)
end

-- Ajoute le geste du métier à la pose de repos. `time` : horloge (s) décalée par PNJ ; `strength` : 0 (aucun, par
-- exemple en marche) à 1.
function Gestures.apply(trade: string, time: number, pose: Pose, strength: number)
	local family = FAMILY_OF[trade]
	if family == nil or strength <= 0 then
		return
	end
	if family == "marteau" then
		local p = (time % HAMMER_PERIOD) / HAMMER_PERIOD
		-- 0 : bras bas ; 1 : marteau levé. Montée lente, frappe vive, retour immédiat.
		local lift
		if p < HAMMER_RAISE then
			lift = smooth(p / HAMMER_RAISE)
		elseif p < HAMMER_RAISE + HAMMER_STRIKE then
			lift = 1 - smooth((p - HAMMER_RAISE) / HAMMER_STRIKE)
		else
			lift = 0
		end
		pose.shoulderR = (pose.shoulderR or 0)
			+ strength
				* (HAMMER_DOWN_SHOULDER + (HAMMER_UP_SHOULDER - HAMMER_DOWN_SHOULDER) * lift)
		pose.elbowR = (pose.elbowR or 0)
			+ strength * (HAMMER_DOWN_ELBOW + (HAMMER_UP_ELBOW - HAMMER_DOWN_ELBOW) * lift)
		-- La main gauche tient la pièce sur l'enclume.
		pose.shoulderL = (pose.shoulderL or 0) + strength * 30
		pose.elbowL = (pose.elbowL or 0) + strength * 40
		pose.torsoLean = (pose.torsoLean or 0) + strength * HAMMER_LEAN * (1 - lift)
	elseif family == "ecriture" then
		pose.shoulderR = (pose.shoulderR or 0) + strength * (38 + math.sin(time * 4) * 2.5)
		pose.elbowR = (pose.elbowR or 0) + strength * (88 + math.sin(time * 6) * 3)
		pose.shoulderL = (pose.shoulderL or 0) + strength * 28
		pose.elbowL = (pose.elbowL or 0) + strength * 70
		pose.headPitch = (pose.headPitch or 0) + strength * 12
	elseif family == "petrissage" then
		local beat = math.sin(time * 5)
		pose.shoulderL = (pose.shoulderL or 0) + strength * (34 + beat * 7)
		pose.shoulderR = (pose.shoulderR or 0) + strength * (34 - beat * 7)
		pose.elbowL = (pose.elbowL or 0) + strength * 55
		pose.elbowR = (pose.elbowR or 0) + strength * 55
		pose.headPitch = (pose.headPitch or 0) + strength * 10
	elseif family == "canne" then
		pose.shoulderR = (pose.shoulderR or 0) + strength * (32 + math.sin(time * 0.7) * 3)
		pose.elbowR = (pose.elbowR or 0) + strength * 70
		pose.shoulderL = (pose.shoulderL or 0) + strength * 22
		pose.elbowL = (pose.elbowL or 0) + strength * 60
	elseif family == "presentation" then
		local window = time % PRESENT_PERIOD
		if window < PRESENT_LENGTH then
			-- Montée, maintien, descente : un demi-sinus.
			local lift = math.sin(window / PRESENT_LENGTH * math.pi)
			pose.shoulderR = (pose.shoulderR or 0) + strength * PRESENT_SHOULDER * lift
			pose.armOutR = (pose.armOutR or 0) + strength * PRESENT_OUT * lift
			pose.elbowR = (pose.elbowR or 0) + strength * PRESENT_ELBOW * lift
		end
	end
end

-- Cap vers le joueur : écart de la tête (degrés, signe de pose.headYaw) pour un joueur à (dx, dz) du PNJ,
-- le corps étant tourné de `bodyYaw` (radians, comme Marche). `range` remplace la portée habituelle (regard vers un
-- combat). Nil si hors de portée ou dans le dos.
function Gestures.gazeTarget(dx: number, dz: number, bodyYaw: number, range: number?): number?
	local distance = math.sqrt(dx * dx + dz * dz)
	if distance > (range or Gestures.gaze.range) or distance < 0.5 then
		return nil
	end
	local heading = math.atan2(-dx, -dz)
	local relative = (heading - bodyYaw + math.pi) % (2 * math.pi) - math.pi
	local degrees = math.deg(relative)
	if math.abs(degrees) > Gestures.gaze.behind then
		return nil
	end
	-- Un joueur à gauche (écart positif) demande un headYaw négatif : la pose tourne dans l'autre sens.
	return -math.clamp(degrees, -Gestures.gaze.maxYaw, Gestures.gaze.maxYaw)
end

return Gestures
