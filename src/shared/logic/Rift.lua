--!strict
-- Ouvertures de la Fêlure : calendrier commun, éclats d'un serveur, récolte une seule fois. Logique pure.

local RiftData = (require :: any)(
	if game ~= nil then script.Parent.Parent.data.RiftData else "../data/RiftData"
)
local RegionMap = (require :: any)(
	if game ~= nil then script.Parent.Parent.data.RegionMap else "../data/RegionMap"
)
local Seeded = (require :: any)(if game ~= nil then script.Parent.Seeded else "./Seeded")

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
