--!strict
-- Écran de mort (plan directeur, §14.1) : le monde devient gris, seul l'or garde sa couleur, ce qui est perdu est dit,
-- et un seul bouton ramène au feu. Ne décide rien : le résumé vient du serveur, la réapparition aussi.

local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Strings = require(ReplicatedStorage:WaitForChild("Shared").data.Strings)
local Fissure = require(script.Parent.Fissure)
local HudCurtain = require(script.Parent.HudCurtain)
local LivingGold = require(script.Parent.LivingGold)
local PageManager = require(script.Parent.PageManager)
local Theme = require(script.Parent.Theme)

local EcranMort = {}

local CAPTURE = "ecranMort"
local WIDTH, PADDING = 440, 16
local FADE = 0.8

local current: ScreenGui? = nil
local grey: ColorCorrectionEffect? = nil

local function calm(): boolean
	return GuiService.ReducedMotionEnabled or not PageManager.animationsEnabled
end

-- Vivant : le personnage actuel a encore de la vie.
local function alive(): boolean
	local character = Players.LocalPlayer.Character
	local humanoid = if character ~= nil then character:FindFirstChildOfClass("Humanoid") else nil
	return humanoid ~= nil and humanoid.Health > 0
end

function EcranMort.lines(summary: any): { string }
	local lines = {}
	if summary.xpLost > 0 then
		table.insert(lines, Strings.get("mort_xp", math.floor(summary.xpLost)))
	end
	if summary.levelsLost > 0 then
		table.insert(lines, Strings.get("mort_niveaux", summary.levelsLost))
	end
	if summary.damagedItems > 0 then
		table.insert(
			lines,
			Strings.get(
				"mort_usure",
				math.floor(summary.durabilityLossPct + 0.5),
				summary.damagedItems
			)
		)
	end
	if summary.brokenItems > 0 then
		table.insert(lines, Strings.get("mort_brises", summary.brokenItems))
	end
	if summary.droppedItems > 0 then
		table.insert(lines, Strings.get("mort_tombes", summary.droppedItems))
	end
	if #lines == 0 then
		table.insert(lines, Strings.get("mort_rien"))
	end
	return lines
end

function EcranMort.shown(): boolean
	return current ~= nil
end

function EcranMort.close()
	local gui = current
	current = nil
	if grey ~= nil then
		grey:Destroy()
		grey = nil
	end
	PageManager.release(CAPTURE)
	HudCurtain.cover(CAPTURE, false)
	if gui ~= nil then
		gui:Destroy()
	end
end

local function greyWorld()
	local effect = Instance.new("ColorCorrectionEffect")
	effect.Name = "MondeGris"
	effect.Parent = Lighting
	grey = effect
	if calm() then
		effect.Saturation = -1
	else
		TweenService:Create(effect, TweenInfo.new(FADE), { Saturation = -1 }):Play()
	end
end

local function line(parent: Instance, order: number, text: string, size: number, color: Color3)
	local label = Theme.label(parent, text, size, color)
	label.LayoutOrder = order
	label.TextXAlignment = Enum.TextXAlignment.Center
	return label
end

-- Montre le résumé d'une mort. Une seconde mort remplace le premier écran.
function EcranMort.show(summary: any)
	EcranMort.close()
	-- Rien ne doit rester ouvert devant un mort : page, carte, fenêtre.
	PageManager.dismiss()
	local gui = Instance.new("ScreenGui")
	gui.Name = "EcranMort"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 20
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	current = gui
	HudCurtain.cover(CAPTURE, true)
	-- Échap ou une page ouverte ferment l'écran.
	PageManager.capture(CAPTURE, EcranMort.close)
	greyWorld()

	local card = Instance.new("Frame")
	card.Name = "Carte"
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Position = UDim2.fromScale(0.5, 0.5)
	card.Size = UDim2.fromScale(0.9, 0)
	card.AutomaticSize = Enum.AutomaticSize.Y
	card.BackgroundColor3 = Theme.night.panel
	card.BackgroundTransparency = 0.1
	card.BorderSizePixel = 0
	card.Parent = gui
	Theme.corner(card, 4)
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = Vector2.new(WIDTH, math.huge)
	limit.Parent = card

	local content = Instance.new("Frame")
	content.BackgroundTransparency = 1
	content.Size = UDim2.fromScale(1, 0)
	content.AutomaticSize = Enum.AutomaticSize.Y
	content.ZIndex = 3
	content.Parent = card
	Theme.padding(content, PADDING)
	local list = Theme.listLayout(content, 4)
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center

	local title = line(content, 1, Strings.get("mort_titre"), 26, Theme.gold.mask)
	title.Font = Theme.fonts.title
	LivingGold.apply(title, 20)
	local cause = if summary.cause == "player" then "mort_cause_joueur" else "mort_cause_monstre"
	line(content, 2, Strings.get(cause), 16, Theme.night.muted)
	line(content, 3, Strings.get("mort_perdu"), 18, Theme.night.text).Font = Theme.fonts.title
	for index, text in EcranMort.lines(summary) do
		line(content, 3 + index, text, 17, Theme.night.text).Name = "Perte"
	end

	local button = Theme.button(
		content,
		Strings.get("mort_attente"),
		Theme.colors.accentDeep,
		UDim2.new(0.8, 0, 0, Theme.touchSize)
	)
	button.Name = "Revenir"
	button.LayoutOrder = 20
	local ready = false
	local function refresh()
		ready = alive()
		button.Text = Strings.get(if ready then "mort_revenir" else "mort_attente")
		button.BackgroundTransparency = if ready then 0 else 0.45
	end
	refresh()
	button.Activated:Connect(function()
		if ready then
			EcranMort.close()
		end
	end)

	task.spawn(function()
		-- La fêlure d'or entoure la carte une fois sa taille connue.
		RunService.Heartbeat:Wait()
		if current ~= gui then
			return
		end
		local size = card.AbsoluteSize
		LivingGold.crack(card, Fissure.border(size.X, size.Y, 14), Theme.gold.core, 2)
		while current == gui do
			refresh()
			task.wait(0.25)
		end
	end)
end

return EcranMort
