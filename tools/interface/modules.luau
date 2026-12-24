--!nocheck
-- Liste exacte des modules chargés par des points d'entrée du client, dépendances comprises.
-- Usage : lune run tools/interface/modules <module...>   (ex. client/ui/MarkMenu client/ui/SettingsScreen)
local process = require("@lune/process")

local Faux = require("./faux_roblox")

local world = Faux.monde({
	width = 844,
	height = 390,
	touch = true,
	insets = { top = 58, left = 47, right = 47, bottom = 21 },
})
for _, name in process.args do
	world.fait(function()
		world.module("src/" .. name .. ".lua")
	end)
end
for _, message in world.errors do
	error(message)
end
for _, path in world.charges() do
	print(path)
end
