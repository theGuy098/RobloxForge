--!strict
-- Mixage audio en fonctions pures : volume par groupe (master, musique, effets, voix, ambiance, interface),
-- courbe perceptuelle, ducking des musiques et ambiances pendant qu'un PNJ parle, et coupure
-- progressive quand la fenêtre du jeu perd le focus (suggestion #17).
--
-- Unités : réglages entre 0 et 1, temps en secondes, horloge injectée (`now`) pour rester déterministe
-- et testable sous Lune. Aucun appel Roblox : AudioMixController applique les valeurs renvoyées.

local AudioMix = {}

export type Settings = { [string]: number }

-- État du ducking : `level` va de 0 (musique normale) à 1 (baissée de DUCK_DB) ; `at` est l'instant
-- de la dernière mise à jour ; `holdUntil` marque la fin de la voix en cours.
export type DuckState = { level: number, at: number, holdUntil: number }

-- État du focus : `level` va de 0 (silence, fenêtre en arrière-plan) à 1 ; `focused` indique la
-- cible vers laquelle il converge.
export type FocusState = { level: number, at: number, focused: boolean }

AudioMix.groups = { "master", "music", "effects", "voices", "ambience", "ui" }

-- Volumes d'origine : la musique reste plus discrète que les effets, comme dans SfxData.defaults.
AudioMix.defaults = {
	master = 1,
	music = 0.5,
	effects = 0.8,
	voices = 1,
	ambience = 1,
	ui = 1,
}

-- Seuls la musique et les ambiances sont baissées pendant une réplique : les voix et l'interface
-- doivent rester intelligibles.
AudioMix.duckedGroups = { music = true, ambience = true }

-- Baisse appliquée pendant une voix de PNJ, en décibels (−8 dB ≈ 40 % de la puissance sonore).
AudioMix.DUCK_DB = -8
-- Durée de la baisse (attaque) et du retour (relâchement) : une baisse trop brusque sonne mal, un
-- retour trop lent laisse la musique étouffée après la réplique.
AudioMix.DUCK_ATTACK = 0.15
AudioMix.DUCK_RELEASE = 0.6
-- Une réplique annoncée avec une durée absurde ne doit pas couper la musique pour toujours.
AudioMix.DUCK_MAX_SECONDS = 30

-- Coupure rapide en arrière-plan, retour plus doux quand le joueur revient dans le jeu.
AudioMix.FOCUS_FADE_OUT = 0.2
AudioMix.FOCUS_FADE_IN = 1.5

local KNOWN: { [string]: boolean } = {}
for _, group in AudioMix.groups do
	KNOWN[group] = true
end

-- Nombre fini compris entre 0 et 1 ; toute autre valeur (absente, NaN, texte) prend `fallback`.
local function clamp01(value: any, fallback: number): number
	if type(value) ~= "number" or value ~= value then
		return fallback
	end
	return math.clamp(value, 0, 1)
end

local function validNow(now: any, fallback: number): number
	if type(now) ~= "number" or now ~= now then
		return fallback
	end
	return now
end

function AudioMix.isGroup(name: any): boolean
	return type(name) == "string" and KNOWN[name] == true
end

-- Nom de l'attribut du LocalPlayer qui garde le réglage (« Mix_music », etc.).
function AudioMix.attributeName(group: any): string?
	if not AudioMix.isGroup(group) then
		return nil
	end
	return "Mix_" .. group
end

-- Copie propre des réglages : les groupes manquants ou invalides reprennent leur valeur par défaut.
function AudioMix.sanitize(raw: any): Settings
	local settings: Settings = {}
	for _, group in AudioMix.groups do
		local value = if type(raw) == "table" then raw[group] else nil
		settings[group] = clamp01(value, AudioMix.defaults[group])
	end
	return settings
end

function AudioMix.getVolume(settings: Settings, group: string): number
	if not AudioMix.isGroup(group) then
		return 0
	end
	return clamp01(settings[group], AudioMix.defaults[group])
end

-- Renvoie une nouvelle table ; `settings` n'est jamais modifiée. Un groupe inconnu ne change rien.
function AudioMix.setVolume(settings: Settings, group: string, value: any): Settings
	local copy = AudioMix.sanitize(settings)
	if AudioMix.isGroup(group) then
		copy[group] = clamp01(value, copy[group])
	end
	return copy
end

-- Gain d'un groupe, de 0 à 1 : (master × groupe)², pour qu'un réglage à 50 % s'entende comme une
-- vraie baisse et non comme une demi-puissance. Le master seul suit la même courbe. Groupe inconnu : 0.
function AudioMix.gain(settings: Settings, group: string): number
	if not AudioMix.isGroup(group) then
		return 0
	end
	local master = AudioMix.getVolume(settings, "master")
	local product = if group == "master"
		then master
		else master * AudioMix.getVolume(settings, group)
	return math.min(1, product * product)
end

---------------------------------------------------------------------------------------------------
-- Ducking

function AudioMix.newDuck(now: number): DuckState
	return { level = 0, at = now, holdUntil = -math.huge }
end

-- Fait évoluer le niveau de `from` à `to` : montée pendant la partie où la voix parle, descente
-- ensuite. Les deux parties sont traitées séparément pour qu'une longue pause ne compte pas comme
-- une voix.
local function rampDuck(level: number, from: number, to: number, holdUntil: number): number
	local voiceEnd = math.min(to, holdUntil)
	if voiceEnd > from then
		level = math.min(1, level + (voiceEnd - from) / AudioMix.DUCK_ATTACK)
	end
	local releaseStart = math.max(from, holdUntil)
	if to > releaseStart then
		level = math.max(0, level - (to - releaseStart) / AudioMix.DUCK_RELEASE)
	end
	return level
end

local function advanceDuck(state: DuckState, now: number): DuckState
	-- Une horloge qui recule ou une valeur invalide ne fait rien évoluer.
	local to = math.max(validNow(now, state.at), state.at)
	return {
		level = rampDuck(state.level, state.at, to, state.holdUntil),
		at = to,
		holdUntil = state.holdUntil,
	}
end

-- Avance l'état jusqu'à `now`. `event` = { duration = secondes } annonce une voix qui vient de
-- commencer (ou de se prolonger) ; nil ou durée invalide : on avance seulement le temps.
function AudioMix.duck(state: DuckState, event: any, now: number): DuckState
	local advanced = advanceDuck(state, now)
	if type(event) == "table" then
		local duration = event.duration
		if type(duration) == "number" and duration == duration and duration > 0 then
			local capped = math.min(duration, AudioMix.DUCK_MAX_SECONDS)
			advanced.holdUntil = math.max(advanced.holdUntil, advanced.at + capped)
		end
	end
	return advanced
end

-- Facteur multiplicatif (de 1 à 10^(DUCK_DB/20)) pour les groupes baissés pendant une voix.
function AudioMix.duckFactor(state: DuckState, now: number): number
	local level = advanceDuck(state, now).level
	return 10 ^ (AudioMix.DUCK_DB * level / 20)
end

---------------------------------------------------------------------------------------------------
-- Focus de la fenêtre

function AudioMix.newFocus(now: number): FocusState
	return { level = 1, at = now, focused = true }
end

local function advanceFocus(state: FocusState, now: number): FocusState
	local to = math.max(validNow(now, state.at), state.at)
	local elapsed = to - state.at
	local level = if state.focused
		then math.min(1, state.level + elapsed / AudioMix.FOCUS_FADE_IN)
		else math.max(0, state.level - elapsed / AudioMix.FOCUS_FADE_OUT)
	return { level = level, at = to, focused = state.focused }
end

function AudioMix.focusLost(state: FocusState, now: number): FocusState
	local advanced = advanceFocus(state, now)
	advanced.focused = false
	return advanced
end

function AudioMix.focusGained(state: FocusState, now: number): FocusState
	local advanced = advanceFocus(state, now)
	advanced.focused = true
	return advanced
end

-- Niveau du focus (0 à 1) à l'instant `now`.
function AudioMix.focusLevel(state: FocusState, now: number): number
	return advanceFocus(state, now).level
end

---------------------------------------------------------------------------------------------------

-- Facteur de la musique tiré des réglages du joueur, quand aucun SoundGroup « Music » ne les applique déjà :
-- « VolumeMusique » vaut 1 à son réglage d'origine (comme SfxController), multiplié par le volume général.
function AudioMix.musicFactor(music: any, master: any): number
	local default = AudioMix.defaults.music
	return clamp01(music, default) / default * clamp01(master, AudioMix.defaults.master)
end

-- Volume final d'un groupe : gain réglé × ducking (groupes baissés seulement) × focus. Résultat entre 0 et 1.
function AudioMix.effective(settings: Settings, group: string, duck: number, focus: number): number
	local factor = 1
	if AudioMix.duckedGroups[group] == true then
		factor = clamp01(duck, 1)
	end
	return math.clamp(AudioMix.gain(settings, group) * factor * clamp01(focus, 1), 0, 1)
end

return AudioMix
