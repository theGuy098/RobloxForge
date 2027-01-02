--!strict
-- Branche l'écran de mort sur le résumé reçu par DeathController. Drapeau `ecranMort` éteint : rien ne se passe.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ServerConfig = require(ReplicatedStorage:WaitForChild("Shared").data.ServerConfig)
local DeathController = require(script.Parent.DeathController)

local EcranMortController = {}

local started = false

function EcranMortController.start()
	if started or (ServerConfig.features :: any).ecranMort ~= true then
		return
	end
	started = true
	local EcranMort = require(script.Parent.Parent.ui.EcranMort)
	DeathController.onDeathState(function(summary: any)
		EcranMort.show(summary)
	end)
	DeathController.start()
end

return EcranMortController
