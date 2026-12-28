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
	maisons = { { x = 1900, z = 1700, r = 24 } },
	vergers = { { x = 1700, z = 1900, r = 50 } },
	foyers = { { x = 600, z = 1800, r = 260, poids = 0.5 } },
	vues = { { x1 = 1500, z1 = 1650, x2 = 900, z2 = 1350, l = 40 } },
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
			for _, genre in
				{
					"bois",
					"sousbois",
					"lisiere",
					"semis",
					"rive",
					"haie",
					"route",
					"verger",
					"isole",
					"buisson",
				}
			do
				expect(compter(genre) > 0).to.equal(true)
			end
			expect(compter("place")).to.equal(2)
		end)

		it("laisse libres le village, les réserves, l'eau et la chaussée", function()
			for _, p in plants do
				local village = math.sqrt((p.x - 1800) ^ 2 + (p.z - 1800) ^ 2)
				local auVillage = p.genre == "place" or p.genre == "verger" or p.genre == "jardin"
				local ouvert = p.buisson or p.genre == "rive" or p.genre == "haie"
				expect(village >= 300 or auVillage or ouvert).to.equal(true)
				local maison = math.sqrt((p.x - 1900) ^ 2 + (p.z - 1700) ^ 2)
				expect(maison >= 24 + (if p.buisson then 1 else 9)).to.equal(true)
				expect(math.sqrt((p.x - 1200) ^ 2 + (p.z - 700) ^ 2) >= 120).to.equal(true)
				expect(math.abs(p.z - 300) > 12).to.equal(true)
				expect(math.abs(p.z - 1200) > 10 + (if p.buisson then 0 else 8)).to.equal(true)
			end
		end)

		it("garde les perspectives : aucun tronc dans une vue", function()
			for _, p in plants do
				if not p.buisson then
					local t = math.clamp(((p.x - 1500) * -600 + (p.z - 1650) * -300) / 450000, 0, 1)
					local d = math.sqrt((p.x - 1500 + 600 * t) ^ 2 + (p.z - 1650 + 300 * t) ^ 2)
					expect(d >= 40).to.equal(true)
				end
			end
		end)

		it("ne serre jamais deux troncs", function()
			for i, a in plants do
				for j = i + 1, #plants do
					local b = plants[j]
					local d = (a.x - b.x) ^ 2 + (a.z - b.z) ^ 2
					local mini = if a.buisson or b.buisson then 3 else Plan.ECART_MIN
					expect(d >= mini * mini).to.equal(true)
				end
			end
		end)
	end)
end
