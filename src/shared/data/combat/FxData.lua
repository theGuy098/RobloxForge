--!strict
-- Registre des mises en scène de combat : une table par catégorie d'arme (data/combat/fx/*.lua).
-- Clé d'une catégorie = Categories.order ; clé d'un coup = "m1_n" ou identifiant de compétence ;
-- clé de phase = "swing" | "hit" (coups) ou "cast" | "release" | "impact" (compétences).

local FxSpec = require("./FxSpec")

local modules: { [string]: any } = {
	epees = require("./fx/epees"),
	dagues = require("./fx/dagues"),
	lances = require("./fx/lances"),
	haches = require("./fx/haches"),
	masses = require("./fx/masses"),
	fleaux = require("./fx/fleaux"),
	arcs = require("./fx/arcs"),
	arbaletes = require("./fx/arbaletes"),
	batons_feu = require("./fx/batons_feu"),
	batons_givre = require("./fx/batons_givre"),
	batons_lumiere = require("./fx/batons_lumiere"),
	batons_damnes = require("./fx/batons_damnes"),
	-- Compétences de classe : clés = familles de motif (VfxMotifs), pas des catégories d'armes.
	classes = require("./fx/classes"),
}

local slotModules: { [string]: any } = {
	epees = require("./fx/slots/epees"),
	dagues = require("./fx/slots/dagues"),
	lances = require("./fx/slots/lances"),
	haches = require("./fx/slots/haches"),
	masses = require("./fx/slots/masses"),
	fleaux = require("./fx/slots/fleaux"),
	arcs = require("./fx/slots/arcs"),
	arbaletes = require("./fx/slots/arbaletes"),
	batons_feu = require("./fx/slots/batons_feu"),
	batons_givre = require("./fx/slots/batons_givre"),
	batons_lumiere = require("./fx/slots/batons_lumiere"),
	batons_damnes = require("./fx/slots/batons_damnes"),
}

-- Signature de chaque touche (R, F, G) : clés "slot_r", "slot_f", "slot_g", phases cast (ouverture)
-- et impact (finale), jouées autour de la chaîne de briques (fx/slots/<catégorie>.lua).
for category, set in modules do
	for key, move in slotModules[category] or {} do
		set[key] = move
	end
end

local FxData = {}

FxData.categories = modules

function FxData.get(category: string): { [string]: { [string]: FxSpec.Phase } }?
	return modules[category]
end

return FxData
