--!nocheck
-- Fin de l'essai des rayons : rend l'heure de Lighting et détruit le dossier d'essai.
local folder = workspace:FindFirstChild("_Test_lumiere_feuillage")
if folder ~= nil then
	local hour = folder:GetAttribute("HeureInitiale")
	if type(hour) == "number" then
		game:GetService("Lighting").ClockTime = hour
	end
	local lighting = game:GetService("Lighting")
	for _, name in { "ExposureCompensation", "Brightness" } do
		local before = folder:GetAttribute("Avant" .. name)
		if type(before) == "number" then
			(lighting :: any)[name] = before
		end
	end
	folder:Destroy()
end
return "essai rayons nettoye, heure " .. tostring(game:GetService("Lighting").ClockTime)
