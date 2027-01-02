--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local RiftData = Loader.load("data", "RiftData")
local Rift = Loader.load("logic", "Rift")
local Seeded = Loader.load("logic", "Seeded")
local DataHealth = Loader.load("logic", "DataHealth")

return function()
	describe("Rift", function()
		it("s'ouvre trois fois par semaine, sans chevauchement, jamais au Val d'Aube", function()
			local last = 0
			for week = 2900, 3000 do
				local openings = Rift.ofWeek(week)
				expect(#openings).to.equal(3)
				for _, opening in openings do
					assert(
						opening.start > last + RiftData.DURATION,
						"donnée attendue absente ou fausse"
					)
					assert(
						opening.start >= week * RiftData.WEEK,
						"donnée attendue absente ou fausse"
					)
					assert(
						opening.start + RiftData.DURATION <= (week + 1) * RiftData.WEEK,
						"donnée attendue absente ou fausse"
					)
					assert(opening.region ~= "val_d_aube", "donnée attendue absente ou fausse")
					last = opening.start
				end
			end
		end)

		it("annonce puis ouvre, et rend la prochaine ouverture", function()
			local first = Rift.ofWeek(3000)[1]
			expect(Rift.phase(first, first.start - 4000)).to.equal("calme")
			expect(Rift.phase(first, first.start - 60)).to.equal("signes")
			expect(Rift.phase(first, first.start)).to.equal("ouverte")
			expect(Rift.current(first.start + 10).id).to.equal(first.id)
			expect(Rift.current(first.start + RiftData.DURATION).id).to.equal(
				Rift.ofWeek(3000)[2].id
			)
		end)

		it("ne donne chaque éclat qu'une fois, avec une limite par joueur", function()
			local opening = Rift.ofWeek(3000)[1]
			local field = Rift.newField(opening.id)
			local now = opening.start + 5
			expect((Rift.claim(field, opening, 1, "a", now - 100))).to.equal(false)
			expect((Rift.claim(field, opening, 1, "a", now))).to.equal(true)
			local _, taken = Rift.claim(field, opening, 1, "b", now)
			expect(taken).to.equal("taken")
			for _, bad in { 0, 25, 1.5, 0 / 0 } do
				expect((Rift.claim(field, opening, bad, "b", now))).to.equal(false)
			end
			local random = Seeded.new("eclats")
			local got = 0
			for _ = 1, 2000 do
				local who = tostring(math.floor(random() * 8))
				if Rift.claim(field, opening, 1 + math.floor(random() * 24), who, now) then
					got += 1
				end
			end
			expect(got).to.equal(RiftData.SHARDS - 1)
			for _, count in field.count do
				assert(count <= RiftData.PER_PLAYER, "donnée attendue absente ou fausse")
			end
		end)

		it("compte la limite dans le profil, d'un serveur à l'autre", function()
			local opening, suivante = Rift.ofWeek(3000)[1], Rift.ofWeek(3000)[2]
			local profile: any = {}
			local bag = 0
			local function take(field, o, shard, grant)
				return Rift.harvest(field, o, shard, "a", o.start + 5, function()
					return true
				end, grant or function()
					bag += 1
					return true
				end, profile)
			end
			local premier = Rift.newField(opening.id)
			for shard = 1, 3 do
				expect((take(premier, opening, shard))).to.equal(true)
			end
			-- Autre serveur : éclats neufs, même compteur.
			local autre = Rift.newField(opening.id)
			expect((take(autre, opening, 1, function()
				return false
			end))).to.equal(false)
			expect(profile.felure.pris).to.equal(3)
			expect((take(autre, opening, 1))).to.equal(true)
			local ok, reason = take(Rift.newField(opening.id), opening, 2)
			expect(ok).to.equal(false)
			expect(reason).to.equal("enough")
			expect(bag).to.equal(RiftData.PER_PLAYER)
			expect(profile.felure.pris).to.equal(RiftData.PER_PLAYER)
			-- Ouverture suivante : le compteur repart.
			expect((take(Rift.newField(suivante.id), suivante, 1))).to.equal(true)
			expect(profile.felure.id).to.equal(suivante.id)
			expect(profile.felure.pris).to.equal(1)
		end)

		it("répare un compteur abîmé sans rien refuser ni rouvrir", function()
			expect(Rift.shardsTaken({ felure = "x" }, "a")).to.equal(0)
			expect(Rift.shardsTaken({ felure = { id = "a", pris = -1 } }, "a")).to.equal(
				RiftData.PER_PLAYER
			)
			local repaired = DataHealth.repair({ felure = { id = "a", pris = "beaucoup" } })
			expect(repaired.felure.pris).to.equal(RiftData.PER_PLAYER)
			expect(DataHealth.repair({ felure = 12 }).felure).to.equal(nil)
		end)

		it("garde l'éclat chaud dix minutes", function()
			expect(Rift.isHot(100, 699)).to.equal(true)
			expect(Rift.isHot(100, 700)).to.equal(false)
		end)
	end)
end
