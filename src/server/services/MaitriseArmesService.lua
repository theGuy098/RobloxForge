--!strict
-- Maîtrise d'arme (drapeau `maitriseArmes`). Le serveur seul compte : chaque monstre abattu (ProgressionService.onKill,
-- donc jamais un mannequin) fait progresser la famille de l'arme tenue. Il pose ensuite deux attributs : la traînée
-- choisie sur le personnage, le petit bonus de dégâts sur le joueur. NON VÉRIFIÉ EN STUDIO.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Data = require(Shared.data.MaitriseArmesData)
local ServerConfig = require(Shared.data.ServerConfig)
local Mastery = require(Shared.logic.Mastery)
local Logic = require(Shared.logic.MaitriseArmes)
local DataService = require(script.Parent.Parent.persistence.DataService)
local ProgressionService = require(script.Parent.ProgressionService)
local RemoteService = require(script.Parent.Parent.remotes.RemoteService)

local MaitriseArmesService = {}

local started = false

local function familyOf(player: Player): string?
	local character = player.Character
	local family = character and character:GetAttribute("WeaponCategory")
	return if type(family) == "string" then family else nil
end

-- (Re)pose les attributs : arrivée, changement d'arme, niveau gagné, choix d'une traînée.
function MaitriseArmesService.apply(player: Player)
	local data: any = DataService.get(player)
	if data == nil then
		return
	end
	for _, family in Data.order do
		local bonus = Logic.damageBonus(Logic.entry(data, family).level)
		player:SetAttribute(Data.damageAttribute .. family, if bonus > 0 then bonus else nil)
	end
	local salute = Logic.best(data) >= Data.saluteLevel
	player:SetAttribute("Geste_" .. Data.saluteEmote, if salute then true else nil)
	local character = player.Character
	if character ~= nil then
		local family = familyOf(player)
		local trail = if family then Logic.entry(data, family).trainee else nil
		character:SetAttribute(Data.trailAttribute, trail)
	end
end

local function killed(player: Player, monsterLevel: number)
	local data: any = DataService.get(player)
	local family = familyOf(player)
	if data == nil or family == nil then
		return
	end
	local _, gained = Logic.kill(data, family, monsterLevel)
	if gained > 0 then
		MaitriseArmesService.apply(player)
		RemoteService.push(player, "MaitriseArmesAvis", {
			family = family,
			level = Logic.entry(data, family).level,
		})
	end
end

local function view(player: Player, reason: string?): any
	local data: any = DataService.get(player)
	if data == nil then
		return { ok = false, reason = "indisponible" }
	end
	local families = {}
	for _, id in Data.order do
		local entry = Logic.entry(data, id)
		table.insert(families, {
			id = id,
			level = entry.level,
			xp = entry.xp,
			need = Mastery.xpFor(entry.level),
			trail = entry.trainee or "origine",
		})
	end
	return {
		ok = reason == nil,
		reason = reason,
		vue = { families = families, held = familyOf(player), best = Logic.best(data) },
	}
end

local function watch(player: Player)
	local function watchCharacter(character: Model)
		character:GetAttributeChangedSignal("WeaponCategory"):Connect(function()
			MaitriseArmesService.apply(player)
		end)
		MaitriseArmesService.apply(player)
	end
	player.CharacterAdded:Connect(watchCharacter)
	if player.Character ~= nil then
		task.spawn(watchCharacter, player.Character)
	end
	-- Le profil arrive parfois après le personnage.
	task.spawn(function()
		local waited = 0
		while DataService.get(player) == nil and waited < 30 do
			waited += task.wait(1)
		end
		MaitriseArmesService.apply(player)
	end)
end

function MaitriseArmesService.start()
	if started or (ServerConfig.features :: any).maitriseArmes ~= true then
		return
	end
	started = true
	ProgressionService.onKill(killed)
	RemoteService.on("MaitriseArmesEtat", function(player: Player): any
		return view(player)
	end)
	RemoteService.on(
		"MaitriseArmesTrainee",
		function(player: Player, family: string, id: string): any
			local data: any = DataService.get(player)
			if data == nil then
				return { ok = false, reason = "indisponible" }
			end
			local reason = Logic.choose(data, family, id)
			if reason == nil then
				MaitriseArmesService.apply(player)
			end
			return view(player, reason)
		end
	)
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
end

return MaitriseArmesService
