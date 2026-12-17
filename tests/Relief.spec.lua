--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Relief = Loader.load("logic", "Relief")
local ContinentData = Loader.load("data", "ContinentData")
local MapLayout = Loader.load("data", "MapLayout")

-- Pente la plus forte rencontrée en marchant le long d'une ligne, et point le plus bas.
local function walk(relief, points, bridges)
	local worst, lowest, where = 0, math.huge, ""
	local previous, px, pz = nil, 0, 0
	for i = 1, #points - 1 do
		local a, b = points[i], points[i + 1]
		local length = math.sqrt((b[1] - a[1]) ^ 2 + (b[2] - a[2]) ^ 2)
		for s = 0, length, 6 do
			local t = s / length
			local x, z = a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t
			local h = relief.sample(x, z)
			-- Sur une passerelle, on marche sur le tablier et non sur le terrain.
			for _, bridge in bridges or {} do
				local ax, az = bridge.from[1], bridge.from[2]
				local dx, dz = bridge.to[1] - ax, bridge.to[2] - az
				local u = ((x - ax) * dx + (z - az) * dz) / (dx * dx + dz * dz)
				local away = math.sqrt((x - ax - dx * u) ^ 2 + (z - az - dz * u) ^ 2)
				if u >= 0 and u <= 1 and away < 2 then
					h = math.max(h, bridge.from[3] + (bridge.to[3] - bridge.from[3]) * u)
				end
			end
			if previous then
				local run = math.sqrt((x - px) ^ 2 + (z - pz) ^ 2)
				if run > 3 and math.abs(h - previous) / run > worst then
					worst = math.abs(h - previous) / run
					where = `({math.floor(x)}, {math.floor(z)})`
				end
			end
			lowest = math.min(lowest, h)
			previous, px, pz = h, x, z
		end
	end
	return worst, lowest, where
end

return function()
	local layout = {
		massif = { x = -18000, z = 21000, radius = 4500, baseHeight = 90 },
		peaks = { { x = -18000, z = 20000, radius = 700, height = 880 } },
		paths = {
			{ id = "a", width = 16, points = { { -18900, 20000, 120 }, { -18000, 20300, 360 } } },
		},
		villages = { { id = "v", x = -18000, z = 20300, y = 360, radius = 70 } },
	}
	local relief = Relief.new(ContinentData, layout)

	describe("relief dessiné", function()
		it("dresse les sommets à leur altitude, enneigés", function()
			local h, material = relief.sample(-18000, 20000)
			expect(math.abs(h - 880) < 2).to.equal(true)
			expect(material).to.equal("Snow")
		end)

		it("garde le chemin plat sur toute sa largeur", function()
			local dx, dz = 900, 300
			local length = math.sqrt(dx * dx + dz * dz)
			local x, z = -18900 + dx * 0.5, 20000 + dz * 0.5
			for _, side in { -7, 0, 7 } do
				local h, material = relief.sample(x - dz / length * side, z + dx / length * side)
				expect(math.abs(h - 240) < 1).to.equal(true)
				expect(material == "Cobblestone" or material == "Ground").to.equal(true)
			end
		end)

		it("aplanit le village perché", function()
			expect(math.abs(relief.sample(-17960, 20340) - 360) < 1).to.equal(true)
		end)
	end)

	describe("accessibilité", function()
		local world = Relief.new(ContinentData, MapLayout)

		it("laisse toutes les routes praticables et au sec, gués compris", function()
			for index, road in ContinentData.roads do
				local slope, lowest, where = walk(world, road)
				local report = `route {index} pente {slope} en {where}, point bas {lowest}`
				expect(if slope < 0.8 and lowest >= 0 then "ok" else report).to.equal("ok")
			end
		end)

		it("jette un pont là où une route passe sous un chemin", function()
			for _, bridge in world.bridges() do
				local x = (bridge.from[1] + bridge.to[1]) / 2
				local z = (bridge.from[2] + bridge.to[2]) / 2
				print(`pont de corde vers ({math.floor(x)}, {math.floor(z)})`)
				expect(world.sample(x, z) < (bridge.from[3] + bridge.to[3]) / 2).to.equal(true)
			end
		end)

		it("dessine des chemins en pente douce", function()
			for _, path in MapLayout.paths do
				for i = 1, #path.points - 1 do
					local a, b = path.points[i], path.points[i + 1]
					local run = math.sqrt((b[1] - a[1]) ^ 2 + (b[2] - a[2]) ^ 2)
					local slope = math.abs(b[3] - a[3]) / run
					local report = `{path.id} tronçon {i} pente {slope}`
					expect(if slope <= 0.31 then "ok" else report).to.equal("ok")
				end
			end
		end)

		it("reproduit chaque chemin sans marche infranchissable, ponts compris", function()
			local bridges = world.bridges()
			for _, path in MapLayout.paths do
				local slope, _, where = walk(world, path.points, bridges)
				local report = `{path.id} pente {slope} en {where}`
				expect(if slope < 0.8 then "ok" else report).to.equal("ok")
			end

			it(
				"raccorde sans couture les régions de plaine (sablerune, capitale, cendres)",
				function()
					-- Traversée ouest-est à z = -6000 : aucune marche de plus de 0,8 par stud.
					local worst, previous = 0, nil
					for s = -36000, 36000, 4 do
						local h = world.sample(s, -6000)
						if previous then
							worst = math.max(worst, math.abs(h - previous) / 4)
						end
						previous = h
					end
					local report = `pente max {worst}`
					expect(if worst < 0.8 then "ok" else report).to.equal("ok")
				end
			)
		end)
	end)
end
