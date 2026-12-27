--!nocheck
-- Sommeil : un monstre endormi loin de tout joueur n'est jamais visité ; le coût suit les joueurs proches.
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Veille = Loader.load("logic", "MonsterAIVeille")

return function()
	local function monde(n)
		local items = {}
		for i = 1, n do
			items[i] = { x = (i % 100) * 150, z = math.floor(i / 100) * 150, key = i }
		end
		return items
	end

	describe("Veille", function()
		it("ne visite aucun monstre quand aucun joueur n'est là", function()
			local index = Veille.new(128)
			Veille.reconstruire(index, monde(5000))
			local trouves = Veille.proches(index, {}, 150)
			expect(#trouves).to.equal(0)
			expect(index.visites).to.equal(0)
		end)

		it("ne visite qu'une poignée de monstres parmi 5000 pour un joueur", function()
			local index = Veille.new(128)
			Veille.reconstruire(index, monde(5000))
			local trouves = Veille.proches(index, { { x = 7500, z = 3750 } }, 150)
			expect(#trouves >= 1).to.equal(true)
			expect(index.visites < 60).to.equal(true)
			for _, k in trouves do
				local item = monde(5000)[k]
				expect((item.x - 7500) ^ 2 + (item.z - 3750) ^ 2 <= 150 ^ 2).to.equal(true)
			end
		end)

		it("coûte proportionnellement au nombre de joueurs, sans doublon", function()
			local index = Veille.new(128)
			Veille.reconstruire(index, monde(5000))
			Veille.proches(index, { { x = 3000, z = 1000 } }, 150)
			local un = index.visites
			Veille.proches(index, { { x = 3000, z = 1000 }, { x = 9000, z = 2000 } }, 150)
			expect(index.visites <= un * 2 + 10).to.equal(true)
			local deux =
				Veille.proches(index, { { x = 3000, z = 1000 }, { x = 3010, z = 1000 } }, 150)
			local seul = Veille.proches(index, { { x = 3000, z = 1000 } }, 150)
			expect(#deux >= #seul).to.equal(true)
			local vus = {}
			for _, k in deux do
				expect(vus[k]).to.equal(nil)
				vus[k] = true
			end
		end)
	end)
end
