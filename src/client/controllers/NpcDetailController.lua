--!strict
-- Niveau de détail des PNJ côté client : au-delà de 60 studs, et au-delà des 12 plus proches sur téléphone, les pièces
-- d'yeux et les accessoires sont masqués (LocalTransparencyModifier : rien n'est modifié pour les autres joueurs ni
-- sur le serveur). Les pièces portent l'attribut Lod ("eyes" ou "accessory"), posé par NpcAssembler.
-- Aucune écriture vers le serveur ; tout est sous pcall.

local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local NpcDetail = require(Shared.logic.NpcDetail)

local NpcDetailController = {}

local REFRESH_SECONDS = 0.5

local started = false
local connection: RBXScriptConnection? = nil
local levels: { [Model]: NpcDetail.Level } = {}

local function isTouch(): boolean
	return UserInputService.PreferredInput == Enum.PreferredInput.Touch
end

-- Applique un niveau à toutes les pièces à détail d'un PNJ.
local function apply(model: Model, level: NpcDetail.Level)
	local hidden = if level == "light" then 1 else 0
	for _, item in model:GetChildren() do
		if item:IsA("BasePart") and item:GetAttribute("Lod") ~= nil then
			item.LocalTransparencyModifier = hidden
		end
	end
end

local function refresh()
	local folder = Workspace:FindFirstChild("Npcs")
	local camera = Workspace.CurrentCamera
	if folder == nil or camera == nil then
		return
	end
	local distances: { [Model]: number } = {}
	for _, model in folder:GetChildren() do
		if model:IsA("Model") then
			distances[model] = (model:GetPivot().Position - camera.CFrame.Position).Magnitude
		end
	end
	local config = if isTouch() then NpcDetail.MOBILE else NpcDetail.DEFAULT
	local plan = NpcDetail.plan(distances, config, levels)
	for model, level in plan do
		if levels[model] ~= level then
			apply(model, level)
		end
	end
	levels = plan :: any
end

function NpcDetailController.start()
	if started then
		return
	end
	started = true
	local elapsed = REFRESH_SECONDS
	connection = RunService.Heartbeat:Connect(function(delta: number)
		elapsed += delta
		if elapsed < REFRESH_SECONDS then
			return
		end
		elapsed = 0
		local ok, err = pcall(function(): any
			refresh()
			return nil
		end)
		if not ok then
			warn("[RobloxForge] NpcDetailController : " .. tostring(err))
		end
	end)
	-- Un PNJ qui apparaît n'a pas encore de niveau : le prochain passage le traite (levels[model] == nil).
end

function NpcDetailController.stop()
	if connection ~= nil then
		connection:Disconnect()
		connection = nil
	end
	for model in levels do
		pcall(function(): any
			apply(model, "full")
			return nil
		end)
	end
	table.clear(levels)
	started = false
end

return NpcDetailController
