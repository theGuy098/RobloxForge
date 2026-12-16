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
}

local FxData = {}

FxData.categories = modules

function FxData.get(category: string): { [string]: { [string]: FxSpec.Phase } }?
	return modules[category]
end

return FxData
