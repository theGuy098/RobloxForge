-- Fin de l'essai du menu et du chargement : détruit copies et interfaces d'essai, arrête le simulateur.
local ui = game:GetService("StarterPlayer").StarterPlayerScripts.Client.ui
for _, n in { "_Test_MenuView", "_Test_LoadingScreen" } do local o = ui:FindFirstChild(n) if o then o:Destroy() end end
for _, n in { "_Test_menu", "LoadingScreen" } do local o = game:GetService("StarterGui"):FindFirstChild(n) if o then o:Destroy() end end
pcall(function() game:GetService("StudioDeviceSimulatorService"):StopSimulationAsync() end)
return "ok"
