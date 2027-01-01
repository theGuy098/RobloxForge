--!strict
-- Gestes propres aux compétences de classe (drapeau `animCompetences`). Les gestes sont calculés à
-- l'avance, un par image, dès que la classe et l'arme du joueur sont connues. Pour un autre joueur,
-- la première compétence vue garde l'ancienne pose pendant que les siennes se préparent.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AnimPlayer = require(script.Parent.AnimPlayer)
local GestesCompetences = require(Shared.logic.combat.GestesCompetences)
local ServerConfig = require(Shared.data.ServerConfig)
local SkillData = require(Shared.data.SkillData)
local State = require(script.Parent.Parent.State)
local VfxRules = require(Shared.logic.VfxRules)

local GestesClasse = {}

local lances: { [string]: boolean } = {}
local demarre = false

local function actif(): boolean
	return (ServerConfig.features :: any).animCompetences == true
end

local function preparer(classe: string, categorie: string)
	local cle = classe .. "/" .. categorie
	local liste = (SkillData.classes :: any)[classe]
	if lances[cle] or not liste then
		return
	end
	lances[cle] = true
	task.spawn(function()
		for _, skill in liste do
			local impact = VfxRules.timing(skill.animation.windup)
			GestesCompetences.build(skill.id, categorie, impact)
			task.wait()
		end
	end)
end

-- Joue le geste de la compétence `id` ; faux si l'appelant doit garder l'ancienne pose.
function GestesClasse.jouer(character: Model, id: string, windup: number): boolean
	local set = AnimPlayer.set(character)
	if not actif() or not set or not GestesCompetences.existe(id) then
		return false
	end
	local anim = GestesCompetences.pret(id, set.category, windup)
	if not anim then
		preparer(string.match(id, "^([%w_]+)%.") or "", set.category)
		return false
	end
	return AnimPlayer.play(character, anim, { fade = 0.05, tag = "combat" })
end

-- Surveille la classe et l'arme du joueur local.
function GestesClasse.start()
	if demarre or not actif() then
		return
	end
	demarre = true
	task.spawn(function()
		while true do
			local character = Players.LocalPlayer.Character
			local set = character and AnimPlayer.set(character)
			local classes = State.classes
			if set and classes and classes.classId then
				preparer(classes.classId, set.category)
			end
			task.wait(1)
		end
	end)
end

return GestesClasse
