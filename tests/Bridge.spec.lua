--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Bridge = Loader.load("logic", "BridgeGeometry")
local BridgeData = Loader.load("data", "BridgeData")

local spec = { length = 150, width = 12, startY = 23, endY = 20, rise = 8 }

return function()
	describe("géométrie du pont", function()
		it("rejoint les deux rives et bombe au milieu", function()
			expect(Bridge.deckY(spec, 0)).to.equal(23)
			expect(math.abs(Bridge.deckY(spec, 150) - 20) < 0.001).to.equal(true)
			expect(Bridge.deckY(spec, 75) > 28).to.equal(true)
		end)

		it("couvre toute la longueur de dalles porteuses", function()
			local total = 0
			for _, segment in Bridge.segments(spec) do
				total += segment.length * math.cos(segment.pitch)
			end
			expect(math.abs(total - 150) < 0.01).to.equal(true)
		end)

		it("garde un nombre de pierres raisonnable pour le mobile", function()
			local stones = Bridge.stones(spec)
			expect(#stones > 100).to.equal(true)
			expect(#stones < 320).to.equal(true)
			for _, stone in stones do
				expect(stone.sx > 0 and stone.sy > 0 and stone.sz > 0).to.equal(true)
			end
		end)

		it("laisse l'arche sous le tablier", function()
			for s = 0, 150, 2 do
				local y = Bridge.archY(spec, s)
				if y then
					expect(y < Bridge.deckY(spec, s)).to.equal(true)
				end
			end
		end)

		it("projette un point sur l'axe", function()
			local s, l = Bridge.project(0, 0, 100, 0, 30, 4)
			expect(s).to.equal(30)
			expect(l).to.equal(4)
		end)
	end)

	describe("assemblage du pont", function()
		it("avance depuis la rive qui a lancé la construction", function()
			local near = Bridge.arrival(spec, 10, "deck", 100, 0)
			local far = Bridge.arrival(spec, 140, "deck", 100, 0)
			expect(near < far).to.equal(true)
			expect(Bridge.arrival(spec, 140, "deck", 100, 100) < far).to.equal(true)
			expect(Bridge.arrival(spec, 10, "deck", 0, 0)).to.equal(nil)
		end)

		it("pose les dalles bien avant un joueur qui court", function()
			for _, segment in Bridge.segments(spec) do
				-- Joueur à 24 studs/s parti au moment du déclenchement.
				local solid = Bridge.arrival(spec, segment.s, "deck", 1, 0) - 1
				local player = (BridgeData.triggerDistance + segment.s - 5) / 24
				expect(solid < player).to.equal(true)
			end
		end)

		it("borne la progression entre 0 et 1", function()
			expect(Bridge.progress(0, 10)).to.equal(0)
			expect(Bridge.progress(20, 10)).to.equal(1)
			expect(Bridge.progress(20, nil)).to.equal(0)
		end)

		it("pose chaque pierre exactement à sa place", function()
			local l, y, s, spin = Bridge.flightOffset(7, 1)
			expect(math.abs(l) + math.abs(y) + math.abs(s) + math.abs(spin)).to.equal(0)
		end)

		it("démonte tout au bout de quelques secondes", function()
			for _, stone in Bridge.stones(spec) do
				expect(Bridge.dismantle(spec, stone.s, stone.kind, 10, 10)).to.equal(1)
				expect(Bridge.dismantle(spec, stone.s, stone.kind, 15, 10)).to.equal(0)
			end
		end)

		it("déclenche par la rive proche seulement", function()
			local a, b = Bridge.triggers(spec, -40, 0, 70)
			expect(a).to.equal(true)
			expect(b).to.equal(false)
			a, b = Bridge.triggers(spec, 75, 200, 70)
			expect(a or b).to.equal(false)
		end)
	end)
end
