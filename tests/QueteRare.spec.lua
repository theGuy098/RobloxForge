--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local QueteRare = Loader.load("logic", "QueteRare")
local QuestFlow = Loader.load("logic", "QuestFlow")
local MainQuest = Loader.load("logic", "MainQuest")
local NpcData = Loader.load("data", "NpcData")
local LocalWorldData = Loader.load("data", "LocalWorldData")
local LocalZones = Loader.load("logic", "LocalZones")
local MaterialData = Loader.load("data", "MaterialData")
local CraftRecipeData = Loader.load("data", "CraftRecipeData")

local function content()
	if game ~= nil then
		local server = game:GetService("ServerScriptService"):WaitForChild("Server")
		return require(server:WaitForChild("histoire").QuetesRares)
	end
	return (require :: any)("../src/server/histoire/QuetesRares")
end
local Quetes = content()

-- Catalogue du monde local, celui de la place : rien d'absent ne doit être demandé.
local function catalog()
	local npcs, places, zones, materials = {}, {}, {}, {}
	for id in NpcData.byId do
		npcs[id] = true
	end
	for _, city in LocalWorldData.cities do
		places[city.id] = true
	end
	for _, zone in LocalZones.zones do
		zones[zone.id] = true
	end
	for _, material in MaterialData.materials do
		materials[material.id] = true
	end
	return { npcs = npcs, places = places, zones = zones, materials = materials }
end

local DAY = 86400
-- Un lundi à 0 h, puis le dimanche soir de la même semaine.
local MONDAY = QueteRare.weekStart(3000)
local SUNDAY = MONDAY + 7 * DAY - 60

local POOLS = {
	lieux = { "anse_aux_mouettes", "port_de_mareval", "brechemoulin" },
	moments = { "matin", "jour", "soir", "nuit" },
	objets = { "fer_brut", "bois_cendre", "herbe_pale" },
}

local function sample(id)
	return {
		id = id,
		level = 3,
		duree = 3600,
		interdit = { type = "talk", target = "traitre" },
		objectifs = {
			{ type = "talk", target = "a", label = "a" },
			{ type = "gather", target = "fer_brut", count = 3, label = "b" },
		},
		reward = { xp = 10, ecus = 10 },
	}
end

local function regular(now)
	local state = QueteRare.blank()
	local today = QueteRare.day(now)
	state.jours = { today - 2, today - 1, today }
	return state
end

return function()
	describe("quêtes rares : contenu", function()
		local known = catalog()

		it(
			"au moins huit quêtes, en français et en anglais, dans le monde de la place",
			function()
				expect(#Quetes.quetes >= 8).to.equal(true)
				local craftable = {}
				for _, recipe in CraftRecipeData.recipes do
					craftable[recipe.output.id] = true
				end
				local seen = {}
				for _, quest in Quetes.quetes do
					expect(seen[quest.id]).to.equal(nil)
					seen[quest.id] = true
					for _, key in { "titre", "appel", "echec", "fin" } do
						expect(#quest[key].fr > 0 and #quest[key].en > 0).to.equal(true)
					end
					local errors = MainQuest.validate({
						firstId = quest.id,
						quests = {
							{
								id = quest.id,
								title = quest.titre.fr,
								level = quest.level,
								giver = next(known.npcs),
								dialogue = { "." },
								objectives = quest.objectifs,
								reward = quest.reward,
							},
						},
					}, known)
					expect(table.concat(errors, " | ")).to.equal("")
					for _, objective in quest.objectifs do
						expect(#objective.en > 0 and utf8.len(objective.en) <= 80).to.equal(true)
						if objective.type == "craft" then
							expect(craftable[objective.target]).to.equal(true)
						elseif objective.type == "gather" then
							expect(table.find(Quetes.pools.objets, objective.target) ~= nil).to.equal(
								true
							)
						end
						local forbidden = quest.interdit
						expect(forbidden ~= nil and forbidden.target == objective.target).to.equal(
							false
						)
					end
					if quest.interdit then
						expect(known.npcs[quest.interdit.target]).to.equal(true)
					end
					if quest.lieu then
						expect(known.places[quest.lieu]).to.equal(true)
					end
					for id in quest.reward.materials do
						expect(known.materials[id]).to.equal(true)
					end
				end
				for _, place in Quetes.pools.lieux do
					expect(known.places[place]).to.equal(true)
				end
			end
		)

		it("chaque quête se termine, et ne paie qu'une fois", function()
			for _, quest in Quetes.quetes do
				local state = regular(MONDAY)
				expect(QueteRare.start(state, quest, MONDAY)).to.equal(true)
				local result, wins = nil, 0
				for _ = 1, 2 do
					for _, objective in quest.objectifs do
						result = QueteRare.advance(state, quest, objective.type, {
							target = objective.target,
							item = objective.item,
							amount = objective.count,
						}, quest.level, MONDAY + 1)
						if result == "reussie" then
							wins += 1
						end
					end
				end
				expect(wins).to.equal(1)
				expect(state.faites[quest.id].issue).to.equal("reussie")
				local reward = QueteRare.reward(quest, quest.level + 10)
				expect(reward.xp).to.equal(quest.reward.xp * 2)
				expect(reward.ecus > 0).to.equal(true)
			end
		end)
	end)

	describe("quêtes rares : temps et budget", function()
		it("la semaine commence le lundi", function()
			-- Le 5 janvier 1970 était un lundi (jour 4).
			expect(QueteRare.week(4 * DAY)).to.equal(QueteRare.week(3 * DAY) + 1)
			expect(QueteRare.week(10 * DAY)).to.equal(QueteRare.week(4 * DAY))
		end)

		it("actif régulier : trois jours différents sur quatorze", function()
			local days = QueteRare.noteDay({}, 100)
			days = QueteRare.noteDay(days, 100)
			days = QueteRare.noteDay(days, 101)
			expect(QueteRare.isRegular(days, 101)).to.equal(false)
			days = QueteRare.noteDay(days, 113)
			expect(QueteRare.isRegular(days, 113)).to.equal(true)
			days = QueteRare.noteDay(days, 120)
			expect(#days).to.equal(2)
		end)

		it("trois pour cinquante, au plus, une seule en dessous", function()
			expect(QueteRare.cap(0)).to.equal(0)
			expect(QueteRare.cap(1)).to.equal(1)
			expect(QueteRare.cap(49)).to.equal(1)
			expect(QueteRare.cap(50)).to.equal(3)
			expect(QueteRare.cap(1000)).to.equal(60)
			expect(QueteRare.allowed(60, MONDAY)).to.equal(1)
			expect(QueteRare.allowed(60, SUNDAY)).to.equal(60)
		end)

		it("une seule prise par joueur et par semaine, jamais au-delà du budget", function()
			local ledger, ok = QueteRare.claim(nil, 1, "q", SUNDAY, 30)
			expect(ok).to.equal(true)
			local _, again, why = QueteRare.claim(ledger, 1, "r", SUNDAY, 30)
			expect(again).to.equal(false)
			expect(why).to.equal("already")
			local _, other, reason = QueteRare.claim(ledger, 2, "q", SUNDAY, 30)
			expect(other).to.equal(false)
			expect(reason).to.equal("budget")
		end)

		it("10 000 joueurs : le budget est respecté chaque semaine", function()
			local random = 12345
			local function roll()
				random = (random * 48271) % 2147483647
				return random / 2147483647
			end
			local players = {}
			for id = 1, 10000 do
				players[id] = { days = {}, assidu = roll() }
			end
			local previous = 0
			for week = 3000, 3005 do
				local start = QueteRare.weekStart(week)
				local ledger = nil
				local counted = {}
				local taken, regulars = 0, 0
				for day = 0, 6 do
					local now = start + day * DAY + math.floor(roll() * DAY)
					local today = QueteRare.day(now)
					for id, player in players do
						if roll() < player.assidu then
							player.days = QueteRare.noteDay(player.days, today)
							if QueteRare.isRegular(player.days, today) then
								if not counted[id] then
									counted[id] = true
									regulars += 1
									ledger = QueteRare.register(ledger)
								end
								if roll() < 0.05 then
									local nextLedger, ok =
										QueteRare.claim(ledger, id, "q", now, previous)
									ledger = nextLedger
									if ok then
										taken += 1
										expect(
											taken
												<= QueteRare.allowed(
													QueteRare.cap(
														if previous > 0
															then previous
															else ledger.actifs
													),
													now
												)
										).to.equal(true)
									end
								end
							end
						end
					end
				end
				local cap = QueteRare.cap(if previous > 0 then previous else regulars)
				expect(taken <= cap).to.equal(true)
				-- Le budget sert vraiment quand la semaine d'avant donne la base.
				if previous > 1000 then
					-- Le dernier passage de la semaine tombe le dimanche : au moins 6/7 du budget est ouvert.
					expect(taken >= cap * 0.85).to.equal(true)
				end
				previous = regulars
			end
			expect(previous > 5000).to.equal(true)
		end)
	end)

	describe("quêtes rares : conditions et vie d'une quête", function()
		it("les conditions changent avec le joueur et la semaine", function()
			local quest = sample("q")
			local first = QueteRare.conditions(1, quest, 3000, POOLS)
			local again = QueteRare.conditions(1, quest, 3000, POOLS)
			expect(again.lieu .. again.moment .. again.objet).to.equal(
				first.lieu .. first.moment .. first.objet
			)
			local seen, kinds = {}, 0
			for week = 1, 40 do
				local c = QueteRare.conditions(1, quest, week, POOLS)
				local key = c.lieu .. c.moment .. c.objet
				if not seen[key] then
					seen[key] = true
					kinds += 1
				end
			end
			expect(kinds > 15).to.equal(true)
			quest.moment = "nuit"
			expect(QueteRare.conditions(9, quest, 3000, POOLS).moment).to.equal("nuit")
		end)

		it("tirage : régulier, conditions réunies et grande chance", function()
			local quest = sample("q")
			local state = regular(MONDAY)
			local c = QueteRare.conditions(7, quest, 3000, POOLS)
			local facts = {
				places = { [c.lieu] = true },
				moment = c.moment,
				materials = { [c.objet] = 1 },
			}
			local function draw(s, level, f, r)
				return QueteRare.draw(
					7,
					s,
					{ quest },
					level,
					f,
					POOLS,
					QuestFlow.countMaterial,
					MONDAY,
					r,
					0.5
				)
			end
			expect(draw(state, 3, facts, 0)).to.equal(quest)
			expect(draw(state, 3, facts, 0.5)).to.equal(nil)
			expect(draw(state, 2, facts, 0)).to.equal(nil)
			expect(draw(QueteRare.blank(), 3, facts, 0)).to.equal(nil)
			facts.materials = {}
			expect(draw(state, 3, facts, 0)).to.equal(nil)
		end)

		it("une seule chance, et la réussite n'arrive qu'une fois", function()
			local quest = sample("q")
			local state = regular(MONDAY)
			expect(QueteRare.start(state, quest, MONDAY)).to.equal(true)
			expect(QueteRare.start(state, quest, MONDAY)).to.equal(false)
			local function step(name, payload)
				return QueteRare.advance(state, quest, name, payload, 3, MONDAY + 1)
			end
			expect(step("talk", { target = "b" })).to.equal("rien")
			expect(step("talk", { target = "a" })).to.equal("objectif")
			expect(step("gather", { target = "fer_brut", amount = 2 })).to.equal("progres")
			expect(step("gather", { target = "fer_brut", amount = 5 })).to.equal("reussie")
			expect(step("gather", { target = "fer_brut", amount = 5 })).to.equal("rien")
			expect(state.faites.q.issue).to.equal("reussie")
			expect(QueteRare.start(state, quest, MONDAY + 100 * DAY)).to.equal(false)
		end)

		it("échoue : temps écoulé ou geste interdit", function()
			local quest = sample("q")
			local late = regular(MONDAY)
			QueteRare.start(late, quest, MONDAY)
			local result =
				QueteRare.advance(late, quest, "talk", { target = "a" }, 3, MONDAY + 3600)
			expect(result).to.equal("expiree")
			expect(late.active).to.equal(nil)
			local wrong = regular(MONDAY)
			QueteRare.start(wrong, quest, MONDAY)
			result = QueteRare.advance(wrong, quest, "talk", { target = "traitre" }, 3, MONDAY + 1)
			expect(result).to.equal("ratee")
			expect(wrong.faites.q.issue).to.equal("ratee")
		end)

		it("repos de huit semaines après une quête", function()
			local state = regular(MONDAY)
			QueteRare.start(state, sample("q"), MONDAY)
			state.active = nil
			local function eligible(now)
				state.jours = regular(now).jours
				return #QueteRare.eligible(state, { sample("r") }, 3, now)
			end
			expect(eligible(MONDAY + 7 * 7 * DAY)).to.equal(0)
			expect(eligible(MONDAY + 8 * 7 * DAY)).to.equal(1)
		end)

		it("livre : une fois sur vingt, rare tant que rien d'autre n'est fini", function()
			expect(QueteRare.book(0.06, 0, {})).to.equal(nil)
			expect(QueteRare.book(0.01, 0.5, {})).to.equal("rare")
			expect(QueteRare.book(0.01, 0.95, {})).to.equal("rare")
			expect(QueteRare.book(0.01, 0.95, { epique = true })).to.equal("epique")
			expect(QueteRare.book(0.01, 0.999, { legendaire = true })).to.equal("legendaire")
		end)
	end)

	-- Le vrai service sur un petit faux serveur (Lune seulement).
	if game ~= nil then
		return
	end
	local Faux = (require :: any)("./support/FauxServeur")

	describe("quêtes rares : service", function()
		-- Registre commun en mémoire, comme UpdateAsync : un nil annule l'écriture.
		local function memory()
			local keys = {}
			return {
				keys = keys,
				get = function(key)
					return true, keys[key]
				end,
				update = function(key, transform)
					local value = transform(keys[key])
					if value ~= nil then
						keys[key] = value
					end
					return true, value
				end,
			}
		end

		local function server(store, places, rewards, quest)
			local m = Faux.monde({
				doubles = {
					QuestService = {
						reward = function(_, reward)
							table.insert(rewards, reward)
						end,
					},
					ClassService = {
						grantBook = function()
							return true
						end,
					},
				},
			})
			local service = m.service("QueteRareService")
			service.start({
				getData = function(player)
					return m.profils[player]
				end,
				store = store,
				now = function()
					return MONDAY + 3600
				end,
				roll = function()
					return 0
				end,
				places = function()
					return places
				end,
				hour = function()
					local moment = QueteRare.conditions(5, quest, 3000, Quetes.pools).moment
					return ({ matin = 6, jour = 12, soir = 18, nuit = 23 })[moment]
				end,
			})
			return m, service
		end

		local function profile()
			local data = Faux.profil(3)
			data.quetesRares = regular(MONDAY)
			data.materials = { fer_brut = 1, bois_cendre = 1, herbe_pale = 1 }
			return data
		end

		it("ouvre, se termine et ne paie qu'une fois, même après reconnexion", function()
			local quest = Quetes.byId.lettre_jamais_envoyee
			local conditions = QueteRare.conditions(5, quest, 3000, Quetes.pools)
			local places = { [conditions.lieu] = true }
			local store, rewards = memory(), {}
			local m, service = server(store, places, rewards, quest)
			local data = profile()
			local player = m.joueur(5, data)
			service.check(player)
			expect(data.quetesRares.active.id).to.equal(quest.id)
			expect(data.quetesRares.semaine).to.equal(3000)
			expect(store.keys.semaine_3000.actifs).to.equal(1)
			expect(store.keys.semaine_3000.prises["5"].q).to.equal(quest.id)

			-- Départ au milieu de la quête, puis retour : elle reprend où elle en était.
			service.receive(player, "talk", { target = quest.objectifs[1].target })
			m.quitte(player)
			player = m.joueur(5, data)
			expect(data.quetesRares.active.index).to.equal(2)
			for index = 2, #quest.objectifs do
				local objective = quest.objectifs[index]
				service.receive(player, objective.type, { target = objective.target })
			end
			expect(#rewards).to.equal(1)
			expect(data.quetesRares.active).to.equal(nil)

			m.quitte(player)
			player = m.joueur(5, data)
			for _, objective in quest.objectifs do
				service.receive(player, objective.type, { target = objective.target })
			end
			service.check(player)
			expect(#rewards).to.equal(1)
			expect(data.quetesRares.active).to.equal(nil)
		end)

		it("remet les matériaux au PNJ, une seule fois", function()
			local quest = Quetes.byId.maree_d_en_dessous
			local rewards = {}
			local m, service = server(memory(), {}, rewards, quest)
			local data = profile()
			data.level = 8
			local player = m.joueur(5, data)
			QueteRare.start(data.quetesRares, quest, MONDAY + 3600)
			service.receive(player, "talk", { target = quest.objectifs[1].target })
			data.materials.bois_cendre = 10
			service.receive(player, "gather", { target = "bois_cendre", amount = 8 })
			service.receive(player, "talk", { target = quest.objectifs[3].target })
			expect(data.materials.bois_cendre).to.equal(2)
			expect(data.quetesRares.active.index).to.equal(4)
		end)

		it("sans champ de profil ou sans magasin, rien n'est attribué", function()
			local quest = Quetes.byId.lettre_jamais_envoyee
			local places = {
				[QueteRare.conditions(5, quest, 3000, Quetes.pools).lieu] = true,
			}
			local broken = {
				get = function()
					return false, nil
				end,
				update = function()
					return false, nil
				end,
			}
			local m, service = server(broken, places, {}, quest)
			local data = profile()
			local player = m.joueur(5, data)
			service.check(player)
			expect(data.quetesRares.active).to.equal(nil)
			local bare = Faux.profil(3)
			service.check(m.joueur(6, bare))
			expect(bare.quetesRares).to.equal(nil)
		end)
	end)
end
