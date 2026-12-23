-- Fin de l'essai du HUD complet : détruit les copies, les interfaces d'essai (StarterGui était vide au départ), le
-- monde factice et le dossier Greybox d'essai, puis arrête le simulateur.
local SG = game:GetService("StarterGui")
for _, g in SG:GetChildren() do g:Destroy() end
for _, o in { game:GetService("ServerStorage"):FindFirstChild("_Test_pages_hud"), game:GetService("ReplicatedStorage"):FindFirstChild("_Test_FakePlayer"), workspace:FindFirstChild("_Test_pages_hud_monde") } do
	if o then o:Destroy() end
end
local grey = workspace:FindFirstChild("Greybox")
if grey and grey:GetAttribute("EssaiPages") then grey:Destroy() end
pcall(function() game:GetService("StudioDeviceSimulatorService"):StopSimulationAsync() end)
return "ok restes StarterGui=" .. #SG:GetChildren()
