--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Buildings = Loader.load("logic", "Buildings")
local CityPlan = Loader.load("logic", "CityPlan")
local Kit = Loader.load("data", "BuildingKit")

return function()
	describe("kit de bâtiments", function()
		it("propose 100 modèles distincts dont toutes les pièces existent", function()
			expect(#Kit.models).to.equal(100)
			local seen = {}
			local missing = 0
			for _, model in Kit.models do
				local key = `{model.width}/{model.floor}/{model.ground}/{model.roof}`
				expect(seen[key]).to.equal(nil)
				seen[key] = true
				for _, item in Buildings.stack(Kit, model, model.max) do
					if Kit.modules[item.name] == nil then
						missing += 1
					end
				end
			end
			expect(missing).to.equal(0)
		end)

		it("donne une couleur à chaque pièce dans chaque palette", function()
			local missing = 0
			for _, name in Kit.paletteOrder do
				for _, parts in Kit.modules do
					for _, piece in parts do
						if Kit.palettes[name][piece[1]] == nil then
							missing += 1
						end
					end
				end
			end
			expect(missing).to.equal(0)
		end)

		it("respecte le nombre d'étages et la palette choisis", function()
			local model = Kit.models[1]
			local building = Buildings.plan(Kit, model.id, model.max, "ocre")
			expect(building.floors).to.equal(model.max)
			expect(building.palette).to.equal("ocre")
			expect(building.height).to.equal(Kit.groundHeight + model.max * Kit.floorHeight)
		end)

		it("ramène un nombre d'étages hors limites et une palette inconnue", function()
			local model = Kit.models[1]
			expect(Buildings.plan(Kit, model.id, 99).floors).to.equal(model.max)
			expect(Buildings.plan(Kit, model.id, -3).floors).to.equal(model.min)
			expect(Buildings.plan(Kit, model.id, 2, "fluo").palette).to.equal(Kit.paletteOrder[1])
			expect(Buildings.plan(Kit, "inconnu")).to.equal(nil)
		end)
	end)

	describe("plan de ville", function()
		local lots = CityPlan.generate(Kit, { seed = 7, radius = 520 })

		it("contient assez de bâtiments pour une ville de plus de 1000 habitants", function()
			expect(#lots >= 150).to.equal(true)
		end)

		it("est identique pour la même graine", function()
			local again = CityPlan.generate(Kit, { seed = 7, radius = 520 })
			expect(#again).to.equal(#lots)
			expect(again[20].model).to.equal(lots[20].model)
			expect(again[20].x).to.equal(lots[20].x)
		end)

		it("ne superpose pas deux bâtiments d'une même rangée", function()
			local overlaps = 0
			for i, a in lots do
				for j = i + 1, #lots do
					local b = lots[j]
					if a.z == b.z and math.abs(a.x - b.x) < (a.width + b.width) / 2 then
						overlaps += 1
					end
				end
			end
			expect(overlaps).to.equal(0)
		end)

		it("reste dans le rayon et laisse la place centrale libre", function()
			local outside = 0
			for _, lot in lots do
				local d = math.sqrt(lot.x ^ 2 + lot.z ^ 2)
				if d > 520 or d < 60 then
					outside += 1
				end
			end
			expect(outside).to.equal(0)
		end)
	end)
	describe("rues et remparts", function()
		local options = { seed = 7, radius = 520 }
		local around = CityPlan.surroundings(Kit, options, true)

		it("ouvre quatre portes sans rempart devant", function()
			expect(#around.gates).to.equal(4)
			local blocked = 0
			for _, gate in around.gates do
				for _, wall in around.walls do
					if math.sqrt((wall.x - gate.x) ^ 2 + (wall.z - gate.z) ^ 2) < 30 then
						blocked += 1
					end
				end
			end
			expect(blocked).to.equal(0)
		end)

		it("entoure tous les bâtiments sans sortir de la zone aplanie", function()
			local inner = math.huge
			for _, wall in around.walls do
				local d = math.sqrt(wall.x ^ 2 + wall.z ^ 2)
				inner = math.min(inner, d)
				expect(d <= options.radius).to.equal(true)
			end
			for _, lot in CityPlan.generate(Kit, options) do
				expect(math.sqrt(lot.x ^ 2 + lot.z ^ 2) < inner).to.equal(true)
			end
		end)

		it("ne met pas de remparts aux villages", function()
			local village = CityPlan.surroundings(Kit, { seed = 1, radius = 150 }, false)
			expect(#village.walls).to.equal(0)
			expect(#village.streets > 0).to.equal(true)
		end)
	end)
end
