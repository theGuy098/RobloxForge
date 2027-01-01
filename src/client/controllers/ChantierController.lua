--!strict
-- Grands chantiers côté client : inscrit la page et pose une invite « Voir le chantier » sur chaque site et au
-- centre de chaque ville (les caisses s'y prennent). L'invite suit la hauteur du joueur : pas besoin de modèle.
-- Démarrage (drapeaux `worldState` et `chantiers`) : ChantierController.start().

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ChantierData = require(Shared.data.ChantierData)
local RegionMap = require(Shared.data.RegionMap)
local Strings = require(Shared.data.Strings)
local Textes = require(Shared.data.textes.Chantier)
local ChantierPage = require(script.Parent.Parent.ui.pages.ChantierPage)
local PageManager = require(script.Parent.Parent.ui.PageManager)

local ChantierController = {}

local PROMPT_DISTANCE = 14
local NEAR = 120

type Spot = { x: number, z: number, chantier: string?, reach: number, part: BasePart? }

local started = false

local function spots(): { Spot }
	local list: { Spot } = {}
	for _, chantier in ChantierData.list do
		table.insert(list, {
			x = chantier.x,
			z = chantier.z,
			chantier = chantier.id,
			reach = ChantierData.REACH * 0.8,
		})
	end
	for _, town in RegionMap.towns do
		local taken = false
		for _, chantier in ChantierData.list do
			taken = taken or (chantier.x - town.x) ^ 2 + (chantier.z - town.z) ^ 2 < NEAR * NEAR
		end
		if town.kind ~= "camp" and not taken then
			table.insert(list, { x = town.x, z = town.z, reach = PROMPT_DISTANCE })
		end
	end
	return list
end

local function makePart(spot: Spot): BasePart
	local part = Instance.new("Part")
	part.Name = "InviteChantier"
	part.Size = Vector3.new(1, 1, 1)
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Transparency = 1
	local prompt = Instance.new("ProximityPrompt")
	local pack = if Strings.getLanguage() == "en" then Textes.en else Textes.fr
	prompt.ActionText = pack.chantier_invite
	prompt.MaxActivationDistance = spot.reach
	prompt.RequiresLineOfSight = false
	prompt.Triggered:Connect(function()
		ChantierPage.open(spot.chantier)
	end)
	prompt.Parent = part
	part.Parent = Workspace
	return part
end

function ChantierController.start()
	if started then
		return
	end
	started = true
	local player = Players.LocalPlayer
	local gui = player:WaitForChild("PlayerGui"):WaitForChild("Hud") :: ScreenGui
	PageManager.register(gui, ChantierPage.id, ChantierPage.titleKey, ChantierPage.build)
	ChantierPage.hook()
	local list = spots()
	task.spawn(function()
		while true do
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if root ~= nil then
				local position = root.Position
				for _, spot in list do
					local near = (position.X - spot.x) ^ 2 + (position.Z - spot.z) ^ 2
						<= NEAR * NEAR
					if near then
						local part = spot.part or makePart(spot)
						spot.part = part
						part.CFrame = CFrame.new(spot.x, position.Y, spot.z)
					elseif spot.part then
						spot.part:Destroy()
						spot.part = nil
					end
				end
			end
			task.wait(1)
		end
	end)
end

return ChantierController
