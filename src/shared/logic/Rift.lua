--!strict
-- Ouvertures de la Fêlure : calendrier commun, éclats d'un serveur, récolte une seule fois. Logique pure.

local RiftData = (require :: any)(
	if game ~= nil then script.Parent.Parent.data.RiftData else "../data/RiftData"
)
local RegionMap = (require :: any)(
	if game ~= nil then script.Parent.Parent.data.RegionMap else "../data/RegionMap"
)
local Seeded = (require :: any)(if game ~= nil then script.Parent.Seeded else "./Seeded")
local Region = (require :: any)(if game ~= nil then script.Parent.Region else "./Region")

export type Opening = { id: string, region: string, start: number }
export type Field = {
	id: string,
	-- shard -> userId qui l'a récolté.
	taken: { [number]: string },
	count: { [string]: number },
}

local Rift = {}

local regions = {}
for _, region in RegionMap.regions do
	if not RiftData.CALM_REGIONS[region.id] then
		table.insert(regions, region.id)
	end
end

-- Les trois ouvertures d'une semaine, dans l'ordre.
function Rift.ofWeek(week: number): { Opening }
	local out = {}
	local third = RiftData.WEEK / RiftData.PER_WEEK
	for index = 1, RiftData.PER_WEEK do
		local random = Seeded.new(`felure|{week}|{index}`)
		local room = third - 2 * RiftData.MARGIN - RiftData.DURATION
		local start = week * RiftData.WEEK + (index - 1) * third + RiftData.MARGIN
		table.insert(out, {
			id = `felure{week}-{index}`,
			start = math.floor(start + random() * room),
			region = regions[1 + math.floor(random() * #regions)],
		})
	end
	return out
end

-- L'ouverture en cours, ou la prochaine.
function Rift.current(now: number): Opening
	local week = math.floor(now / RiftData.WEEK)
	for offset = 0, 1 do
		for _, opening in Rift.ofWeek(week + offset) do
			if now < opening.start + RiftData.DURATION then
				return opening
			end
		end
	end
	return Rift.ofWeek(week + 2)[1]
end

-- "calme", "signes" ou "ouverte".
function Rift.phase(opening: Opening, now: number): string
	if now >= opening.start and now < opening.start + RiftData.DURATION then
		return "ouverte"
	elseif now < opening.start and now >= opening.start - RiftData.SIGN_SECONDS then
		return "signes"
	end
	return "calme"
end

-- Cœur de l'ouverture : un point de la région, hors des villes. Le même sur tous les serveurs.
function Rift.center(opening: Opening): (number?, number?)
	local random = Seeded.new(`coeur|{opening.id}`)
	local cells = {}
	for line = 0, RegionMap.size - 1 do
		local runs = RegionMap.rows[line + 1]
		local column = 0
		for i = 1, #runs, 2 do
			local last = runs[i]
			local region = RegionMap.regions[runs[i + 1]]
			if region ~= nil and region.id == opening.region then
				-- On évite les lisières : les éclats restent dans la région.
				for c = column + 1, last - 1 do
					table.insert(cells, { c, line })
				end
			end
			column = last + 1
		end
	end
	if #cells == 0 then
		return nil, nil
	end
	for _ = 1, 40 do
		local cell = cells[1 + math.floor(random() * #cells)]
		local x = RegionMap.origin + cell[1] * RegionMap.cell
		local z = RegionMap.origin + cell[2] * RegionMap.cell
		-- Toute la couronne d'éclats doit tenir dans la région.
		local clear = true
		local reach = RiftData.SPREAD_MAX
		for step = 0, 7 do
			local angle = step * math.pi / 4
			if
				Region.regionAt(x + math.cos(angle) * reach, z + math.sin(angle) * reach)
				~= opening.region
			then
				clear = false
				break
			end
		end
		for _, town in RegionMap.towns do
			local keep = town.radius + RiftData.SPREAD_MAX
			if (x - town.x) ^ 2 + (z - town.z) ^ 2 <= keep * keep then
				clear = false
				break
			end
		end
		if clear then
			return x, z
		end
	end
	return nil, nil
end

-- Place au sol de l'éclat `shard` : en couronne autour du cœur.
function Rift.shardSpot(opening: Opening, shard: number): (number?, number?)
	if type(shard) ~= "number" or shard % 1 ~= 0 or shard < 1 or shard > RiftData.SHARDS then
		return nil, nil
	end
	local x, z = Rift.center(opening)
	if x == nil or z == nil then
		return nil, nil
	end
	local random = Seeded.new(`eclat|{opening.id}|{shard}`)
	local angle = (shard - 1 + random() * 0.6) / RiftData.SHARDS * 2 * math.pi
	local radius = RiftData.SPREAD_MIN + random() * (RiftData.SPREAD_MAX - RiftData.SPREAD_MIN)
	return x + math.cos(angle) * radius, z + math.sin(angle) * radius
end

function Rift.countValid(value: any): boolean
	return type(value) == "number" and value % 1 == 0 and value >= 0 and value <= 1000
end

-- Éclats déjà pris par ce profil à cette ouverture, tous serveurs confondus.
function Rift.shardsTaken(profile: any, openingId: string): number
	local state = profile.felure
	if type(state) ~= "table" or state.id ~= openingId then
		return 0
	end
	return if Rift.countValid(state.pris) then state.pris else RiftData.PER_PLAYER
end

-- Récolte complète : distance vérifiée par l'appelant, place dans le sac avant de prendre, éclat rendu si le don
-- échoue. La limite est comptée dans le profil (`profile.felure`), écrit juste avant le don et sans attente entre
-- les deux : la sauvegarde ne peut pas garder l'un sans l'autre.
function Rift.harvest(
	field: Field,
	opening: Opening,
	shard: number,
	userId: string,
	now: number,
	hasRoom: () -> boolean,
	grant: () -> boolean,
	profile: any
): (boolean, string?)
	if not hasRoom() then
		return false, "bag"
	end
	local already = Rift.shardsTaken(profile, opening.id)
	if already >= RiftData.PER_PLAYER then
		return false, "enough"
	end
	local ok, reason = Rift.claim(field, opening, shard, userId, now)
	if not ok then
		return false, reason
	end
	local before = profile.felure
	profile.felure = { id = opening.id, pris = already + 1 }
	if not grant() then
		profile.felure = before
		field.taken[shard] = nil
		field.count[userId] -= 1
		return false, "bag"
	end
	return true, nil
end

-- Espèces dont le modèle 3D est envoyé : celles des fichiers de zone et des quadrupèdes.
function Rift.readySpecies(modelIds: any): { [string]: boolean }
	local ready: { [string]: boolean } = {}
	for _, zone in modelIds.zones do
		for _, node in zone.monsters do
			ready[(string.gsub(node, "^Monstre_", ""))] = true
		end
	end
	for id in modelIds.quadrupedes do
		ready[id] = true
	end
	return ready
end

-- Tirage d'un monstre ordinaire de la zone parmi les espèces prêtes, ou nil.
function Rift.readyRoll(
	spawning: any,
	zoneId: string,
	ready: { [string]: boolean },
	seed: number
): any
	for attempt = 0, 30 do
		local spawn = spawning.roll(zoneId, seed * 101 + attempt)
		if spawn ~= nil and not spawn.boss and ready[spawn.species.id] then
			return spawn
		end
	end
	return nil
end

function Rift.newField(openingId: string): Field
	return { id = openingId, taken = {}, count = {} }
end

-- Récolte un éclat. Vrai une seule fois par éclat ; bornée par joueur. L'appelant vérifie la distance.
function Rift.claim(
	field: Field,
	opening: Opening,
	shard: number,
	userId: string,
	now: number
): (boolean, string?)
	if field.id ~= opening.id or Rift.phase(opening, now) ~= "ouverte" then
		return false, "closed"
	end
	if type(shard) ~= "number" or shard % 1 ~= 0 or shard < 1 or shard > RiftData.SHARDS then
		return false, "unknown"
	end
	if field.taken[shard] ~= nil then
		return false, "taken"
	end
	if (field.count[userId] or 0) >= RiftData.PER_PLAYER then
		return false, "enough"
	end
	field.taken[shard] = userId
	field.count[userId] = (field.count[userId] or 0) + 1
	return true, nil
end

-- L'éclat récolté à `takenAt` est-il encore assez chaud pour la forge ?
function Rift.isHot(takenAt: number, now: number): boolean
	return now >= takenAt and now - takenAt < RiftData.HOT_SECONDS
end

return Rift
