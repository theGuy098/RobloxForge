--!strict
-- Atténuation de la musique pendant les dialogues et les cinématiques (côté client).
--
-- Le contrôle de dialogue ou de cinématique pose l'attribut « MusicDuck » du joueur local (0 à 1). Ce
-- contrôleur lit la cible, la lisse avec DuckLogic et expose le gain à appliquer à la musique. Sans
-- attribut, la cible vaut 0 et le gain vaut 1 : le module reste sans effet tant que personne ne le
-- demande. MusicController ne lit pas encore ce gain : l'abonnement est décrit dans
-- docs/rapports_agents/W13_T1_audio.md.
--
-- Pas de dépendance dure : aucune erreur de ce module ne doit toucher la musique ou le reste du jeu.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local DuckLogic = require(Shared.logic.DuckLogic)

local MusicDuck = {}

-- Nom de l'attribut du joueur local, lu par ce module et posé par les dialogues et cinématiques.
MusicDuck.ATTRIBUTE = "MusicDuck"

-- Période de lissage, en secondes : assez courte pour suivre le début d'une réplique à l'oreille.
local TICK = 0.1

local localPlayer = Players.LocalPlayer
local target = 0
local level = 0
local started = false

-- Gain linéaire à multiplier au volume de la musique : 1 hors atténuation, DuckLogic.MIN_GAIN au plus bas.
function MusicDuck.gain(): number
	return DuckLogic.gain(level)
end

-- Niveau courant (0 à 1), utile au débogage et aux tests.
function MusicDuck.level(): number
	return level
end

function MusicDuck.start()
	if started then
		return
	end
	started = true

	target = DuckLogic.target(localPlayer:GetAttribute(MusicDuck.ATTRIBUTE))
	local ok, reason = pcall(function()
		localPlayer:GetAttributeChangedSignal(MusicDuck.ATTRIBUTE):Connect(function()
			target = DuckLogic.target(localPlayer:GetAttribute(MusicDuck.ATTRIBUTE))
		end)
	end)
	if not ok then
		warn(
			"[MusicDuck] attribut « "
				.. MusicDuck.ATTRIBUTE
				.. " » non suivi : "
				.. tostring(reason)
		)
	end

	task.spawn(function()
		while true do
			-- task.wait rend le temps réellement écoulé : le lissage suit le temps réel, même si le tick dérive.
			local dt = task.wait(TICK)
			level = DuckLogic.step(level, target, dt)
		end
	end)
end

return MusicDuck
