--!strict
-- Interface de la balade : la marque ouvre une roue qui ne contient que ce qui sert à se promener (la carte, les réglages, et
-- les gestes s'ils sont allumés). Aucune page de jeu, aucun niveau, aucun argent : ce profil n'a pas de sauvegarde.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Strings = require(Shared.data.Strings)
local ui = script.Parent.Parent.ui
local CartePage = require(ui.CartePage)
local Glyphs = require(ui.Glyphs)
local MarkMenu = require(ui.MarkMenu)
local SettingsScreen = require(ui.SettingsScreen)
local Texte = require(ui.Texte)

local ExplorationController = {}

local function entries(): { MarkMenu.Entry }
	local list: { MarkMenu.Entry } = {
		{
			id = "map",
			caption = Texte.get("interfaces_menu_carte"),
			shapes = Glyphs.get("map"),
			choose = CartePage.ouvrir,
		},
		{
			id = "settings",
			caption = Strings.get("ui_reglages_titre"),
			shapes = Glyphs.get("settings"),
			choose = SettingsScreen.open,
		},
	}
	if MarkMenu.hasWheel("emotes") then
		table.insert(list, {
			id = "emotes",
			caption = Texte.get("interfaces_menu_gestes"),
			shapes = Glyphs.get("emotes"),
			wheel = "emotes",
		})
	end
	return list
end

function ExplorationController.start()
	MarkMenu.addWheel("menu", {
		key = Enum.KeyCode.H,
		pad = Enum.KeyCode.DPadUp,
		entries = entries,
	})
	MarkMenu.start()
end

return ExplorationController
