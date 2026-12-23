--!nocheck
-- Vérifie le vent partagé par les plantes (src/shared/logic/VentVegetation.lua) et ses sources dans Wind.lua.
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Vent = Loader.load("logic", "VentVegetation")
local Wind = Loader.load("logic", "Wind")

return function()
	describe("Wind visible", function()
		it("alterne rafales et calme sans saut", function()
			local calmes, rafales = 0, 0
			local avantC, avantR = Wind.calm(0), Wind.gust(0)
			for i = 1, 6000 do
				local c, r = Wind.calm(i * 0.1), Wind.gust(i * 0.1)
				expect(math.abs(c - avantC) < 0.02).to.equal(true)
				expect(math.abs(r - avantR) < 0.08).to.equal(true)
				avantC, avantR = c, r
				calmes += if r == 0 then 1 else 0
				rafales += if r > 0.5 then 1 else 0
			end
			expect(calmes > 1500).to.equal(true)
			expect(rafales > 200).to.equal(true)
		end)
	end)
	describe("VentVegetation", function()
		it("pousse toutes les plantes du même côté", function()
			local s = Vent.nouveau()
			for k = 1, 200 do
				Vent.avancer(s, 5000 + k * 7.3, 400, 7000)
				for i = 1, 20 do
					local x, y, z =
						Vent.herbe(s, 400 + i * 9 - 90, 7000 + i * 13 - 130, i / 20, 2, 1)
					expect(x * s.dx + z * s.dz > -0.05).to.equal(true)
					expect(y <= 0).to.equal(true)
				end
			end
		end)
		it("ne saute pas quand la caméra avance ou que le vent tourne", function()
			local s = Vent.nouveau()
			local ax, az
			for k = 0, 1200 do -- 20 secondes à 60 images par seconde, à cheval sur un changement de direction
				Vent.avancer(s, 599 + k / 60, 8000 + k * 0.4, -7000)
				local x, _, z = Vent.herbe(s, 8150, -6990, 0.3, 2, 1)
				if ax then
					expect(math.abs(x - ax) + math.abs(z - az) < 0.12).to.equal(true)
				end
				ax, az = x, z
			end
		end)
		it("fait avancer la rafale sous le vent", function()
			local s = Vent.nouveau()
			for k = 1, 4000 do
				Vent.avancer(s, k * 0.25, 0, 0)
				local ici = Wind.gust(s.t)
				if ici > 0.6 then
					local plus = Vent.nouveau()
					Vent.avancer(plus, s.t + 92 / Wind.GUST_SPEED, 0, 0)
					expect(
						math.abs(plus.rafales[21 + 12] - Wind.gust(plus.t - 96 / Wind.GUST_SPEED))
							< 0.01
					).to.equal(true)
					return
				end
			end
		end)
	end)
end
