-- Montre la VRAIE carte (modules envoyés dans la place) dans Studio, en Edit et sans lancer le jeu : copie du dossier
-- Client dans ServerStorage._Test_carte_ui, joueur factice, lieux de LieuxVisite. Sous verrou. Les réglages en tête :
local X, Z = -235, 7135 -- place du joueur factice
local OUVERTE = false -- grande carte ouverte
local TACTILE = true -- taille du téléphone
-- Fin : détruire ServerStorage._Test_carte_ui et StarterGui._Test_carte_ui, puis _G.carteEssai().
local StarterGui, ServerStorage = game:GetService("StarterGui"), game:GetService("ServerStorage")
if _G.carteEssai then
	_G.carteEssai()
end
for _, lieu in { ServerStorage, StarterGui } do
	local ancien = lieu:FindFirstChild("_Test_carte_ui")
	if ancien then
		ancien:Destroy()
	end
end
local copie = game:GetService("StarterPlayer").StarterPlayerScripts.Client:Clone()
copie.Name = "_Test_carte_ui"
local ecrans = Instance.new("Folder")
ecrans.Name = "_Test_carte_ui"
ecrans.Parent = StarterGui
local faux = Instance.new("ModuleScript")
faux.Name = "_Faux"
faux.Source = string.format(
	[[
local objet = Instance.new("Folder")
local corps = { CFrame = CFrame.new(%d, 75, %d), Position = Vector3.new(%d, 75, %d) }
local personnage = { FindFirstChild = function() return corps end, GetAttribute = function() return nil end }
return {
	Character = personnage,
	WaitForChild = function() return game.StarterGui._Test_carte_ui end,
	FindFirstChildOfClass = function() return game.StarterGui._Test_carte_ui end,
	GetAttribute = function(_, n) return objet:GetAttribute(n) end,
	SetAttribute = function(_, n, v) objet:SetAttribute(n, v) end,
	GetAttributeChangedSignal = function(_, n) return objet:GetAttributeChangedSignal(n) end,
}]],
	X,
	Z,
	X,
	Z
)
faux.Parent = copie.ui
for _, nom in { "CartePage", "CartePageMini", "CarteReglages", "CarteVoyage" } do
	local module = copie.ui[nom]
	module.Source =
		string.gsub(module.Source, "Players%.LocalPlayer", "(require(script.Parent._Faux) :: any)")
end
copie.Parent = ServerStorage
local ui = copie.ui
local Voyage = require(ui.CarteVoyage)
Voyage.lieux = function()
	return require(game.ReplicatedStorage.Shared.data.carte.LieuxVisite)
end
require(ui.TouchMode).isTouch = function()
	return TACTILE
end
local Page = require(ui.CartePage)
require(ui.CartePageMini).start()
Page.chercherLieux()
task.wait(0.5)
if OUVERTE then
	Page.ouvrir()
end
_G.carteEssai = function()
	pcall(Page.fermer)
	_G.carteEssai = nil
end
task.wait(4) -- images en chemin
local vus = {}
for _, d in ecrans:GetDescendants() do
	if d:IsA("ImageLabel") and d.Image ~= "" then
		vus[d.Image] = d.IsLoaded
	end
end
local rapport = {}
for image, chargee in vus do
	table.insert(rapport, image .. " " .. tostring(chargee))
end
return table.concat(rapport, "\n")
