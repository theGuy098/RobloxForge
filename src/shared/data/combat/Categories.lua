--!strict
-- Registre des douze catégories : chaque catégorie du catalogue pointe vers un jeu de
-- chorégraphies. Les quatre bâtons partagent le même corps et changent de capacités.

local epees = require("./moves/epees")
local dagues = require("./moves/dagues")
local lances = require("./moves/lances")
local haches = require("./moves/haches")
local masses = require("./moves/masses")
local fleaux = require("./moves/fleaux")
local arcs = require("./moves/arcs")
local arbaletes = require("./moves/arbaletes")
local batons = require("./moves/batons")

export type Skill = {
	id: string,
	name: string,
	steps: { { brick: string, params: { [string]: any }? } },
}
export type Category = {
	id: string,
	moveset: any, -- chorégraphies (data/combat/moves)
	skills: { Skill },
	element: string?, -- thème des bâtons
}

local function category(id: string, moveset: any, skills: any?, element: string?): Category
	return { id = id, moveset = moveset, skills = skills or moveset.skills, element = element }
end

local Categories = {}

Categories.order = {
	"epees",
	"dagues",
	"lances",
	"haches",
	"masses",
	"fleaux",
	"arcs",
	"arbaletes",
	"batons_feu",
	"batons_givre",
	"batons_lumiere",
	"batons_damnes",
}

Categories.byId = {
	epees = category("epees", epees),
	dagues = category("dagues", dagues),
	lances = category("lances", lances),
	haches = category("haches", haches),
	masses = category("masses", masses),
	fleaux = category("fleaux", fleaux),
	arcs = category("arcs", arcs),
	arbaletes = category("arbaletes", arbaletes),
	batons_feu = category(
		"batons_feu",
		batons,
		{
			{
				id = "pilier",
				name = "Pilier de feu",
				steps = { { brick = "meteor", params = { radius = 7, count = 1 } } },
			},
			{
				id = "brasier",
				name = "Brasier canalisé",
				steps = {
					{ brick = "channel", params = { duration = 1.2, ticks = 5, radius = 6 } },
				},
			},
		} :: { any },
		"feu"
	),
	batons_givre = category(
		"batons_givre",
		batons,
		{
			{
				id = "pics",
				name = "Cercle de pics",
				steps = { { brick = "nova", params = { radius = 10 } } },
			},
			{
				id = "javelot",
				name = "Javelot de glace",
				steps = { { brick = "beam", params = { range = 34, width = 3 } } },
			},
		} :: { any },
		"givre"
	),
	batons_lumiere = category(
		"batons_lumiere",
		batons,
		{
			{
				id = "colonne",
				name = "Colonne céleste",
				steps = { { brick = "meteor", params = { radius = 6, count = 3 } } },
			},
			{
				id = "rayon",
				name = "Rayon d'aube",
				steps = { { brick = "beam", params = { range = 36, width = 2.5 } } },
			},
		} :: { any },
		"lumiere"
	),
	batons_damnes = category(
		"batons_damnes",
		batons,
		{
			{
				id = "cercle",
				name = "Cercle maudit",
				steps = { { brick = "summon", params = { radius = 9, count = 8 } } },
			},
			{
				id = "ombres",
				name = "Traits d'ombre",
				steps = { { brick = "bolt", params = { count = 3 } } },
			},
		} :: { any },
		"damnes"
	),
} :: { [string]: Category }

Categories.fallback = "epees"

function Categories.get(id: string?): Category
	return Categories.byId[id or ""] or Categories.byId[Categories.fallback]
end

return Categories
