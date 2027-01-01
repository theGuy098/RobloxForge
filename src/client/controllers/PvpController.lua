--!strict
-- Combat entre joueurs, côté joueur : l'entrée dans une zone, un refus, « en combat ». Un bandeau court, avec le
-- bouton du mode attaque, puis plus rien à l'écran. Le serveur décide de tout ; on n'envoie qu'un choix.
-- `PvpController.toggle()` (entrée de la roue du menu, drapeau « pvp ») change de mode à tout moment.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Textes = require(Shared.data.textes.Crime)
local Strings = require(Shared.data.Strings)
local RemoteClient = require(script.Parent.RemoteClient)
local HudCurtain = require(script.Parent.Parent.ui.HudCurtain)
local Theme = require(script.Parent.Parent.ui.Theme)
local ServerConfig = require(Shared.data.ServerConfig)

-- Drapeau `gestesVie` : la marque se sent. Éteint, rien n'est chargé et rien ne change.
local Geste = if (ServerConfig.features :: any).gestesVie == true
	then require(script.Parent.GesteVieController)
	else nil

local PvpController = {}

local SHOW_SECONDS = 5
local ZONES = { sure = true, gardee = true, sauvage = true }

local started = false
local zone = "sure"
local attack = false
local fighting = false
local screen: ScreenGui? = nil
local token = 0

local function text(key: string): string
	if Strings.has(key) then
		return Strings.get(key)
	end
	local pack: { [string]: string } = if Strings.getLanguage() == "en"
		then Textes.en
		else Textes.fr
	return pack[key] or ""
end

local function close()
	if screen then
		screen:Destroy()
		screen = nil
	end
end

local function show(lines: { string })
	close()
	local gui = Instance.new("ScreenGui")
	gui.Name = "Pvp"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 15
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	HudCurtain.add(gui)
	screen = gui

	local panel = Theme.frame(gui, Theme.colors.panel, UDim2.fromOffset(340, 0))
	panel.AutomaticSize = Enum.AutomaticSize.Y
	panel.AnchorPoint = Vector2.new(0.5, 0)
	panel.Position = UDim2.new(0.5, 0, 0, 64)
	Theme.corner(panel, 8)
	Theme.stroke(panel, Theme.colors.stroke, 2)
	Theme.padding(panel, 8)
	Theme.listLayout(panel, 6)
	for _, line in lines do
		local label = Theme.label(panel, line, 15)
		label.Size = UDim2.fromScale(1, 0)
		label.AutomaticSize = Enum.AutomaticSize.Y
		label.TextWrapped = true
		label.TextXAlignment = Enum.TextXAlignment.Center
	end
	-- En lieu sûr, le choix du mode ne sert à rien : pas de bouton.
	if zone ~= "sure" or attack then
		local button = Theme.button(
			panel,
			text(if attack then "crime_mode_paix" else "crime_mode_attaque"),
			Theme.colors.accent,
			UDim2.new(1, 0, 0, Theme.touchSize)
		)
		button.Activated:Connect(PvpController.toggle)
	end

	token += 1
	local mine = token
	task.delay(SHOW_SECONDS, function()
		if mine == token then
			close()
		end
	end)
end

local function zoneLine(): string
	return text("crime_zone_" .. zone)
end

local function onState(payload: any)
	if typeof(payload) ~= "table" or not ZONES[payload.zone] then
		return
	end
	local lines: { string } = {}
	local entered = payload.zone ~= zone
	local switched = (payload.hostile == true) ~= attack
	local began = payload.inCombat == true and not fighting
	zone, attack, fighting = payload.zone, payload.hostile == true, payload.inCombat == true
	-- La marque pique quand on passe en terre sauvage.
	if entered and zone == "sauvage" and Geste ~= nil then
		Geste.jouer("marque_pique")
	end
	if entered or switched then
		table.insert(lines, zoneLine())
	end
	if switched then
		table.insert(lines, text(if attack then "crime_mode_attaque" else "crime_mode_paix"))
	end
	if began then
		table.insert(lines, text("crime_en_combat"))
	end
	if typeof(payload.refusal) == "string" then
		table.insert(lines, text("crime_refus_" .. payload.refusal))
	end
	if #lines > 0 then
		show(lines)
	end
end

function PvpController.setHostile(value: boolean)
	RemoteClient.fire("PvpSetHostile", value)
end

function PvpController.toggle()
	PvpController.setHostile(not attack)
end

function PvpController.state(): (string, boolean, boolean)
	return zone, attack, fighting
end

function PvpController.start()
	if started then
		return
	end
	started = true
	task.spawn(function()
		RemoteClient.listen("PvpState", onState)
	end)
end

return PvpController
