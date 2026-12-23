--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local SafeInsets = Loader.load("logic", "SafeInsets")

return function()
	describe("SafeInsets.compute", function()
		it(
			"mesure l'encoche d'un téléphone en paysage (valeurs relevées sur iPhone 17 Pro simulé)",
			function()
				local none = { minX = -62, minY = -20, maxX = 812, maxY = 381 }
				local safe = { minX = 0, minY = 0, maxX = 750, maxY = 381 }
				local insets = SafeInsets.compute(none, safe)
				expect(insets.left).to.equal(62)
				expect(insets.right).to.equal(62)
				expect(insets.top).to.equal(20)
				expect(insets.bottom).to.equal(0)
			end
		)

		it("renvoie zéro partout sur un écran sans zone sûre particulière", function()
			local area = { minX = 0, minY = 0, maxX = 1408, maxY = 902 }
			local insets = SafeInsets.compute(area, area)
			expect(insets.left + insets.top + insets.right + insets.bottom).to.equal(0)
		end)

		it("ne renvoie jamais de marge négative si la zone sûre déborde", function()
			local none = { minX = 0, minY = 0, maxX = 100, maxY = 100 }
			local safe = { minX = -10, minY = -10, maxX = 110, maxY = 110 }
			local insets = SafeInsets.compute(none, safe)
			expect(insets.left).to.equal(0)
			expect(insets.right).to.equal(0)
		end)

		it("ignore une zone absente ou non finie", function()
			local insets = SafeInsets.compute(nil, { minX = 0, minY = 0, maxX = 1, maxY = 1 })
			expect(insets.left).to.equal(0)
			local nan = { minX = 0 / 0, minY = 0, maxX = 1, maxY = 1 }
			expect(SafeInsets.compute(nan, nan).right).to.equal(0)
		end)
	end)

	describe("SafeInsets.read", function()
		local function rect(x0, y0, x1, y1)
			return { Min = { X = x0, Y = y0 }, Max = { X = x1, Y = y1 } }
		end

		it("convertit les deux rectangles de GuiService en marges", function()
			local service = {
				GetInsetArea = function(_, which)
					return if which == "none"
						then rect(-62, -20, 812, 381)
						else rect(0, 0, 750, 381)
				end,
			}
			local insets = SafeInsets.read(service, "none", "safe")
			expect(insets.left).to.equal(62)
			expect(insets.top).to.equal(20)
		end)

		it("renvoie zéro si GetInsetArea échoue", function()
			local service = {
				GetInsetArea = function()
					error("indisponible")
				end,
			}
			expect(SafeInsets.read(service, "none", "safe").left).to.equal(0)
		end)
	end)

	describe("SafeInsets.margin", function()
		it("garde la marge de base quand l'encoche est petite", function()
			expect(SafeInsets.margin(0, 48, 16)).to.equal(48)
		end)

		it("dépasse la marge de base quand l'encoche est large", function()
			expect(SafeInsets.margin(62, 48, 16)).to.equal(78)
		end)

		it("traite une marge négative comme zéro", function()
			expect(SafeInsets.margin(-5, 24, 10)).to.equal(24)
		end)
	end)
end
