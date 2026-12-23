--!strict
-- Ce que l'écran de jeu montre, et quand (plan §20.5) : presque rien en exploration. La vie et l'énergie
-- paraissent quand elles changent, les compétences seulement en combat, l'objectif seulement quand il
-- change. L'option d'aide garde le guide et la petite carte. Logique pure : l'heure est passée en paramètre.

local HudPresence = {}

-- Durée d'affichage après un changement (s).
HudPresence.VITALS_HOLD = 4
HudPresence.PURSE_HOLD = 4
HudPresence.OBJECTIVE_HOLD = 7
-- En dessous, la jauge reste affichée : le joueur a besoin de la voir remonter.
HudPresence.FULL = 0.995
-- Variation minimale qui compte comme un changement (évite le scintillement de la régénération pleine).
local EPSILON = 0.002

export type Input = {
	now: number,
	inCombat: boolean,
	armed: boolean,
	help: boolean,
	-- Page, dialogue ou cinématique ouverts : tout s'efface.
	covered: boolean,
	life: number?,
	energy: number?,
	-- Signature de la bourse et de l'expérience, et de l'objectif suivi : un changement les fait paraître.
	purse: string?,
	objective: string?,
}
export type Memory = {
	life: number?,
	energy: number?,
	purse: string?,
	objective: string?,
	vitalsUntil: number,
	purseUntil: number,
	objectiveUntil: number,
}
export type View = {
	vitals: boolean,
	purse: boolean,
	attack: boolean,
	skills: boolean,
	objective: boolean,
	minimap: boolean,
	mark: boolean,
}

function HudPresence.memory(): Memory
	return { vitalsUntil = 0, purseUntil = 0, objectiveUntil = 0 }
end

local function moved(before: number?, after: number?): boolean
	return before ~= nil and after ~= nil and math.abs(after - before) > EPSILON
end

-- Met la mémoire à jour et renvoie ce qui doit être visible. Une première valeur n'est pas un changement :
-- rien ne clignote à l'arrivée, sauf l'objectif, que le joueur doit lire une fois.
function HudPresence.step(memory: Memory, input: Input): View
	local now = input.now
	if moved(memory.life, input.life) or moved(memory.energy, input.energy) then
		memory.vitalsUntil = now + HudPresence.VITALS_HOLD
	end
	memory.life, memory.energy = input.life or memory.life, input.energy or memory.energy
	if input.purse ~= nil then
		if memory.purse ~= nil and memory.purse ~= input.purse then
			memory.purseUntil = now + HudPresence.PURSE_HOLD
		end
		memory.purse = input.purse
	end
	if input.objective ~= memory.objective then
		memory.objective = input.objective
		memory.objectiveUntil = if input.objective ~= nil
			then now + HudPresence.OBJECTIVE_HOLD
			else 0
	end
	if input.covered then
		return {
			vitals = false,
			purse = false,
			attack = false,
			skills = false,
			objective = false,
			minimap = false,
			mark = false,
		}
	end
	local low = (input.life ~= nil and input.life < HudPresence.FULL)
	return {
		vitals = input.inCombat or low or now < memory.vitalsUntil,
		purse = now < memory.purseUntil,
		-- Arme en main ou au dos : le bouton d'attaque reste, sinon on ne pourrait plus engager un combat.
		attack = input.armed,
		skills = input.inCombat,
		objective = input.objective ~= nil
			and not input.inCombat
			and (input.help or now < memory.objectiveUntil),
		minimap = input.help,
		mark = true,
	}
end

return HudPresence
