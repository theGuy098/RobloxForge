--!strict
-- Atténuation de la musique pendant un dialogue ou une cinématique (logique pure, sans API Roblox).
--
-- Le jeu pose une cible entre 0 (musique pleine) et 1 (musique au plus bas) sur l'attribut « MusicDuck »
-- du joueur. Cette logique lisse la cible dans le temps : la baisse est assez rapide pour suivre la
-- réplique, le retour est plus lent pour que la musique ne remonte pas d'un coup à la fin de la scène.
-- La baisse n'est jamais totale : le gain plancher garde la musique audible sous la voix.

local DuckLogic = {}

-- Gain au plus bas : 0,3 = la musique reste à 30 % de son volume (environ −10 dB). Le plancher évite
-- un silence total, qui ferait croire à un arrêt de la musique.
DuckLogic.MIN_GAIN = 0.3
-- Temps pour passer de 0 à 1 (baisse) et de 1 à 0 (retour), en secondes. Le retour est plus long
-- que la baisse pour rester discret à la fin d'une réplique.
DuckLogic.ATTACK_SECONDS = 0.4
DuckLogic.RELEASE_SECONDS = 1.5
-- Un pas de temps plus long que cette valeur (onglet figé, pause du jeu) est ramené à elle : la
-- musique ne doit pas basculer d'un bloc après une longue interruption.
DuckLogic.MAX_STEP_SECONDS = 0.5

local function finite(value: any): boolean
	return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

-- Cible issue de la valeur brute de l'attribut : un nombre entre 0 et 1. Absent, NaN, infini ou
-- texte : 0, c'est-à-dire aucune atténuation.
function DuckLogic.target(raw: any): number
	if not finite(raw) then
		return 0
	end
	return math.clamp(raw, 0, 1)
end

-- Avance le niveau (0 à 1) vers la cible pendant `dt` secondes. Ne dépasse jamais la cible.
-- Un `dt` invalide ou nul ne fait rien évoluer.
function DuckLogic.step(level: any, target: any, dt: any): number
	local current = if finite(level) then math.clamp(level :: number, 0, 1) else 0
	local goal = DuckLogic.target(target)
	local elapsed = if finite(dt) and (dt :: number) > 0
		then math.min(dt :: number, DuckLogic.MAX_STEP_SECONDS)
		else 0
	if current < goal then
		return math.min(goal, current + elapsed / DuckLogic.ATTACK_SECONDS)
	elseif current > goal then
		return math.max(goal, current - elapsed / DuckLogic.RELEASE_SECONDS)
	end
	return current
end

-- Gain linéaire à appliquer à la musique pour un niveau donné : 1 sans atténuation, MIN_GAIN au plus bas.
function DuckLogic.gain(level: any): number
	local current = if finite(level) then math.clamp(level :: number, 0, 1) else 0
	return 1 - current * (1 - DuckLogic.MIN_GAIN)
end

return DuckLogic
