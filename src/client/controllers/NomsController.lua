--!strict
-- Noms de données en anglais (drapeau `nomsAnglais`) : charge les tables et traduit les invites et étiquettes posées
-- par le serveur. Tout est dans shared/data/noms ; sans ce démarrage, les noms restent en français.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local NomsTables = require(ReplicatedStorage:WaitForChild("Shared").data.noms.NomsTables)

local NomsController = {}

function NomsController.start()
	NomsTables.start()
end

return NomsController
