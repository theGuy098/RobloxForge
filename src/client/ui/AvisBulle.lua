--!strict
-- Bulle d'avis : une phrase et deux boutons sous le pouce, une à la fois, qui s'efface seule. Sans réponse, rien
-- n'est envoyé (l'offre expire sur le serveur). Elle prend la bande des bandeaux (HudLayout.band) et attend quand
-- un boss, un butin, une page, la roue ou une scène occupe l'écran. L'attribut « AvisVisible » du joueur permet aux
-- autres bandeaux de lui céder la place (HudLayout.BANNER_ATTRIBUTES).
--
--   AvisBulle.push({ id = "...", text = "...", accept = f, refuse = f, seconds = 30 })
--   AvisBulle.remove(id)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AvisFile = require(Shared.logic.AvisFile)
local HudLayout = require(Shared.logic.HudLayout)
local Strings = require(Shared.data.Strings)
local HudCurtain = require(script.Parent.HudCurtain)
local PageManager = require(script.Parent.PageManager)
local Theme = require(script.Parent.Theme)

export type Avis = {
	id: string,
	text: string,
	accept: () -> (),
	refuse: (() -> ())?,
	seconds: number?, -- durée de vie, attente comprise
}

local AvisBulle = {}

AvisBulle.ATTRIBUTE = "AvisVisible"

local TEXT_HEIGHT = 40
local PADDING = 8
local BUSY = { "BossBarVisible", "LootVisible", HudLayout.DRAWER_ATTRIBUTE }

local file = AvisFile.new()
local gui: ScreenGui? = nil
local card: Frame? = nil
local shown: string? = nil

local function busy(): boolean
	local player = Players.LocalPlayer
	for _, name in BUSY do
		if player:GetAttribute(name) == true then
			return true
		end
	end
	if PageManager.current() ~= nil then
		return true
	end
	local playerGui = player:FindFirstChildOfClass("PlayerGui")
	if playerGui == nil or playerGui:FindFirstChild("Cinematic") ~= nil then
		return true
	end
	local title = playerGui:FindFirstChild("MainMenu")
	return title ~= nil and title:IsA("ScreenGui") and title.Enabled
end

local function clear()
	if card then
		card:Destroy()
		card = nil
	end
	if shown ~= nil then
		shown = nil
		Players.LocalPlayer:SetAttribute(AvisBulle.ATTRIBUTE, false)
	end
end

local update: () -> ()

local function draw(avis: Avis)
	local frame = Theme.parchment(
		gui :: ScreenGui,
		UDim2.fromOffset(HudLayout.band.width, TEXT_HEIGHT + Theme.touchSize + PADDING * 3)
	)
	frame.Name = "Card"
	frame.Position = UDim2.fromOffset(HudLayout.band.left, HudLayout.band.top)
	card = frame

	local label = Theme.label(frame, avis.text, 15)
	label.AutomaticSize = Enum.AutomaticSize.None
	label.Position = UDim2.fromOffset(PADDING, PADDING)
	label.Size = UDim2.new(1, -PADDING * 2, 0, TEXT_HEIGHT)
	label.TextWrapped = true
	label.TextScaled = true
	label.TextXAlignment = Enum.TextXAlignment.Center
	local fit = Instance.new("UITextSizeConstraint")
	fit.MinTextSize = 12
	fit.MaxTextSize = 15
	fit.Parent = label

	local half = (HudLayout.band.width - PADDING * 2 - Theme.gap) / 2
	local function button(name: string, key: string, color: Color3, x: number, run: (() -> ())?)
		local item =
			Theme.button(frame, Strings.get(key), color, UDim2.fromOffset(half, Theme.touchSize))
		item.Name = name
		item.Position = UDim2.fromOffset(x, PADDING * 2 + TEXT_HEIGHT)
		item.TextSize = 15
		item.Activated:Connect(function()
			AvisFile.remove(file, avis.id)
			update()
			if run then
				run()
			end
		end)
	end
	button("Refuser", "commun_refuser", Theme.colors.bad, PADDING, avis.refuse)
	button(
		"Accepter",
		"commun_accepter",
		Theme.colors.accent,
		PADDING + half + Theme.gap,
		avis.accept
	)
end

function update()
	local item = AvisFile.current(file, os.clock(), busy())
	if item == nil then
		clear()
		return
	end
	if item.id == shown then
		return
	end
	clear()
	shown = item.id
	draw(item.payload)
	Players.LocalPlayer:SetAttribute(AvisBulle.ATTRIBUTE, true)
end

local function start()
	if gui ~= nil then
		return
	end
	local screen = Instance.new("ScreenGui")
	screen.Name = "AvisBulle"
	screen.ResetOnSpawn = false
	screen.DisplayOrder = 22
	screen.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	HudCurtain.add(screen)
	gui = screen
	task.spawn(function()
		while screen.Parent ~= nil do
			update()
			task.wait(0.2)
		end
	end)
end

function AvisBulle.push(avis: Avis)
	start()
	if AvisFile.push(file, avis.id, avis, os.clock(), avis.seconds) then
		update()
	end
end

function AvisBulle.remove(id: string)
	if AvisFile.remove(file, id) then
		update()
	end
end

return AvisBulle
