--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local WorldState = Loader.load("logic", "WorldState")
local Seeded = Loader.load("logic", "Seeded")

-- Faux stockage partagé, qui sait tomber en panne et perdre ses réponses.
local function fakeStore(random)
	local store = { data = {}, down = false, failRate = 0, lostRate = 0, reads = 0, writes = 0 }
	store.get = function(key)
		store.reads += 1
		if store.down or random() < store.failRate then
			return false, "panne"
		end
		return true, store.data[key]
	end
	store.update = function(key, transform)
		store.writes += 1
		if store.down or random() < store.failRate then
			return false, "panne"
		end
		transform(store.data[key]) -- un premier essai jeté, comme UpdateAsync en conflit
		store.data[key] = transform(store.data[key])
		if random() < store.lostRate then
			return false, "réponse perdue"
		end
		return true, store.data[key]
	end
	return store
end

local function sum(store, name, shards, key)
	local total = 0
	for i = 0, shards - 1 do
		local doc = store.data[`{name}_{i}`]
		total += if doc then doc.counters[key] or 0 else 0
	end
	return total
end

local function config(store)
	return {
		chantiers = {
			store = store,
			shards = 4,
			flushSeconds = 60,
			refreshSeconds = 120,
			retentionSeconds = 86400,
		},
		verdicts = {
			store = store,
			shards = 1,
			flushSeconds = 30,
			refreshSeconds = 120,
			retentionSeconds = 86400,
		},
	}
end

return function()
	describe("WorldState", function()
		it("applique un lot une seule fois sans toucher à l'ancien document", function()
			local batch =
				{ server = "a", seq = 1, created = 0, add = { pierre = 5 }, once = { v = "oui" } }
			local first = WorldState.apply(nil, batch, 10, 100)
			local again = WorldState.apply(first, batch, 11, 100)
			expect(again.counters.pierre).to.equal(5)
			expect(again.rev).to.equal(1)
			local second = WorldState.apply(
				first,
				{ server = "b", seq = 1, created = 0, add = { pierre = 2 }, once = { v = "non" } },
				500,
				100
			)
			expect(second.counters.pierre).to.equal(7)
			expect(second.once.v).to.equal("oui")
			expect(first.counters.pierre).to.equal(5)
			expect(second.seen.a).to.equal(nil)
		end)

		it("refuse les ajouts abîmés", function()
			local random = Seeded.new("x")
			local node = WorldState.newNode({
				serverId = "s",
				now = function()
					return 0
				end,
				domains = config(fakeStore(random)),
			})
			for _, bad in { 0, -1, 1.5, 0 / 0, math.huge, "3" } do
				expect(node.add("chantiers", "pierre", bad)).to.equal(false)
			end
			expect(node.add("inconnu", "pierre", 1)).to.equal(false)
			expect(node.add("chantiers", "", 1)).to.equal(false)
			expect(node.total("chantiers", "pierre")).to.equal(0)
		end)

		it("garde ses ajouts pendant une panne et les envoie après", function()
			local clock = 0
			local store = fakeStore(Seeded.new("panne"))
			local node = WorldState.newNode({
				serverId = "s",
				now = function()
					return clock
				end,
				domains = config(store),
			})
			store.down = true
			node.add("chantiers", "pierre", 40)
			expect(node.flush("chantiers")).to.equal(false)
			node.add("chantiers", "pierre", 2)
			expect(node.total("chantiers", "pierre")).to.equal(42)
			store.down = false
			expect(node.flushAll()).to.equal(true)
			expect(sum(store, "chantiers", 4, "pierre")).to.equal(42)
			node.refresh("chantiers")
			expect(node.total("chantiers", "pierre")).to.equal(42)
		end)

		it("ne compte pas deux fois quand la réponse se perd", function()
			local store = fakeStore(Seeded.new("perdu"))
			local node = WorldState.newNode({
				serverId = "s",
				now = function()
					return 0
				end,
				domains = config(store),
			})
			store.lostRate = 1
			node.add("chantiers", "bois", 10)
			node.flush("chantiers")
			node.refresh("chantiers")
			expect(node.total("chantiers", "bois")).to.equal(10)
			store.lostRate = 0
			node.flush("chantiers")
			expect(sum(store, "chantiers", 4, "bois")).to.equal(10)
		end)

		it("abandonne un lot trop vieux plutôt que de risquer un doublon", function()
			local clock = 0
			local store = fakeStore(Seeded.new("vieux"))
			local node = WorldState.newNode({
				serverId = "s",
				now = function()
					return clock
				end,
				domains = config(store),
			})
			store.down = true
			node.add("chantiers", "bois", 10)
			node.flush("chantiers")
			clock = 80000
			store.down = false
			node.flush("chantiers")
			expect(node.dropped()).to.equal(1)
		end)

		it(
			"simulation : 50 serveurs, pannes et messages perdus ou répétés, total exact",
			function()
				local random = Seeded.new("cinquante")
				local clock = 1000
				local store = fakeStore(random)
				store.failRate, store.lostRate = 0.2, 0.15
				local listeners, published = {}, 0
				local messaging = {
					publish = function(_, text)
						published += 1
						for _, listener in listeners do
							local roll = random()
							if roll > 0.2 then
								listener(text)
							end
							if roll > 0.8 then
								listener(text)
							end
						end
						return true
					end,
					subscribe = function(_, callback)
						table.insert(listeners, callback)
					end,
				}
				local nodes, verdicts = {}, {}
				for i = 1, 50 do
					nodes[i] = WorldState.newNode({
						serverId = `serveur-{i}`,
						now = function()
							return clock
						end,
						domains = config(store),
						messaging = messaging,
					})
				end
				local truth = 0
				local ticks = 1800
				for t = 1, ticks do
					clock += 5
					store.down = t % 400 > 320 -- grosses pannes régulières
					for i, node in nodes do
						if random() < 0.05 then
							local amount = 1 + math.floor(random() * 20)
							assert(node.add("chantiers", "pierre", amount))
							truth += amount
						end
						node.tick()
						assert(node.total("chantiers", "pierre") <= truth, "double compte")
						if t == 900 then
							node.setOnce("verdicts", "attaque", `serveur-{i}`)
						end
					end
				end
				store.down, store.failRate, store.lostRate = false, 0, 0
				clock += 600
				for _, node in nodes do
					assert(node.flushAll())
					expect(node.dropped()).to.equal(0)
				end
				expect(sum(store, "chantiers", 4, "pierre")).to.equal(truth)
				for _, node in nodes do
					node.refresh("chantiers")
					node.refresh("verdicts")
					expect(node.total("chantiers", "pierre")).to.equal(truth)
					verdicts[node.once("verdicts", "attaque")] = true
				end
				local winners = 0
				for _ in verdicts do
					winners += 1
				end
				expect(winners).to.equal(1)
				-- Appels : moins de 8 lectures et 3 écritures par serveur et par minute, messages compris.
				local minutes = ticks * 5 / 60
				assert(store.reads / 50 / minutes < 8, `lectures {store.reads / 50 / minutes}`)
				assert(store.writes / 50 / minutes < 3, `écritures {store.writes / 50 / minutes}`)
				assert(published / 50 / minutes <= 1, "donnée attendue absente ou fausse")
			end
		)

		it("reste sous les limites de Roblox même serveur presque vide", function()
			-- DataStore : 60 + 40 × joueurs par serveur et par minute ; une mise à jour compte en lecture et écriture.
			local reads, writes = 0, 0
			for name, domain in WorldState.DOMAINS do
				if name ~= "evenements" then
					local every = if domain.refreshSeconds
						then WorldState.MIN_REFRESH_SECONDS
						else math.huge
					local perMinute = 60 / domain.flushSeconds
					writes += perMinute
					reads += perMinute + domain.shards * 60 / every
				end
			end
			expect(reads < 30).to.equal(true)
			expect(writes < 10).to.equal(true)
			-- MemoryStore : 1000 + 120 × joueurs unités par minute pour tout le jeu ; 2 par mise à jour.
			local events = WorldState.DOMAINS.evenements
			local units = events.shards * 60 / WorldState.MIN_REFRESH_SECONDS
				+ 2 * 60 / events.flushSeconds
			expect(units <= 1000 + 120).to.equal(true)
			expect(units <= 20).to.equal(true)
		end)
	end)
end
