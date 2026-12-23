--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local LinePaths = Loader.load("logic", "LinePaths")

local function each(callback)
	for name, strokes in LinePaths.icons do
		for index, stroke in strokes do
			callback(`{name} {index}`, stroke, LinePaths.ICON_GRID)
		end
	end
	for index, stroke in LinePaths.crack do
		callback(`fêlure {index}`, stroke, LinePaths.CRACK_GRID)
	end
	for _, part in { "outline", "fingers", "heart" } do
		for index, stroke in LinePaths.mark[part] do
			callback(`marque {part} {index}`, stroke, LinePaths.MARK_GRID)
		end
	end
	for index, shard in LinePaths.mark.shards do
		for _, stroke in shard do
			callback(`éclat {index}`, stroke, LinePaths.MARK_GRID)
		end
	end
end

return function()
	describe("LinePaths", function()
		it("ne contient que des traits valides, dans leur grille", function()
			each(function(name, stroke, grid)
				local count = #stroke.points
				expect(`{name} {count % 2 == 0 and count >= 4}`).to.equal(`{name} true`)
				expect(`{name} {count / 2 <= LinePaths.MAX_POINTS}`).to.equal(`{name} true`)
				for _, value in stroke.points do
					expect(`{name} {value >= 0 and value <= grid}`).to.equal(`{name} true`)
				end
			end)
		end)

		it("donne une tangente par point, nulle pour un trait droit", function()
			each(function(name, stroke)
				local tangents = LinePaths.tangents(stroke)
				expect(#tangents).to.equal(#stroke.points)
				if not stroke.smooth then
					for _, value in tangents do
						expect(value).to.equal(0)
					end
				end
			end)
		end)

		it("boucle les tangentes d'un trait fermé", function()
			local closed =
				LinePaths.tangents({ points = { 0, 0, 6, 0, 6, 6 }, smooth = true, closed = true })
			expect(closed[1]).to.equal(0)
			expect(closed[2]).to.equal(-1)
			local open = LinePaths.tangents({ points = { 0, 0, 6, 0, 6, 6 }, smooth = true })
			expect(open[1]).to.equal(1)
			expect(open[2]).to.equal(0)
		end)

		it("donne six dessins à la marque, aux niveaux du plan", function()
			for index, level in { 1, 20, 60, 100, 150, 200 } do
				expect(LinePaths.markStage(level)).to.equal(index)
				if level > 1 then
					expect(LinePaths.markStage(level - 1)).to.equal(index - 1)
				end
			end
			expect(#LinePaths.mark.shards).to.equal(#LinePaths.MARK_LEVELS - 1)
			for _, bad in { "x", 0 / 0, -5 } do
				expect(LinePaths.markStage(bad)).to.equal(1)
			end
			expect(LinePaths.markStage(nil)).to.equal(1)
		end)
	end)
end
