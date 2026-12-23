-- Fin de l'essai de la carte : détruit les copies _Test_* et l'interface Minimap d'essai, arrête le simulateur.
local ui = game:GetService("StarterPlayer").StarterPlayerScripts.Client.ui
for _, n in { "_Test_Minimap", "_Test_LocalTerrainSampler" } do local o = ui:FindFirstChild(n) if o then o:Destroy() end end
local m = game:GetService("StarterGui"):FindFirstChild("Minimap") if m then m:Destroy() end
pcall(function() game:GetService("StudioDeviceSimulatorService"):StopSimulationAsync() end)
return "ok"
