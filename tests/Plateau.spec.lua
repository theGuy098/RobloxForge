--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Relief = Loader.load("logic", "Relief")
local ContinentData = Loader.load("data", "ContinentData")
local MapLayout = Loader.load("data", "MapLayout")
local PlateauData = Loader.load("data", "PlateauData")
local Bestiary = Loader.load("data", "Bestiary")

local function rad(degrees)
	return math.rad(degrees)
end

return function()
	describe("données du plateau", function()
		it("sont valides (secteurs, rampes, villages, grottes)", function()
			local problems = PlateauData.validate()
			expect(table.concat(problems, " | ")).to.equal("")
		end)

		it("couvrent le dessus sans trou ni chevauchement", function()
			for r = 10, PlateauData.topRadius - 10, 53 do
				for angle = 0.3, 359.9, 2.7 do
					local x, z = r * math.cos(rad(angle)), r * math.sin(rad(angle))
					local count = 0
					for _, sector in PlateauData.sectors do
						if r >= sector.rMin and r < sector.rMax then
							local a = math.deg(math.atan2(z, x)) % 360
							if a >= sector.angMin and a < sector.angMax then
								count += 1
							end
						end
					end
					local report = `({math.floor(x)}, {math.floor(z)}) dans {count} secteurs`
					expect(if count == 1 then "ok" else report).to.equal("ok")
				end
			end
		end)

		it("place la capitale au centre, sur le dessus", function()
			local capital = PlateauData.capital
			expect(PlateauData.contains(capital.x, capital.z)).to.equal(true)
			local aureval = nil
			for _, city in ContinentData.cities do
				if city.id == "aureval" then
					aureval = city
				end
			end
			expect(aureval ~= nil).to.equal(true)
			expect(aureval.y).to.equal(PlateauData.topY)
		end)

		it("place chaque village dans un secteur, loin de la capitale", function()
			for _, village in PlateauData.villages do
				local sector = PlateauData.sectorAt(village.x, village.z)
				expect(sector ~= nil).to.equal(true)
				expect(sector.id ~= "capitale").to.equal(true)
			end
			expect(#PlateauData.villages >= 6 and #PlateauData.villages <= 8).to.equal(true)
		end)

		it("loge la chambre sous le dessus, reliée aux entrées", function()
			local chamber = PlateauData.caves.chamber
			expect(chamber.y + chamber.height <= PlateauData.topY - 15).to.equal(true)
			expect(chamber.radius).to.equal(90)
			expect(chamber.boss).to.equal("souvenir_du_premier_forgeron")
			expect(#PlateauData.caves.entrances >= 6 and #PlateauData.caves.entrances <= 9).to.equal(
				true
			)
			local dead = {}
			for _, id in PlateauData.caves.deadEnds do
				dead[id] = true
			end
			local linked = 0
			for _, tunnel in PlateauData.caves.tunnels do
				if not dead[tunnel.id] and tunnel.to == "chambre" then
					linked += 1
				end
			end
			expect(linked).to.equal(#PlateauData.caves.entrances)
		end)

		it("garde les rampes sous la pente maximale de 0,28", function()
			for _, ramp in PlateauData.ramps do
				expect(#ramp.points - 2 >= 5).to.equal(true)
				for i = 1, #ramp.points - 1 do
					local a, b = ramp.points[i], ramp.points[i + 1]
					local run = math.sqrt((b[1] - a[1]) ^ 2 + (b[2] - a[2]) ^ 2)
					local slope = math.abs(b[3] - a[3]) / run
					local report = `{ramp.id} tronçon {i} pente {slope}`
					expect(if slope <= 0.28 then "ok" else report).to.equal("ok")
				end
			end
		end)

		it("donne à la chambre un boss existant dans Bestiary", function()
			-- Cherche l'identifiant dans toutes les tables du bestiaire (espèces, boss).
			local function contains(node, id, depth)
				if depth > 6 or type(node) ~= "table" then
					return false
				end
				if node.id == id then
					return true
				end
				for _, child in node do
					if contains(child, id, depth + 1) then
						return true
					end
				end
				return false
			end
			expect(contains(Bestiary, PlateauData.caves.chamber.boss, 0)).to.equal(true)
		end)
	end)

	describe("relief du plateau", function()
		local relief = Relief.new(ContinentData, MapLayout)

		it("pose le dessus à topY (±10) hors des falaises", function()
			for r = 1200, 6600, 600 do
				for angle = 3, 357, 11 do
					local h = relief.sample(r * math.cos(rad(angle)), r * math.sin(rad(angle)))
					local report = `({r}, {angle}) : {h}`
					expect(if math.abs(h - PlateauData.topY) <= 10 then "ok" else report).to.equal(
						"ok"
					)
				end
			end
		end)

		it("dresse une falaise de 100 à 130 studs au pied du dessus", function()
			for _, angle in { 40, 135, 225, 310 } do
				local top = relief.sample(6900 * math.cos(rad(angle)), 6900 * math.sin(rad(angle)))
				local foot = relief.sample(7400 * math.cos(rad(angle)), 7400 * math.sin(rad(angle)))
				local drop = top - foot
				local report = `falaise {angle} deg : {drop}`
				expect(if drop >= 100 and drop <= 130 then "ok" else report).to.equal("ok")
			end
		end)

		it(
			"ne saute jamais : pas de marche de plus de 8 studs entre deux échantillons à 2 studs",
			function()
				for _, angle in { 45, 200, 310 } do
					local worst, previous = 0, nil
					for r = 0, 7600, 2 do
						local h = relief.sample(r * math.cos(rad(angle)), r * math.sin(rad(angle)))
						if previous then
							worst = math.max(worst, math.abs(h - previous))
						end
						previous = h
					end
					local report = `angle {angle} : marche {worst}`
					expect(if worst <= 8 then "ok" else report).to.equal("ok")
				end
			end
		)

		it(
			"monte chaque rampe de footY à topY sans pente au-delà de 0,3 sur le relief réel",
			function()
				for _, ramp in PlateauData.ramps do
					local worst, lowest, highest = 0, math.huge, -math.huge
					for i = 1, #ramp.points - 1 do
						local a, b = ramp.points[i], ramp.points[i + 1]
						local run = math.sqrt((b[1] - a[1]) ^ 2 + (b[2] - a[2]) ^ 2)
						local previous = nil
						for s = 0, run, 2 do
							local t = s / run
							local x, z = a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t
							local h = relief.sample(x, z)
							if previous then
								worst = math.max(worst, math.abs(h - previous) / 2)
							end
							previous = h
							lowest = math.min(lowest, h)
							highest = math.max(highest, h)
						end
					end
					local report = `{ramp.id} : pente {worst}`
					expect(if worst <= 0.3 then "ok" else report).to.equal("ok")
					expect(lowest <= PlateauData.footY + 10).to.equal(true)
					expect(math.abs(highest - PlateauData.topY) <= 10).to.equal(true)
				end
			end
		)
	end)
end
