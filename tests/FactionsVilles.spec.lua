--!nocheck
-- Factions des villes (« bannières ») : la logique, puis le vrai FactionsVillesService sous Lune, deux serveurs sur
-- un même magasin et un même classement.
return function()
	if game ~= nil then
		return
	end
	local Faux = (require :: any)("./support/FauxServeur")
	local ServerConfig = require("../src/shared/data/ServerConfig")
	local Data = require("../src/shared/data/FactionsVillesData")
	local Logic = require("../src/shared/logic/FactionsVilles")
	local RegionMap = require("../src/shared/data/RegionMap")
	local ServicesVilleData = require("../src/shared/data/ServicesVilleData")
	local Validators = require("../src/shared/logic/Validators")
	local definitions = require("../src/shared/data/remotes/FactionsVilles")(Validators)
	local Textes = require("../src/shared/data/textes/FactionsVilles")

	local NOON = 20000 * 86400 + 12 * 3600

	local function copy(value)
		if type(value) ~= "table" then
			return value
		end
		local result = {}
		for k, v in value do
			result[k] = copy(v)
		end
		return result
	end

	-- `fail` : "before" (rien écrit) ou "after" (écrit, réponse perdue), pour les seules clés « f/ ».
	-- `between` : un autre serveur écrit entre la lecture et l'écriture, UpdateAsync recommence sur le neuf.
	local function shop()
		local s = { docs = {}, merits = {}, fail = nil, between = nil }
		function s.get(key)
			return true, copy(s.docs[key])
		end
		function s.update(key, transform)
			local mode = if string.sub(key, 1, 2) == "f/" then s.fail else nil
			if mode == "before" then
				return false, "panne"
			end
			local value = transform(copy(s.docs[key]))
			local between = s.between
			if between then
				s.between = nil
				between()
				value = transform(copy(s.docs[key]))
			end
			if value ~= nil then
				s.docs[key] = copy(value)
			end
			if mode == "after" then
				return false, "réponse perdue"
			end
			return true, copy(value)
		end
		s.board = {
			set = function(city, userId, merit)
				s.merits[city] = s.merits[city] or {}
				s.merits[city][userId] = merit
				return true
			end,
			remove = function(city, userId)
				if s.merits[city] then
					s.merits[city][userId] = nil
				end
				return true
			end,
			top = function(city, count)
				local list = {}
				for userId, merit in s.merits[city] or {} do
					table.insert(list, { userId = userId, merit = merit })
				end
				table.sort(list, function(a, b)
					return a.merit > b.merit
				end)
				while #list > count do
					table.remove(list)
				end
				return true, list
			end,
		}
		return s
	end

	local function serveur(store, clock)
		local s = { paid = 0, built = {} }
		local m = Faux.monde({
			doubles = {
				FactionsVillesPiece = {
					door = function() end,
					build = function(city, _, level)
						table.insert(s.built, { city = city, level = level })
						return { Destroy = function() end }
					end,
				},
				PvpService = {
					inCombat = function()
						return false
					end,
				},
				AntiCheatService = { grantGrace = function() end },
			},
		})
		s.m = m
		s.service = m.service("FactionsVillesService")
		s.service.start({
			store = store,
			board = store.board,
			now = function()
				return clock.now
			end,
			nameOf = function(userId)
				return "J" .. userId
			end,
			grant = function(_, ecus)
				s.paid += ecus
			end,
		})
		function s.join(id)
			local profile = Faux.profil(1)
			profile.ecus = 500000
			profile.materials = { bois_cendre = 100 }
			return m.joueur(id, profile, 0, 0, 0)
		end
		function s.profile(player)
			return m.profils[player]
		end
		function s.at(player, city)
			local door = ServicesVilleData.villes[city].coffre
			local offset = Data.doorOffset
			player.Character.HumanoidRootPart.Position =
				Faux.Vector3.new(door[1] + offset.x, door[2] + 3, door[3] + offset.z)
		end
		function s.call(player, name, ...)
			return m.appelle(player, name, ...)
		end
		return s
	end

	local function essai(run)
		local features = ServerConfig.features :: any
		local before = features.factionsVilles
		features.factionsVilles = true
		local ok, err = pcall(function()
			local store, clock = shop(), { now = NOON }
			run(store, serveur(store, clock), serveur(store, clock), clock)
		end)
		features.factionsVilles = before
		assert(ok, tostring(err))
	end

	local function member(s, id, city)
		local player = s.join(id)
		s.at(player, city)
		expect(s.call(player, "BanniereRejoindre", city).ok).to.equal(true)
		return player
	end

	describe("FactionsVilles", function()
		it("capitale, grand village et villes ont une bannière, avec textes et porte", function()
			local wanted = 0
			for _, town in RegionMap.towns do
				if
					town.kind == "capitale"
					or town.kind == "grand_village"
					or town.kind == "ville"
				then
					wanted += 1
					expect(Data.byId[town.id]).to.be.ok()
					expect(ServicesVilleData.villes[town.id]).to.be.ok()
				end
			end
			expect(#Data.order).to.equal(wanted)
			for key in Textes.fr do
				expect(Textes.en[key]).to.be.ok()
			end
			expect(#definitions).to.equal(7)
		end)

		it("les niveaux demandent richesse ET puissance", function()
			local two = Data.levels[2]
			expect(Logic.level(nil)).to.equal(1)
			expect(Logic.level({ ecus = 999999, power = 0 })).to.equal(1)
			expect(Logic.level({ ecus = 0, power = 999999 })).to.equal(1)
			expect(Logic.level({ ecus = two.wealth, power = two.power })).to.equal(2)
			local count = two.wealth / Data.materialValue
			expect(Logic.level({ materials = { bois = count }, power = two.power })).to.equal(2)
			expect(Logic.level({ ecus = 999999, power = 999999 })).to.equal(5)
		end)

		it("les rangs suivent le mérite, le conseil a cinq places", function()
			expect(Logic.rank(0, nil)).to.equal(1)
			expect(Logic.rank(100, nil)).to.equal(2)
			expect(Logic.rank(600, 1)).to.equal(3)
			expect(Logic.rank(99999, nil)).to.equal(4)
			expect(Logic.rank(99999, 6)).to.equal(4)
			expect(Logic.rank(2500, 5)).to.equal(5)
		end)

		it("rejoindre et donner : seulement à la porte, une seule bannière", function()
			essai(function(store, a)
				local player = a.join(1)
				expect(a.call(player, "BanniereRejoindre", "aureval").reason).to.equal("loin")
				a.at(player, "aureval")
				expect(a.call(player, "BanniereRejoindre", "aureval").ok).to.equal(true)
				a.at(player, "selvent")
				expect(a.call(player, "BanniereRejoindre", "selvent").reason).to.equal(
					"quitte_dabord"
				)
				expect(a.call(player, "BanniereDonner", "ecus", 100).reason).to.equal("loin")
				expect(a.profile(player).ecus).to.equal(500000)
				expect(store.docs["f/aureval"]).to.equal(nil)
			end)
		end)

		it("un don compte une seule fois, même réponse perdue et sur deux serveurs", function()
			essai(function(store, a, b)
				local player = member(a, 1, "aureval")
				store.fail = "after"
				expect(a.call(player, "BanniereDonner", "ecus", 1000).reason).to.equal("en_attente")
				expect(a.profile(player).ecus).to.equal(499000)
				expect(store.docs["f/aureval"].ecus).to.equal(1000)
				expect(a.profile(player).factionOutbox.op).to.be.ok()
				store.fail = nil
				a.service.welcome(player)
				expect(store.docs["f/aureval"].ecus).to.equal(1000)
				expect(a.profile(player).factionOutbox.op).to.equal(nil)
				expect(a.profile(player).ecus).to.equal(499000)

				-- Panne avant l'écriture : le don attend, puis part une fois.
				store.fail = "before"
				expect(a.call(player, "BanniereDonner", "material:bois_cendre", 10).reason).to.equal(
					"en_attente"
				)
				expect(a.profile(player).materials.bois_cendre).to.equal(90)
				store.fail = nil
				a.service.welcome(player)
				expect(store.docs["f/aureval"].materials.bois_cendre).to.equal(10)
				expect(a.profile(player).materials.bois_cendre).to.equal(90)

				-- Un autre serveur donne entre la lecture et l'écriture : les deux comptent.
				local other = member(b, 2, "aureval")
				store.between = function()
					b.call(other, "BanniereDonner", "ecus", 500)
				end
				expect(a.call(player, "BanniereDonner", "ecus", 100).ok).to.equal(true)
				expect(store.docs["f/aureval"].ecus).to.equal(1600)
				expect(store.merits.aureval[2]).to.equal(50)
			end)
		end)

		it("un don impossible ne prend rien", function()
			essai(function(_, a)
				local player = member(a, 1, "aureval")
				expect(a.call(player, "BanniereDonner", "material:bois_cendre", 101).reason).to.equal(
					"objet"
				)
				expect(a.call(player, "BanniereDonner", "item:abc", 1).reason).to.equal("objet")
				expect(a.profile(player).materials.bois_cendre).to.equal(100)
				expect(a.profile(player).ecus).to.equal(500000)
			end)
		end)

		it("la puissance est plafonnée par joueur et par jour, sur deux serveurs", function()
			essai(function(store, a, b, clock)
				local first = member(a, 1, "aureval")
				local same = b.join(1)
				b.service.welcome(same)
				for _ = 1, 5 do
					a.service.receive(first, "bossKilled", {})
				end
				b.service.receive(same, "resourceGathered", { amount = 5000 })
				expect(store.docs["f/aureval"]).to.equal(nil)
				a.service.flushAll()
				b.service.flushAll()
				a.service.flushAll()
				expect(store.docs["f/aureval"].power).to.equal(Data.powerPerDay)
				expect(store.merits.aureval[1]).to.equal(Data.powerPerDay)
				clock.now += 86400
				a.service.receive(first, "monsterKilled", {})
				a.service.receive(first, "shopPurchase", {})
				a.service.flushAll()
				expect(store.docs["f/aureval"].power).to.equal(Data.powerPerDay + 2)
			end)
		end)

		it(
			"changer de faction : mérite perdu, attente de sept jours, points passés ignorés",
			function()
				essai(function(store, a, _, clock)
					local player = member(a, 1, "aureval")
					a.service.receive(player, "bossKilled", {})
					a.service.flushAll()
					a.service.receive(player, "bossKilled", {})
					expect(a.call(player, "BanniereQuitter").ok).to.equal(true)
					expect(store.merits.aureval[1]).to.equal(nil)
					a.service.receive(player, "bossKilled", {})
					a.service.flushAll()
					expect(store.docs["f/aureval"].power).to.equal(30)
					a.at(player, "selvent")
					expect(a.call(player, "BanniereRejoindre", "selvent").reason).to.equal(
						"attente"
					)
					clock.now += Data.leaveDays * 86400
					expect(a.call(player, "BanniereRejoindre", "selvent").ok).to.equal(true)
					expect(a.call(player, "BanniereEtat").vue.own.merit).to.equal(0)
				end)
			end
		)

		it(
			"la vue donne mon rang et le haut du classement ; la solde tombe une fois par jour",
			function()
				essai(function(store, a, b, clock)
					local player = member(a, 1, "aureval")
					store.merits.aureval = { [2] = 900, [3] = 50 }
					a.service.receive(player, "bossKilled", {})
					a.service.flushAll()
					-- Le classement est gardé une minute.
					clock.now += Data.cacheSeconds
					local vue = a.call(player, "BanniereEtat").vue
					expect(vue.own.place).to.equal(3)
					expect(vue.own.merit).to.equal(30)
					expect(vue.own.top[1].name).to.equal("J2")
					expect(vue.own.top[1].rank).to.equal(3)
					expect(#vue.cities).to.equal(#Data.order)

					expect(a.call(player, "BanniereSolde").ok).to.equal(true)
					expect(a.paid).to.equal(Data.levels[1].stipend)
					local same = b.join(1)
					b.at(same, "aureval")
					expect(b.call(same, "BanniereSolde").reason).to.equal("deja_pris")
					expect(b.paid).to.equal(0)
					clock.now += 86400
					expect(a.call(player, "BanniereSolde").ok).to.equal(true)
				end)
			end
		)

		it("l'étage : membres seulement, à son niveau, et retour à la porte", function()
			essai(function(store, a)
				local stranger = a.join(2)
				a.at(stranger, "aureval")
				expect(a.call(stranger, "BanniereEntrer").reason).to.equal("pas_membre")
				local player = member(a, 1, "aureval")
				store.docs["f/aureval"] =
					{ ecus = Data.levels[3].wealth, power = Data.levels[3].power }
				local door = player.Character.HumanoidRootPart.Position
				expect(a.call(player, "BanniereEntrer").ok).to.equal(true)
				expect(a.built[1].level).to.equal(3)
				local inside = player.Character.HumanoidRootPart.Position
				expect(inside.X >= Data.base.x and inside.Z >= Data.base.z).to.equal(true)
				expect(a.call(player, "BanniereSortir").ok).to.equal(true)
				expect((player.Character.HumanoidRootPart.Position - door).Magnitude < 1).to.equal(
					true
				)
			end)
		end)

		it("drapeau éteint : le service ne fait rien", function()
			local store = shop()
			local s = serveur(store, { now = NOON })
			local player = s.join(1)
			s.service.receive(player, "bossKilled", {})
			s.service.flushAll()
			expect(next(store.docs)).to.equal(nil)
		end)
	end)
end
