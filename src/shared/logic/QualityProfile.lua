--!strict
-- Choix du préréglage de qualité et dégradation progressive quand l'appareil peine. Logique pure :
-- aucun service Roblox, l'horloge (`now`) et les mesures de FPS sont injectées par l'appelant.
--   detect(info)            : préréglage de départ selon l'appareil et le choix de l'utilisateur.
--   adapt(id, fps, now, st) : un cran plus bas si l'appareil peine, un cran plus haut après une
--                             longue période stable. Un seul cran à la fois, avec hystérésis.

local QualityPresets = (require :: any)(
	if game ~= nil
		then game:GetService("ReplicatedStorage")
			:WaitForChild("Shared")
			:WaitForChild("data")
			:WaitForChild("QualityPresets")
		else "../data/QualityPresets"
)

export type DeviceInfo = {
	touch: boolean,
	memoryMb: number?,
	screenW: number,
	screenH: number,
	avgFps: number?,
	userChoice: string?,
}

-- État gardé d'un appel à l'autre : la date du dernier changement et le début de la période stable.
export type State = {
	mobile: boolean,
	lastChange: number,
	stableSince: number?,
}

local QualityProfile = {}

-- Nombre de mesures (une par seconde) moyennées pour décider : la « moyenne de 5 s ».
local WINDOW = 5
-- En dessous de cette moyenne, l'appareil est jugé trop lent et on descend d'un cran.
local THRESHOLD_MOBILE = 24
local THRESHOLD_PC = 40
-- Il faut dépasser le seuil de cette marge pour remonter : c'est la zone morte qui évite les allers-retours.
local RECOVERY_MARGIN = 12
-- Durée stable au-dessus de seuil + marge avant de remonter d'un cran.
local RECOVERY_STABLE = 30
-- Deux changements ne peuvent pas être plus rapprochés que cet intervalle (en secondes).
local MIN_INTERVAL = 20
-- Au-dessous de cette dimension (pixels), l'écran est jugé très petit.
local SMALL_SCREEN = 500
-- FPS moyens sous lesquels un écran très petit passe en « très bas ».
local SMALL_SCREEN_FPS = 20
-- Mémoire sous laquelle l'appareil descend d'un cran dès le départ.
local LOW_MEMORY_MB = 2048

local function finite(value: any): boolean
	return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

local function positive(value: any): boolean
	return finite(value) and value > 0
end

local function indexOf(id: string): number?
	for i, candidate in QualityPresets.order do
		if candidate == id then
			return i
		end
	end
	return nil
end

function QualityProfile.isPreset(id: any): boolean
	return type(id) == "string" and indexOf(id) ~= nil
end

-- Seuil de FPS moyen sous lequel on descend d'un cran.
function QualityProfile.threshold(mobile: boolean): number
	return if mobile then THRESHOLD_MOBILE else THRESHOLD_PC
end

function QualityProfile.newState(mobile: boolean): State
	return { mobile = mobile == true, lastChange = -math.huge, stableSince = nil }
end

local function copyState(state: State): State
	return { mobile = state.mobile, lastChange = state.lastChange, stableSince = state.stableSince }
end

-- Renvoie l'identifiant de préréglage de départ. Un choix explicite de l'utilisateur gagne toujours.
-- Sinon : PC en « haut », tactile en « bas » ; mémoire faible = un cran plus bas ; écran très petit
-- avec moins de 20 FPS = « très bas ».
function QualityProfile.detect(info: DeviceInfo): string
	local choice = info.userChoice
	if choice ~= nil and choice ~= "auto" and QualityProfile.isPreset(choice) then
		return choice :: string
	end
	local touch = info.touch == true
	local index = indexOf(if touch then "bas" else "haut") :: number
	if positive(info.memoryMb) and (info.memoryMb :: number) < LOW_MEMORY_MB then
		index = math.max(1, index - 1)
	end
	if
		positive(info.screenW)
		and positive(info.screenH)
		and math.min(info.screenW, info.screenH) < SMALL_SCREEN
		and finite(info.avgFps)
		and (info.avgFps :: number) < SMALL_SCREEN_FPS
	then
		return "tres_bas"
	end
	return QualityPresets.order[index]
end

-- Décide d'un changement de préréglage à partir des mesures de FPS (une par seconde, la plus
-- récente en dernier). Renvoie le nouvel identifiant et un nouvel état : la fonction ne modifie
-- jamais ses arguments.
function QualityProfile.adapt(
	currentId: string,
	fpsSamples: { number },
	now: number,
	state: State
): (string, State)
	local index = indexOf(currentId)
	if index == nil or not finite(now) then
		return currentId, copyState(state)
	end
	local count = #fpsSamples
	-- Pas assez de mesures pour une moyenne de 5 s : on ne réagit pas au démarrage.
	if count < WINDOW then
		return currentId, copyState(state)
	end
	local sum = 0
	for i = count - WINDOW + 1, count do
		local fps = fpsSamples[i]
		-- Une mesure invalide ne doit ni dégrader ni relever la qualité.
		if not finite(fps) or fps < 0 then
			return currentId, copyState(state)
		end
		sum += fps
	end
	local average = sum / WINDOW
	local threshold = QualityProfile.threshold(state.mobile)
	local nextState = copyState(state)
	local canChange = now - state.lastChange >= MIN_INTERVAL

	if average < threshold then
		-- Trop lent : la période stable repart de zéro, et on descend d'un seul cran.
		nextState.stableSince = nil
		if canChange and index > 1 then
			index -= 1
			nextState.lastChange = now
		end
	elseif average >= threshold + RECOVERY_MARGIN then
		-- Nettement au-dessus du seuil : on mesure combien de temps cela dure avant de remonter.
		local since = state.stableSince or now
		nextState.stableSince = since
		if index < #QualityPresets.order and canChange and now - since >= RECOVERY_STABLE then
			index += 1
			nextState.lastChange = now
			-- Un nouveau cran demande encore une période stable complète.
			nextState.stableSince = now
		end
	else
		-- Zone morte entre seuil et seuil + marge : on ne change rien et on repart de zéro.
		nextState.stableSince = nil
	end
	return QualityPresets.order[index], nextState
end

return QualityProfile
