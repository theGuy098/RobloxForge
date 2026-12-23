--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local MarkAxes = Loader.load("logic", "MarkAxes")
local DestinyData = Loader.load("data", "DestinyData")
local ProgressionData = Loader.load("data", "ProgressionData")

local function build(extra)
	local input = {
		statNames = ProgressionData.stats.names,
		tracks = DestinyData.tracks,
		maxTrackLevel = DestinyData.maxLevel,
	}
	for key, value in extra or {} do
		input[key] = value
	end
	return MarkAxes.build(input)
end

local function fullDestiny()
	local branches = {}
	for _, track in DestinyData.tracks do
		branches[track.id] = { level = 3, xp = 5, need = 10 }
	end
	return { branches = branches, bonuses = {} }
end

return function()
	describe("page de la marque", function()
		it("donne toujours trois axes, même sans données", function()
			local view = build()
			expect(#view.axes).to.equal(3)
			for index, id in { "corps", "main", "nom" } do
				expect(view.axes[index].id).to.equal(id)
				expect(view.axes[index].empty).to.equal(true)
			end
			expect(view.level).to.equal(1)
			expect(view.stage).to.equal(1)
			-- Aucune valeur inventée pour le Nom.
			expect(view.axes[3].ratio).to.equal(0)
			expect(view.axes[3].headKey).to.equal("interface_marque_sans_nom")
		end)

		it("range chaque branche du Destin une fois, dans le Corps ou dans la Main", function()
			local view = build({ destiny = fullDestiny() })
			local seen = 0
			for _, axis in view.axes do
				for _, section in axis.sections do
					seen += #section.lines
				end
			end
			expect(seen).to.equal(#DestinyData.tracks)
		end)

		it("remplit les axes d'après l'état du joueur", function()
			local values, stats = {}, {}
			for _, name in ProgressionData.stats.names do
				values[name], stats[name] = 12.34, 20
			end
			local view = build({
				player = { level = 60, values = values, stats = stats, maxPointsPerStat = 40 },
				classes = { classId = "epeiste" },
				crafting = {
					skills = {
						forge = { level = 50, xp = 1, xpToNext = 4 },
						cuisine = { level = 0 },
					},
				},
				renown = {
					rankKey = "rang_bronze",
					cities = { { id = "aubemere", name = "Aubemère", value = 50, max = 200 } },
					achievements = { done = 3, total = 30 },
				},
			})
			expect(view.stage).to.equal(3)
			expect(view.axes[1].ratio).to.equal(0.3)
			expect(view.axes[1].sections[1].lines[1].value).to.equal("12.3")
			expect(view.axes[1].sections[1].lines[1].ratio).to.equal(0.5)
			expect(view.axes[2].headKey).to.equal("class_epeiste")
			expect(view.axes[2].ratio).to.equal(0.25)
			-- Ordre stable des métiers.
			expect(view.axes[2].sections[1].lines[1].key).to.equal("station_cuisine")
			expect(view.axes[3].headKey).to.equal("rang_bronze")
			expect(view.axes[3].ratio).to.equal(0.25)
		end)

		it("borne les valeurs abîmées", function()
			local view = build({
				player = { level = 0 / 0, values = "x" },
				destiny = { branches = { chasse = { level = "a", xp = {}, need = -1 } } },
				crafting = { skills = { forge = { level = math.huge } } },
				renown = {
					cities = { { id = "a", value = 9e9, max = 1 } },
					achievements = { total = 0 },
				},
			})
			expect(view.level).to.equal(1)
			for _, axis in view.axes do
				expect(axis.ratio >= 0 and axis.ratio <= 1).to.equal(true)
			end
		end)
	end)
end
