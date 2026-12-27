--!nocheck
-- Le ciel fendu : tracé fidèle à la carte, nombre de rubans borné, trait visible sur téléphone, jamais éblouissant,
-- et rien qui dise au joueur où mène la fêlure.
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local CielFendu = Loader.load("logic", "CielFendu")
local Data = Loader.load("data", "CielFenduData")
local Trace = Loader.load("data", "CielFenduTrace")
local LightingData = Loader.load("data", "LightingData")

-- Points de vue de tout le continent : village, capitale, bords.
local VIEWS = {
	{ "village", -250, 80, 7150 },
	{ "capitale", -1000, 125, -1000 },
	{ "port", -27450, 60, 1000 },
	{ "fanges", 17250, 32, 16600 },
	{ "desert", -1500, 40, 20300 },
	{ "neige", 5850, 105, -21900 },
	{ "jungle", 24700, 18, -8250 },
	{ "confins", -20500, 60, -20000 },
}

return function()
	local lines = CielFendu.compile(Trace, Data)
	local function view(v, growth, closed)
		return { x = v[2], y = v[3], z = v[4], growth = growth or 1, closed = closed }
	end
	local function segments(v, tier, growth, closed)
		return (CielFendu.segments(lines, view(v, growth, closed), Data, Trace.altitude, tier))
	end

	describe("CielFendu", function()
		it("garde le tracé de la carte : un tronc, huit branches, bouts exacts", function()
			expect(#lines).to.equal(9 + Data.trace.spurs.count)
			local trunk = lines[1]
			expect(trunk.x[1]).to.equal(-250)
			expect(trunk.z[1]).to.equal(7150)
			expect(trunk.x[#trunk.x]).to.equal(9500)
			expect(trunk.z[#trunk.z]).to.equal(-16500)
			for i = 2, 9 do
				-- Une branche part d'un point du tronc, et s'ouvre quand le trait l'atteint.
				local best = math.huge
				for j in trunk.x do
					best = math.min(
						best,
						(trunk.x[j] - lines[i].x[1]) ^ 2 + (trunk.z[j] - lines[i].z[1]) ^ 2
					)
				end
				expect(best < 300 * 300).to.equal(true)
				expect(lines[i].open[1] < 1).to.equal(true)
			end
		end)

		it("tient dans le budget de chaque palier, partout, et reste visible partout", function()
			for id, tier in Data.tiers do
				for _, v in VIEWS do
					local found = segments(v, tier)
					if #found > tier.core or #found < 12 then
						error(`{id}, {v[1]} : {#found} rubans pour {tier.core}`)
					end
					local strongest = 0
					for _, s in found do
						strongest = math.max(strongest, s.alpha0, s.alpha1)
					end
					expect(strongest > 0.9).to.equal(true)
				end
			end
		end)

		it("dessine sur la sphère, au-dessus de l'horizon, plus fin que le doigt", function()
			for _, v in VIEWS do
				for _, s in segments(v, Data.tiers.haut) do
					local r = math.sqrt(s.x0 ^ 2 + s.y0 ^ 2 + s.z0 ^ 2)
					expect(math.abs(r - Data.radius) < 0.01).to.equal(true)
					expect(s.y0 > 0).to.equal(true)
					for _, w in { s.width0, s.width1 } do
						local degrees = math.deg(w / Data.radius)
						expect(degrees >= Data.width.minDegrees - 1e-6).to.equal(true)
						expect(degrees <= Data.width.maxDegrees + 1e-6).to.equal(true)
					end
				end
			end
		end)

		it("est irrégulier : les cassures ne se répètent pas", function()
			local angles, seen = segments(VIEWS[1], Data.tiers.haut), {}
			for i = 2, #angles do
				local a, b = angles[i - 1], angles[i]
				local turn = (b.x1 - b.x0) * (a.x1 - a.x0) + (b.z1 - b.z0) * (a.z1 - a.z0)
				seen[math.floor(turn / 50)] = true
			end
			local kinds = 0
			for _ in seen do
				kinds += 1
			end
			expect(kinds > 15).to.equal(true)
		end)

		it("ne bouge pas d'un pixel quand le joueur fait un pas", function()
			local a = segments({ "", -250, 80, 7150 }, Data.tiers.bas)
			local b = segments({ "", -248, 80, 7150 }, Data.tiers.bas)
			expect(#a).to.equal(#b)
			for i in a do
				local shift = math.sqrt((a[i].x0 - b[i].x0) ^ 2 + (a[i].z0 - b[i].z0) ^ 2)
				-- 12 pixels par degré sur un téléphone.
				expect(math.deg(shift / Data.radius) * 12 < 1).to.equal(true)
			end
		end)

		it("pousse depuis le village : rien avant, le nord ensuite, tout à la fin", function()
			local village = VIEWS[1]
			expect(#segments(village, Data.tiers.haut, 0)).to.equal(0)
			local reach = {}
			for step, growth in { 0.1, 0.4, 0.8 } do
				local far, only = 0, true
				for _, s in segments(village, Data.tiers.haut, growth) do
					if s.alpha1 > 0 then
						far = math.min(far, s.z1)
						only = only and (s.line == 0 or lines[s.line + 1].open[1] <= growth)
					end
				end
				reach[step] = far
				expect(only).to.equal(true)
			end
			expect(reach[2] < reach[1]).to.equal(true)
			expect(reach[3] <= reach[2]).to.equal(true)
		end)

		it(
			"garde le même découpage d'une fois sur l'autre, et pose le halo sur le tronc",
			function()
				local tier, at = Data.tiers.bas, view(VIEWS[2])
				local first, angle = CielFendu.segments(lines, at, Data, Trace.altitude, tier)
				local again, second =
					CielFendu.segments(lines, at, Data, Trace.altitude, tier, angle)
				expect(#again).to.equal(#first)
				expect(math.abs(second - angle) < 1e-9).to.equal(true)
				local halo = CielFendu.haloOf(first, tier.halo)
				expect(#halo > 4 and #halo <= tier.halo).to.equal(true)
				expect(first[halo[1]].line).to.equal(0)
			end
		)

		it("referme une branche sans toucher aux autres", function()
			local closed = CielFendu.closedOf("1,3")
			local lineSeen = {}
			for _, s in segments(VIEWS[2], Data.tiers.haut, 1, closed) do
				lineSeen[s.line] = true
			end
			expect(lineSeen[0]).to.equal(true)
			expect(lineSeen[1]).to.equal(nil)
			expect(lineSeen[3]).to.equal(nil)
			expect(lineSeen[2]).to.equal(true)
			expect(next(CielFendu.closedOf(nil))).to.equal(nil)
		end)

		it("n'éblouit jamais, éclats compris, et domine la nuit", function()
			local white = LightingData.blancMax
			local top = 1 + Data.breath.amount + Data.spark.gain
			for step = 0, 96 do
				local hour = step / 4
				for _, pulse in { 1, top } do
					local light = CielFendu.light(hour, pulse, Data, white)
					for _, sky in { 0, 0.08, 0.75 } do
						if sky == 0.75 and (hour < 8 or hour > 16) then
							continue
						end
						local luma = CielFendu.luma(light, sky)
						if luma > white + 1e-6 then
							error(`{hour} h, ciel {sky} : clarté {luma}`)
						end
					end
				end
			end
			local night = CielFendu.luma(CielFendu.light(0, 1, Data, white), 0.08) - 0.08
			local noon = math.abs(CielFendu.luma(CielFendu.light(12, 1, Data, white), 0.73) - 0.73)
			expect(night > 0.5).to.equal(true)
			expect(noon < 0.12 and noon > 0.01).to.equal(true)
		end)

		it("respire lentement, et pas du tout en version calme", function()
			local low, high = math.huge, 0
			for t = 0, 80 do
				local value = CielFendu.breath(t / 10, 0, Data, false)
				low, high = math.min(low, value), math.max(high, value)
				-- Moins de 1,5 % par dixième de seconde : aucun clignotement.
				local after = CielFendu.breath(t / 10 + 0.1, 0, Data, false)
				expect(math.abs(after - value) < 0.015).to.equal(true)
				expect(CielFendu.breath(t / 10, 0, Data, true)).to.equal(1)
			end
			expect(high - low > 0.2).to.equal(true)
			expect(CielFendu.spark(-1, Data)).to.equal(0)
			expect(CielFendu.spark(Data.spark.life + 1, Data)).to.equal(0)
		end)
	end)
end
