--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local LocalMapBake = Loader.load("logic", "LocalMapBake")
local LocalMapGrid = Loader.load("logic", "LocalMapGrid")

local function samples(cells: number)
	local list = {}
	for index = 0, cells * cells - 1 do
		if index % 5 == 0 then
			table.insert(list, { height = -(index % 17) * 0.5 - 0.5, material = "Water" })
		elseif index % 5 == 1 then
			table.insert(list, { height = index % 250 + 0.3, material = "Grass" })
		else
			table.insert(list, { height = 0.5 + (index % 40) * 1.7, material = "Rock" })
		end
	end
	return list
end

return function()
	describe("LocalMapBake", function()
		local cells, span = 8, 256

		it("relit chaque case à un dixième de stud près", function()
			local input = samples(cells)
			local payload = LocalMapBake.encode(cells, span, input, {}, { 1, 2, 3 })
			expect(payload ~= nil).to.equal(true)
			local grid = LocalMapGrid.new(cells, span)
			expect(LocalMapBake.decode(payload, grid)).to.equal(true)
			expect(grid.filled).to.equal(cells * cells)
			for iz = 0, cells - 1 do
				for ix = 0, cells - 1 do
					local expected = input[iz * cells + ix + 1]
					local x, z = LocalMapGrid.cellCenter(grid, ix, iz)
					local h, name = LocalMapGrid.sample(grid, x, z)
					expect(math.abs(h - expected.height) <= 0.06).to.equal(true)
					expect(name).to.equal(expected.material)
				end
			end
		end)

		it("refuse un relevé d'une autre taille sans toucher la grille", function()
			local payload = LocalMapBake.encode(cells, span, samples(cells), {}, { 1, 2, 3 })
			local other = LocalMapGrid.new(cells * 2, span)
			expect(LocalMapBake.decode(payload, other)).to.equal(false)
			expect(other.filled).to.equal(0)
			local sameSizeOtherSpan = LocalMapGrid.new(cells, span * 2)
			expect(LocalMapBake.decode(payload, sameSizeOtherSpan)).to.equal(false)
		end)

		it("refuse un relevé tronqué ou absent", function()
			local payload = LocalMapBake.encode(cells, span, samples(cells), {}, { 1, 2, 3 })
			payload.heights = string.sub(payload.heights, 1, 10)
			expect(LocalMapBake.valid(payload, cells, span)).to.equal(false)
			expect(LocalMapBake.valid(nil, cells, span)).to.equal(false)
			expect(LocalMapBake.decode("x", LocalMapGrid.new(cells, span))).to.equal(false)
		end)

		it("borne les altitudes extrêmes au lieu de déborder", function()
			local payload = LocalMapBake.encode(
				1,
				32,
				{ { height = 99999, material = "Rock" } },
				{},
				{ 0, 0, 0 }
			)
			local grid = LocalMapGrid.new(1, 32)
			expect(LocalMapBake.decode(payload, grid)).to.equal(true)
		end)
	end)
end
