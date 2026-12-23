--!nocheck
local Teinte
if game ~= nil then
	Teinte =
		require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").logic.monstres.Teinte)
else
	Teinte = require("../src/shared/logic/monstres/Teinte")
end

return function()
	describe("Teinte.ajuster", function()
		it("ne change jamais la teinte", function()
			for h = 0, 10 do
				for _, sv in
					{ { 0.05, 0.1 }, { 0.3, 0.3 }, { 0.7, 0.9 }, { 0.9, 0.45 }, { 0.2, 0.6 } }
				do
					local h2 = Teinte.ajuster(h / 10, sv[1], sv[2])
					expect(h2).to.equal(h / 10)
				end
			end
		end)

		it(
			"garde un accent sombre sombre (pas de rose inventé sur un œil presque noir)",
			function()
				local _, s, v = Teinte.ajuster(0.95, 0.13, 0.18)
				expect(s).to.equal(0.13)
				expect(v >= Teinte.VALEUR_ACCENT_MIN and v < 0.3).to.equal(true)
			end
		)

		it("ne rend jamais un accent plus noir que le plancher", function()
			local _, _, v = Teinte.ajuster(0, 0, 0)
			expect(v).to.equal(Teinte.VALEUR_ACCENT_MIN)
		end)

		it("laisse un gris clair ou un blanc tels quels", function()
			local _, s, v = Teinte.ajuster(0, 0.05, 0.9)
			expect(s).to.equal(0.05)
			expect(v).to.equal(0.9)
		end)

		it("ne sature pas une pierre pâle (marbre, grès clair)", function()
			local _, s, v = Teinte.ajuster(0.12, 0.135, 0.82)
			expect(s).to.equal(0.135)
			expect(v).to.equal(0.82)
		end)

		it("raffermit une surface colorée terne", function()
			local _, s, v = Teinte.ajuster(0.3, 0.25, 0.6)
			expect(s).to.equal(Teinte.SATURATION_FRANCHE)
			expect(v).to.equal(Teinte.VALEUR_SURFACE_MIN)
		end)

		it("ne touche pas une surface déjà franche et claire", function()
			local _, s, v = Teinte.ajuster(0.3, 0.8, 0.9)
			expect(s).to.equal(0.8)
			expect(v).to.equal(0.9)
		end)
	end)
end
