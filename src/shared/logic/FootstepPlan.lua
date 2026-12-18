--!strict
-- Cadence des pas du personnage (logique pure, sans API Roblox, déterministe).
--
-- Le contrôleur donne à chaque tick le temps écoulé, la vitesse horizontale, la marche ou la course, et
-- si le personnage touche le sol. Ce module accumule le temps depuis le dernier pas et renvoie le numéro
-- du pas à jouer dès que l'intervalle de Footsteps est atteint. Le numéro sert à choisir la variante
-- sonore et la variation déterministe.

local Footsteps = (require :: any)(
	if game ~= nil
		then game:GetService("ReplicatedStorage")
			:WaitForChild("Shared")
			:WaitForChild("logic")
			:WaitForChild("Footsteps")
		else "./Footsteps"
)

export type State = {
	-- Temps écoulé depuis le dernier pas, en secondes.
	elapsed: number,
	-- Numéro du prochain pas.
	step: number,
}

local FootstepPlan = {}

-- Un pas de temps plus long que cette valeur (fenêtre figée, pause) est ramené à elle : une longue
-- interruption ne doit pas produire une rafale de pas à la reprise.
FootstepPlan.MAX_DT = 0.25

-- Valeur de « temps écoulé » qui force un pas immédiat : le premier pas sonne dès que le personnage
-- se met en mouvement, au lieu d'attendre un intervalle complet.
local READY = math.huge

local function finite(value: any): boolean
	return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

-- État de départ : le premier mouvement déclenche un pas tout de suite.
function FootstepPlan.initial(): State
	return { elapsed = READY, step = 0 }
end

-- Avance de `dt` secondes. Renvoie le nouvel état et le numéro du pas joué à cet instant, ou nil.
-- Hors sol ou à l'arrêt, le temps est remis à zéro pour que la reprise commence par un pas immédiat.
-- Le numéro de pas est conservé : la variante sonore et la variation ne repartent pas de zéro.
function FootstepPlan.advance(
	state: State,
	dt: any,
	speed: any,
	running: boolean,
	grounded: boolean
): (State, number?)
	local interval = Footsteps.interval(speed, running)
	if grounded ~= true or interval == nil then
		return { elapsed = READY, step = state.step }, nil
	end

	-- Un dt invalide ne compte pour rien : le temps ne recule jamais et ne saute pas.
	local elapsed = state.elapsed
		+ (
			if finite(dt) and (dt :: number) > 0
				then math.min(dt :: number, FootstepPlan.MAX_DT)
				else 0
		)
	if elapsed < interval then
		return { elapsed = elapsed, step = state.step }, nil
	end

	-- Pas joué : on repart de zéro. Le temps en trop est perdu, ce qui évite de rattraper un retard.
	return { elapsed = 0, step = state.step + 1 }, state.step
end

return FootstepPlan
