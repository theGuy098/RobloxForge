-- Fin d'essai du HUD (agent « hud ») : arrête le simulateur d'appareil et détruit les maquettes.
pcall(function() game:GetService("StudioDeviceSimulatorService"):StopSimulationAsync() end)
for _, name in { "_Test_hud_fond", "_Test_hud", "_Test_hud_device", "_Test_hud_etats" } do
	local o = game:GetService("StarterGui"):FindFirstChild(name)
	if o then o:Destroy() end
end
return "restauré : appareil=" .. game:GetService("StudioDeviceSimulatorService"):GetDeviceAsync()
