--!nocheck
-- Qui peut frapper qui (PD §14.2).
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Pvp = Loader.load("logic", "Pvp")
local PvpData = Loader.load("data", "PvpData")

-- Loin de toute ville (Côte des Brisants, Arches du Géant).
local WILD = { x = -29840, z = -5520 }
-- Hautépine : centre (-1000, -10750), rayon 1700.
local TOWN = { x = -1000, z = -10750 }
local OUTSKIRTS = { x = -1000 + 1700 + 400, z = -10750 }

local function fighter(id, extra)
	local f = { userId = id, level = 30, x = WILD.x, z = WILD.z, health = 100, hostile = true }
	for key, value in extra or {} do
		f[key] = value
	end
	return f
end

local function at(id, place, extra)
	local f = fighter(id, extra)
	f.x, f.z = place.x, place.z
	return f
end

return function()
	local function reason(a, v, ctx)
		local ok, why = Pvp.canHit(a, v, ctx or { now = 1000 })
		expect(ok).to.equal(false)
		return why
	end

	describe("Pvp.zoneAt", function()
		it("classe ville, abords, route et terres sauvages", function()
			expect(Pvp.zoneAt(TOWN.x, TOWN.z)).to.equal("sure")
			expect(Pvp.zoneAt(OUTSKIRTS.x, OUTSKIRTS.z)).to.equal("gardee")
			expect(Pvp.zoneAt(WILD.x, WILD.z)).to.equal("sauvage")
			expect(Pvp.zoneAt(WILD.x, WILD.z, true)).to.equal("gardee")
		end)
		it("protège toute la région de départ, routes comprises", function()
			expect(Pvp.zoneAt(-1580, 5450, true)).to.equal("sure")
		end)
		it("tient pour sûre une position abîmée", function()
			expect(Pvp.zoneAt(0 / 0, 0)).to.equal("sure")
			expect(Pvp.zoneAt(math.huge, 0)).to.equal("sure")
		end)
	end)

	describe("Pvp.canHit", function()
		it("permet en terres sauvages, sans crime", function()
			local ok, _, info = Pvp.canHit(fighter(1), fighter(2), { now = 1000 })
			expect(ok).to.equal(true)
			expect(info.zone).to.equal("sauvage")
			expect(info.crime).to.equal(false)
		end)
		it("fait un crime d'une attaque sur route gardée, sauf contre un criminel", function()
			local a, v = fighter(1, { onRoad = true }), fighter(2, { onRoad = true })
			local _, _, info = Pvp.canHit(a, v, { now = 1000 })
			expect(info.crime).to.equal(true)
			v.crime = "criminel"
			_, _, info = Pvp.canHit(a, v, { now = 1000 })
			expect(info.crime).to.equal(false)
		end)
		it("refuse dès qu'un des deux est en lieu sûr", function()
			expect(reason(at(1, TOWN), fighter(2))).to.equal("safe_zone")
			expect(reason(fighter(1), at(2, TOWN))).to.equal("safe_zone")
			expect(reason(fighter(1), fighter(2, { sanctuary = true }))).to.equal("safe_zone")
		end)
		it("protège sous le niveau 5, des deux côtés", function()
			expect(reason(fighter(1, { level = 4 }), fighter(2))).to.equal("low_level")
			expect(reason(fighter(1), fighter(2, { level = 4 }))).to.equal("low_level")
			expect(Pvp.canHit(fighter(1, { level = 5 }), fighter(2, { level = 5 }), { now = 1 })).to.equal(
				true
			)
		end)
		it("épargne le groupe et la guilde, pas deux joueurs sans guilde", function()
			expect(reason(fighter(1, { partyId = 7 }), fighter(2, { partyId = 7 }))).to.equal(
				"group"
			)
			expect(reason(fighter(1, { guildId = "g" }), fighter(2, { guildId = "g" }))).to.equal(
				"guild"
			)
			expect(
				Pvp.canHit(fighter(1, { guildId = "" }), fighter(2, { guildId = "" }), { now = 1 })
			).to.equal(true)
		end)
		it("protège 60 s à l'arrivée, puis plus", function()
			local fresh = { arrivedAt = 1000 }
			expect(reason(fighter(1), fighter(2, fresh), { now = 1059 })).to.equal("arrival_victim")
			expect(reason(fighter(1, fresh), fighter(2), { now = 1059 })).to.equal(
				"arrival_attacker"
			)
			expect(Pvp.canHit(fighter(1), fighter(2, fresh), { now = 1060 })).to.equal(true)
		end)
		it("ne laisse pas un joueur paisible frapper", function()
			expect(reason(fighter(1, { hostile = false }), fighter(2))).to.equal("peaceful")
		end)
		it("laisse riposter sans crime, pendant un temps compté depuis l'agresseur", function()
			local ledger = {}
			Pvp.record(ledger, 1, 2, 1000)
			local victim = fighter(2, { hostile = false, onRoad = true })
			local aggressor = fighter(1, { onRoad = true })
			local ok, _, info = Pvp.canHit(victim, aggressor, { now = 1010, aggression = ledger })
			expect(ok).to.equal(true)
			expect(info.selfDefense).to.equal(true)
			expect(info.crime).to.equal(false)
			Pvp.record(ledger, 2, 1, 1010)
			-- L'agresseur, lui, reste dans son tort.
			_, _, info = Pvp.canHit(aggressor, victim, { now = 1020, aggression = ledger })
			expect(info.crime).to.equal(true)
			local late = 1000 + PvpData.selfDefenseSeconds + 1
			expect(reason(victim, aggressor, { now = late, aggression = ledger })).to.equal(
				"peaceful"
			)
			Pvp.prune(ledger, late)
			expect(next(ledger)).to.equal(nil)
		end)
		it("réserve le duel aux deux duellistes, où qu'ils soient", function()
			local a, v = at(1, TOWN, { duelWith = 2 }), at(2, TOWN, { duelWith = 1 })
			local ok, _, info = Pvp.canHit(a, v, { now = 1 })
			expect(ok).to.equal(true)
			expect(info.duel).to.equal(true)
			expect(info.crime).to.equal(false)
			expect(reason(fighter(3), fighter(1, { duelWith = 2 }))).to.equal("duel")
			expect(reason(fighter(1, { duelWith = 2 }), fighter(3))).to.equal("duel")
		end)
		it("refuse la triche et les données abîmées", function()
			expect(reason(fighter(1), fighter(1))).to.equal("self")
			expect(reason(fighter(0), fighter(2))).to.equal("invalid")
			expect(reason(fighter(1.5), fighter(2))).to.equal("invalid")
			expect(reason(fighter(1, { level = 0 / 0 }), fighter(2))).to.equal("invalid")
			expect(reason(nil, fighter(2))).to.equal("invalid")
			expect(reason(fighter(1), fighter(2), { now = 0 / 0 })).to.equal("invalid")
			expect(reason(fighter(1), fighter(2, { health = 0 }))).to.equal("dead")
			expect(reason(fighter(1, { health = 0 / 0 }), fighter(2))).to.equal("dead")
			expect(reason(fighter(1), fighter(2, { crime = "prison" }))).to.equal("prison")
			expect(reason(fighter(1, { crime = "prison" }), fighter(2))).to.equal("prison")
		end)
	end)

	describe("Pvp : sortie d'un lieu sûr et grandes routes", function()
		it("laisse un instant au paisible qui sort, pas à qui attaque", function()
			local quiet = fighter(2, { hostile = false, enteredAt = 998 })
			expect(reason(fighter(1), quiet)).to.equal("not_warned")
			expect((Pvp.canHit(fighter(1), fighter(2, { enteredAt = 998 }), { now = 1000 }))).to.equal(
				true
			)
			expect((Pvp.canHit(fighter(1), quiet, { now = 1010 }))).to.equal(true)
		end)
		it("garde les routes principales sur leur largeur, pas les sentiers", function()
			local onRoad = Pvp.roadFinder({
				{ type = "principale", points = "0,0,1,20;1000,0,1,20" },
				{ type = "sentier", points = "0,500,1,8;1000,500,1,8" },
			})
			expect(onRoad(500, 0)).to.equal(true)
			expect(onRoad(500, 19)).to.equal(true)
			expect(onRoad(500, 25)).to.equal(false)
			expect(onRoad(500, 500)).to.equal(false)
			expect(onRoad(0 / 0, 0)).to.equal(false)
		end)
	end)
end
