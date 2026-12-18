--!nocheck
-- Contrôle de cohérence des zones du continent (lecture seule, aucune donnée modifiée).
-- Pourquoi : les mêmes identifiants de région et les mêmes coordonnées sont lus par le terrain, la musique,
-- la météo, les lieux et les villes. Une faute de frappe, une ville posée hors du continent ou une zone de lieu
-- décalée de sa région ne se verrait qu'en jeu, et seulement si on regarde au bon endroit.
--
-- Usage (depuis la racine du dépôt) : lune run tools/lune/check_map_zones --rapport
-- Code de sortie 1 si au moins une anomalie. Sans `--rapport`, le module ne fait que se charger : c'est le cas
-- quand tests/MapZonesConsistency.spec.lua le réutilise. `audit(sources)` accepte des données fabriquées, ce qui
-- permet de prouver que chaque règle détecte bien sa faute.
--
-- Règles (la lettre sert de préfixe dans le rapport) :
--   a. chaque région a un identifiant en minuscules, unique, et un centre numérique situé dans le continent ;
--   b. deux centres de région ne sont pas plus proches que la largeur de transition (ContinentData.regionBlend) ;
--   c. chaque ville a un identifiant unique, un genre connu, un rayon positif, reste dans le continent et ne
--      chevauche aucune autre ville ;
--   d. la capitale est sur le plateau, à l'endroit de PlateauData.capital ; chaque village du plateau est dans
--      le plateau, hors du disque de la capitale, et porte un nom ;
--   e. les routes et le fleuve restent dans le continent ;
--   f. chaque point d'intérêt de PoiExtraData a une zone rectangulaire bien formée, centrée sur sa région,
--      entièrement dans le continent ;
--   g. chaque identifiant de région cité par MusicData, WeatherData ou PoiExtraData existe, et réciproquement
--      chaque région a sa piste d'exploration.

local process = require("@lune/process")

local Zones = {}

-- Genres de ville autorisés (ContinentData.cities.kind).
local CITY_KINDS = { ville = true, capitale = true, relais = true }

-- Tolérance (en studs) pour comparer deux coordonnées censées être identiques.
local SAME_POINT_TOLERANCE = 1

-- Motif d'un identifiant de région : minuscules, chiffres et tirets bas, sans espace ni accent.
local SLUG_PATTERN = "^[a-z][a-z0-9_]*$"

local function distance(x1: number, z1: number, x2: number, z2: number): number
	local dx = x1 - x2
	local dz = z1 - z2
	return math.sqrt(dx * dx + dz * dz)
end

local function isNumber(value: any): boolean
	return type(value) == "number" and value == value and math.abs(value) ~= math.huge
end

-- Lecture par défaut : les vrais modules de données du dépôt. Chargés ici et non en tête de fichier pour que
-- `audit` puisse recevoir des données fabriquées sans les charger.
local function realSources(): { [string]: any }
	return {
		continent = require("../../src/shared/data/ContinentData"),
		plateau = require("../../src/shared/data/PlateauData"),
		poiExtra = require("../../src/shared/data/PoiExtraData"),
		music = require("../../src/shared/data/MusicData"),
		weather = require("../../src/shared/data/WeatherData"),
	}
end

-- Parcourt récursivement une donnée et renvoie toutes les valeurs du champ `region` rencontrées.
-- Permet de lire WeatherData ou PoiExtraData sans connaître leur forme exacte.
local function collectRegionRefs(value: any, out: { string }, seen: { [any]: boolean }): { string }
	if type(value) ~= "table" or seen[value] then
		return out
	end
	seen[value] = true
	if type(value.region) == "string" then
		table.insert(out, value.region)
	end
	for _, child in value do
		collectRegionRefs(child, out, seen)
	end
	return out
end

function Zones.audit(sources: { [string]: any }?): {
	problems: { { rule: string, message: string } },
	counts: { [string]: number },
}
	local src = sources or realSources()
	local continent = src.continent
	local plateau = src.plateau
	local problems: { { rule: string, message: string } } = {}
	local counts = { regions = 0, cities = 0, villages = 0, roads = 0, pois = 0, refs = 0 }

	local function add(rule: string, message: string)
		table.insert(problems, { rule = rule, message = message })
	end

	local radius = continent.radius

	-- a. Régions : identifiant, unicité, centre dans le continent.
	local regionById: { [string]: any } = {}
	local regionList: { any } = {}
	for index, region in continent.regions do
		counts.regions += 1
		local id = region.id
		if type(id) ~= "string" or id == "" then
			add("a", string.format("région #%d sans identifiant", index))
		else
			if string.match(id, SLUG_PATTERN) == nil then
				add(
					"a",
					string.format(
						"région « %s » : identifiant hors minuscules, chiffres et tirets bas",
						id
					)
				)
			end
			if regionById[id] ~= nil then
				add("a", string.format("région « %s » en double", id))
			end
			regionById[id] = region
			table.insert(regionList, region)
		end
		if not isNumber(region.x) or not isNumber(region.z) then
			add(
				"a",
				string.format(
					"région « %s » : coordonnées absentes ou non numériques",
					tostring(id)
				)
			)
		elseif distance(region.x, region.z, 0, 0) > radius then
			add("a", string.format("région « %s » : centre hors du continent", tostring(id)))
		end
	end

	-- b. Centres de régions : pas plus proches que la transition entre régions.
	local blend = continent.regionBlend or 0
	for i = 1, #regionList do
		for j = i + 1, #regionList do
			local a, b = regionList[i], regionList[j]
			if isNumber(a.x) and isNumber(a.z) and isNumber(b.x) and isNumber(b.z) then
				local d = distance(a.x, a.z, b.x, b.z)
				if d < blend then
					add(
						"b",
						string.format(
							"régions « %s » et « %s » trop proches (%.0f studs, minimum %.0f)",
							a.id,
							b.id,
							d,
							blend
						)
					)
				end
			end
		end
	end

	-- c. Villes : genre, rayon, dans le continent, pas de chevauchement.
	local cities = continent.cities
	local cityIds: { [string]: boolean } = {}
	for index, city in cities do
		counts.cities += 1
		local label = tostring(city.id or ("#" .. index))
		if type(city.id) ~= "string" or city.id == "" then
			add("c", string.format("ville #%d sans identifiant", index))
		elseif cityIds[city.id] then
			add("c", string.format("ville « %s » en double", city.id))
		end
		cityIds[label] = true
		if not CITY_KINDS[city.kind] then
			add(
				"c",
				string.format("ville « %s » : genre inconnu (%s)", label, tostring(city.kind))
			)
		end
		if
			not isNumber(city.x)
			or not isNumber(city.z)
			or not isNumber(city.radius)
			or city.radius <= 0
		then
			add("c", string.format("ville « %s » : position ou rayon invalide", label))
		elseif distance(city.x, city.z, 0, 0) + city.radius > radius then
			add("c", string.format("ville « %s » : déborde du continent", label))
		end
	end
	for i = 1, #cities do
		for j = i + 1, #cities do
			local a, b = cities[i], cities[j]
			if
				isNumber(a.x)
				and isNumber(a.z)
				and isNumber(a.radius)
				and isNumber(b.x)
				and isNumber(b.z)
				and isNumber(b.radius)
			then
				local d = distance(a.x, a.z, b.x, b.z)
				if d < a.radius + b.radius then
					add(
						"c",
						string.format(
							"villes « %s » et « %s » se chevauchent",
							tostring(a.id),
							tostring(b.id)
						)
					)
				end
			end
		end
	end

	-- d. Plateau : capitale à sa place, villages dans le plateau, hors du disque de la capitale, nommés.
	local capital = nil
	for _, city in cities do
		if city.kind == "capitale" then
			capital = city
		end
	end
	if capital == nil then
		add("d", "aucune ville de genre « capitale »")
	elseif
		plateau ~= nil
		and plateau.capital ~= nil
		and (
			math.abs(capital.x - plateau.capital.x) > SAME_POINT_TOLERANCE
			or math.abs(capital.z - plateau.capital.z) > SAME_POINT_TOLERANCE
		)
	then
		add(
			"d",
			string.format(
				"capitale « %s » (%.0f, %.0f) ne correspond pas à PlateauData.capital (%.0f, %.0f)",
				tostring(capital.id),
				capital.x,
				capital.z,
				plateau.capital.x,
				plateau.capital.z
			)
		)
	end
	if plateau ~= nil then
		local capitalSector = nil
		for _, sector in plateau.sectors do
			if sector.id == "capitale" then
				capitalSector = sector
			end
		end
		local villageIds: { [string]: boolean } = {}
		for index, village in plateau.villages do
			counts.villages += 1
			local label = tostring(village.id or ("#" .. index))
			if type(village.name) ~= "string" or village.name == "" then
				add("d", string.format("village « %s » sans nom", label))
			end
			if villageIds[label] then
				add("d", string.format("village « %s » en double", label))
			end
			villageIds[label] = true
			if
				not isNumber(village.x)
				or not isNumber(village.z)
				or not isNumber(village.radius)
			then
				add("d", string.format("village « %s » : position ou rayon invalide", label))
			else
				local d = distance(village.x, village.z, plateau.center.x, plateau.center.z)
				if d + village.radius > plateau.topRadius then
					add("d", string.format("village « %s » déborde du plateau", label))
				end
				if capitalSector ~= nil and d - village.radius < capitalSector.rMax then
					add("d", string.format("village « %s » dans le disque de la capitale", label))
				end
			end
		end
	end

	-- e. Routes et fleuve : points dans le continent.
	local function checkPolyline(label: string, points: { any })
		counts.roads += 1
		for _, point in points do
			if not isNumber(point[1]) or not isNumber(point[2]) then
				add("e", string.format("%s : point non numérique", label))
			elseif distance(point[1], point[2], 0, 0) > radius then
				add(
					"e",
					string.format(
						"%s : point (%.0f, %.0f) hors du continent",
						label,
						point[1],
						point[2]
					)
				)
			end
		end
	end
	for index, road in continent.roads do
		checkPolyline(string.format("route #%d", index), road)
	end
	if continent.river ~= nil then
		checkPolyline("fleuve", continent.river)
	end

	-- f. Points d'intérêt supplémentaires : zone rectangulaire centrée sur la région, dans le continent.
	local poiIds: { [string]: boolean } = {}
	for _, poi in src.poiExtra.list do
		counts.pois += 1
		local label = tostring(poi.id)
		if poiIds[label] then
			add("f", string.format("point d'intérêt « %s » en double", label))
		end
		poiIds[label] = true
		local zone = poi.zone
		if
			zone == nil
			or not (
				isNumber(zone.minX)
				and isNumber(zone.maxX)
				and isNumber(zone.minZ)
				and isNumber(zone.maxZ)
			)
		then
			add("f", string.format("point « %s » : zone absente ou incomplète", label))
		else
			if zone.minX >= zone.maxX or zone.minZ >= zone.maxZ then
				add("f", string.format("point « %s » : zone mal formée (min ≥ max)", label))
			end
			local region = regionById[poi.region]
			if region == nil then
				add(
					"f",
					string.format(
						"point « %s » : région « %s » inconnue",
						label,
						tostring(poi.region)
					)
				)
			elseif
				math.abs((zone.minX + zone.maxX) / 2 - region.x) > SAME_POINT_TOLERANCE
				or math.abs((zone.minZ + zone.maxZ) / 2 - region.z) > SAME_POINT_TOLERANCE
			then
				add(
					"f",
					string.format(
						"point « %s » : zone non centrée sur la région « %s »",
						label,
						region.id
					)
				)
			end
			for _, corner in
				{
					{ zone.minX, zone.minZ },
					{ zone.minX, zone.maxZ },
					{ zone.maxX, zone.minZ },
					{ zone.maxX, zone.maxZ },
				}
			do
				if distance(corner[1], corner[2], 0, 0) > radius then
					add("f", string.format("point « %s » : zone déborde du continent", label))
					break
				end
			end
		end
	end

	-- g. Identifiants de région cités ailleurs : existants, et chaque région a sa piste de musique.
	local refs: { string } = {}
	collectRegionRefs(src.weather, refs, {})
	collectRegionRefs(src.poiExtra, refs, {})
	for _, ref in refs do
		counts.refs += 1
		if regionById[ref] == nil then
			add(
				"g",
				string.format(
					"identifiant de région « %s » cité mais absent de ContinentData.regions",
					ref
				)
			)
		end
	end
	local exploration = src.music.exploration or {}
	for _, region in regionList do
		if exploration[region.id] == nil then
			add(
				"g",
				string.format(
					"région « %s » sans piste d'exploration (MusicData.exploration)",
					region.id
				)
			)
		end
	end
	for id in exploration do
		if regionById[id] == nil then
			add(
				"g",
				string.format(
					"piste d'exploration « %s » pour une région absente de ContinentData.regions",
					id
				)
			)
		end
	end

	-- Météo : WeatherData.weights est indexé par région ; une région sans poids n'aurait jamais de temps.
	local weights = src.weather.weights or {}
	for id in weights do
		if regionById[id] == nil then
			add(
				"g",
				string.format(
					"météo « %s » pour une région absente de ContinentData.regions",
					id
				)
			)
		end
	end
	for _, region in regionList do
		if weights[region.id] == nil then
			add(
				"g",
				string.format(
					"région « %s » sans poids météo (WeatherData.weights)",
					region.id
				)
			)
		end
	end

	return { problems = problems, counts = counts }
end

if table.find(process.args, "--rapport") ~= nil then
	local report = Zones.audit()
	local c = report.counts
	print(
		string.format(
			"Contrôles : %d régions, %d villes, %d villages, %d tracés, %d points d'intérêt, %d références de région",
			c.regions,
			c.cities,
			c.villages,
			c.roads,
			c.pois,
			c.refs
		)
	)
	for _, problem in report.problems do
		print(string.format("[%s] %s", problem.rule, problem.message))
	end
	if #report.problems == 0 then
		print("Aucune anomalie de cohérence des zones.")
	end
	process.exit(if #report.problems == 0 then 0 else 1)
end

return Zones
