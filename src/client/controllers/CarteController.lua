--!strict
-- Démarre la carte du vrai continent : minicarte en haut à droite, grande carte au toucher ou avec la touche M.
-- Ne lit aucune sauvegarde ; le seul service appelé est le voyage libre, et seulement si son drapeau est allumé.

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local ui = script.Parent.Parent.ui
local CartePage = require(ui.CartePage)
local CartePageMini = require(ui.CartePageMini)

local CarteController = {}

local TOUCHE = Enum.KeyCode.M

local lance = false

function CarteController.start()
	if lance then
		return
	end
	lance = true
	CartePageMini.start()
	local shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	if (require(shared.data.ServerConfig).features :: any).voyage == true then
		require(script.Parent.VoyageController).start()
	end
	CartePage.chercherLieux()
	UserInputService.InputBegan:Connect(function(entree: InputObject, pris: boolean)
		if pris or entree.KeyCode ~= TOUCHE or UserInputService:GetFocusedTextBox() ~= nil then
			return
		end
		-- Menu d'arrivée ou scène : pas de carte par-dessus.
		local playerGui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
		local titre = if playerGui ~= nil then playerGui:FindFirstChild("MainMenu") else nil
		if titre ~= nil and titre:IsA("ScreenGui") and titre.Enabled then
			return
		end
		if CartePage.estOuverte() then
			CartePage.fermer()
		else
			CartePage.ouvrir()
		end
	end)
end

return CarteController
