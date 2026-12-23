--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local LocalMapGrid = Loader.load("logic", "LocalMapGrid")

return function()
	describe("grille de relief du monde local", function()
		it("renvoie la pleine mer tant qu'aucune case n'est remplie", function()
			local grid = LocalMapGrid.new(4, 400)
			local height, material = LocalMapGrid.sample(grid, 0, 0)
			expect(height).to.equal(LocalMapGrid.SEA_FLOOR)
			expect(material).to.equal("Water")
			expect(LocalMapGrid.progress(grid)).to.equal(0)
		end)

		it("relit une case et son matériau au centre de la case", function()
			local grid = LocalMapGrid.new(4, 400)
			-- Cases de 100 studs : la case (2, 1) est centrée sur (50, -50).
			local x, z = LocalMapGrid.cellCenter(grid, 2, 1)
			expect(x).to.equal(50)
			expect(z).to.equal(-50)
			expect(LocalMapGrid.set(grid, 2, 1, 12, "Grass")).to.equal(true)
			local height, material = LocalMapGrid.sample(grid, x, z)
			expect(height).to.equal(12)
			expect(material).to.equal("Grass")
		end)

		it("compte chaque case une seule fois", function()
			local grid = LocalMapGrid.new(2, 200)
			LocalMapGrid.set(grid, 0, 0, 1, "Sand")
			LocalMapGrid.set(grid, 0, 0, 2, "Sand")
			expect(grid.filled).to.equal(1)
			expect(LocalMapGrid.progress(grid)).to.equal(0.25)
		end)

		it("interpole l'altitude entre deux cases remplies", function()
			local grid = LocalMapGrid.new(2, 200)
			for iz = 0, 1 do
				LocalMapGrid.set(grid, 0, iz, 0, "Sand")
				LocalMapGrid.set(grid, 1, iz, 10, "Grass")
			end
			-- Au milieu des deux centres (x = 0), l'altitude est la moyenne.
			local height = LocalMapGrid.sample(grid, 0, 0)
			expect(math.abs(height - 5) < 1e-4).to.equal(true)
		end)

		it("rejette une case hors de la grille", function()
			local grid = LocalMapGrid.new(2, 200)
			expect(LocalMapGrid.set(grid, 2, 0, 1, "Sand")).to.equal(false)
			expect(LocalMapGrid.set(grid, -1, 0, 1, "Sand")).to.equal(false)
		end)

		it("traite l'extérieur du carré comme de la pleine mer", function()
			local grid = LocalMapGrid.new(2, 200)
			LocalMapGrid.set(grid, 0, 0, 5, "Grass")
			local height, material = LocalMapGrid.sample(grid, -500, -500)
			expect(height).to.equal(LocalMapGrid.SEA_FLOOR)
			expect(material).to.equal("Water")
		end)
	end)
end
