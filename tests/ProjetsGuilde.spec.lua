--!nocheck
-- Projets de guilde : les vrais ProjetsGuildeService et GuildeJoueursService sous Lune, deux serveurs sur un même
-- magasin. Les faits passent par le vrai GameEventMap.
return function()
	if game ~= nil then
		return
	end
	local Faux = (require :: any)("./support/FauxServeur")
	local ServerConfig = require("../src/shared/data/ServerConfig")
	local Data = require("../src/shared/data/ProjetsGuildeData")
	local Logic = require("../src/shared/logic/ProjetsGuilde")
	local GameEventMap = require("../src/shared/logic/GameEventMap")
	local Validators = require("../src/shared/logic/Validators")
	local definitions = require("../src/shared/data/remotes/ProjetsGuilde")(Validators)
	local Textes = require("../src/shared/data/textes/ProjetsGuilde")

	local WEEK = 7 * 86400
	-- Un lundi à midi dont le but est la récolte et le boss celui du phare.
	local MONDAY = (math.floor(1800000000 / (6 * WEEK)) * 6) * WEEK - 3 * 86400 + 12 * 3600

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

	-- Le DataStore commun. `between` : un autre serveur écrit entre la lecture et l'écriture, UpdateAsync rappelle
	-- alors la fonction sur la valeur fraîche. `fail` : "before" (rien écrit) ou "after" (écrit, réponse perdue).
	local function shop()
		local s = { docs = {}, between = nil, fail = nil, down = false }
		function s.get(key)
			if s.down then
				return false, "panne"
			end
			return true, copy(s.docs[key])
		end
		function s.update(key, transform)
			local mode = s.fail
			if mode == "before" or s.down then
				return false, "panne"
			end
			local value = transform(copy(s.docs[key]))
			local between = s.between
			if between and string.sub(key, 1, 2) == "g/" then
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
		return s
	end

	local function serveur(store, prefix, clock)
		local s = {}
		local rien = { pushInitial = function() end }
		local m = Faux.monde({
			doubles = {
				ClassService = rien,
				SuccesEnvois = { envoyer = function() end },
				TradeGel = {
					frozenEcus = function()
						return 0
					end,
					frozenQuantity = function()
						return 0
					end,
				},
			},
		})
		local function now()
			return clock.now
		end
		local ids = 0
		s.guilds = m.service("GuildeJoueursService")
		s.guilds.start({
			store = store,
			now = now,
			filter = function(text)
				return text
			end,
			newId = function()
				ids += 1
				return prefix .. ids
			end,
		})
		s.projets = m.service("ProjetsGuildeService")
		s.projets.start({ store = store, now = now })
		s.m = m

		function s.join(id)
			local profile = Faux.profil(1)
			profile.ecus = 5000
			return m.joueur(id, profile, 0, 0, 0)
		end
		function s.call(player, name, ...)
			return m.appelle(player, name, ...)
		end
		function s.fact(player, event, payload)
			for _, signal in GameEventMap.plan(event, payload).quests do
				s.projets.receive(player, signal.name, signal.payload)
			end
		end
		function s.gather(player, amount)
			s.fact(
				player,
				"resourceGathered",
				{ target = "bois_cendre", amount = amount, kind = "arbre" }
			)
		end
		return s
	end

	local function essai(run)
		local features = ServerConfig.features :: any
		local before = { features.projetsGuilde, features.guildeJoueurs }
		features.projetsGuilde, features.guildeJoueurs = true, true
		local ok, err = pcall(function()
			local store, clock = shop(), { now = MONDAY }
			run(store, serveur(store, "a", clock), serveur(store, "b", clock), clock)
		end)
		features.projetsGuilde, features.guildeJoueurs = before[1], before[2]
		assert(ok, tostring(err))
	end

	-- Une guilde : le chef sur le serveur a, un membre sur le serveur b.
	local function pair(store, a, b)
		local chief, other = a.join(1), b.join(2)
		expect(a.call(chief, "GuildeJoueursFonder", "Les Lanternes").ok).to.equal(true)
		local id = store.docs["p/1"].g
		local doc = store.docs["g/" .. id]
		doc.members["2"] = { rank = "membre", joinedAt = MONDAY }
		store.docs["p/2"] = { g = id }
		b.guilds.replayAll()
		expect(b.guilds.guildIdOf(2)).to.equal(id)
		return id, chief, other
	end

	local function ecus(store, id)
		return store.docs["g/" .. id].bank.ecus or 0
	end

	describe("ProjetsGuilde", function()
		it("la semaine commence le lundi et le but tourne", function()
			local week = Logic.week(MONDAY)
			expect(Logic.week(MONDAY - 13 * 3600)).to.equal(week - 1)
			expect(Logic.week(MONDAY + WEEK)).to.equal(week + 1)
			expect(Logic.goal(week).id).to.equal("recolte")
			expect(Logic.boss(week).dungeon).to.equal("galeries_du_phare")
			expect(Logic.goal(week + 1).id).to.equal("chasse")
		end)

		it("deux serveurs additionnent et la récompense tombe une seule fois", function()
			essai(function(store, a, b)
				local id, chief, other = pair(store, a, b)
				local target = Data.goals[1].target
				a.gather(chief, 100)
				expect(store.docs["g/" .. id].projet).to.equal(nil)
				a.projets.flushAll()
				b.gather(other, 100)
				b.projets.flushAll()
				expect(store.docs["g/" .. id].projet.n).to.equal(200)
				-- Les deux serveurs franchissent le but en même temps.
				a.gather(chief, target - 200)
				b.gather(other, 100)
				store.between = function()
					b.projets.flush(id)
				end
				a.projets.flush(id)
				a.projets.flushAll()
				b.projets.flushAll()
				expect(store.docs["g/" .. id].projet.n).to.equal(target)
				expect(ecus(store, id)).to.equal(Data.goals[1].reward)
				a.gather(chief, 100)
				a.projets.flushAll()
				expect(ecus(store, id)).to.equal(Data.goals[1].reward)
			end)
		end)

		it(
			"une nouvelle semaine repart de zéro, une avancée restée de la semaine passée ne compte pas",
			function()
				essai(function(store, a, b, clock)
					local id, chief = pair(store, a, b)
					a.gather(chief, 50)
					a.projets.flushAll()
					a.gather(chief, 40)
					clock.now += WEEK
					a.projets.flushAll()
					expect(store.docs["g/" .. id].projet.n).to.equal(50)
					local vue = a.call(chief, "ProjetsGuildeEtat").vue
					expect(vue.goal).to.equal("chasse")
					expect(vue.n).to.equal(0)
					a.gather(chief, 5)
					a.fact(chief, "monsterKilled", { species = "rongeur" })
					a.projets.flushAll()
					expect(store.docs["g/" .. id].projet.n).to.equal(1)
				end)
			end
		)

		it(
			"le boss de la semaine paie une fois par guilde, les autres essais sont libres",
			function()
				essai(function(store, a, b, clock)
					local id, chief, other = pair(store, a, b)
					a.fact(chief, "dungeonCleared", { target = "souterrains_de_la_sylve" })
					expect(store.docs["g/" .. id].porte).to.equal(nil)
					store.between = function()
						b.fact(other, "dungeonCleared", { target = "galeries_du_phare" })
					end
					a.fact(chief, "dungeonCleared", { target = "galeries_du_phare" })
					expect(ecus(store, id)).to.equal(Data.bossReward)
					b.fact(other, "dungeonCleared", { target = "galeries_du_phare" })
					expect(ecus(store, id)).to.equal(Data.bossReward)
					expect(a.call(chief, "ProjetsGuildeEtat").vue.won).to.equal(true)
					clock.now += WEEK
					a.fact(chief, "dungeonCleared", { target = "souterrains_de_la_sylve" })
					expect(ecus(store, id)).to.equal(2 * Data.bossReward)
				end)
			end
		)

		it("une guilde dissoute, un membre parti : rien n'est écrit et rien ne casse", function()
			essai(function(store, a, b)
				local id, chief, other = pair(store, a, b)
				b.gather(other, 10)
				store.docs["g/" .. id].members["2"] = nil
				b.projets.flushAll()
				expect(store.docs["g/" .. id].projet).to.equal(nil)
				expect(b.call(other, "ProjetsGuildeEtat").reason).to.equal("sans_guilde")
				a.gather(chief, 10)
				expect(a.call(chief, "GuildeJoueursPartir").ok).to.equal(true)
				a.projets.flushAll()
				expect(store.docs["g/" .. id].dead).to.equal(true)
				expect(store.docs["g/" .. id].projet).to.equal(nil)
				expect(a.call(chief, "ProjetsGuildeEtat").reason).to.equal("sans_guilde")
			end)
		end)

		it(
			"une panne garde l'avancée ; une réponse perdue ne double pas la récompense",
			function()
				essai(function(store, a, b)
					local id, chief = pair(store, a, b)
					a.gather(chief, 20)
					store.fail = "before"
					a.projets.flushAll()
					a.gather(chief, 5)
					store.fail = nil
					a.projets.flushAll()
					expect(store.docs["g/" .. id].projet.n).to.equal(25)
					store.fail = "after"
					a.gather(chief, Data.goals[1].target)
					store.fail = nil
					a.projets.flushAll()
					expect(ecus(store, id)).to.equal(Data.goals[1].reward)
				end)
			end
		)

		it("coffre plein : la somme reste due puis arrive, une fois", function()
			essai(function(store, a, b)
				local id, chief = pair(store, a, b)
				local bank = {}
				for i = 1, 120 do
					bank["item:material:m" .. i] = 1
				end
				store.docs["g/" .. id].bank = bank
				a.fact(chief, "dungeonCleared", { target = "galeries_du_phare" })
				expect(store.docs["g/" .. id].porte.won).to.equal(true)
				expect(store.docs["g/" .. id].porte.paid).to.equal(false)
				store.docs["g/" .. id].bank = {}
				expect(a.call(chief, "ProjetsGuildeEtat").vue.bossPaid).to.equal(true)
				a.call(chief, "ProjetsGuildeEtat")
				expect(ecus(store, id)).to.equal(Data.bossReward)
			end)
		end)

		it("drapeau éteint : rien n'est branché ni compté", function()
			local store, clock = shop(), { now = MONDAY }
			local features = ServerConfig.features :: any
			local before = features.guildeJoueurs
			features.guildeJoueurs = true
			local a = serveur(store, "a", clock)
			local chief = a.join(1)
			expect(a.call(chief, "GuildeJoueursFonder", "Les Lanternes").ok).to.equal(true)
			a.gather(chief, 400)
			a.projets.flushAll()
			features.guildeJoueurs = before
			expect(store.docs["g/a1"].projet).to.equal(nil)
			expect(pcall(a.call, chief, "ProjetsGuildeEtat")).to.equal(false)
		end)

		it("textes dans les deux langues et remote en lecture seule", function()
			for key in Textes.fr do
				expect(Textes.en[key]).to.be.ok()
			end
			for key in Textes.en do
				expect(Textes.fr[key]).to.be.ok()
			end
			expect(#definitions).to.equal(1)
			expect(#definitions[1].args).to.equal(0)
		end)
	end)
end
