--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Relief = Loader.load("logic", "Relief")
local ContinentData = Loader.load("data", "ContinentData")
local MapLayout = Loader.load("data", "MapLayout")
local PlateauData = Loader.load("data", "PlateauData")
local CliffLedges = Loader.load("logic", "CliffLedges")
local PlateauPlan = Loader.load("logic", "PlateauPlan")
local PlateauDensity = Loader.load("logic", "PlateauDensity")

local CARDINALS = { 0, math.pi / 2, math.pi, -math.pi / 2 }

-- Distance latérale d'un point à l'axe de rampe le plus proche (rayon, pas la droite entière).
local function rampLateral(x: number, z: number): number
	local best = math.huge
	for _, c in CARDINALS do
		local ux, uz = math.cos(c), math.sin(c)
		local along = x * ux + z * uz
		if along > 0 then
			best = math.min(best, math.abs(x * uz - z * ux))
		end
	end
	return best
end

local function sliceLedges(relief, s)
	return CliffLedges.slice(relief, s)
end

return function()
	local relief = Relief.new(ContinentData, MapLayout)

	describe("corniches du plateau", function()
		it(
			"laissent au plus 7 studs de dénivelé entre deux marches d'une même échelle",
			function()
				for s = 0, 39 do
					local ledges = sliceLedges(relief, s * 5)
					local previous = nil
					for _, ledge in ledges do
						if previous and previous.column == ledge.column then
							local gap = ledge.y - previous.y
							local report = `colonne {ledge.column} : dénivelé {gap}`
							expect(
								if gap >= -1 and gap <= CliffLedges.MAX_GAP then "ok" else report
							).to.equal("ok")
						end
						previous = ledge
					end
				end
			end
		)

		it("décale deux marches successives de 11 studs au plus à l'horizontale", function()
			for s = 0, 19 do
				local previous = nil
				for _, ledge in sliceLedges(relief, s * 7) do
					if previous and previous.column == ledge.column then
						local run =
							math.sqrt((ledge.x - previous.x) ^ 2 + (ledge.z - previous.z) ^ 2)
						local report = `colonne {ledge.column} : décalage {run}`
						expect(if run <= CliffLedges.MAX_OFFSET + 0.5 then "ok" else report).to.equal(
							"ok"
						)
					end
					previous = ledge
				end
			end
		end)

		it("reste dans la bande de falaise, entre le bord du dessus et le pied", function()
			for s = 0, 19 do
				for _, ledge in sliceLedges(relief, s * 9) do
					local report = `marche à r = {ledge.r}`
					local ok = ledge.r >= PlateauData.topRadius - 5
						and ledge.r <= PlateauData.footRadius + 5
					expect(if ok then "ok" else report).to.equal("ok")
				end
			end
		end)

		it("n'en met jamais sur l'axe d'une rampe", function()
			for s = 0, 39 do
				for _, ledge in sliceLedges(relief, s * 3) do
					local lateral = rampLateral(ledge.x, ledge.z)
					local report =
						`marche ({math.floor(ledge.x)}, {math.floor(ledge.z)}) à {lateral} studs d'une rampe`
					expect(if lateral >= CliffLedges.RAMP_CLEARANCE - 2 then "ok" else report).to.equal(
						"ok"
					)
				end
			end
		end)

		it("mène la plupart des échelles jusqu'au dessus du plateau", function()
			local reached, total = 0, 0
			for k = 0, CliffLedges.COLUMNS - 1, 11 do
				local ledges = CliffLedges.column(relief, k)
				if #ledges > 0 then
					total += 1
					if ledges[#ledges].y >= PlateauData.topY - 8 then
						reached += 1
					end
				end
			end
			local report = `{reached} échelles sur {total} atteignent le dessus`
			expect(if reached >= 0.9 * total then "ok" else report).to.equal("ok")
		end)

		it("espace les colonnes de 18 à 25 studs le long de l'anneau", function()
			local previous = CliffLedges.columnArc(0)
			for k = 1, 300 do
				local arc = CliffLedges.columnArc(k)
				local spacing = arc - previous
				local report = `colonne {k} : espacement {spacing}`
				expect(if spacing >= 18 and spacing <= 25 then "ok" else report).to.equal("ok")
				previous = arc
			end
		end)

		it("est déterministe : deux calculs donnent les mêmes marches", function()
			local first = sliceLedges(relief, 40)
			local second = sliceLedges(relief, 40)
			expect(#first > 0).to.equal(true)
			expect(#first).to.equal(#second)
			for i = 1, #first do
				expect(first[i].x).to.equal(second[i].x)
				expect(first[i].y).to.equal(second[i].y)
				expect(first[i].z).to.equal(second[i].z)
			end
		end)

		it("reste sous le plafond de 200 corniches par tranche", function()
			for s = 0, CliffLedges.sliceCount() - 1, 17 do
				local count = #sliceLedges(relief, s)
				local report = `tranche {s} : {count} corniches`
				expect(if count <= 200 then "ok" else report).to.equal("ok")
			end
		end)
	end)

	describe("plans des villages du plateau", function()
		it("donne à chaque village au moins 5 bâtiments", function()
			for _, village in PlateauData.villages do
				local plan = PlateauPlan.village(village)
				local report = `{village.id} : {#plan.buildings} bâtiments`
				expect(if #plan.buildings >= 5 then "ok" else report).to.equal("ok")
			end
		end)

		it("donne aux villages de prairie 6 à 10 maisons", function()
			for _, village in PlateauData.villages do
				if village.kind == "prairie" then
					local houses = 0
					for _, b in PlateauPlan.village(village).buildings do
						if b.kind == "maison" then
							houses += 1
						end
					end
					local report = `{village.id} : {houses} maisons`
					expect(if houses >= 6 and houses <= 10 then "ok" else report).to.equal("ok")
				end
			end
		end)

		it("place les champs uniquement dans le secteur champs, sur le dessus", function()
			for _, village in PlateauData.villages do
				local plan = PlateauPlan.village(village)
				for _, field in plan.fields do
					expect(village.kind).to.equal("agricole")
					for _, p in PlateauPlan.corners(field.x, field.z, field.yaw, field.w, field.d) do
						local sector = PlateauData.sectorAt(p[1], p[2])
						local report = `champ de {village.id} hors champs : {sector and sector.id}`
						expect(if sector ~= nil and sector.kind == "champs" then "ok" else report).to.equal(
							"ok"
						)
						expect(PlateauData.contains(p[1], p[2])).to.equal(true)
					end
				end
			end
		end)

		it("donne au moins un champ à chaque village agricole", function()
			for _, village in PlateauData.villages do
				if village.kind == "agricole" then
					local plan = PlateauPlan.village(village)
					local report = `{village.id} : {#plan.fields} champs`
					expect(if #plan.fields >= 1 then "ok" else report).to.equal("ok")
				end
			end
		end)

		it("reste sous les plafonds de bâtiments et de champs", function()
			for _, plan in PlateauPlan.all() do
				expect(#plan.buildings <= 30).to.equal(true)
				expect(#plan.fields <= 5).to.equal(true)
			end
		end)

		it("est déterministe", function()
			local a = PlateauPlan.village(PlateauData.villages[1])
			local b = PlateauPlan.village(PlateauData.villages[1])
			expect(#a.buildings).to.equal(#b.buildings)
			expect(#a.fields).to.equal(#b.fields)
			expect(a.buildings[1].x).to.equal(b.buildings[1].x)
		end)
	end)

	describe("densité de végétation du plateau", function()
		it("donne à la forêt dense plus d'arbres que la base", function()
			-- Point du secteur foret_dense_nord (angle 270, r 4000) : x 0, z -4000.
			local rule = PlateauDensity.at(0, -4000, 0.55)
			expect(rule ~= nil).to.equal(true)
			expect(rule.kind).to.equal("foret_dense")
			expect(rule.treeChance > 0.55).to.equal(true)
			expect(rule.undergrowth).to.equal(true)
		end)

		it("réduit les arbres de la forêt claire à 35 % de la base hors clairière", function()
			local found = nil
			for x = -4000, -1500, 37 do
				local rule = PlateauDensity.at(x, 3000, 0.55)
				if rule and not rule.clearing and rule.kind == "foret_claire" then
					found = rule
					break
				end
			end
			expect(found ~= nil).to.equal(true)
			expect(math.abs(found.treeChance - 0.55 * 0.35) < 1e-6).to.equal(true)
		end)

		it("ne met pas d'arbres dans les champs", function()
			local rule = PlateauDensity.at(2687, 2687, 0.55)
			expect(rule ~= nil).to.equal(true)
			expect(rule.kind).to.equal("champs")
			expect(rule.treeChance).to.equal(0)
		end)

		it("laisse la capitale et l'extérieur du dessus à la végétation de base", function()
			expect(PlateauDensity.at(PlateauData.capital.x, PlateauData.capital.z, 0.55)).to.equal(
				nil
			)
			expect(PlateauDensity.at(9000, 0, 0.55)).to.equal(nil)
		end)
	end)
end
