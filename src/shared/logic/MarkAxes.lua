--!strict
-- Les trois axes de la page de la marque (plan §11) : le Corps, la Main, le Nom. Transforme les états reçus
-- du serveur en lignes prêtes à écrire (clés de texte et valeurs). Logique pure : aucun texte ici, et aucune
-- valeur inventée ; ce que le serveur n'envoie pas donne une ligne absente ou un axe vide.

local LinePaths = require("./LinePaths")

export type Line = {
	-- Nom : clé de texte, et repli si la clé n'existe pas.
	key: string,
	fallback: string,
	value: string,
	-- Avancement vers le palier suivant (0 à 1), ou nil.
	ratio: number?,
}
export type Section = { titleKey: string, lines: { Line } }
export type Axis = {
	id: string, -- "corps" | "main" | "nom"
	-- Remplissage du dessin (0 à 1).
	ratio: number,
	-- Titre chiffré de l'axe : clé et arguments.
	headKey: string,
	headArgs: { any },
	sections: { Section },
	empty: boolean,
}
export type View = { stage: number, level: number, axes: { Axis } }

local MarkAxes = {}

MarkAxes.MAX_LEVEL = 200
MarkAxes.order = { "corps", "main", "nom" }

local function count(value: any, fallback: number): number
	return if type(value) == "number"
			and value == value
			and math.abs(value) < math.huge
		then value
		else fallback
end

local function share(part: number, whole: number): number
	return if whole > 0 then math.clamp(part / whole, 0, 1) else 0
end

-- Branches du Destin retenues par `keep`, dans l'ordre des données.
local function branches(destiny: any, tracks: { any }, maxLevel: number, keep: (any) -> boolean)
	local lines: { Line } = {}
	local sum = 0
	for _, track in tracks do
		local info = if type(destiny) == "table" and type(destiny.branches) == "table"
			then destiny.branches[track.id]
			else nil
		if info ~= nil and keep(track) then
			local level = count(info.level, 0)
			sum += level
			table.insert(lines, {
				key = "ui_destin_nom_" .. track.id,
				fallback = track.id,
				value = `{level} / {maxLevel}`,
				ratio = if count(info.need, 0) > 0 then share(count(info.xp, 0), info.need) else 1,
			})
		end
	end
	return lines, if #lines > 0 then sum / (#lines * maxLevel) else 0
end

export type Input = {
	player: any,
	classes: any,
	destiny: any,
	crafting: any,
	-- Renommée : { rankKey?, title?, cities = { { id, name, value, max } }, achievements? = { done, total } }.
	renown: any,
	statNames: { string },
	tracks: { any },
	maxTrackLevel: number,
}

function MarkAxes.build(input: Input): View
	local player = if type(input.player) == "table" then input.player else {}
	local level = math.max(1, count(player.level, 1))

	-- Le Corps : niveau, statistiques, talents (équipement et activités du Destin).
	local bodySections: { Section } = {}
	if type(player.values) == "table" then
		local lines: { Line } = {}
		for _, name in input.statNames do
			local spent = if type(player.stats) == "table" then count(player.stats[name], 0) else 0
			table.insert(lines, {
				key = "stat_" .. name,
				fallback = name,
				value = tostring(math.floor(count(player.values[name], 0) * 10 + 0.5) / 10),
				ratio = share(spent, count(player.maxPointsPerStat, 0)),
			})
		end
		table.insert(bodySections, { titleKey = "interface_marque_stats", lines = lines })
	end
	local talents = branches(input.destiny, input.tracks, input.maxTrackLevel, function(track)
		return track.category == nil
	end)
	if #talents > 0 then
		table.insert(bodySections, { titleKey = "interface_marque_talents", lines = talents })
	end

	-- La Main : classe, maîtrises d'armes, métiers.
	local handSections: { Section } = {}
	local masteries, masteryRatio = branches(
		input.destiny,
		input.tracks,
		input.maxTrackLevel,
		function(track)
			return track.category ~= nil
		end
	)
	local jobs: { Line } = {}
	local jobSum = 0
	if type(input.crafting) == "table" and type(input.crafting.skills) == "table" then
		local names: { string } = {}
		for name in input.crafting.skills do
			table.insert(names, name)
		end
		table.sort(names)
		for _, name in names do
			local skill = input.crafting.skills[name]
			local jobLevel = count(skill.level, 0)
			jobSum += jobLevel
			table.insert(jobs, {
				key = "station_" .. name,
				fallback = name,
				value = tostring(jobLevel),
				ratio = share(count(skill.xp, 0), count(skill.xpToNext, 0)),
			})
		end
	end
	if #jobs > 0 then
		table.insert(handSections, { titleKey = "interface_marque_metiers", lines = jobs })
	end
	if #masteries > 0 then
		table.insert(handSections, { titleKey = "interface_marque_armes", lines = masteries })
	end
	local jobRatio = if #jobs > 0 then share(jobSum / #jobs, 100) else 0
	local classId = if type(input.classes) == "table"
			and type(input.classes.classId) == "string"
		then input.classes.classId
		else nil

	-- Le Nom : rang, villes, succès.
	local renown = if type(input.renown) == "table" then input.renown else {}
	local nameSections: { Section } = {}
	local cities: { Line } = {}
	local citySum = 0
	if type(renown.cities) == "table" then
		for _, city in renown.cities do
			local ratio = share(count(city.value, 0), count(city.max, 0))
			citySum += ratio
			table.insert(cities, {
				key = "city_" .. tostring(city.id),
				fallback = tostring(city.name or city.id),
				value = tostring(math.floor(count(city.value, 0))),
				ratio = ratio,
			})
		end
	end
	if #cities > 0 then
		table.insert(nameSections, { titleKey = "interface_marque_villes", lines = cities })
	end
	local achievementRatio = 0
	if type(renown.achievements) == "table" and count(renown.achievements.total, 0) > 0 then
		local done, total = count(renown.achievements.done, 0), renown.achievements.total
		achievementRatio = share(done, total)
		table.insert(nameSections, {
			titleKey = "interface_marque_honneurs",
			lines = {
				{
					key = "interface_marque_succes",
					fallback = "",
					value = `{done} / {total}`,
					ratio = achievementRatio,
				},
			},
		})
	end
	local rankKey = if type(renown.rankKey) == "string" then renown.rankKey else nil

	return {
		stage = LinePaths.markStage(level),
		level = level,
		axes = {
			{
				id = "corps",
				ratio = share(level, MarkAxes.MAX_LEVEL),
				headKey = "interface_marque_corps_tete",
				headArgs = { level },
				sections = bodySections,
				empty = #bodySections == 0,
			},
			{
				id = "main",
				ratio = math.max(jobRatio, masteryRatio),
				headKey = if classId ~= nil
					then "class_" .. classId
					else "interface_marque_sans_classe",
				headArgs = {},
				sections = handSections,
				empty = #handSections == 0,
			},
			{
				id = "nom",
				ratio = math.max(if #cities > 0 then citySum / #cities else 0, achievementRatio),
				headKey = rankKey or "interface_marque_sans_nom",
				headArgs = {},
				sections = nameSections,
				empty = #nameSections == 0,
			},
		},
	}
end

return MarkAxes
