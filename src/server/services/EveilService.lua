--!strict
-- Éveil au niveau 100 (drapeau `eveil`, éteint). Le serveur seul compte : les monstres abattus
-- (ProgressionService.onKill) et les donjons de haut niveau gagnés (fait `dungeonCleared` transmis par GameEvents),
-- avec la famille de l'arme tenue. Il pose les attributs lus par le combat et l'aura visible. NON VÉRIFIÉ EN STUDIO.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Data = require(Shared.data.EveilData)
local ServerConfig = require(Shared.data.ServerConfig)
local Logic = require(Shared.logic.Eveil)
local DungeonFiches = require(script.Parent.Parent.donjons.DungeonFiches) :: any
local DataService = require(script.Parent.Parent.persistence.DataService)
local GestureService = require(script.Parent.GestureService)
local ProgressionService = require(script.Parent.ProgressionService)
local RemoteService = require(script.Parent.Parent.remotes.RemoteService)

local EveilService = {}

local AURA = "EveilAura"
local started = false

-- Donjons qui comptent : ceux dont le niveau maximal atteint Data.dungeonLevel.
local dungeons: { [string]: boolean } = {}
for _, fiche in DungeonFiches.list do
	if fiche.levelMax >= Data.dungeonLevel then
		dungeons[fiche.id] = true
	end
end
EveilService.dungeons = dungeons

local function familyOf(player: Player): string?
	local character = player.Character
	local family = character and character:GetAttribute("WeaponCategory")
	return if type(family) == "string" then family else nil
end

local function aura(character: Model, voie: any)
	local root = character:FindFirstChild("HumanoidRootPart")
	if root == nil then
		return
	end
	local old = root:FindFirstChild(AURA)
	if old ~= nil then
		old:Destroy()
	end
	if voie == nil then
		return
	end
	local color = Color3.fromRGB(voie.color[1], voie.color[2], voie.color[3])
	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = AURA
	emitter.Color = ColorSequence.new(color)
	emitter.Rate = 5
	emitter.Lifetime = NumberRange.new(0.8, 1.4)
	emitter.Speed = NumberRange.new(0.5, 1.5)
	emitter.Size = NumberSequence.new(0.25)
	emitter.LightEmission = 0.8
	emitter.Parent = root
end

-- (Re)pose les attributs : arrivée, changement d'arme, voie choisie.
function EveilService.apply(player: Player)
	local data: any = DataService.get(player)
	if data == nil then
		return
	end
	for _, trial in Data.trials do
		for _, family in trial.families do
			local degats, garde = Logic.bonus(data, family)
			player:SetAttribute(Data.damageAttribute .. family, if degats > 0 then degats else nil)
			player:SetAttribute(Data.guardAttribute .. family, if garde > 0 then garde else nil)
		end
	end
	local character = player.Character
	if character ~= nil then
		local trial = Logic.trialOf(familyOf(player))
		local id = trial and Logic.chosen(data, trial.id)
		character:SetAttribute(Data.auraAttribute, if id then `{trial.id}:{id}` else nil)
		-- Décor seulement : une erreur d'affichage n'empêche jamais les bonus.
		pcall(aura, character, Logic.voie(id))
	end
end

local function finished(player: Player, id: string?)
	if id ~= nil then
		RemoteService.push(player, "EveilAvis", { essai = id })
	end
end

local function killed(player: Player, monsterLevel: number)
	local data: any = DataService.get(player)
	if data ~= nil then
		finished(player, (Logic.kill(data, familyOf(player), monsterLevel)))
	end
end

-- Appelé par GameEvents pour chaque fait de jeu ; seul un donjon de haut niveau gagné compte.
function EveilService.receive(player: Player, eventName: string, payload: any)
	if not started or eventName ~= "dungeonCleared" or type(payload) ~= "table" then
		return
	end
	local data: any = DataService.get(player)
	if data ~= nil and dungeons[payload.target] then
		finished(player, (Logic.clear(data, familyOf(player))))
	end
end

local function view(player: Player, reason: string?): any
	local data: any = DataService.get(player)
	if data == nil then
		return { ok = false, reason = "indisponible" }
	end
	local essais = {}
	for _, trial in Data.trials do
		local kills, clears = Logic.progress(data, trial.id)
		table.insert(essais, {
			id = trial.id,
			kills = kills,
			clears = clears,
			voie = Logic.chosen(data, trial.id),
		})
	end
	return {
		ok = reason == nil,
		reason = reason,
		vue = { level = data.level, essais = essais, held = familyOf(player) },
	}
end

local function watch(player: Player)
	local function watchCharacter(character: Model)
		character:GetAttributeChangedSignal("WeaponCategory"):Connect(function()
			EveilService.apply(player)
		end)
		EveilService.apply(player)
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
		EveilService.apply(player)
	end)
end

function EveilService.start()
	if started or (ServerConfig.features :: any).eveil ~= true then
		return
	end
	started = true
	ProgressionService.onKill(killed)
	RemoteService.on("EveilEtat", function(player: Player): any
		return view(player)
	end)
	RemoteService.on("EveilChoisir", function(player: Player, id: string, voie: string): any
		local data: any = DataService.get(player)
		if data == nil then
			return { ok = false, reason = "indisponible" }
		end
		local reason = Logic.choose(data, id, voie)
		if reason == nil then
			EveilService.apply(player)
			pcall(GestureService.show, player, Data.gesture)
		end
		return view(player, reason)
	end)
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
end

return EveilService
