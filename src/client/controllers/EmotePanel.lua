--!strict
-- Liste des phrases toutes faites pour le doigt : un bouton lisible par phrase, sur trois colonnes. Elle tient
-- sur un téléphone en paysage. Toucher à côté ferme. Aucune règle ici : le choix revient à EmoteController.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local EmoteData = require(Shared.data.EmoteData)
local ui = script.Parent.Parent.ui
local Texte = require(ui.Texte)
local Theme = require(ui.Theme)

local EmotePanel = {}

local COLUMNS = 3
local CELL_WIDTH, CELL_HEIGHT, GAP = 184, 46, 8

local current: ScreenGui? = nil

function EmotePanel.close()
	if current ~= nil then
		current:Destroy()
		current = nil
	end
end

function EmotePanel.open(choose: (string) -> ())
	EmotePanel.close()
	local playerGui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	if playerGui == nil then
		return
	end
	local gui = Instance.new("ScreenGui")
	gui.Name = "PhrasesPanel"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 16
	current = gui

	local outside = Instance.new("TextButton")
	outside.Text = ""
	outside.AutoButtonColor = false
	outside.BackgroundColor3 = Theme.night.shade
	outside.BackgroundTransparency = 0.6
	outside.BorderSizePixel = 0
	outside.Size = UDim2.fromScale(1, 1)
	outside.Activated:Connect(EmotePanel.close)
	outside.Parent = gui

	local rows = math.ceil(#EmoteData.phrases / COLUMNS)
	local width = COLUMNS * CELL_WIDTH + (COLUMNS + 1) * GAP
	local height = rows * (CELL_HEIGHT + GAP) + 32 + GAP
	local panel = Theme.frame(gui, Theme.colors.panel, UDim2.fromOffset(width, height))
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Active = true
	Theme.corner(panel, 8)

	local title = Theme.title(panel, Texte.get("interfaces_phrases_titre"))
	title.AutomaticSize = Enum.AutomaticSize.None
	title.Position = UDim2.fromOffset(GAP, 2)
	title.Size = UDim2.new(1, -2 * GAP, 0, 30)

	for index, phrase in EmoteData.phrases do
		local button = Theme.button(
			panel,
			Texte.get(phrase.textKey),
			nil,
			UDim2.fromOffset(CELL_WIDTH, CELL_HEIGHT)
		)
		button.TextWrapped = true
		button.Position = UDim2.fromOffset(
			GAP + ((index - 1) % COLUMNS) * (CELL_WIDTH + GAP),
			32 + math.floor((index - 1) / COLUMNS) * (CELL_HEIGHT + GAP)
		)
		button.Activated:Connect(function()
			EmotePanel.close()
			choose(phrase.id)
		end)
	end

	gui.Parent = playerGui
end

return EmotePanel
