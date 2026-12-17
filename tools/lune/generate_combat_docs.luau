--!nocheck
-- Génère les fiches de poses, la bibliothèque de briques et la table des thèmes à partir des
-- données du jeu (§15). À relancer après toute retouche : lune run tools/lune/generate_combat_docs
local fs = require("@lune/fs")

local Categories = require("../../src/shared/data/combat/Categories")
local Bricks = require("../../src/shared/data/combat/Bricks")
local Themes = require("../../src/shared/data/combat/Themes")
local Moveset = require("../../src/shared/logic/combat/Moveset")

local NAMES = {
	epees = "Épées",
	dagues = "Dagues",
	lances = "Lances",
	haches = "Haches",
	masses = "Masses",
	fleaux = "Fléaux",
	arcs = "Arcs",
	arbaletes = "Arbalètes",
	batons_feu = "Bâtons de feu",
	batons_givre = "Bâtons de givre",
	batons_lumiere = "Bâtons de lumière",
	batons_damnes = "Bâtons damnés",
}

local HEADER =
	"> Fichier généré par `lune run tools/lune/generate_combat_docs` : ne pas modifier à la main.\n"

local function number(value)
	return (string.format("%.2f", value):gsub("%.?0+$", ""))
end

local function vector(value)
	if not value then
		return "—"
	end
	local parts = {}
	for i, v in value do
		parts[i] = number(v)
	end
	return table.concat(parts, " ; ")
end

local function fields(value)
	if not value then
		return "—"
	end
	local keys = {}
	for key in value do
		table.insert(keys, key)
	end
	table.sort(keys)
	local parts = {}
	for _, key in keys do
		local v = value[key]
		table.insert(parts, key .. " " .. (type(v) == "number" and number(v) or tostring(v)))
	end
	return table.concat(parts, ", ")
end

local function list(values)
	local parts = {}
	for i, v in values do
		parts[i] = number(v)
	end
	return table.concat(parts, " et ")
end

local function sheet(id)
	local category = Categories.get(id)
	local moveset = category.moveset
	local set = Moveset.get(id)
	local out = {
		"# Fiche de poses : " .. NAMES[id],
		"",
		HEADER,
		string.format(
			"Arme tenue : %s. Longueur : %s studs. Famille : %s.",
			moveset.weaponSide == "Left" and "main gauche" or "main droite",
			number(moveset.weaponLength),
			moveset.family
		),
		"",
		"## Combo d'attaque de base",
		"",
		"| Coup | Durée (s) | Impact (s) | Enchaînement dès (s) | Avancée (studs) | Poses clés (instant) |",
		"|---|---|---|---|---|---|",
	}
	local used, order = {}, {}
	for index, step in moveset.combo do
		local action = set.combo[index]
		local keys = {}
		for _, key in step.keys do
			table.insert(keys, key.pose .. " (" .. number(key.t) .. ")")
			if not used[key.pose] then
				used[key.pose] = true
				table.insert(order, key.pose)
			end
		end
		table.insert(
			out,
			string.format(
				"| %d%s | %s | %s | %s | %s | %s |",
				index,
				step.finisher and " (finisher)" or "",
				number(step.duration),
				list(step.hits),
				number(action.cancelAt),
				number(step.advance or 0),
				table.concat(keys, " → ")
			)
		)
	end
	table.insert(out, "")
	table.insert(out, "## Poses")
	table.insert(out, "")
	table.insert(
		out,
		"Repère du personnage, en studs : x vers sa droite, y vers le haut, z vers l'arrière."
	)
	table.insert(out, "Un champ absent reprend la valeur de la pose précédente.")
	table.insert(out, "")
	table.insert(out, "| Pose | Bassin | Buste | Main d'arme | Direction de l'arme | Autre main |")
	table.insert(out, "|---|---|---|---|---|---|")
	for _, name in order do
		local pose = moveset.poses[name]
		table.insert(
			out,
			string.format(
				"| %s | %s | %s | %s | %s | %s |",
				name,
				fields(pose.hips),
				fields(pose.chest),
				vector(pose.hand),
				vector(pose.blade),
				vector(pose.off)
			)
		)
	end
	table.insert(out, "")
	table.insert(out, "## Capacités")
	table.insert(out, "")
	table.insert(out, "| Capacité | Briques et paramètres |")
	table.insert(out, "|---|---|")
	for _, skill in category.skills do
		local steps = {}
		for _, step in skill.steps do
			table.insert(steps, "`" .. step.brick .. "` (" .. fields(step.params) .. ")")
		end
		table.insert(out, "| " .. skill.name .. " | " .. table.concat(steps, " puis ") .. " |")
	end
	table.insert(out, "")
	return table.concat(out, "\n")
end

fs.writeDir("docs/animations/fiches_poses")
for _, id in Categories.order do
	fs.writeFile("docs/animations/fiches_poses/" .. id .. ".md", sheet(id))
end

local bricks = {
	"# Bibliothèque de briques d'ultimes et de capacités",
	"",
	HEADER,
	"Une brique est une chorégraphie paramétrable, construite sur le vocabulaire de poses de chaque",
	"catégorie. Les dégâts et les portées viennent de `shared/data/combat/Balance`. Un ultime enchaîne",
	"une à quatre briques ; il est composé à partir des données de l'arme (`shared/logic/combat/Profiles`).",
	"",
}
local families = {
	{ "melee", "Mêlée (épées, dagues, lances, haches, masses, fléaux)", "epees" },
	{ "bow", "Arcs", "arcs" },
	{ "crossbow", "Arbalètes", "arbaletes" },
	{ "staff", "Bâtons", "batons_feu" },
}
for _, family in families do
	table.insert(bricks, "## " .. family[2])
	table.insert(bricks, "")
	table.insert(
		bricks,
		"| Brique | Paramètres : min / max / défaut | Durée par défaut (s) | Impacts |"
	)
	table.insert(bricks, "|---|---|---|---|")
	for _, name in Bricks.families[family[1]] do
		local bounds = Bricks.bounds[name]
		local keys = {}
		for key in bounds do
			table.insert(keys, key)
		end
		table.sort(keys)
		local parts = {}
		for _, key in keys do
			local bound = bounds[key]
			if type(bound) == "table" then
				table.insert(
					parts,
					string.format(
						"%s %s / %s / %s",
						key,
						number(bound[1]),
						number(bound[2]),
						number(bound[3])
					)
				)
			else
				table.insert(parts, key .. " (oui ou non, " .. (bound and "oui" or "non") .. ")")
			end
		end
		local built = Bricks.build(family[1], name)
		table.insert(
			bricks,
			string.format(
				"| `%s` | %s | %s | %d |",
				name,
				#parts > 0 and table.concat(parts, " ; ") or "aucun",
				number(built.duration),
				#built.hits
			)
		)
	end
	table.insert(bricks, "")
end
fs.writeFile("docs/animations/bibliotheque_briques.md", table.concat(bricks, "\n"))

local themes = {
	"| Thème | Principale | Secondaire | Lueur | Traînée | Arc | Impact | Sons |",
	"|---|---|---|---|---|---|---|---|",
}
local ids = {}
for id in Themes.list do
	table.insert(ids, id)
end
table.sort(ids)
for _, id in ids do
	local t = Themes.list[id]
	table.insert(
		themes,
		string.format(
			"| %s | %s | %s | %s | %s | %s | %s | %s |",
			id,
			vector(t.primary),
			vector(t.secondary),
			vector(t.glow),
			t.trail,
			t.arc,
			t.impact,
			t.sounds
		)
	)
end

local vfx = fs.readFile("docs/animations/vfx.md")
local first, last = "<!-- themes:debut -->", "<!-- themes:fin -->"
local a = string.find(vfx, first, 1, true)
local b = string.find(vfx, last, 1, true)
assert(a and b, "repères des thèmes absents de vfx.md")
fs.writeFile(
	"docs/animations/vfx.md",
	string.sub(vfx, 1, a + #first - 1)
		.. "\n"
		.. table.concat(themes, "\n")
		.. "\n"
		.. string.sub(vfx, b)
)

print("docs générées")
