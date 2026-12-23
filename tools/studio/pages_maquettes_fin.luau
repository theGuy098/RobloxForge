-- Fin d'essai des maquettes « pages » : arrête le simulateur d'appareil et détruit les maquettes.
pcall(function() game:GetService("StudioDeviceSimulatorService"):StopSimulationAsync() end)
for _, parent in { game:GetService("StarterGui"), game:GetService("ServerStorage"), workspace } do
	for _, name in { "_Test_pages", "_Test_pages_mod" } do
		local o = parent:FindFirstChild(name) if o then o:Destroy() end
	end
end
return "restauré : appareil=" .. game:GetService("StudioDeviceSimulatorService"):GetDeviceAsync()
