--!nocheck
-- Vérifie le plan de plantation du Val d'Aube (src/shared/logic/PlanVegetation.lua) sur un pays simplifié :
-- une rivière à z = 300, une route à z = 1200, un pré partout ailleurs.
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Plan = Loader.load("logic", "PlanVegetation")

local ZONE = {
	x0 = 0,
	x1 = 2400,
	z0 = 0,
	z1 = 2400,
	graine = 41,
	village = { x = 1800, z = 1800, r = 300 },
	place = { { 1790, 1800 }, { 1830, 1790 } },
	bois = { x = 600, z = 1800, r = 150 },
	reserves = { { x = 1200, z = 700, r = 120 } },
}
local function sol(_x, z)
	if math.abs(z - 300) < 12 then
		return 40, "eau"
	elseif math.abs(z - 1200) < 10 then
		return 50, "route"
	end
	return 50, "pre"
end

return function()
	local plants = Plan.plan(ZONE, sol)
	local function compter(genre)
		local n = 0
		for _, p in plants do
			if p.genre == genre then
				n += 1
			end
		end
		return n
	end

	describe("PlanVegetation", function()
		it("rend toujours le même pays pour la même graine", function()
			local encore = Plan.plan(ZONE, sol)
			expect(#encore).to.equal(#plants)
			expect(encore[#encore].x).to.equal(plants[#plants].x)
			expect(encore[#encore].modele).to.equal(plants[#plants].modele)
		end)

		it("remplit chaque genre", function()
			for _, genre in { "bois", "sousbois", "lisiere", "rive", "haie", "route" } do
				expect(compter(genre) > 0).to.equal(true)
			end
			expect(compter("place")).to.equal(2)
		end)

		it("laisse libres le village, les réserves, l'eau et la chaussée", function()
			for _, p in plants do
				local village = math.sqrt((p.x - 1800) ^ 2 + (p.z - 1800) ^ 2)
				expect(village >= 300 or p.genre == "place").to.equal(true)
				expect(math.sqrt((p.x - 1200) ^ 2 + (p.z - 700) ^ 2) >= 120).to.equal(true)
				expect(math.abs(p.z - 300) > 12).to.equal(true)
				expect(math.abs(p.z - 1200) > 10 + 8).to.equal(true)
			end
		end)

		it("ne serre jamais deux troncs", function()
			for i, a in plants do
				for j = i + 1, #plants do
					local b = plants[j]
					local d = (a.x - b.x) ^ 2 + (a.z - b.z) ^ 2
					expect(d >= Plan.ECART_MIN ^ 2).to.equal(true)
				end
			end
		end)
	end)
end
