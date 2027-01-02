--!nocheck
-- Scènes de l'écran de mort et de la fenêtre de donjon. Utilisé par tests/EcranMort.spec.lua et
-- tests/FenetreDonjon.spec.lua ; ne touche ni à scenes.luau ni au jeu.
local Faux = require("./faux_roblox")
local Scenes = require("./scenes")

local CONFIG = "src/shared/data/ServerConfig.lua"
local EXTRA = "src/shared/data/StringsExtra.lua"
local PACKS = { "EcranMort", "FenetreDonjon", "Donjon" }
local packs = {}
for _, name in PACKS do
	packs[name] = require("../../src/shared/data/textes/" .. name)
end

local Scene = {}

-- `drapeau` = false : `ecranMort` reste éteint.
function Scene.ouvre(ecran, langue, drapeau)
	local monde = Faux.monde
	Faux.monde = function(options)
		local w = monde(options)
		setmetatable(w.retouches, {
			__newindex = function(t, path, patch)
				rawset(
					t,
					path,
					if path ~= CONFIG
						then patch
						else function(config)
							patch(config)
							config.features.ecranMort = drapeau ~= false
							config.features.dungeons = true
						end
				)
			end,
		})
		w.retouches[EXTRA] = function(extra)
			for _, pack in packs do
				for key, text in pack.fr do
					extra.fr[key] = text
				end
				for key, text in pack.en do
					extra.en[key] = text
				end
			end
		end
		return w
	end
	local ok, w = pcall(Scenes.ouvre, ecran, langue)
	Faux.monde = monde
	assert(ok, w)
	w.fait(function()
		w.module("src/client/controllers/EcranMortController.lua").start()
		w.module("src/client/controllers/FenetreDonjonController.lua").start()
	end)
	return w
end

Scene.resume = {
	cause = "player",
	xpLost = 1240,
	levelsLost = 1,
	durabilityLossPct = 10,
	damagedItems = 6,
	brokenItems = 2,
	droppedItems = 3,
}

return Scene
