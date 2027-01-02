--!nocheck
-- La règle d'un garde, seule : qui il interpelle, quand il poursuit, quand il renonce.
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)

return function()
	local Gardes = Loader.load("logic", "Gardes")
	local GardesData = Loader.load("data", "GardesData")
	local PrisonData = Loader.load("data", "PrisonData")
	local CrimeData = Loader.load("data", "CrimeData")
	local RegionMap = Loader.load("data", "RegionMap")
	local rules = GardesData.regles
	local DT = rules.cadence
	local town = { id = "t", x = 0, z = 0, radius = 500 }

	local function setup()
		local guard = Gardes.newGuard(town, 0, 0, 1, 1, rules)
		return Gardes.newWatch(), guard
	end
	local function cible(state, x, z, extra)
		local t = { userId = 1, x = x, z = z, state = state, alive = true }
		for key, value in extra or {} do
			t[key] = value
		end
		return t
	end
	-- Fait tourner `seconds` ; renvoie les événements dans l'ordre et l'instant final.
	local function run(watch, guards, targets, from, seconds)
		local kinds, now = {}, from
		for _ = 1, math.floor(seconds / DT + 0.5) do
			now += DT
			for _, event in Gardes.step(watch, guards, targets, now, DT, rules) do
				table.insert(kinds, event.kind)
			end
		end
		return table.concat(kinds, " "), now
	end

	describe("Gardes", function()
		it("ne s'en prend jamais à un innocent, un suspect ou un prisonnier", function()
			for _, state in { "innocent", "suspect", "prison" } do
				local watch, guard = setup()
				expect((run(watch, { guard }, { cible(state, 16, 0) }, 100, 60))).to.equal("")
				expect(guard.mode).to.equal("ronde")
			end
		end)
		it("somme, attend, poursuit, puis arrête celui qui ne bouge pas", function()
			local watch, guard = setup()
			local targets = { cible("criminel", 40, 0) }
			local early, now = run(watch, { guard }, targets, 100, rules.sommation - 0.5)
			expect(early).to.equal("sommation")
			local late = run(watch, { guard }, targets, now, 6)
			expect(late).to.equal("poursuite arrestation")
		end)
		it("laisse le temps de la sommation même au contact", function()
			local watch, guard = setup()
			local targets = { cible("criminel", guard.x, guard.z) }
			expect((run(watch, { guard }, targets, 100, rules.sommation - 0.5))).to.equal(
				"sommation"
			)
		end)
		it("abandonne qui s'en va, puis le laisse tranquille un moment", function()
			local watch, guard = setup()
			local target = cible("criminel", 40, 0)
			local _, now = run(watch, { guard }, { target }, 100, 1)
			target.x = 300
			local after
			after, now = run(watch, { guard }, { target }, now, 1)
			expect(after).to.equal("abandon")
			target.x = 16
			expect((run(watch, { guard }, { target }, now, 5))).to.equal("")
		end)
		it("poursuite courte : qui court (26) n'est pas rattrapé", function()
			local watch, guard = setup()
			local target = cible("criminel", 40, 0)
			local _, now = run(watch, { guard }, { target }, 100, rules.sommation + 0.25)
			local seen = {}
			for _ = 1, 60 do
				now += DT
				target.x += 26 * DT
				for _, event in Gardes.step(watch, { guard }, { target }, now, DT, rules) do
					table.insert(seen, event.kind)
				end
				expect(math.sqrt(guard.x ^ 2 + guard.z ^ 2) <= rules.laisse + 1).to.equal(true)
			end
			expect(table.concat(seen, " ")).to.equal("abandon")
		end)
		it("ne sort jamais de la ville et ignore qui est dehors", function()
			local watch = Gardes.newWatch()
			local guard = Gardes.newGuard(town, 490, 0, 1, 1, rules)
			expect((run(watch, { guard }, { cible("criminel", 505, 0) }, 100, 30))).to.equal("")
			expect(Gardes.inTown(town, guard.x, guard.z)).to.equal(true)
		end)
		it("un seul garde par criminel, et la grâce d'arrivée", function()
			local watch = Gardes.newWatch()
			local guards = {
				Gardes.newGuard(town, 0, 0, 1, 2, rules),
				Gardes.newGuard(town, 0, 0, 2, 2, rules),
			}
			local target = cible("criminel", 0, 0, { arrivedAt = 100 })
			expect((run(watch, guards, { target }, 100, rules.grace - 0.5))).to.equal("")
			local kinds = run(watch, guards, { target }, 100 + rules.grace, 1)
			expect(kinds).to.equal("sommation")
		end)
		it("s'arrête quand l'amende est payée", function()
			local watch, guard = setup()
			local target = cible("criminel", 30, 0)
			local _, now = run(watch, { guard }, { target }, 100, 1)
			target.state = "innocent"
			expect((run(watch, { guard }, { target }, now, 20))).to.equal("fin")
		end)
	end)

	describe("GardesData", function()
		it("chaque ville a un poste, toute sa ronde dans la ville", function()
			for _, each in RegionMap.towns do
				local post = GardesData.postes[each.id]
				expect(post).to.be.ok()
				expect(Gardes.inTown(each, post[1] + rules.rondeRayon, post[3])).to.equal(true)
				expect(Gardes.inTown(each, post[1] - rules.rondeRayon, post[3])).to.equal(true)
			end
		end)
		it("chaque cellule a sa place, sans chevauchement", function()
			for i, name in PrisonData.cells do
				local a = GardesData.cellules[name]
				expect(a).to.be.ok()
				for j, other in PrisonData.cells do
					local b = GardesData.cellules[other]
					if i < j then
						local apart = math.max(math.abs(a[1] - b[1]), math.abs(a[3] - b[3]))
						expect(apart > GardesData.cellule.cote + 2).to.equal(true)
					end
				end
			end
		end)
		it("la sortie d'évasion est hors de toute ville, le premier tableau à la Tour", function()
			local out = GardesData.sortieEvasion
			for _, each in RegionMap.towns do
				expect(Gardes.inTown(each, out.x, out.z)).to.equal(false)
			end
			local tour = GardesData.tableaux[1]
			local dx, dz = tour[1] - CrimeData.boardSpot.x, tour[3] - CrimeData.boardSpot.z
			expect(dx * dx + dz * dz <= CrimeData.boardRadius ^ 2).to.equal(true)
		end)
	end)
end
