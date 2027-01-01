--!strict
-- La Fêlure côté joueur : un bandeau quand la lueur paraît puis quand les éclats tombent (avec la région et la
-- distance), le texte des invites de ramassage et la raison d'un refus. Aucune décision ici.

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Strings = require(Shared.data.Strings)
local Hazard = require(Shared.logic.Hazard)
local RemoteClient = require(script.Parent.RemoteClient)
local ServerConfig = require(Shared.data.ServerConfig)

-- Drapeau `gestesVie` : le corps ramasse. Éteint, rien n'est chargé et rien ne change.
local Geste = if (ServerConfig.features :: any).gestesVie == true
	then require(script.Parent.GesteVieController)
	else nil

local RiftController = {}

local SECONDS = 6
local GOLD = Color3.fromRGB(240, 210, 140)

local started = false
local banner: TextLabel? = nil
local token = 0

local function build(): TextLabel
	local screen = Instance.new("ScreenGui")
	screen.Name = "Felure"
	screen.ResetOnSpawn = false
	-- Au-dessus de l'alerte de région, qui occupe la même bande.
	screen.DisplayOrder = 2
	local box = Hazard.layout.message
	local text = Instance.new("TextLabel")
	text.Name = "Annonce"
	text.Position = UDim2.fromOffset(box.x, box.y)
	text.Size = UDim2.fromOffset(box.w, box.h)
	text.BackgroundColor3 = Color3.fromRGB(38, 34, 30)
	text.BackgroundTransparency = 0.2
	text.BorderSizePixel = 0
	text.Font = Enum.Font.GothamBold
	text.TextSize = 13
	text.TextColor3 = GOLD
	text.TextWrapped = true
	text.Visible = false
	text.Parent = screen
	screen.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	return text
end

local function show(text: string)
	local label = banner or build()
	banner = label
	label.Text = text
	label.Visible = true
	Players.LocalPlayer:SetAttribute("RiftVisible", true)
	token += 1
	local mine = token
	task.delay(SECONDS, function()
		if mine == token then
			label.Visible = false
			Players.LocalPlayer:SetAttribute("RiftVisible", false)
		end
	end)
end

local function distanceTo(x: number, z: number): number?
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root == nil then
		return nil
	end
	return math.floor(math.sqrt((root.Position.X - x) ^ 2 + (root.Position.Z - z) ^ 2) / 100 + 0.5)
		* 100
end

local function apply(payload: any)
	local rift = if typeof(payload) == "table" then payload.rift else nil
	if typeof(rift) ~= "table" then
		return
	end
	if typeof(rift.refus) == "string" then
		show(
			Strings.get(if rift.refus == "pris" then "felure_pris" else `felure_refus_{rift.refus}`)
		)
		return
	end
	if rift.phase ~= "signes" and rift.phase ~= "ouverte" then
		return
	end
	local text = Strings.get(
		if rift.phase == "signes" then "monde_felure_signes" else "monde_felure_ouverte"
	)
	if typeof(rift.region) == "string" then
		text = `{text}\n{Strings.get(`felure_region_{rift.region}`)}`
		local far = if typeof(rift.x) == "number" and typeof(rift.z) == "number"
			then distanceTo(rift.x, rift.z)
			else nil
		if far ~= nil then
			text = `{text} · {far} m`
		end
	end
	show(text)
end

function RiftController.start()
	if started then
		return
	end
	started = true
	if Geste ~= nil then
		ProximityPromptService.PromptTriggered:Connect(function(prompt: ProximityPrompt)
			if prompt.Name == "Ramasser" then
				Geste.jouer("ramasser")
			end
		end)
	end
	ProximityPromptService.PromptShown:Connect(function(prompt: ProximityPrompt)
		if
			prompt.Name == "Ramasser"
			and prompt.Parent ~= nil
			and prompt.Parent.Name == "EclatDeFelure"
		then
			prompt.ActionText = Strings.get("felure_ramasser")
			prompt.ObjectText = Strings.get("material_eclat_de_felure")
		end
	end)
	task.spawn(function()
		RemoteClient.listen("WorldNews", function(payload: any)
			local ok, err = pcall(apply :: any, payload)
			if not ok then
				warn("[RobloxForge] RiftController : " .. tostring(err))
			end
		end)
	end)
end

return RiftController
