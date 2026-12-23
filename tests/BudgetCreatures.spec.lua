--!nocheck
-- Les manifestes d'art de la faune et des monstres respectent les plafonds de PerfBudget.creatureLimits.
-- PNJ : aucun manifeste de triangles par PNJ dans le dépôt (mesure de « population » : 6 594 en moyenne, 39 pièces) ;
-- le plafond est posé mais pas vérifié ici.
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local PerfBudget = Loader.load("logic", "PerfBudget")

local FAUNA_MANIFEST = "art/export/faune/manifeste.json"
local MONSTER_MANIFESTS =
	{ "art/export/monstres_v2/lot_01.json", "art/export/monstres_v2/lot_02.json" }
-- Une planche vide ou tronquée ne doit pas faire passer le test : il faut au moins ce nombre d'entrées lues.
local MIN_FAUNA = 12
local MIN_MONSTERS = 8

return function()
	if game ~= nil then
		return
	end
	local fs = (require :: any)("@lune/fs")
	local serde = (require :: any)("@lune/serde")
	local function readJson(path: string): any
		return serde.decode("json", fs.readFile(path))
	end

	describe("limites par créature", function()
		it("définit un plafond positif pour chaque type", function()
			for _, kind in { "npc", "animal", "monster", "boss" } do
				local limit = PerfBudget.creatureLimits[kind]
				expect(limit ~= nil).to.equal(true)
				expect(limit.maxTriangles > 0).to.equal(true)
				expect(limit.maxPieces > 0).to.equal(true)
				expect(limit.maxVisibleLow <= limit.maxVisibleHigh).to.equal(true)
			end
		end)
	end)

	describe("manifestes d'art", function()
		it("faune : triangles et pièces sous le plafond animal", function()
			local limit = PerfBudget.creatureLimits.animal
			local count, problems = 0, {}
			for id, entry in readJson(FAUNA_MANIFEST) do
				if type(entry) == "table" and entry.tris ~= nil then
					count += 1
					if entry.tris > limit.maxTriangles or entry.pieces_n > limit.maxPieces then
						table.insert(
							problems,
							string.format(
								"%s : %d triangles, %d pièces",
								id,
								entry.tris,
								entry.pieces_n
							)
						)
					end
				end
			end
			expect(count >= MIN_FAUNA).to.equal(true)
			table.sort(problems)
			if #problems > 0 then
				error("Faune hors budget :\n" .. table.concat(problems, "\n"))
			end
		end)

		it("monstres : triangles et pièces sous le plafond monstre ou boss", function()
			local count, problems = 0, {}
			for _, path in MONSTER_MANIFESTS do
				for _, entry in readJson(path).especes do
					count += 1
					local limit =
						PerfBudget.creatureLimits[if entry.boss then "boss" else "monster"]
					if entry.triangles > limit.maxTriangles or entry.pieces > limit.maxPieces then
						table.insert(
							problems,
							string.format(
								"%s : %d triangles, %d pièces",
								entry.id,
								entry.triangles,
								entry.pieces
							)
						)
					end
				end
			end
			expect(count >= MIN_MONSTERS).to.equal(true)
			table.sort(problems)
			if #problems > 0 then
				error("Monstres hors budget :\n" .. table.concat(problems, "\n"))
			end
		end)
	end)
end
