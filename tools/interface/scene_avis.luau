--!nocheck
-- Scènes des bulles d'avis, de la page Serments et des deux roues, tous les drapeaux allumés. Utilisé par
-- tools/interface/controler_avis.luau et tests/AvisBulle.spec.lua ; ne touche pas à la liste de scenes.luau.
local Faux = require("./faux_roblox")
local Scenes = require("./scenes")

local CONFIG = "src/shared/data/ServerConfig.lua"
local LAYOUT = "src/shared/logic/HudLayout.lua"
local EXTRA = { "social", "trade", "reputation", "guilde", "mentor", "pvp", "crime" }
local LONG = "Morvane_la_Longue"

local Avis = {}

-- Comme Scenes.ouvre, avec tous les drapeaux des autres joueurs et la ligne demandée à HudLayout.
function Avis.ouvre(ecran, langue)
	local monde = Faux.monde
	Faux.monde = function(options)
		local w = monde(options)
		w.retouches[LAYOUT] = function(layout)
			table.insert(layout.BANNER_ATTRIBUTES, 1, "AvisVisible")
		end
		setmetatable(w.retouches, {
			__newindex = function(t, path, patch)
				rawset(
					t,
					path,
					if path ~= CONFIG
						then patch
						else function(config)
							patch(config)
							for _, name in EXTRA do
								config.features[name] = true
							end
						end
				)
			end,
		})
		return w
	end
	local ok, w = pcall(Scenes.ouvre, ecran, langue)
	Faux.monde = monde
	assert(ok, w)
	w.fait(function()
		w.module("src/client/controllers/TradeController.lua").start()
	end)
	w.reponses.TradeRespond = { ok = true }
	w.reponses.MentorAccept = { ok = true }
	w.reponses.MentorState = {
		ok = true,
		master = 9,
		masterName = LONG,
		canTeach = true,
		apprentices = {
			{
				userId = 7,
				name = LONG,
				teachable = {
					{ id = "feu_seve", fr = "Feu de sève ancienne", en = "Old sap fire" },
				},
			},
		},
	}
	return w
end

local function mentor(w)
	w.envoie("MentorOffered", { userId = 9, name = LONG })
	w.avance(0.6)
end

local function roue(w, id)
	w.fait(function()
		w.module("src/client/ui/MarkMenu.lua").press(id, 60, 100)
		w.module("src/client/ui/MarkMenu.lua").release()
	end)
	w.avance(1)
end

Avis.liste = {
	{
		name = "avis_serment",
		run = mentor,
	},
	{
		name = "avis_en_combat",
		run = function(w)
			w.character:SetAttribute("Sheathed", false)
			w.horsVue = true
			w.envoie("QuestState", w.donnees.questState(true, nil))
			mentor(w)
		end,
	},
	{
		name = "page_serments",
		run = function(w)
			w.fait(function()
				w.pages.open("mentor")
			end)
			w.avance(1)
		end,
		fenetre = true,
		page = "mentor",
	},
	{
		name = "roue_tout_allume",
		run = function(w)
			roue(w, "menu")
		end,
		menu = true,
	},
	{
		name = "roue_des_autres",
		run = function(w)
			roue(w, "social")
		end,
		menu = true,
	},
}

return Avis
