--!strict
-- Devant un donjon : remplace, chez ce joueur, les trois pierres à toucher par un seul repère « Voir le donjon » qui
-- ouvre la fenêtre. Dedans : un bouton pour sortir. Démarré par DungeonController (drapeau `dungeons`).

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Strings = require(Shared.data.Strings)
local Vitrine = require(Shared.data.donjons.Vitrine)
local RemoteClient = require(script.Parent.RemoteClient)
local State = require(script.Parent.State)
local SocialController = require(script.Parent.SocialController)
local FenetreDonjon = require(script.Parent.Parent.ui.FenetreDonjon)

local FenetreDonjonController = {}

local PROMPT_TAG = "DonjonRepere"
local LOCAL_NAME = "VoirDonjon"
local AWAY = 24 -- studs : la fenêtre se ferme quand on s'éloigne

local started = false

local function ficheOf(prompt: Instance): any
	local key = prompt:GetAttribute("DonjonAction")
	for _, fiche in Vitrine do
		if fiche.nameKey == key then
			return fiche
		end
	end
	return nil
end

local function alive(): (boolean, BasePart?)
	local character = Players.LocalPlayer.Character
	local humanoid = if character ~= nil then character:FindFirstChildOfClass("Humanoid") else nil
	local root = if character ~= nil then character:FindFirstChild("HumanoidRootPart") else nil
	return humanoid ~= nil and humanoid.Health > 0, root :: BasePart?
end

local function enter(id: string, difficulty: string): string?
	local ok, result = RemoteClient.invoke("DungeonEnter", id, difficulty)
	if not ok or type(result) ~= "table" then
		return Strings.get("fdonjon_echec")
	end
	if result.ok == true then
		return nil
	end
	local key = "donjon_refus_" .. tostring(result.reason)
	return Strings.get(if Strings.has(key) then key else "donjon_refus_place")
end

local function leave(reason: string): boolean
	local ok, result = RemoteClient.invoke("DungeonLeave", reason)
	return ok and type(result) == "table" and result.ok == true
end

local function open(fiche: any, stone: Instance)
	local living = alive()
	if not living then
		return
	end
	local party = SocialController.getParty()
	local size = if party.inParty then #party.members else 0
	FenetreDonjon.open({
		nameKey = fiche.nameKey,
		levelMin = fiche.levelMin,
		materials = fiche.materials,
		party = size,
		blocked = function(): string?
			-- En groupe, on peut rejoindre des amis déjà en bas sans avoir le niveau : le serveur tranche.
			local level = if State.player ~= nil then State.player.level else nil
			if size == 0 and type(level) == "number" and level < fiche.levelMin then
				return Strings.get("fdonjon_niveau_requis", fiche.levelMin)
			end
			return nil
		end,
		enter = function(difficulty: string): string?
			return enter(fiche.id, difficulty)
		end,
	})
	task.spawn(function()
		while FenetreDonjon.isOpen() do
			local still, root = alive()
			local away = root ~= nil
				and stone:IsA("BasePart")
				and (root.Position - stone.Position).Magnitude > AWAY
			if not still or away or stone.Parent == nil then
				FenetreDonjon.close()
				break
			end
			task.wait(0.25)
		end
	end)
end

-- Une pierre d'entrée (celle du milieu, « normale ») reçoit le repère local ; les repères du serveur se taisent.
local function adopt(prompt: Instance)
	if not prompt:IsA("ProximityPrompt") or prompt.Name == LOCAL_NAME then
		return
	end
	local object = prompt:GetAttribute("DonjonObjet")
	local fiche = ficheOf(prompt)
	local stone = prompt.Parent
	if fiche == nil or stone == nil then
		return
	end
	if object == "donjon_histoire" or object == "donjon_heroique" then
		prompt.Enabled = false
	elseif object == "donjon_normale" and stone:FindFirstChild(LOCAL_NAME) == nil then
		local view = Instance.new("ProximityPrompt")
		view.Name = LOCAL_NAME
		view.ActionText = Strings.get("fdonjon_voir")
		view.ObjectText = Strings.get(fiche.nameKey)
		view.HoldDuration = 0
		view.MaxActivationDistance = 16
		view.RequiresLineOfSight = false
		view.Parent = stone
		view.Triggered:Connect(function()
			open(fiche, stone)
		end)
		prompt.Enabled = false
	end
end

local function onState(payload: any)
	local inside = type(payload) == "table" and payload.closed ~= true
	if inside then
		FenetreDonjon.close()
	end
	FenetreDonjon.setInside(inside, leave)
end

-- Pour les tests : le même geste que l'arrivée d'un repère.
FenetreDonjonController.adopt = adopt

function FenetreDonjonController.start()
	if started then
		return
	end
	started = true
	for _, prompt in CollectionService:GetTagged(PROMPT_TAG) do
		adopt(prompt)
	end
	CollectionService:GetInstanceAddedSignal(PROMPT_TAG):Connect(adopt)
	task.spawn(function()
		RemoteClient.listen("DungeonState", function(payload: any)
			local ok, err = (pcall :: any)(onState, payload)
			if not ok then
				warn(`[RobloxForge] FenetreDonjonController : {tostring(err)}`)
			end
		end)
	end)
end

return FenetreDonjonController
