--!strict
-- Atténuation de la musique quand on parle (côté client).
--
-- La musique baisse tant que la fenêtre de dialogue est ouverte (ScreenGui « Dialogue » de DialoguePanel), ou quand
-- une scène pose l'attribut « MusicDuck » du joueur local (0 à 1). La cible est lissée avec DuckLogic ;
-- MusicController multiplie son volume par `gain()`.
--
-- Pas de dépendance dure : aucune erreur de ce module ne doit toucher la musique ou le reste du jeu.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local DuckLogic = require(Shared.logic.DuckLogic)
local SonMixage = require(script.Parent.SonMixage)

local MusicDuck = {}

-- Nom de l'attribut du joueur local, lu par ce module et posé par les dialogues et cinématiques.
MusicDuck.ATTRIBUTE = "MusicDuck"

-- Période de lissage, en secondes : assez courte pour suivre le début d'une réplique à l'oreille.
local TICK = 0.1

local localPlayer = Players.LocalPlayer
local target = 0

-- La fenêtre de dialogue est le seul cadre de ce ScreenGui qui porte un bouton (sa croix) ; l'avis passager n'en a pas.
local function talking(): boolean
	local playerGui = localPlayer:FindFirstChild("PlayerGui")
	local gui = if playerGui then playerGui:FindFirstChild("Dialogue") else nil
	if gui == nil then
		return false
	end
	for _, child in gui:GetChildren() do
		if
			child:IsA("GuiObject")
			and child.Visible
			and child:FindFirstChildWhichIsA("GuiButton") ~= nil
		then
			return true
		end
	end
	return false
end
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
			local low = talking() or SonMixage.announcing()
			level = DuckLogic.step(level, if low then 1 else target, dt)
		end
	end)
end

return MusicDuck
