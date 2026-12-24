--!strict
-- L'écran vide (plan directeur, §20.5) : en exploration, rien. La vie et l'énergie se montrent quand elles changent,
-- les compétences en combat, l'expérience et l'argent quand on en gagne. Lever la marque montre tout.
-- Logique pure : le temps est passé en paramètre, l'affichage lit `alpha` (0 invisible, 1 plein).

local HudVisibility = {}

export type Group = "health" | "energy" | "progress" | "skills"

export type Inputs = {
	now: number,
	health: number, -- part de la vie, 0 à 1
	energy: number, -- part de l'énergie, 0 à 1
	progress: number, -- somme qui bouge avec le niveau, l'expérience et l'argent
	inCombat: boolean,
	menuOpen: boolean, -- la marque est levée
	armed: boolean, -- le joueur a au moins une compétence
	-- Téléphone : la roue occupe la hauteur de l'écran, les compétences lui laissent la place.
	compact: boolean?,
}

type Track = { value: number?, changedAt: number }

export type State = {
	at: number?,
	health: Track,
	energy: Track,
	progress: Track,
	alpha: { [string]: number },
}

HudVisibility.GROUPS = { "health", "energy", "progress", "skills" }
-- Durée d'affichage après le dernier changement (s).
HudVisibility.STAY = { health = 4, energy = 2.5, progress = 5 }
-- Sous cette part de vie, la jauge reste : un danger ne se cache pas.
HudVisibility.LOW_HEALTH = 0.35
-- Changement minimal pris en compte : ignore les arrondis.
HudVisibility.EPSILON = 0.002
-- Apparition vive, disparition douce (s).
HudVisibility.FADE_IN = 0.15
HudVisibility.FADE_OUT = 0.8
-- Écart maximal entre deux images : après un gel, rien ne saute.
local MAX_STEP = 0.25

local function track(): Track
	return { value = nil, changedAt = -math.huge }
end

function HudVisibility.new(): State
	local alpha: { [string]: number } = {}
	for _, group in HudVisibility.GROUPS do
		alpha[group] = 0
	end
	return { at = nil, health = track(), energy = track(), progress = track(), alpha = alpha }
end

-- Nombre fini, ou nil : une vie illisible (personnage qui réapparaît) ne doit pas allumer l'écran.
local function readable(value: any): number?
	if type(value) ~= "number" or value ~= value or value == math.huge or value == -math.huge then
		return nil
	end
	return value
end

local function note(t: Track, raw: any, now: number, epsilon: number)
	local value = readable(raw)
	if value == nil then
		return
	end
	local before = t.value
	if before == nil then
		t.value = value
	elseif math.abs(value - before) >= epsilon then
		t.value = value
		t.changedAt = now
	end
end

-- Groupes qui devraient être visibles maintenant, sans tenir compte du fondu.
function HudVisibility.wanted(state: State, inputs: Inputs): { [string]: boolean }
	local now, stay = inputs.now, HudVisibility.STAY
	local health = state.health.value or 1
	local all = inputs.menuOpen
	return {
		health = all
			or inputs.inCombat
			or health <= HudVisibility.LOW_HEALTH
			or now - state.health.changedAt < stay.health,
		energy = all or inputs.inCombat or now - state.energy.changedAt < stay.energy,
		progress = all or now - state.progress.changedAt < stay.progress,
		skills = inputs.armed
			and (if inputs.compact == true and all then false else all or inputs.inCombat),
	}
end

-- Avance d'une image. Modifie et renvoie `state`.
function HudVisibility.update(state: State, inputs: Inputs): State
	local now = inputs.now
	note(state.health, inputs.health, now, HudVisibility.EPSILON)
	note(state.energy, inputs.energy, now, HudVisibility.EPSILON)
	note(state.progress, inputs.progress, now, 1e-9)
	local dt = math.clamp(now - (state.at or now), 0, MAX_STEP)
	state.at = now
	local wanted = HudVisibility.wanted(state, inputs)
	for _, group in HudVisibility.GROUPS do
		local alpha = state.alpha[group]
		if wanted[group] then
			alpha += dt / HudVisibility.FADE_IN
		else
			alpha -= dt / HudVisibility.FADE_OUT
		end
		state.alpha[group] = math.clamp(alpha, 0, 1)
	end
	return state
end

-- Voile du fondu : lent au début de la disparition, sans à-coup à la fin.
function HudVisibility.eased(alpha: number): number
	local a = math.clamp(alpha, 0, 1)
	return a * a * (3 - 2 * a)
end

return HudVisibility
