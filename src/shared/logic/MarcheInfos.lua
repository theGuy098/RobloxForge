--!strict
-- Marché des informations : ce qui est vrai à l'instant de l'achat, et le carnet du joueur
-- (`profile.marcheInfos`). Logique pure, sans hasard : tout vient des horloges publiques, des données du jeu
-- et du profil du joueur lui-même. Un carnet abîmé n'est ni réécrit ni payé.

local function load(group: string, name: string): any
	if game ~= nil then
		return (require :: any)((script :: any).Parent.Parent[group][name])
	end
	return (require :: any)("../" .. group .. "/" .. name)
end

local Data = load("data", "MarcheInfosData")
local DecouvertesData = load("data", "DecouvertesData")
local RegionMap = load("data", "RegionMap")
local RiftData = load("data", "RiftData")
local Decouvertes = load("logic", "Decouvertes")
local Rift = load("logic", "Rift")
local Wind = load("logic", "Wind")
local WorldBossSchedule = load("logic", "WorldBossSchedule")
local WorldEventFlow = load("logic", "WorldEventFlow")

export type Info = { [string]: any }

local MarcheInfos = {}

local DAY = 86400

-- Région d'une zone de boss (« zone_rives » : ancien nom « rives »).
local function regionOfZone(zone: string): string
	local old = string.gsub(zone, "^zone_", "")
	for _, region in RegionMap.regions do
		if region.oldId == old then
			return region.id
		end
	end
	return old
end

-- Le boss ouvert (et pas encore abattu), sinon le prochain à revenir.
function MarcheInfos.boss(now: number, lastKill: ((string) -> number?)?, defs: { any }?): Info?
	local best: Info? = nil
	local list: { any } = defs or WorldEventFlow.bosses :: any
	for _, def in list do
		local open = WorldBossSchedule.active(now, def)
		local info: Info
		local killed = if lastKill ~= nil then lastKill(def.id) else nil
		if open ~= nil and not (killed ~= nil and killed >= open.startsAt) then
			info = { boss = def.id, ouvert = true, fin = open.endsAt }
		else
			info =
				{ boss = def.id, ouvert = false, fin = WorldBossSchedule.next(now, def).startsAt }
		end
		info.region = regionOfZone(def.zone)
		if
			best == nil
			or (info.ouvert and not best.ouvert)
			or (info.ouvert == best.ouvert and info.fin < best.fin)
		then
			best = info
		end
	end
	return best
end

-- Huit directions depuis la ville ; x vers l'est, z vers le sud.
function MarcheInfos.cap(dx: number, dz: number): string
	local names = { "e", "se", "s", "so", "o", "no", "n", "ne" }
	local turn = math.atan2(dz, dx) / (2 * math.pi)
	return names[1 + math.floor(turn * 8 + 0.5) % 8]
end

-- Le lieu non trouvé le plus proche de (x, z). nil : tout est trouvé, ou le carnet est illisible.
function MarcheInfos.lieu(now: number, profile: any, x: number, z: number): Info?
	local found = profile.decouvertes
	if found ~= nil and type(found) ~= "table" then
		return nil
	end
	local best, distance = nil, math.huge
	for _, lieu in DecouvertesData.lieux do
		local d = (lieu.x - x) ^ 2 + (lieu.z - z) ^ 2
		if d < distance and not Decouvertes.trouve(profile, lieu.id) then
			best, distance = lieu, d
		end
	end
	if best == nil then
		return nil
	end
	return {
		lieu = best.id,
		genreLieu = best.genre,
		region = best.region,
		cap = MarcheInfos.cap(best.x - x, best.z - z),
		pas = math.max(100, math.floor(math.sqrt(distance) / 100 + 0.5) * 100),
		fin = now + Data.duree.lieu,
	}
end

function MarcheInfos.matiere(now: number, cityId: string, itemKey: string?, quantity: number): Info?
	if itemKey == nil or quantity < 1 then
		return nil
	end
	return { ville = cityId, objet = itemKey, quantite = quantity, fin = now + Data.duree.matiere }
end

local roadCache: { { number } }? = nil

local function roadPoints(routes: any): { { number } }
	if roadCache == nil then
		local out = {}
		for _, route in routes do
			for x, z in string.gmatch(route.points, "([%-%d%.]+),([%-%d%.]+),[^;]*") do
				table.insert(out, { tonumber(x) :: number, tonumber(z) :: number })
			end
		end
		roadCache = out
	end
	return roadCache :: { { number } }
end

local function nearestTown(x: number, z: number): string
	local best, distance = RegionMap.towns[1].id, math.huge
	for _, town in RegionMap.towns do
		local d = (town.x - x) ^ 2 + (town.z - z) ^ 2
		if d < distance then
			best, distance = town.id, d
		end
	end
	return best
end

-- La route menacée maintenant : près d'une faille annoncée ou ouverte, sinon sous la tempête de sable.
-- `on` dit quels dangers existent vraiment sur ce serveur.
function MarcheInfos.route(
	now: number,
	routes: any,
	on: { rifts: boolean, hazards: boolean }
): Info?
	if on.rifts then
		local opening = Rift.current(now)
		if Rift.phase(opening, now) ~= "calme" then
			local cx, cz = Rift.center(opening)
			if cx ~= nil and cz ~= nil then
				local px, pz, distance = 0, 0, Data.porteeRoute ^ 2
				local found = false
				for _, point in roadPoints(routes) do
					local d = (point[1] - cx) ^ 2 + (point[2] - cz) ^ 2
					if d <= distance then
						px, pz, distance, found = point[1], point[2], d, true
					end
				end
				if found then
					return {
						cause = "faille",
						region = opening.region,
						pres = nearestTown(px, pz),
						fin = opening.start + RiftData.DURATION,
					}
				end
			end
		end
	end
	if on.hazards and Wind.storm(now) then
		local fin = now
		while fin < now + 3600 and Wind.storm(fin) do
			fin += 10
		end
		return { cause = "tempete", region = "mer_de_sable", pres = "cantelame", fin = fin }
	end
	return nil
end

-- Le carnet du joueur, remis au jour. nil : champ abîmé, on n'y touche pas.
function MarcheInfos.carnet(profile: any, now: number): any
	local book = profile.marcheInfos
	if book == nil then
		book = { jour = 0, achats = 0, gains = 0, infos = {}, vus = {}, vendus = {} }
		profile.marcheInfos = book
	end
	if
		type(book) ~= "table"
		or type(book.jour) ~= "number"
		or type(book.achats) ~= "number"
		or type(book.gains) ~= "number"
		or type(book.infos) ~= "table"
		or type(book.vus) ~= "table"
		or type(book.vendus) ~= "table"
	then
		return nil
	end
	local day = math.floor(now / DAY)
	if day > book.jour then
		book.jour, book.achats, book.gains = day, 0, 0
	end
	for genre, info in book.infos do
		if type(info) ~= "table" or type(info.fin) ~= "number" or info.fin <= now then
			book.infos[genre] = nil
		end
	end
	for id, seen in book.vus do
		if type(seen) ~= "table" or type(seen.fin) ~= "number" or seen.fin <= now then
			book.vus[id] = nil
		end
	end
	return book
end

-- Achat : la raison du refus, ou nil. `info` est ce que le serveur vient de constater.
function MarcheInfos.acheter(book: any, genre: string, ecus: number, info: Info?): string?
	local price = Data.prix[genre]
	if price == nil then
		return "genre"
	elseif book.infos[genre] ~= nil then
		return "deja"
	elseif book.achats >= Data.maxAchatsJour then
		return "plafond"
	elseif info == nil then
		return "rien"
	elseif ecus < price then
		return "ecus"
	end
	book.achats += 1
	book.infos[genre] = info
	return nil
end

-- Le joueur est à (x, z) : voit-il la faille ouverte ? Noté une fois par ouverture.
function MarcheInfos.voirFaille(book: any, now: number, x: number, z: number): boolean
	local opening = Rift.current(now)
	if Rift.phase(opening, now) ~= "ouverte" or book.vus[opening.id] ~= nil then
		return false
	end
	local cx, cz = Rift.center(opening)
	if cx == nil or cz == nil or (x - cx) ^ 2 + (z - cz) ^ 2 > Data.vueFaille ^ 2 then
		return false
	end
	book.vus[opening.id] = { region = opening.region, fin = now + Data.gardeFaille }
	return true
end

export type Vente = { cle: string, genre: string, prix: number, region: string?, lieu: string? }

-- Ce que le joueur peut encore revendre.
function MarcheInfos.ventes(book: any, profile: any): { Vente }
	local out: { Vente } = {}
	for id, seen in book.vus do
		if not seen.vendu then
			table.insert(out, {
				cle = "faille:" .. id,
				genre = "faille",
				prix = Data.rachat.faille,
				region = seen.region,
			})
		end
	end
	table.sort(out, function(a, b)
		return a.cle < b.cle
	end)
	if type(profile.decouvertes) == "table" then
		for _, id in Decouvertes.liste(profile) do
			if not book.vendus[id] then
				table.insert(
					out,
					{ cle = "lieu:" .. id, genre = "lieu", prix = Data.rachat.lieu, lieu = id }
				)
			end
		end
	end
	return out
end

-- Vente : marque le témoignage vendu et rend les écus, ou nil et la raison.
function MarcheInfos.vendre(book: any, profile: any, cle: string): (number?, string?)
	for _, sale in MarcheInfos.ventes(book, profile) do
		if sale.cle == cle then
			if book.gains + sale.prix > Data.maxGainsJour then
				return nil, "plafond"
			end
			book.gains += sale.prix
			if sale.genre == "lieu" then
				book.vendus[sale.lieu] = true
			else
				book.vus[string.sub(cle, 8)].vendu = true
			end
			return sale.prix, nil
		end
	end
	return nil, "inconnu"
end

return MarcheInfos
