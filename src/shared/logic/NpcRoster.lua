--!strict
-- Peuplement des villes et villages : effectifs, noms, métiers, tenues, dialogues, placement dans
-- les rues et quêtes tirées de gabarits. Logique pure et déterministe : mêmes données, même résultat
-- sur tous les serveurs, donc identifiants stables pour les sauvegardes.

local NpcRoster = {}

export type Deps = {
	continent: any,
	bestiary: any,
	kit: any,
	cityPlan: any,
	buildings: any,
	lines: any,
}

export type Rect = { minX: number, maxX: number, minZ: number, maxZ: number }
export type Spot = { x: number, z: number, faceX: number, faceZ: number }

local FOUNTAIN_CLEARANCE = 17
local SPACING = 6
-- Distance entre le bord de la rue (côté façades) et le PNJ.
local CURB = 5
-- Marge autour des façades : les épaules ne traversent pas les murs.
local MARGIN = 1.5

-- Les mêmes options que CityService : sinon les PNJ ne suivraient pas les rues construites.
function NpcRoster.cityOptions(city: any, index: number): any
	local village = city.kind == "relais"
	return {
		seed = index * 131,
		radius = city.radius,
		plaza = if village then 28 else 70,
		density = if village then 0 else 1,
	}
end

local function hashText(text: string): number
	local h = 5381
	for i = 1, #text do
		h = (h * 33 + string.byte(text, i)) % 2147483647
	end
	return h
end

-- Suite pseudo-aléatoire propre à une clé : ajouter un PNJ ne rebat pas les autres.
local function randomFor(key: string): (number) -> number
	local state = hashText(key) % 2147483646 + 1
	local function step(): number
		state = (state * 48271) % 2147483647
		return state
	end
	step()
	step()
	return function(count: number): number
		return 1 + math.floor(step() / 2147483647 * count)
	end
end

local function pick(random: (number) -> number, list: { any }): any
	return list[random(#list)]
end

-- Emprise au sol (rez-de-chaussée, auvents compris) de chaque bâtiment, relative au centre.
function NpcRoster.footprints(deps: Deps, lots: { any }): { Rect }
	local cache: { [string]: Rect } = {}
	local rects: { Rect } = {}
	for _, lot in lots do
		local base = cache[lot.model]
		if base == nil then
			local rect = {
				minX = -lot.width / 2,
				maxX = lot.width / 2,
				minZ = -deps.kit.depth / 2,
				maxZ = deps.kit.depth / 2,
			}
			local building = deps.buildings.plan(deps.kit, lot.model)
			for _, part in building.parts do
				if part.position[2] - part.size[2] / 2 < 7 then
					rect.minX = math.min(rect.minX, part.position[1] - part.size[1] / 2)
					rect.maxX = math.max(rect.maxX, part.position[1] + part.size[1] / 2)
					rect.minZ = math.min(rect.minZ, part.position[3] - part.size[3] / 2)
					rect.maxZ = math.max(rect.maxZ, part.position[3] + part.size[3] / 2)
				end
			end
			cache[lot.model] = rect
			base = rect
		end
		local r = base :: Rect
		local flipped = lot.yaw == 180
		table.insert(rects, {
			minX = lot.x + (if flipped then -r.maxX else r.minX),
			maxX = lot.x + (if flipped then -r.minX else r.maxX),
			minZ = lot.z + (if flipped then -r.maxZ else r.minZ),
			maxZ = lot.z + (if flipped then -r.minZ else r.maxZ),
		})
	end
	return rects
end

-- Mâts et réverbères d'une ville, relatifs à son centre (posés comme CityDecor.decorate).
local function posts(decor: any, plaza: number, reach: number): { { x: number, z: number } }
	local list: { { x: number, z: number } } = {}
	local z = math.max(plaza, decor.lampStart)
	while z < reach do
		for _, sz in { -1, 1 } do
			for _, sx in { -1, 1 } do
				table.insert(list, { x = sx * decor.lampX, z = sz * z })
			end
		end
		z += decor.lampSpacing
	end
	local corner = math.clamp(plaza * decor.cornerFactor, decor.cornerMin, decor.cornerMax)
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			for _, distance in { corner, corner - decor.cornerInset } do
				table.insert(list, { x = sx * distance, z = sz * distance })
			end
		end
	end
	return list
end

-- Sol praticable d'un lieu pour les rondes (position relative au centre) : hors fontaine,
-- bâtiments, devantures et mâts. `obstacles` : NpcMarcheData.obstacles.
function NpcRoster.walkArea(
	deps: Deps,
	city: any,
	index: number,
	obstacles: any
): (number, number) -> boolean
	local options = NpcRoster.cityOptions(city, index)
	local lots = deps.cityPlan.generate(deps.kit, options)
	-- Murs et auvents, avec la marge des épaules.
	local blocked: { Rect } = {}
	for _, rect in NpcRoster.footprints(deps, lots) do
		table.insert(blocked, {
			minX = rect.minX - MARGIN,
			maxX = rect.maxX + MARGIN,
			minZ = rect.minZ - MARGIN,
			maxZ = rect.maxZ + MARGIN,
		})
	end
	-- Devantures : leur saillie va jusqu'au trottoir, sans marge en plus.
	local depth = deps.kit.depth / 2 + obstacles.frontage
	for _, lot in lots do
		table.insert(blocked, {
			minX = lot.x - lot.width / 2,
			maxX = lot.x + lot.width / 2,
			minZ = if lot.yaw == 180 then lot.z - depth else lot.z,
			maxZ = if lot.yaw == 180 then lot.z else lot.z + depth,
		})
	end
	local reach = city.radius * 0.85
	local standing = posts(obstacles.decor, options.plaza, reach)
	return function(x: number, z: number): boolean
		local distance = math.sqrt(x * x + z * z)
		if distance < FOUNTAIN_CLEARANCE or distance > reach - 6 then
			return false
		end
		for _, post in standing do
			if (x - post.x) ^ 2 + (z - post.z) ^ 2 < obstacles.postClearance ^ 2 then
				return false
			end
		end
		for _, rect in blocked do
			if x > rect.minX and x < rect.maxX and z > rect.minZ and z < rect.maxZ then
				return false
			end
		end
		return true
	end
end

-- Emplacements possibles d'un lieu : sur la place et le long des deux bords de chaque rue.
local function spotsOf(deps: Deps, city: any, index: number): ({ Spot }, { Spot })
	local options = NpcRoster.cityOptions(city, index)
	local lots = deps.cityPlan.generate(deps.kit, options)
	local rects = NpcRoster.footprints(deps, lots)
	local around = deps.cityPlan.surroundings(deps.kit, options, city.kind ~= "relais")
	local reach = city.radius * 0.85
	local function free(x: number, z: number): boolean
		local distance = math.sqrt(x * x + z * z)
		if distance < FOUNTAIN_CLEARANCE or distance > reach - 6 then
			return false
		end
		for _, rect in rects do
			if
				x > rect.minX - MARGIN
				and x < rect.maxX + MARGIN
				and z > rect.minZ - MARGIN
				and z < rect.maxZ + MARGIN
			then
				return false
			end
		end
		return true
	end

	local plaza: { Spot } = {}
	local rings: { number } = if city.kind == "relais" then { 22, 26, 19 } else { 34, 44, 54, 64 }
	for _, ring in rings do
		local count = math.floor(2 * math.pi * ring / (SPACING + 3))
		for i = 1, count do
			local angle = (i + ring * 0.37) / count * math.pi * 2
			local x, z = math.cos(angle) * ring, math.sin(angle) * ring
			if free(x, z) then
				table.insert(plaza, { x = x, z = z, faceX = 0, faceZ = 0 })
			end
		end
	end

	local random = randomFor(city.id .. ":rues")
	local keyed: { { key: number, spot: Spot } } = {}
	for _, street in around.streets do
		local alongX = street.sizeX > street.sizeZ
		local length = if alongX then street.sizeX else street.sizeZ
		local width = if alongX then street.sizeZ else street.sizeX
		local t = -length / 2 + 4
		while t < length / 2 - 4 do
			for _, side in { -1, 1 } do
				local edge = side * (width / 2 - CURB)
				local x = street.x + (if alongX then t else edge)
				local z = street.z + (if alongX then edge else t)
				if free(x, z) then
					-- Le centre de la ville reste plus peuplé que les faubourgs.
					local key = random(1000) / 1000 + math.sqrt(x * x + z * z) / reach * 0.7
					table.insert(keyed, {
						key = key,
						spot = {
							x = x,
							z = z,
							faceX = if alongX then x else street.x,
							faceZ = if alongX then street.z else z,
						},
					})
				end
			end
			t += 7
		end
	end
	table.sort(keyed, function(a, b)
		if a.key ~= b.key then
			return a.key < b.key
		elseif a.spot.x ~= b.spot.x then
			return a.spot.x < b.spot.x
		end
		return a.spot.z < b.spot.z
	end)
	local streets: { Spot } = {}
	for _, item in keyed do
		table.insert(streets, item.spot)
	end
	return plaza, streets
end

-- Répartit `total` entre les lieux selon leur poids (plus forts restes), avec un minimum par lieu.
function NpcRoster.apportion(weights: { number }, total: number, minimum: number): { number }
	local sum = 0
	for _, weight in weights do
		sum += weight
	end
	local spare = total - minimum * #weights
	local counts: { number } = {}
	local rests: { { index: number, rest: number } } = {}
	local given = 0
	for i, weight in weights do
		local share = spare * weight / sum
		counts[i] = minimum + math.floor(share)
		given += counts[i]
		table.insert(rests, { index = i, rest = share % 1 })
	end
	table.sort(rests, function(a, b)
		if a.rest ~= b.rest then
			return a.rest > b.rest
		end
		return a.index < b.index
	end)
	for k = 1, total - given do
		local i = rests[k].index
		counts[i] += 1
	end
	return counts
end

-- Zone de chasse autour d'un lieu : celle qui domine juste à l'extérieur de ses murs.
function NpcRoster.huntingZone(deps: Deps, city: any): any
	local continent = deps.continent
	local x, z = city.x, city.z
	local best, bestDistance = nil, math.huge
	for _, region in continent.regions do
		local distance = (x - region.x) ^ 2 + (z - region.z) ^ 2
		if distance < bestDistance then
			best, bestDistance = region.id, distance
		end
	end
	for _, zone in deps.bestiary.zones do
		if zone.region == best then
			return zone
		end
	end
	return deps.bestiary.zones[1]
end

-- Niveaux de monstres réellement rencontrés près du lieu (autour du départ, WorldService les plafonne).
function NpcRoster.levelRange(deps: Deps, city: any): (number, number)
	local zone = NpcRoster.huntingZone(deps, city)
	local high = zone.maxLevel
	if zone.minLevel == 1 then
		local start = deps.continent.start
		local away = math.sqrt((city.x - start.x) ^ 2 + (city.z - start.z) ^ 2)
		high = math.min(high, math.max(3, math.floor(away / 350)))
	end
	return zone.minLevel, high
end

local function xpPerKill(level: number): number
	return (40 + 4 * level) / 6
end

local function round10(value: number): number
	return math.floor(value / 10 + 0.5) * 10
end

local function colorOf(base: { number }, shade: number): { number }
	return {
		math.clamp(math.floor(base[1] * shade), 0, 255),
		math.clamp(math.floor(base[2] * shade), 0, 255),
		math.clamp(math.floor(base[3] * shade), 0, 255),
	}
end

-- Tenue et silhouette d'un PNJ.
function NpcRoster.look(lines: any, key: string, color: { number }): any
	local random = randomFor(key .. ":look")
	return {
		cloth = colorOf(color, pick(random, lines.shades)),
		legs = pick(random, lines.legs),
		skin = pick(random, lines.skins),
		hair = pick(random, lines.hairs),
		body = random(4),
		-- 0 : tête nue (cheveux) ; 1 : bonnet ; 2 : chapeau à larges bords
		hat = random(3) - 1,
	}
end

local function dialogueFor(deps: Deps, npc: any, job: any, city: any, key: string): any
	local lines = deps.lines
	local random = randomFor(key .. ":dialogue")
	local labels = lines.labels
	local zone = NpcRoster.huntingZone(deps, city)
	local placeLines = lines.places[city.id]
	local regionLines = lines.regions[zone.region]

	local jobIndex = random(#job.lines)
	local placeIndex = random(#placeLines)
	local species = pick(random, zone.species).name

	local hello: string
	if npc.role == "habitant" then
		hello = pick(random, lines.greetings) .. " " .. pick(random, lines.moods)
	else
		hello = pick(random, job.hello)
	end

	local back: { label: string, next: string? } = { label = labels.back, next = "start" }
	local bye: { label: string, next: string? } = { label = labels.bye }
	local topics = {
		{
			id = "metier",
			label = pick(random, labels.job),
			text = job.lines[jobIndex] .. " " .. job.lines[jobIndex % #job.lines + 1],
		},
		{
			id = "lieu",
			label = pick(random, labels.place),
			text = placeLines[placeIndex] .. " " .. placeLines[placeIndex % #placeLines + 1],
		},
		{
			id = "alentours",
			label = pick(random, labels.around),
			text = pick(random, regionLines)
				.. " "
				.. string.format(pick(random, lines.hints), species),
		},
		{ id = "rumeur", label = pick(random, labels.rumor), text = pick(random, lines.rumors) },
	}
	-- Les marchands et les donneurs de quête restent brefs : deux sujets seulement.
	local count = if npc.role == "habitant" then 4 else 2
	local choices: { { label: string, next: string? } } = {}
	local tree = {}
	for i = 1, count do
		local topic = topics[i]
		table.insert(choices, { label = topic.label, next = topic.id })
		tree[topic.id] = { text = topic.text, choices = { back, bye } }
	end
	table.insert(choices, bye)
	tree.start = { text = hello, choices = choices }
	return tree
end

-- PNJ générés, hors personnages écrits à la main. `authored` indique ceux qui occupent déjà un
-- identifiant, un nom et une position : { id, place, role, name, x, z }.
function NpcRoster.npcs(deps: Deps, authored: { any }): { any }
	local lines = deps.lines
	local cities = deps.continent.cities
	local weights: { number } = {}
	for i, city in cities do
		weights[i] = city.radius ^ 1.5
	end
	local quotas = {
		marchand = NpcRoster.apportion(weights, lines.totals.marchand, 2),
		donneur = NpcRoster.apportion(weights, lines.totals.donneur, 2),
		habitant = NpcRoster.apportion(weights, lines.totals.habitant, 2),
	}
	local jobs = { marchand = lines.merchants, donneur = lines.givers, habitant = lines.residents }

	local list: { any } = {}
	for index, city in cities do
		local plaza, streets = spotsOf(deps, city, index)
		local taken: { { x: number, z: number } } = {}
		local usedNames: { [string]: boolean } = {}
		for _, npc in authored do
			if npc.place == city.id then
				table.insert(taken, npc)
				usedNames[npc.name] = true
			end
		end
		local function take(spots: { Spot }): Spot?
			while #spots > 0 do
				local spot = table.remove(spots, 1) :: Spot
				local clear = true
				for _, other in taken do
					if (spot.x - other.x) ^ 2 + (spot.z - other.z) ^ 2 < SPACING ^ 2 then
						clear = false
						break
					end
				end
				if clear then
					table.insert(taken, spot)
					return spot
				end
			end
			return nil
		end

		-- Les marchands passent en premier pour obtenir les places proches de la fontaine.
		local central = if city.kind == "relais"
			then { marchand = 2, donneur = 2, habitant = 2 }
			else { marchand = 6, donneur = 4, habitant = 8 }
		for _, role in { "marchand", "donneur", "habitant" } do
			-- Le numéro 1 est le personnage écrit à la main.
			for number = 2, (quotas :: any)[role][index] do
				local id = `{city.id}_{role}_{number}`
				local random = randomFor(id)
				local female = random(2) == 1
				local firstNames = if female then lines.femaleNames else lines.maleNames
				local first, last = random(#firstNames), random(#lines.surnames)
				local name = `{firstNames[first]} {lines.surnames[last]}`
				while usedNames[name] do
					last = last % #lines.surnames + 1
					first = first % #firstNames + 1
					name = `{firstNames[first]} {lines.surnames[last]}`
				end
				usedNames[name] = true
				local roleJobs = (jobs :: any)[role]
				-- Les métiers tournent pour que chaque lieu en montre le plus possible.
				local job = roleJobs[(number + index * 3) % #roleJobs + 1]

				local spot: Spot? = nil
				if number - 1 <= (central :: any)[role] then
					spot = take(plaza)
				end
				spot = spot or take(streets) or take(plaza)
				assert(spot ~= nil, "plus de place pour les PNJ à " .. city.id)

				local npc = {
					id = id,
					place = city.id,
					role = role,
					name = name,
					female = female,
					title = if female then job.f else job.m,
					x = spot.x,
					z = spot.z,
					faceX = spot.faceX,
					faceZ = spot.faceZ,
					look = NpcRoster.look(lines, id, job.color),
					dialogue = {},
				}
				npc.dialogue = dialogueFor(deps, npc, job, city, id)
				table.insert(list, npc)
			end
		end
	end
	return list
end

local function huntQuest(deps: Deps, _: any, city: any, random: (number) -> number): any
	local lines = deps.lines
	local zone = NpcRoster.huntingZone(deps, city)
	local low, high = NpcRoster.levelRange(deps, city)
	local species = pick(random, zone.species)
	local monsterLevel = low + random(math.max(1, math.min(high - low, 10))) - 1
	local count = 4 + random(8)
	return {
		kind = "kill",
		level = monsterLevel,
		species = species.id,
		monsterLevel = monsterLevel,
		count = count,
		title = `{pick(random, lines.hunt.titles)} : {species.name}`,
		text = string.format(
			"%s On signale surtout ceci : %s. Abats %d créatures de niveau %d ou plus.",
			pick(random, lines.hunt.intros),
			species.name,
			count,
			monsterLevel
		),
		reward = {
			xp = round10(count * xpPerKill(monsterLevel) * 3),
			ecus = round10(30 + count * 5 + monsterLevel * 3),
		},
	}
end

local function harvestQuest(deps: any, _: any, city: any, random: (number) -> number): any
	local lines = deps.lines
	local low = NpcRoster.levelRange(deps, city)
	local entry = pick(random, lines.harvest.materials)
	local count = entry.count + random(entry.count) - 1
	return {
		kind = "harvest",
		level = low,
		material = entry.id,
		count = count,
		title = `{entry.title} pour {deps.names[city.id]}`,
		text = pick(random, lines.harvest.intros) .. " " .. string.format(entry.ask, count),
		reward = {
			xp = round10(count * xpPerKill(low) * 3),
			ecus = round10(30 + count * 7 + low * 2),
		},
	}
end

-- Quêtes générées. Chaque donneur en propose une (un sur trois en a deux), un habitant sur trois
-- propose une quête secondaire. `names` : nom affiché de chaque lieu.
function NpcRoster.quests(deps: Deps, npcs: { any }, names: { [string]: string }): { any }
	local lines = deps.lines
	local context: any = table.clone(deps :: any)
	context.names = names

	local cities: { [string]: any } = {}
	for _, city in deps.continent.cities do
		cities[city.id] = city
	end
	local residents: { [string]: { any } } = {}
	for _, npc in npcs do
		local list = residents[npc.place]
		if list == nil then
			list = {}
			residents[npc.place] = list
		end
		table.insert(list, npc)
	end
	local function distance(a: any, b: any): number
		return math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2)
	end

	local function deliveryQuest(_: any, _npc: any, city: any, random: (number) -> number): any
		local others = {}
		for _, other in deps.continent.cities do
			if other.id ~= city.id and residents[other.id] ~= nil then
				table.insert(others, other)
			end
		end
		table.sort(others, function(a, b)
			return distance(city, a) < distance(city, b)
		end)
		local destination = others[random(math.min(3, #others))]
		local target = pick(random, residents[destination.id])
		local template = pick(random, lines.delivery)
		local low = NpcRoster.levelRange(deps, city)
		local km = distance(city, destination) / 1000
		local where = if destination.kind == "relais"
			then "au " .. names[destination.id]
			else "à " .. names[destination.id]
		return {
			kind = "message",
			level = low,
			target = target.id,
			title = template.title,
			text = `{template.intro} Va trouver {target.name}, {where}.`,
			reward = {
				xp = round10(80 + xpPerKill(low) * 8 + km * 30),
				ecus = round10(40 + low * 2 + km * 12),
			},
		}
	end

	local builders = { huntQuest, harvestQuest, deliveryQuest }
	local quests: { any } = {}
	local seen = { donneur = 0, habitant = 0 }
	for _, npc in npcs do
		local amount = 0
		if npc.role == "donneur" then
			seen.donneur += 1
			amount = if seen.donneur % 3 == 0 then 2 else 1
		elseif npc.role == "habitant" then
			seen.habitant += 1
			amount = if seen.habitant % 3 == 0 then 1 else 0
		end
		-- Les personnages écrits à la main ont leurs propres quêtes.
		if npc.authored then
			amount = 0
		end
		local random = randomFor(npc.id .. ":quetes")
		local first = random(#builders)
		for k = 1, amount do
			local build = builders[(first + k - 2) % #builders + 1]
			local quest = build(context, npc, cities[npc.place], random)
			quest.id = `g_{npc.id}_{k}`
			quest.giver = npc.id
			quest.thanks = pick(random, lines.thanks)
			table.insert(quests, quest)
		end
	end
	return quests
end

return NpcRoster
