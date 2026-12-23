-- Essai du VRAI menu principal (MenuView) et de l'écran de chargement (LoadingScreen) dans Studio, mode Edit :
-- copies _Test_* des modules d'interface, joueur local remplacé par un dossier factice dans la copie, interface
-- parentée dans StarterGui. SCENE = "menu" ou "chargement". Fin : tools/studio/menu_essai_fin.luau.
-- Sous verrou Studio ; les modules d'origine ne sont pas modifiés.
local DEVICE = "iphone_16_pro_max" -- iphone_7 = 667x375 ; iphone_17_pro = 874x402 avec encoche
local SCENE = "menu"
local ui = game:GetService("StarterPlayer").StarterPlayerScripts.Client.ui
local SG = game:GetService("StarterGui")
local svc = game:GetService("StudioDeviceSimulatorService")
svc:SetDeviceAsync(DEVICE)
task.wait(0.6)
for _, n in { "_Test_MenuView", "_Test_LoadingScreen" } do local o = ui:FindFirstChild(n) if o then o:Destroy() end end
for _, n in { "_Test_menu", "LoadingScreen" } do local o = SG:FindFirstChild(n) if o then o:Destroy() end end
local function patched(name, edits)
	local copy = ui[name]:Clone()
	copy.Name = "_Test_" .. name
	local src = copy.Source
	for _, e in edits do
		local a, b = string.find(src, e[1], 1, true)
		assert(a, "motif introuvable dans " .. name .. " : " .. e[1])
		src = string.sub(src, 1, a - 1) .. e[2] .. string.sub(src, b + 1)
	end
	copy.Source = src
	copy.Parent = ui
	return copy
end
local fake = 'Instance.new("Folder")'
if SCENE == "menu" then
	local mod = patched("MenuView", { { "local player = Players.LocalPlayer", "local player: any = " .. fake } })
	local back = Instance.new("ScreenGui") back.Name = "_Test_menu" back.IgnoreGuiInset = true back.ScreenInsets = Enum.ScreenInsets.None back.ResetOnSpawn = false back.Parent = SG
	-- Écran de 814 x 380 (téléphone réel) dessiné dans le coin du simulateur.
	local area = Instance.new("Frame") area.Name = "_Ecran" area.Size = UDim2.fromOffset(814, 380) area.BackgroundColor3 = Color3.fromRGB(70, 90, 120) area.BorderSizePixel = 0 area.ClipsDescendants = true area.Parent = back
	local ok, err = pcall(function() require(mod).create(area :: any, function() end, function() end) end)
	return "menu: " .. tostring(ok) .. " " .. tostring(err) .. " viewport=" .. tostring(workspace.CurrentCamera.ViewportSize)
else
	local mod = patched("LoadingScreen", { { "Players.LocalPlayer:WaitForChild(\"PlayerGui\")", "game:GetService(\"StarterGui\")" } })
	local ok, err = pcall(function() local m = require(mod) m.show() m.setProgress(0.6) end)
	return "chargement: " .. tostring(ok) .. " " .. tostring(err) .. " viewport=" .. tostring(workspace.CurrentCamera.ViewportSize)
end
