--!strict
-- Poses rigides d'un modèle entier (monstre importé) : idle, marche, course, préparation, attaques 1 à 3.
-- ANCIEN MOTEUR : MonsterVisuals ne l'utilise plus (remplacé par shared/logic/monstres/Poses et
-- client/controllers/monstres/Lecteur, qui lisent le contrat d'attributs de MonsterService).
-- Conservé tant que personne n'a décidé de le supprimer.
-- Pur calcul : renvoie un décalage CFrame à appliquer au modèle à l'instant t (secondes depuis le début de l'état).
-- Les pièces secondaires (rôles detail, second, sombre, ivoire) ont une phase décalée pour ne pas bouger en bloc.

local ModelPoses = {}

local TAU = math.pi * 2
local PI = math.pi

-- Durée des états ponctuels. Un état absent de cette table boucle ou tient (idle, walk, run, windup).
local DURATION: { [string]: number } = {
	attack1 = 0.5,
	attack2 = 0.6,
	attack3 = 0.9,
}

local PHASE: { [string]: number } = {
	detail = 0.25,
	second = 0.5,
	sombre = 0.5,
	ivoire = 0.15,
}

function ModelPoses.phaseOf(role: string): number
	return PHASE[role] or 0
end

function ModelPoses.duration(state: string): number?
	return DURATION[state]
end

function ModelPoses.offset(state: string, t: number, phase: number): CFrame
	local p = phase * TAU
	if state == "walk" then
		local s = math.sin(t * TAU / 0.9 + p)
		return CFrame.new(0, math.abs(s) * 0.35, 0) * CFrame.Angles(0, 0, s * 0.06)
	elseif state == "run" then
		local s = math.sin(t * TAU / 0.45 + p)
		return CFrame.new(0, math.abs(s) * 0.7, 0) * CFrame.Angles(-0.18, 0, s * 0.1)
	elseif state == "windup" then
		-- Préparation : le monstre se soulève et se cambre en arrière, puis tient la pose.
		local k = math.clamp(t / 0.8, 0, 1)
		k = k * k * (3 - 2 * k)
		return CFrame.new(0, 0.4 * k, 0) * CFrame.Angles(-0.35 * k, 0, 0)
	elseif state == "attack1" then
		-- Coup de tête : fonce d'un bond puis revient.
		local k = math.clamp(t / DURATION.attack1, 0, 1)
		local push = math.sin(PI * k)
		return CFrame.new(0, 0, -3.5 * push) * CFrame.Angles(0.4 * push, 0, 0)
	elseif state == "attack2" then
		-- Coup latéral : balayage horizontal.
		local k = math.clamp(t / DURATION.attack2, 0, 1)
		local swing = math.sin(PI * k)
		return CFrame.new(1.5 * swing, 0, 0) * CFrame.Angles(0, -0.6 * swing, 0)
	elseif state == "attack3" then
		-- Écrasement : se soulève, s'abat sur le sol, puis remonte.
		local k = math.clamp(t / DURATION.attack3, 0, 1)
		local y
		if k < 0.35 then
			y = 2.5 * (k / 0.35)
		elseif k < 0.55 then
			y = 2.5 - 3.5 * ((k - 0.35) / 0.2)
		else
			y = -1 + (k - 0.55) / 0.45
		end
		return CFrame.new(0, y, 0) * CFrame.Angles(0.25 * math.sin(PI * k), 0, 0)
	end
	-- idle (et état inconnu) : respiration lente.
	local s = math.sin(t * TAU / 2.4 + p)
	return CFrame.new(0, s * 0.12, 0)
end

return ModelPoses
