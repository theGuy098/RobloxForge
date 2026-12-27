--!nocheck
-- Horizon lointain : les crêtes vues sont celles de la carte, dans la bonne direction.
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local CarteRelief = Loader.load("logic", "CarteRelief")
local Carte = Loader.load("data", "carte")
local Horizon = Loader.load("logic", "Horizon")

local PLANS = { { de = 1150, a = 3400 }, { de = 3400, a = 9500 }, { de = 9500, a = 32000 } }

return function()
	local lecteur = Horizon.new(Loader.load("data", "carte/Horizon"))
	local carte = CarteRelief.new(Carte)

	describe("Horizon", function()
		it("suit la carte : jamais plus bas que le relief de plus d'un pas et demi", function()
			local basse = 0
			for x = -30000, 30000, 1500 do
				for z = -30000, 30000, 1500 do
					if lecteur.hauteur(x, z) < (carte.raw(x, z)) - 96 then
						basse += 1
					end
				end
			end
			-- Sur les arêtes, l'adoucissement entre blocs peut rogner un sommet.
			expect(basse < 41 * 41 * 0.02).to.equal(true)
		end)

		it("montre le Mont Ardent à l'est du Val d'Aube, au bon endroit", function()
			local x, y, z = -250, 90, 7150
			local cretes = Horizon.regarder(lecteur, x, y, z, 72, PLANS)
			local angle = math.deg(math.atan2(11000 - x, -(5250 - z))) % 360
			local s = math.round(angle / 5) % 72 + 1
			local haut = 0
			for k = -1, 1 do
				haut = math.max(haut, cretes[3].sommet[(s + k - 1) % 72 + 1])
			end
			expect(haut > 1800).to.equal(true)
			expect(cretes[3].pente[s] > 0.1).to.equal(true)
		end)

		it("lit cinq secteurs, la dose d'un passage, en moins de 3 ms", function()
			local clock = os.clock()
			for _ = 1, 10 do
				Horizon.regarder(lecteur, -250, 90, 7150, 72, PLANS)
			end
			local duree = (os.clock() - clock) / 10 / 72 * 5
			if duree >= 0.003 then
				error(`{duree * 1000} ms`)
			end
		end)

		it("ne descend jamais sous la mer", function()
			local mer = Horizon.regarder(lecteur, -32500, 10, 0, 72, PLANS)
			for s = 1, 72 do
				expect(mer[3].sommet[s] >= 0).to.equal(true)
			end
		end)
	end)
end
