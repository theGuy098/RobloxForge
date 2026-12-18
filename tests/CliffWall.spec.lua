--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local CliffWall = Loader.load("logic", "CliffWall")
local PlateauData = Loader.load("data", "PlateauData")

local KINDS = { dalle = true, pilier = true, surplomb = true, eboulis = true }

local function segDist(
	px: number,
	pz: number,
	ax: number,
	az: number,
	bx: number,
	bz: number
): number
	local dx, dz = bx - ax, bz - az
	local len2 = dx * dx + dz * dz
	local t = if len2 > 0 then math.clamp(((px - ax) * dx + (pz - az) * dz) / len2, 0, 1) else 0
	local ex, ez = ax + dx * t - px, az + dz * t - pz
	return math.sqrt(ex * ex + ez * ez)
end

-- Distance d'un bloc à la rampe la plus proche (polyline horizontale).
local function distToRamps(seg: any): number
	local best = math.huge
	for _, ramp in PlateauData.ramps do
		local pts = ramp.points
		for i = 1, #pts - 1 do
			local a, b = pts[i], pts[i + 1]
			best = math.min(best, segDist(seg.cx, seg.cz, a[1], a[2], b[1], b[2]))
		end
	end
	return best
end

-- Distance d'un bloc à l'axe ouvert de la bouche la plus proche.
local function distToMouths(seg: any): number
	local best = math.huge
	local outR = PlateauData.footRadius - 35
	for _, e in PlateauData.caves.entrances do
		local rad = math.rad(e.facing)
		best = math.min(
			best,
			segDist(seg.cx, seg.cz, e.x, e.z, math.cos(rad) * outR, math.sin(rad) * outR)
		)
	end
	return best
end

local function radial(seg: any): number
	return math.sqrt(seg.cx * seg.cx + seg.cz * seg.cz)
end

local function signature(plan: any): string
	local parts = {}
	for i = 1, math.min(#plan.segments, 40) do
		local s = plan.segments[i]
		table.insert(parts, string.format("%.3f|%.3f|%.3f|%s", s.cx, s.cy, s.cz, s.kind))
	end
	return table.concat(parts, ";")
end

-- Plans au cache partagé : CliffWall.plan réutilise son dernier résultat pour une même clé.
local function planWith(seed: any, quality: number?, maxParts: number?): any
	return CliffWall.plan(PlateauData, seed, { quality = quality, maxParts = maxParts })
end

return function()
	describe("CliffWall", function()
		it("produit un plan non vide à pleine densité", function()
			local plan = planWith("test:plein", 1, 900)
			expect(#plan.segments > 100).to.equal(true)
		end)

		it("ne pose aucune paroi sur une rampe", function()
			local plan = planWith("test:rampes", 1, 900)
			for _, seg in plan.segments do
				expect(distToRamps(seg) > PlateauData.rampWidth / 2).to.equal(true)
			end
		end)

		it("ne pose aucune paroi devant une bouche de grotte", function()
			local plan = planWith("test:bouches", 1, 900)
			for _, seg in plan.segments do
				expect(distToMouths(seg) > 40).to.equal(true)
			end
		end)

		it("dégage les bouches sur toute la hauteur de la falaise", function()
			local plan = planWith("test:bouches_hauteur", 1, 900)
			for _, e in PlateauData.caves.entrances do
				local nearest = math.huge
				for _, seg in plan.segments do
					local d = math.sqrt((seg.cx - e.x) ^ 2 + (seg.cz - e.z) ^ 2)
					nearest = math.min(nearest, d)
				end
				expect(nearest > 40).to.equal(true)
			end
		end)

		it("ne déborde jamais sur le dessus du plateau", function()
			local plan = planWith("test:dessus", 1, 900)
			for _, seg in plan.segments do
				local inner = radial(seg) - seg.size.z / 2
				expect(inner >= PlateauData.topRadius - 0.001).to.equal(true)
			end
		end)

		it("reste dans la bande de falaise, bord du dessus au pied plus saillie", function()
			local plan = planWith("test:bande", 1, 900)
			for _, seg in plan.segments do
				local r = radial(seg)
				expect(r >= PlateauData.topRadius and r <= PlateauData.footRadius + 60).to.equal(
					true
				)
			end
		end)

		it("couvre toute la hauteur de la falaise, pied enterré compris", function()
			local plan = planWith("test:hauteur", 1, 900)
			local byColumn = {}
			for _, seg in plan.segments do
				byColumn[seg.column] = byColumn[seg.column] or {}
				table.insert(byColumn[seg.column], seg)
			end
			local checked = 0
			for _, list in byColumn do
				if #list == 3 then
					checked += 1
					local low, high = math.huge, -math.huge
					for _, seg in list do
						low = math.min(low, seg.cy - seg.size.y / 2)
						high = math.max(high, seg.cy + seg.size.y / 2)
					end
					expect(low <= PlateauData.footY).to.equal(true)
					expect(high >= PlateauData.topY - 0.001).to.equal(true)
				end
			end
			expect(checked > 50).to.equal(true)
		end)

		it("hauteur de falaise visée d'au moins 100 studs", function()
			expect(PlateauData.topY - PlateauData.footY >= 100).to.equal(true)
		end)

		it("empile les strates sans trou dans chaque colonne", function()
			local plan = planWith("test:strates", 1, 900)
			local byColumn = {}
			for _, seg in plan.segments do
				byColumn[seg.column] = byColumn[seg.column] or {}
				byColumn[seg.column][seg.band] = seg
			end
			for _, bands in byColumn do
				if bands[1] and bands[2] and bands[3] then
					local top1 = bands[1].cy + bands[1].size.y / 2
					local bottom2 = bands[2].cy - bands[2].size.y / 2
					local top2 = bands[2].cy + bands[2].size.y / 2
					local bottom3 = bands[3].cy - bands[3].size.y / 2
					expect(math.abs(top1 - bottom2) < 1e-6).to.equal(true)
					expect(math.abs(top2 - bottom3) < 1e-6).to.equal(true)
				end
			end
		end)

		it("borne la strate la plus basse sous le pied et la plus haute au dessus", function()
			local plan = planWith("test:bornes", 1, 900)
			local lowest, highest = math.huge, -math.huge
			for _, seg in plan.segments do
				lowest = math.min(lowest, seg.cy - seg.size.y / 2)
				highest = math.max(highest, seg.cy + seg.size.y / 2)
			end
			expect(math.abs(lowest - (PlateauData.footY - 4)) < 0.01).to.equal(true)
			expect(math.abs(highest - PlateauData.topY) < 0.01).to.equal(true)
		end)

		it("reste déterministe pour une même graine", function()
			local first = signature(planWith("test:meme", 1, 900))
			local second =
				signature(CliffWall.plan(PlateauData, "test:meme", { quality = 1, maxParts = 900 }))
			expect(first).to.equal(second)
		end)

		it("change avec la graine", function()
			local a = signature(planWith("test:graine_a", 1, 900))
			local b = signature(planWith("test:graine_b", 1, 900))
			expect(a ~= b).to.equal(true)
		end)

		it("borne le nombre de blocs au plafond par défaut", function()
			local plan = CliffWall.plan(PlateauData, "test:plafond_defaut")
			expect(#plan.segments <= 900).to.equal(true)
		end)

		it("respecte un plafond de blocs plus bas", function()
			local plan = planWith("test:plafond_60", 1, 60)
			expect(#plan.segments <= 60).to.equal(true)
		end)

		it("respecte un plafond extrême sans dépasser", function()
			local plan = planWith("test:plafond_3", 1, 3)
			expect(#plan.segments <= 3).to.equal(true)
		end)

		it("une densité plus faible produit moins de blocs", function()
			local full = #planWith("test:densite", 1, 900).segments
			local quarter = #planWith("test:densite", 0.25, 900).segments
			expect(quarter < full).to.equal(true)
		end)

		it("une densité moyenne se situe entre pleine et faible", function()
			local full = #planWith("test:densite_ordre", 1, 900).segments
			local half = #planWith("test:densite_ordre", 0.5, 900).segments
			local quarter = #planWith("test:densite_ordre", 0.25, 900).segments
			expect(quarter <= half).to.equal(true)
			expect(half <= full).to.equal(true)
		end)

		it("borne la qualité hors de la plage 0,25 à 1", function()
			local low = #planWith("test:qualite_bornee", 0, 900).segments
			local floorPlan = #planWith("test:qualite_bornee", 0.25, 900).segments
			expect(low).to.equal(floorPlan)
		end)

		it("donne des genres de blocs connus", function()
			local plan = planWith("test:genres", 1, 900)
			for _, seg in plan.segments do
				expect(KINDS[seg.kind] == true).to.equal(true)
			end
		end)

		it("donne des tons entre 0 et 1 et des tilts modérés", function()
			local plan = planWith("test:tons", 1, 900)
			for _, seg in plan.segments do
				expect(seg.tone >= 0 and seg.tone <= 1).to.equal(true)
				expect(math.abs(seg.tilt) <= 8).to.equal(true)
			end
		end)

		it("donne des tailles strictement positives", function()
			local plan = planWith("test:tailles", 1, 900)
			for _, seg in plan.segments do
				expect(seg.size.x > 0 and seg.size.y > 0 and seg.size.z > 0).to.equal(true)
			end
		end)

		it("chunkSegments renvoie tous les blocs touchés, sans doublon", function()
			local plan = planWith("test:chunks", 1, 900)
			local seg = plan.segments[math.floor(#plan.segments / 2)]
			local found =
				CliffWall.chunkSegments(plan, seg.cx - 10, seg.cz - 10, seg.cx + 10, seg.cz + 10)
			local hit = false
			local unique = {}
			for _, s in found do
				expect(unique[s] == nil).to.equal(true)
				unique[s] = true
				if s == seg then
					hit = true
				end
			end
			expect(hit).to.equal(true)
		end)

		it("chunkSegments ignore une boîte vide de falaise", function()
			local plan = planWith("test:chunks_vide", 1, 900)
			local found = CliffWall.chunkSegments(plan, -50, -50, -40, -40)
			expect(#found).to.equal(0)
		end)

		it("radiusAtHeight rend le bord au sommet et au pied", function()
			expect(CliffWall.radiusAtHeight(PlateauData, PlateauData.topY)).to.equal(
				PlateauData.topRadius
			)
			expect(CliffWall.radiusAtHeight(PlateauData, PlateauData.footY)).to.equal(
				PlateauData.footRadius
			)
		end)

		it("radiusAtHeight décroît avec la hauteur et tombe sur la pente", function()
			local high = CliffWall.radiusAtHeight(PlateauData, 130)
			local mid = CliffWall.radiusAtHeight(PlateauData, 80)
			local low = CliffWall.radiusAtHeight(PlateauData, 30)
			expect(high < mid and mid < low).to.equal(true)
			expect(math.abs(PlateauData.cliffHeight(mid) - 80) < 0.01).to.equal(true)
		end)
	end)
end
