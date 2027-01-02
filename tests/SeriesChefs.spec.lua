--!nocheck
-- Séries numérotées des chefs-d'œuvre : numéro unique entre serveurs, panne sans perte ni double coût.
return function()
	if game ~= nil then
		return
	end
	local Faux = (require :: any)("./support/FauxServeur")
	local ServerConfig = require("../src/shared/data/ServerConfig")
	local Data = require("../src/shared/data/ChefOeuvreData")
	local Series = require("../src/shared/logic/Series")
	local Records = require("../src/shared/logic/Records")
	local DataSchema = require("../src/shared/logic/DataSchema")
	local PlayerDefaults = require("../src/shared/data/PlayerDefaults")

	-- Un magasin comme UpdateAsync : la transformation peut être rejouée si un autre a écrit entre-temps.
	local function magasin()
		local shared = { docs = {}, versions = {}, before = nil, down = false, lost = false }
		function shared.update(key, transform)
			if shared.down then
				return false, "panne"
			end
			while true do
				local version = shared.versions[key] or 0
				local doc = transform(shared.docs[key])
				local race = shared.before
				if race ~= nil then
					shared.before = nil
					race()
				end
				if (shared.versions[key] or 0) == version then
					if doc ~= nil then
						shared.docs[key] = doc
						shared.versions[key] = version + 1
					end
					-- Écrit, mais la réponse se perd.
					if shared.lost then
						return false, "panne"
					end
					return true, shared.docs[key]
				end
			end
		end
		return shared
	end

	local function take(store, piece)
		local given
		local ok = store.update("serie_epees_001", function(old)
			local doc, n = Series.assign(old, piece)
			given = n
			return doc
		end)
		return ok, given
	end

	describe("séries numérotées", function()
		it("deux serveurs en même temps : jamais deux fois le même numéro", function()
			local store = magasin()
			local second
			store.before = function()
				second = select(2, take(store, "b"))
			end
			local _, first = take(store, "a")
			expect(second).to.equal(1)
			expect(first).to.equal(2)
			expect(store.docs.serie_epees_001.n).to.equal(2)
		end)

		it("cent numéros au plus, et la même pièce garde le sien", function()
			local store = magasin()
			local seen = {}
			for i = 1, Series.MAX + 20 do
				local _, n = take(store, "p" .. i)
				if n > 0 then
					expect(seen[n]).to.equal(nil)
					seen[n] = true
				else
					expect(i > Series.MAX).to.equal(true)
				end
			end
			expect(select(2, take(store, "p7"))).to.equal(7)
			expect(store.docs.serie_epees_001.n).to.equal(Series.MAX)
		end)

		it(
			"classement : meilleur score par clé, le premier arrivé reste devant à égalité",
			function()
				local doc = Records.merge(nil, { u = "a", s = 5 }, 2)
				doc = Records.merge(doc, { u = "b", s = 5 }, 2)
				expect(doc.list[1].u).to.equal("a")
				expect(Records.merge(doc, { u = "c", s = 5 }, 2)).to.equal(nil)
				expect(Records.merge(doc, { u = "a", s = 4 }, 2)).to.equal(nil)
				doc = Records.merge(doc, { u = "c", s = 9 }, 2)
				expect(doc.list[1].u).to.equal("c")
				expect(#doc.list).to.equal(2)
			end
		)

		it("le champ `serie` est facultatif et borné", function()
			local schema = DataSchema.new(PlayerDefaults)
			local data = schema.default(1800000000)
			data.items.x = {
				defId = "epees_001",
				itemLevel = 10,
				rarity = "rare",
				power = 10,
				damaged = false,
				chef = 1,
				serie = 100,
			}
			expect(schema.validate(data)).to.equal(true)
			data.items.x.serie = 101
			expect(schema.validate(data)).to.equal(false)
		end)

		it("panne du magasin : payé une fois, numéro donné plus tard, sans double", function()
			local features = ServerConfig.features :: any
			local before = features.chefsOeuvre
			features.chefsOeuvre = true
			local ok, err = pcall(function()
				local m = Faux.monde({
					doubles = {
						ForgeService = { pushInitial = function() end },
						GestureService = { show = function() end },
					},
				})
				local store = magasin()
				m.service("ChefOeuvreService").start({ store = store })
				local profile = Faux.profil(1)
				local player = m.joueur(1, profile, 0, 0, 0)
				profile.ecus = 10000
				local MaterialData = require("../src/shared/data/MaterialData")
				for id, material in MaterialData.byId do
					if material.rarity == "epique" then
						profile.materials = { [id] = 20 }
						break
					end
				end
				profile.items = {
					x = {
						defId = "epees_001",
						itemLevel = 10,
						rarity = "rare",
						power = 10,
						damaged = false,
						smithName = player.DisplayName,
						quality = 95,
					},
				}
				store.lost = true
				expect(m.appelle(player, "ChefOeuvreFaire", "x").ok).to.equal(true)
				expect(profile.items.x.chef).to.equal(1)
				expect(profile.items.x.serie).to.equal(nil)
				expect(profile.ecus).to.equal(10000 - Data.ecus)
				store.lost = false
				store.down = true
				expect(m.appelle(player, "ChefOeuvreFaire", "x").reason).to.equal("deja_fait")
				expect(profile.ecus).to.equal(10000 - Data.ecus)
				store.down = false
				-- La reprise est espacée : on rallume le service comme au serveur suivant.
				local again = Faux.monde({
					doubles = {
						ForgeService = { pushInitial = function() end },
						GestureService = { show = function() end },
					},
				})
				again.service("ChefOeuvreService").start({ store = store })
				local next_ = again.joueur(1, profile, 0, 0, 0)
				local answer = again.appelle(next_, "ChefOeuvreEtat")
				expect(profile.items.x.serie).to.equal(1)
				expect(answer.vue.pieces[1].serie).to.equal(1)
				expect(store.docs.serie_epees_001.n).to.equal(1)
				expect(profile.ecus).to.equal(10000 - Data.ecus)
			end)
			features.chefsOeuvre = before
			assert(ok, tostring(err))
		end)
	end)
end
