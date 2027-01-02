--!strict
-- Bannière d'une ville attaquée (remote WorldNews) : les signes la veille, puis pendant l'assaut la porte
-- visée, la vague, l'état de la porte et la distance. WorldEventController ne lit pas WorldNews.
-- Démarrage (drapeaux `worldState` et `cityAttacks`) : AssautBanniere.start().

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CarteNoms = require(Shared.data.carte.CarteNoms)
local CityAttackData = require(Shared.data.CityAttackData)
local HudLayout = require(Shared.logic.HudLayout)
local Strings = require(Shared.data.Strings)
local Textes = require(Shared.data.textes.Chantier)
local Monde = require(Shared.data.textes.Monde)
local RemoteClient = require(script.Parent.Parent.controllers.RemoteClient)
local HudCurtain = require(script.Parent.HudCurtain)
local Theme = require(script.Parent.Theme)
local TouchMode = require(script.Parent.TouchMode)

local AssautBanniere = {}

local HEIGHT = 44
local started = false

local function T(key: string, ...: any): string
	local english = Strings.getLanguage() == "en"
	local pack: { [string]: string } = if english then Textes.en else Textes.fr
	local world: { [string]: string } = if english then Monde.en else Monde.fr
	local template = pack[key] or world[key] or key
	return if select("#", ...) == 0 then template else string.format(template, ...)
end

local function townName(id: string): string
	for _, place in CarteNoms.villes do
		if place.id == id then
			return if Strings.getLanguage() == "en" then place.en else place.fr
		end
	end
	return id
end

-- Texte pour une annonce d'attaque, ou nil s'il n'y a rien à montrer. `from` : position du joueur.
function AssautBanniere.textOf(attack: any, from: Vector3?): string?
	if attack.phase == "signes" then
		local sign = attack.signs[#attack.signs]
		return if sign ~= nil then `{townName(attack.town)} : {T("monde_signe_" .. sign)}` else nil
	end
	if attack.phase ~= "assaut" then
		return nil
	end
	if attack.lost then
		return T("assaut_tombee", townName(attack.town))
	end
	local text = T("assaut_attaque", townName(attack.town))
	local door = attack.door
	if door == nil or attack.wave == nil then
		return text
	end
	local name = T("assaut_porte_" .. door.id)
	local gate = math.ceil((attack.gate or 0) / CityAttackData.GATE_HEALTH * 100)
	local detail = T("assaut_detail", name, math.max(1, attack.wave), gate)
	if from ~= nil then
		local distance = math.sqrt((from.X - door.x) ^ 2 + (from.Z - door.z) ^ 2)
		-- Loin de la porte : la distance compte plus que l'état de la porte.
		if distance > 60 then
			detail = T("assaut_distance", name, math.floor(distance / 10) * 10)
		end
	end
	return text .. "\n" .. detail
end

function AssautBanniere.start()
	if started then
		return
	end
	started = true
	local player = Players.LocalPlayer
	local touch = TouchMode.isTouch()
	local gui = Instance.new("ScreenGui")
	gui.Name = "AssautBanniere"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 3
	gui.Parent = player:WaitForChild("PlayerGui")
	HudCurtain.add(gui)

	local holder = Theme.frame(gui, Theme.night.panel, UDim2.new(0.42, 0, 0, HEIGHT))
	local top = if touch then HudLayout.band.top else 62
	if touch then
		holder.Position = UDim2.fromOffset(HudLayout.band.left, top)
		holder.Size = UDim2.fromOffset(HudLayout.band.width, HEIGHT)
	else
		holder.AnchorPoint = Vector2.new(0.5, 0)
		holder.Position = UDim2.new(0.5, 0, 0, top)
	end
	holder.BackgroundTransparency = 0.3
	holder.Visible = false
	Theme.corner(holder, 10)
	Theme.stroke(holder, Theme.night.bad, 2)

	local label = Theme.label(holder, "", 15, Theme.night.text)
	label.Size = UDim2.new(1, -16, 1, 0)
	label.Position = UDim2.fromOffset(8, 0)
	label.AutomaticSize = Enum.AutomaticSize.None
	label.TextXAlignment = Enum.TextXAlignment.Center
	label.TextScaled = true
	local limit = Instance.new("UITextSizeConstraint")
	limit.MinTextSize = 12
	limit.MaxTextSize = 16
	limit.Parent = label

	local attack: any = nil
	local function render()
		local text: string? = nil
		if attack ~= nil then
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
			text = AssautBanniere.textOf(attack, if root then root.Position else nil)
		end
		holder.Visible = text ~= nil
		if text ~= nil then
			label.Text = text
		end
		player:SetAttribute("AssautVisible", text ~= nil)
		-- Sous le bandeau d'un boss ou d'un butin déjà affiché, jamais dessus.
		local below = false
		for _, name in HudLayout.BANNER_ATTRIBUTES do
			-- Si la liste nomme un jour cette bannière, seuls les bandeaux placés avant elle la repoussent.
			if name == "AssautVisible" then
				break
			end
			below = below or player:GetAttribute(name) == true
		end
		local y = if below then top + HEIGHT + 4 else top
		holder.Position = if touch
			then UDim2.fromOffset(HudLayout.band.left, y)
			else UDim2.new(0.5, 0, 0, y)
	end

	RemoteClient.listen("WorldNews", function(payload: any)
		if type(payload) == "table" and type(payload.attack) == "table" then
			attack = payload.attack
			render()
		end
	end)
	task.spawn(function()
		while true do
			task.wait(1)
			if attack ~= nil then
				render()
			end
		end
	end)
end

return AssautBanniere
