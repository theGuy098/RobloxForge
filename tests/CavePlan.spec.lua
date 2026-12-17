--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local CavePlan = Loader.load("logic", "CavePlan")
local PlateauData = Loader.load("data", "PlateauData")

local function horizontal(x: number, z: number): number
	return math.sqrt(x * x + z * z)
end

local function inside(prim: any, minX: number, minZ: number, maxX: number, maxZ: number): boolean
	return prim.x1 >= minX and prim.x0 <= maxX and prim.z1 >= minZ and prim.z0 <= maxZ
end

local function tunnelById(id: string): any
	for _, tunnel in CavePlan.tunnels() do
		if tunnel.id == id then
			return tunnel
		end
	end
	return nil
end

return function()
	describe("CavePlan", function()
		it("ne signale aucun problème", function()
			expect(table.concat(CavePlan.validate(), " | ")).to.equal("")
		end)

		it("relie les huit entrées à la chambre", function()
			expect(CavePlan.isConnected()).to.equal(true)
			local reached = 0
			for _, tunnel in CavePlan.tunnels() do
				if tunnel.id:sub(1, 4) == "axe_" then
					reached += 1
					local last = tunnel.path[#tunnel.path]
					expect(math.abs(last.x) < 1 and math.abs(last.z) < 1).to.equal(true)
				end
			end
			expect(reached).to.equal(#PlateauData.caves.entrances)
		end)

		it("part de chaque entrée au début de chaque galerie", function()
			for _, tunnel in CavePlan.tunnels() do
				if tunnel.id:sub(1, 6) ~= "cul_de" then
					for _, entrance in PlateauData.caves.entrances do
						local first = tunnel.path[1]
						if
							math.abs(first.x - entrance.x) < 1
							and math.abs(first.z - entrance.z) < 1
						then
							expect(math.abs(first.y - entrance.y) < 1).to.equal(true)
						end
					end
				end
			end
		end)

		it("relie les entrées voisines par les liaisons", function()
			local links = { "liaison_1_2", "liaison_3_4", "liaison_5_6", "liaison_7_8" }
			for _, id in links do
				local tunnel = tunnelById(id)
				expect(tunnel ~= nil).to.equal(true)
				local first, last = tunnel.path[1], tunnel.path[#tunnel.path]
				local from, to
				for _, entrance in PlateauData.caves.entrances do
					if
						math.abs(first.x - entrance.x) < 1
						and math.abs(first.z - entrance.z) < 1
					then
						from = entrance.id
					end
					if math.abs(last.x - entrance.x) < 1 and math.abs(last.z - entrance.z) < 1 then
						to = entrance.id
					end
				end
				expect(from ~= nil and to ~= nil).to.equal(true)
				expect(from ~= to).to.equal(true)
			end
		end)

		it("garde la pente du sol des galeries sous 0,3", function()
			expect(CavePlan.maxFloorSlope() <= 0.3).to.equal(true)
			for _, tunnel in CavePlan.tunnels() do
				local path = tunnel.path
				for k = 1, #path - 1 do
					local a, b = path[k], path[k + 1]
					local run = math.sqrt((b.x - a.x) ^ 2 + (b.z - a.z) ^ 2)
					if run > 0 then
						local slope = math.abs((b.y - a.y)) / run
						expect(slope <= 0.3).to.equal(true)
					end
				end
			end
		end)

		it("fait respecter les rayons et les pas des galeries", function()
			for _, tunnel in CavePlan.tunnels() do
				expect(tunnel.radius >= 4 and tunnel.radius <= 9).to.equal(true)
				local path = tunnel.path
				for k = 1, #path - 1 do
					local a, b = path[k], path[k + 1]
					local run = math.sqrt((b.x - a.x) ^ 2 + (b.z - a.z) ^ 2)
					expect(run <= 24).to.equal(true)
				end
			end
		end)

		it("loge chaque primitive dans le plateau et sa falaise", function()
			for _, prim in CavePlan.primitives() do
				local reach =
					math.max(horizontal(prim.a.x, prim.a.z), horizontal(prim.b.x, prim.b.z))
				expect(reach <= PlateauData.footRadius + 16).to.equal(true)
				expect(prim.low >= PlateauData.footY - 1).to.equal(true)
				expect(math.max(prim.a.y, prim.b.y) <= PlateauData.topY - 15).to.equal(true)
			end
		end)

		it("donne à la chambre un dôme et entre quatre et six piliers", function()
			local domes = 0
			for _, prim in CavePlan.primitives() do
				if prim.kind == "dome" then
					domes += 1
					expect(prim.radius).to.equal(PlateauData.caves.chamber.radius)
				end
			end
			expect(domes).to.equal(1)
			local pillars = CavePlan.pillars()
			expect(#pillars >= 4 and #pillars <= 6).to.equal(true)
		end)

		it("contient le centre de la chambre et chaque milieu de galerie", function()
			expect(CavePlan.contains(0, 60, 0)).to.equal(true)
			for _, tunnel in CavePlan.tunnels() do
				local path = tunnel.path
				local mid = path[math.ceil(#path / 2)]
				expect(CavePlan.contains(mid.x, mid.y, mid.z)).to.equal(true)
			end
		end)

		it("ne contient rien 200 studs au-dessus de la chambre", function()
			expect(CavePlan.contains(0, 260, 0)).to.equal(false)
			expect(CavePlan.contains(0, 0, 0)).to.equal(false)
		end)

		it("laisse les piliers debout", function()
			for _, pillar in CavePlan.pillars() do
				expect(CavePlan.contains(pillar.x, pillar.y1 - 1, pillar.z)).to.equal(false)
			end
		end)

		it("donne un sol à 60 au centre et rien dans la roche pleine", function()
			expect(CavePlan.floorY(0, 0)).to.equal(60)
			expect(CavePlan.floorY(4000, 0)).to.equal(nil)
		end)

		it("ne garde que des cristaux posés dans le vide", function()
			local lights = CavePlan.lights()
			expect(#lights > 0).to.equal(true)
			for i = 1, #lights, 37 do
				local light = lights[i]
				expect(CavePlan.contains(light.x, light.y, light.z)).to.equal(true)
			end
		end)

		it("pose les cristaux environ tous les 40 studs le long d'une galerie", function()
			local tunnel = tunnelById("axe_1")
			local along = {}
			for _, light in CavePlan.lights() do
				if light.owner == "axe_1" then
					table.insert(along, light)
				end
			end
			expect(#along > 100).to.equal(true)
			for i = 2, #along do
				local a, b = along[i - 1], along[i]
				local gap = math.sqrt((b.x - a.x) ^ 2 + (b.y - a.y) ^ 2 + (b.z - a.z) ^ 2)
				expect(gap > 30 and gap < 50).to.equal(true)
			end
			expect(tunnel ~= nil).to.equal(true)
		end)

		it("choisit les cases touchées par une boîte", function()
			local keys = CavePlan.touchedChunks(10, 10, 20, 20, 128)
			expect(#keys).to.equal(1)
			expect(keys[1]).to.equal("0:0")
			local across = CavePlan.touchedChunks(-1, -1, 129, 1, 128)
			expect(#across).to.equal(6)
			expect(table.find(across, "-128:-128") ~= nil).to.equal(true)
			expect(table.find(across, "128:0") ~= nil).to.equal(true)
			expect(table.find(across, "0:0") ~= nil).to.equal(true)
		end)

		it("renvoie des primitives qui forment un sous-ensemble du plan", function()
			local all = CavePlan.primitives()
			local boxes = {
				{ -200, -200, 200, 200 },
				{ 2000, 2000, 2128, 2128 },
				{ 6000, -3000, 6400, -2000 },
				{ -128, -128, 0, 0 },
				{ 9000, 9000, 9100, 9100 },
			}
			for _, box in boxes do
				local found = CavePlan.chunkPrimitives(box[1], box[2], box[3], box[4])
				local set = {}
				for _, prim in found do
					set[prim] = true
				end
				local expected = 0
				for _, prim in all do
					if inside(prim, box[1], box[2], box[3], box[4]) then
						expected += 1
						expect(set[prim] == true).to.equal(true)
					end
				end
				expect(#found).to.equal(expected)
			end
		end)

		it("donne un plancher de terrain sous la chambre", function()
			local bottom = CavePlan.chunkBottom(-128, -128, 0, 0)
			expect(bottom ~= nil and bottom <= 60).to.equal(true)
			expect(CavePlan.chunkBottom(9000, 9000, 9128, 9128)).to.equal(nil)
		end)

		it("est déterministe", function()
			local first = CavePlan.tunnels()
			local firstLights = #CavePlan.lights()
			local pillars = CavePlan.pillars()
			local checkA = first[1].path[3]
			local checkB = first[#first].path[4]
			expect(#CavePlan.lights()).to.equal(firstLights)
			expect(#CavePlan.pillars()).to.equal(#pillars)
			expect(CavePlan.tunnels()[1].path[3].x).to.equal(checkA.x)
			expect(CavePlan.tunnels()[#first].path[4].z).to.equal(checkB.z)
		end)
	end)
end
