--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Dialogue = Loader.load("logic", "Dialogue")
local NpcRoster = Loader.load("logic", "NpcRoster")
local NpcGrid = Loader.load("logic", "NpcGrid")
local NpcLines = Loader.load("data", "NpcLines")
local Bestiary = Loader.load("data", "Bestiary")
local BuildingKit = Loader.load("data", "BuildingKit")
local CityPlan = Loader.load("logic", "CityPlan")
local Buildings = Loader.load("logic", "Buildings")
local SideQuests = Loader.load("logic", "SideQuests")
local Travel = Loader.load("logic", "Travel")
local NpcData = Loader.load("data", "NpcData")
local SideQuestData = Loader.load("data", "SideQuestData")
local ContinentData = Loader.load("data", "ContinentData")
local MaterialData = Loader.load("data", "MaterialData")
local Strings = Loader.load("data", "Strings")
local DataSchema = Loader.load("logic", "DataSchema")
local PlayerDefaults = Loader.load("data", "PlayerDefaults")
local RemoteDefinitions = Loader.load("data", "RemoteDefinitions")
local RemoteGuard = Loader.load("logic", "RemoteGuard")
local RateLimiter = Loader.load("logic", "RateLimiter")
local Validators = Loader.load("logic", "Validators")
local NpcMarcheData = Loader.load("data", "NpcMarcheData")
local Marche = if game ~= nil
	then require(game:GetService("ReplicatedStorage").Shared.logic.npc.Marche)
	else require("../src/shared/logic/npc/Marche")

local quests = SideQuests.new(SideQuestData)
local travel = Travel.new(ContinentData.cities, { baseCost = 10, costPerKm = 3 })

local SALINES = "relais_des_salines_donneur"

return function()
	describe("données", function()
		it("chaque ville et relais a ses quatre personnages écrits à la main", function()
			for _, place in ContinentData.cities do
				expect(NpcData.placeNames[place.id]).to.be.ok()
				for _, role in NpcData.roles do
					expect(NpcData.byId[place.id .. "_" .. role].authored).to.equal(true)
				end
			end
		end)

		it("atteint les effectifs demandés, avec un seul passeur par lieu", function()
			local roles, passeurs, perPlace = {}, {}, {}
			for _, npc in NpcData.npcs do
				roles[npc.role] = (roles[npc.role] or 0) + 1
				perPlace[npc.place] = (perPlace[npc.place] or 0) + 1
				if npc.role == "passeur" then
					passeurs[npc.place] = (passeurs[npc.place] or 0) + 1
				end
			end
			expect(roles.donneur + roles.marchand >= 300).to.equal(true)
			expect(roles.habitant >= 400).to.equal(true)
			expect(roles.passeur).to.equal(#ContinentData.cities)
			local smallestTown, largestVillage = math.huge, 0
			for _, place in ContinentData.cities do
				expect(passeurs[place.id]).to.equal(1)
				if place.kind == "relais" then
					largestVillage = math.max(largestVillage, perPlace[place.id])
				else
					smallestTown = math.min(smallestTown, perPlace[place.id])
				end
			end
			expect(smallestTown > largestVillage * 3).to.equal(true)
		end)

		it("identifiants uniques et noms uniques dans chaque lieu", function()
			local ids, names = {}, {}
			for _, npc in NpcData.npcs do
				expect(ids[npc.id]).to.equal(nil)
				ids[npc.id] = true
				local key = npc.place .. "/" .. npc.name
				expect(names[key]).to.equal(nil)
				names[key] = true
			end
		end)

		it("la génération est déterministe", function()
			local deps = {
				continent = ContinentData,
				bestiary = Bestiary,
				kit = BuildingKit,
				cityPlan = CityPlan,
				buildings = Buildings,
				lines = NpcLines,
			}
			local authored = {}
			for _, npc in NpcData.npcs do
				if npc.authored then
					table.insert(authored, npc)
				end
			end
			local again = NpcRoster.npcs(deps, authored)
			expect(#again + #authored).to.equal(#NpcData.npcs)
			for i, npc in again do
				local original = NpcData.npcs[#authored + i]
				expect(npc.id).to.equal(original.id)
				expect(npc.name).to.equal(original.name)
				expect(npc.x).to.equal(original.x)
				expect(npc.z).to.equal(original.z)
				expect(npc.dialogue.start.text).to.equal(original.dialogue.start.text)
			end
			local all = {}
			for _, npc in authored do
				table.insert(all, npc)
			end
			for _, npc in again do
				table.insert(all, npc)
			end
			local quests2 = NpcRoster.quests(deps, all, NpcData.placeNames)
			expect(#quests2).to.equal(#NpcData.generatedQuests)
			for i, quest in quests2 do
				expect(quest.id).to.equal(NpcData.generatedQuests[i].id)
				expect(quest.text).to.equal(NpcData.generatedQuests[i].text)
			end
		end)

		it("aucun PNJ dans un bâtiment, la fontaine ou les remparts", function()
			local inside = {}
			for index, city in ContinentData.cities do
				local lots = CityPlan.generate(BuildingKit, NpcRoster.cityOptions(city, index))
				for _, npc in NpcData.npcs do
					if npc.place ~= city.id then
						continue
					end
					local distance = math.sqrt(npc.x * npc.x + npc.z * npc.z)
					if distance <= 15.6 or distance >= city.radius * 0.85 then
						table.insert(inside, npc.id)
					end
					for _, lot in lots do
						if
							math.abs(npc.x - lot.x) < lot.width / 2 + 1
							and math.abs(npc.z - lot.z) < BuildingKit.depth / 2 + 1
						then
							table.insert(inside, npc.id)
						end
					end
				end
			end
			expect(table.concat(inside, " ")).to.equal("")
		end)

		it("les répliques sont variées", function()
			local seen, distinct = {}, 0
			for _, npc in NpcData.npcs do
				for _, node in npc.dialogue do
					if not seen[node.text] then
						seen[node.text] = true
						distinct += 1
					end
				end
			end
			expect(distinct > 700).to.equal(true)
		end)

		it("tous les dialogues sont cohérents", function()
			for _, npc in NpcData.npcs do
				expect(#Dialogue.validate(npc.dialogue)).to.equal(0)
				expect(Strings.has("npc_role_" .. npc.role)).to.equal(true)
			end
		end)

		it("chaque quête a un donneur et une cible valides", function()
			local materials = {}
			for _, material in MaterialData.materials do
				materials[material.id] = true
			end
			local places = {}
			for _, place in ContinentData.cities do
				places[place.id] = place
			end
			local deps = { continent = ContinentData, bestiary = Bestiary }
			local seen = {}
			for _, quest in SideQuestData.quests do
				expect(seen[quest.id]).to.equal(nil)
				seen[quest.id] = true
				local giver = NpcData.byId[quest.giver]
				expect(giver).to.be.ok()
				expect(giver.role == "donneur" or giver.role == "habitant").to.equal(true)
				expect(quest.reward.xp).to.be.greaterThan(0)
				expect(quest.reward.ecus).to.be.greaterThan(0)
				if quest.kind == "kill" then
					expect(quest.count).to.be.greaterThan(0)
					expect(quest.monsterLevel).to.be.greaterThan(0)
					if quest.species then
						local place = places[giver.place]
						local low, high = NpcRoster.levelRange(deps, place)
						expect(quest.monsterLevel >= low and quest.monsterLevel <= high).to.equal(
							true
						)
						local found = false
						for _, species in NpcRoster.huntingZone(deps, place).species do
							found = found or species.id == quest.species
						end
						expect(found).to.equal(true)
					end
				elseif quest.kind == "harvest" then
					expect(quest.count).to.be.greaterThan(0)
					expect(materials[quest.material]).to.equal(true)
				else
					expect(quest.kind).to.equal("message")
					local target = NpcData.byId[quest.target]
					expect(target).to.be.ok()
					expect(target.place).never.to.equal(giver.place)
				end
			end
		end)

		it("chaque donneur de quête a au moins une quête", function()
			local givers = {}
			for _, quest in SideQuestData.quests do
				givers[quest.giver] = true
			end
			for _, npc in NpcData.npcs do
				if npc.role == "donneur" then
					expect(givers[npc.id]).to.equal(true)
				end
			end
		end)

		it("les PNJ tiennent sur la place libre", function()
			for _, role in NpcData.roles do
				local x, z = NpcData.offset(role, true)
				expect(math.sqrt(x * x + z * z)).to.be.lessThan(28)
				x, z = NpcData.offset(role, false)
				expect(math.sqrt(x * x + z * z)).to.be.lessThan(70)
			end
		end)
	end)

	describe("affichage", function()
		local points = {}
		for i = 1, 100 do
			table.insert(points, { id = "p" .. i, x = i, z = 0 })
		end
		table.insert(points, { id = "loin", x = 180, z = 1000 })
		local grid = NpcGrid.new(points, NpcData.streaming)

		it("plafonne le nombre de PNJ autour d'un joueur", function()
			local list = grid.select({ { x = 0, z = 0 } }, {})
			expect(#list).to.equal(NpcData.streaming.cap)
			expect(list[1].id).to.equal("p1")
			expect(#grid.select({}, {})).to.equal(0)
		end)

		it("garde un PNJ déjà là un peu plus loin qu'il ne le ferait apparaître", function()
			local viewer = { { x = 0, z = 1000 } }
			expect(#grid.select(viewer, {})).to.equal(0)
			expect(#grid.select(viewer, { loin = true })).to.equal(1)
			expect(#grid.select({ { x = -30, z = 1000 } }, { loin = true })).to.equal(0)
		end)

		it("ne fait jamais dépasser le plafond dans la vraie ville la plus dense", function()
			local real = {}
			-- Centres de tout lieu habité : villes, relais et lieux de départ (hors ContinentData).
			local places = NpcData.places
			for _, npc in NpcData.npcs do
				local place = places[npc.place]
				table.insert(real, { id = npc.id, x = place.x + npc.x, z = place.z + npc.z })
			end
			local world = NpcGrid.new(real, NpcData.streaming)
			for _, place in ContinentData.cities do
				local list = world.select({ { x = place.x, z = place.z } }, {})
				expect(#list > 3).to.equal(true)
				expect(#list <= NpcData.streaming.cap).to.equal(true)
			end
		end)
	end)

	describe("dialogue", function()
		it("signale un choix vers un nœud inconnu et un nœud inaccessible", function()
			local errors = Dialogue.validate({
				start = { text = "a", choices = { { label = "x", next = "nulle_part" } } },
				orphelin = { text = "b", choices = {} },
			})
			expect(#errors).to.equal(2)
			expect(#Dialogue.validate({})).to.equal(1)
		end)
	end)

	describe("quêtes", function()
		it("ne s'accepte que chez le bon PNJ, une seule fois, au bon niveau", function()
			local state = quests.newState()
			expect(select(2, quests.accept(state, "salines_route", "aureval_donneur", 50))).to.equal(
				"wrong_npc"
			)
			expect(select(2, quests.accept(state, "inconnue", SALINES, 50))).to.equal(
				"unknown_quest"
			)
			expect(select(2, quests.accept(state, "breche_patrouille", "brechemoulin_donneur", 1))).to.equal(
				"level_too_low"
			)
			expect(quests.accept(state, "salines_route", SALINES, 1)).to.equal(true)
			expect(select(2, quests.accept(state, "salines_route", SALINES, 1))).to.equal(
				"already_active"
			)
		end)

		it("limite le nombre de quêtes en cours", function()
			local state = quests.newState()
			local accepted, refused = 0, nil
			for _, quest in SideQuestData.quests do
				local ok, reason = quests.accept(state, quest.id, quest.giver, 1000)
				if ok then
					accepted += 1
				else
					refused = reason
				end
			end
			expect(accepted).to.equal(SideQuestData.maxActive)
			expect(refused).to.equal("too_many")
		end)

		it("compte les monstres du niveau demandé puis paie une seule fois", function()
			local state = quests.newState()
			quests.accept(state, "breche_patrouille", "brechemoulin_donneur", 5)
			expect(#quests.recordKill(state, 4)).to.equal(0)
			for _ = 1, 7 do
				quests.recordKill(state, 5)
			end
			local ok, reason = quests.turnIn(state, "breche_patrouille", "brechemoulin_donneur", {})
			expect(ok).to.equal(false)
			expect(reason).to.equal("incomplete")
			quests.recordKill(state, 30)
			expect(#quests.recordKill(state, 30)).to.equal(0)
			local done, _, reward =
				quests.turnIn(state, "breche_patrouille", "brechemoulin_donneur", {})
			expect(done).to.equal(true)
			expect(reward.ecus).to.be.greaterThan(0)
			expect(select(2, quests.turnIn(state, "breche_patrouille", "brechemoulin_donneur", {}))).to.equal(
				"not_active"
			)
			expect(select(2, quests.accept(state, "breche_patrouille", "brechemoulin_donneur", 5))).to.equal(
				"already_done"
			)
		end)

		it("retire les ressources au rendu d'une récolte", function()
			local state = quests.newState()
			quests.accept(state, "breche_fer", "brechemoulin_donneur", 1)
			local materials = { fer_brut = 5 }
			expect(quests.turnIn(state, "breche_fer", "brechemoulin_donneur", materials)).to.equal(
				false
			)
			expect(materials.fer_brut).to.equal(5)
			materials.fer_brut = 11
			expect(quests.turnIn(state, "breche_fer", "brechemoulin_donneur", materials)).to.equal(
				true
			)
			expect(materials.fer_brut).to.equal(3)
		end)

		it("un message se remet au destinataire, pas à l'expéditeur", function()
			local state = quests.newState()
			quests.accept(state, "salines_message", SALINES, 1)
			expect(select(2, quests.turnIn(state, "salines_message", SALINES, {}))).to.equal(
				"wrong_npc"
			)
			local entries = quests.forNpc(state, "brechemoulin_donneur", 1, {})
			local found = nil
			for _, entry in entries do
				if entry.quest.id == "salines_message" then
					found = entry.status
				end
			end
			expect(found).to.equal("ready")
			expect(quests.turnIn(state, "salines_message", "brechemoulin_donneur", {})).to.equal(
				true
			)
		end)

		it("l'abandon remet la progression à zéro", function()
			local state = quests.newState()
			quests.accept(state, "salines_route", SALINES, 1)
			quests.recordKill(state, 1)
			expect(quests.abandon(state, "salines_route")).to.equal(true)
			expect(quests.abandon(state, "salines_route")).to.equal(false)
			quests.accept(state, "salines_route", SALINES, 1)
			expect(quests.progress(state, "salines_route", {})).to.equal(0)
		end)

		-- Données minimales : une chasse ordinaire, un avis de recherche (espèce nommée) et une suite.
		local function miniQuests()
			local list = {
				{
					id = "chasse",
					giver = "g",
					kind = "kill",
					level = 1,
					count = 2,
					monsterLevel = 3,
					title = "t",
					text = "t",
					thanks = "t",
					reward = { xp = 1, ecus = 1 },
				},
				{
					id = "avis",
					giver = "g",
					kind = "kill",
					level = 1,
					count = 2,
					monsterLevel = 1,
					hunt = "ours_polaire_lune",
					title = "t",
					text = "t",
					thanks = "t",
					reward = { xp = 1, ecus = 1 },
				},
				{
					id = "suite",
					giver = "g",
					kind = "message",
					level = 1,
					target = "h",
					after = "avis",
					title = "t",
					text = "t",
					thanks = "t",
					reward = { xp = 1, ecus = 1 },
				},
			}
			local byId = {}
			for _, quest in list do
				byId[quest.id] = quest
			end
			return SideQuests.new({ quests = list, byId = byId, maxActive = 5 })
		end

		it(
			"un avis de recherche ne compte que l'espèce nommée, à n'importe quel niveau",
			function()
				local mini = miniQuests()
				local state = mini.newState()
				mini.accept(state, "avis", "g", 1)
				-- Mauvaise espèce, espèce inconnue, niveau très élevé : rien ne compte.
				expect(#mini.recordKill(state, 50, "loup_gris")).to.equal(0)
				expect(#mini.recordKill(state, 50, nil)).to.equal(0)
				expect(#mini.recordKill(state, 1)).to.equal(0)
				expect(mini.progress(state, "avis", {})).to.equal(0)
				-- La bonne espèce compte même à un niveau inférieur au niveau de la quête.
				expect(#mini.recordKill(state, 1, "ours_polaire_lune")).to.equal(1)
				expect(#mini.recordKill(state, 1, "ours_polaire_lune")).to.equal(1)
				expect(#mini.recordKill(state, 1, "ours_polaire_lune")).to.equal(0)
				expect(mini.isComplete(state, "avis", {})).to.equal(true)
			end
		)

		it("une chasse ordinaire continue de compter par niveau, espèce ou non", function()
			local mini = miniQuests()
			local state = mini.newState()
			mini.accept(state, "chasse", "g", 1)
			expect(#mini.recordKill(state, 2, "ours_polaire_lune")).to.equal(0)
			expect(#mini.recordKill(state, 3)).to.equal(1)
			expect(#mini.recordKill(state, 9, "loup_gris")).to.equal(1)
		end)

		it("un même monstre peut faire avancer une chasse et un avis à la fois", function()
			local mini = miniQuests()
			local state = mini.newState()
			mini.accept(state, "chasse", "g", 1)
			mini.accept(state, "avis", "g", 1)
			local advanced = mini.recordKill(state, 16, "ours_polaire_lune")
			expect(#advanced).to.equal(2)
		end)

		it(
			"une suite d'histoire reste cachée tant que la quête d'avant n'est pas rendue",
			function()
				local mini = miniQuests()
				local state = mini.newState()
				local ids = function()
					local found = {}
					for _, entry in mini.forNpc(state, "g", 5, {}) do
						found[entry.quest.id] = entry.status
					end
					return found
				end
				expect(ids().suite).to.equal(nil)
				expect(select(2, mini.accept(state, "suite", "g", 5))).to.equal("requires_previous")
				mini.accept(state, "avis", "g", 1)
				mini.recordKill(state, 1, "ours_polaire_lune")
				mini.recordKill(state, 1, "ours_polaire_lune")
				mini.turnIn(state, "avis", "g", {})
				expect(ids().suite).to.equal("available")
				expect(mini.accept(state, "suite", "g", 5)).to.equal(true)
			end
		)
	end)

	describe("voyage", function()
		it("découvre un lieu seulement quand on y entre", function()
			local discovered = {}
			expect(#travel.discover(discovered, 120, 53000 + 500)).to.equal(0)
			local found = travel.discover(discovered, 120, 53000 + 100)
			expect(found[1]).to.equal("relais_des_salines")
			expect(#travel.discover(discovered, 120, 53000)).to.equal(0)
		end)

		it("le prix augmente avec la distance", function()
			local near = travel.cost("relais_des_salines", "brechemoulin")
			local far = travel.cost("relais_des_salines", "aureval")
			expect(near).to.be.greaterThan(10)
			expect(far).to.be.greaterThan(near)
			expect(travel.cost("relais_des_salines", "nulle_part")).to.equal(nil)
		end)

		it("ne propose que les lieux découverts, sans celui où l'on est", function()
			local list = travel.destinations(
				{ relais_des_salines = true, aureval = true, brechemoulin = true },
				"relais_des_salines"
			)
			expect(#list).to.equal(2)
			expect(list[1].id).to.equal("brechemoulin")
		end)

		it("refuse sans découverte ou sans argent, sinon débite", function()
			local traveller = { discovered = { relais_des_salines = true }, ecus = 0 }
			local from = "relais_des_salines"
			expect(select(2, travel.pay(traveller, from, from))).to.equal("same_place")
			expect(select(2, travel.pay(traveller, from, "brechemoulin"))).to.equal(
				"not_discovered"
			)
			traveller.discovered.brechemoulin = true
			expect(select(2, travel.pay(traveller, from, "brechemoulin"))).to.equal(
				"not_enough_ecus"
			)
			traveller.ecus = 100
			local ok, _, price = travel.pay(traveller, from, "brechemoulin")
			expect(ok).to.equal(true)
			expect(traveller.ecus).to.equal(100 - price)
		end)

		it("le premier cercle (premiers relais et première ville) voyage gratuitement", function()
			local real = Travel.new(ContinentData.cities, NpcData.travel)
			for _, id in NpcData.travel.free do
				expect(NpcData.placeNames[id]).to.be.ok()
			end
			expect(real.cost("relais_des_salines", "brechemoulin")).to.equal(0)
			expect(real.cost("brechemoulin", "relais_du_gue")).to.equal(0)
			-- Hors du cercle, ou vers soi-même, le tarif normal s'applique.
			expect(real.cost("relais_des_salines", "aureval")).to.be.greaterThan(10)
			expect(real.cost("aureval", "brechemoulin")).to.be.greaterThan(10)
			local traveller = {
				discovered = { relais_des_salines = true, brechemoulin = true },
				ecus = 0,
			}
			local ok, _, price = real.pay(traveller, "relais_des_salines", "brechemoulin")
			expect(ok).to.equal(true)
			expect(price).to.equal(0)
			expect(traveller.ecus).to.equal(0)
		end)

		it("ne débite pas pour un lieu inconnu", function()
			local traveller = { discovered = { nulle_part = true }, ecus = 100 }
			local ok, reason = travel.pay(traveller, "relais_des_salines", "nulle_part")
			expect(ok).to.equal(false)
			expect(reason).to.equal("unknown_place")
			expect(traveller.ecus).to.equal(100)
		end)

		it("chaque lieu du voyage existe aussi dans NpcData.places", function()
			for _, city in ContinentData.cities do
				expect(NpcData.places[city.id]).to.be.ok()
			end
		end)
	end)

	describe("serveur", function()
		it("le profil accepte les champs PNJ, présents ou absents", function()
			local schema = DataSchema.new(PlayerDefaults)
			local data = schema.default(0)
			data.discovered.aureval = true
			data.quests.active.salines_route = 2
			expect(schema.validate(data)).to.equal(true)
			data.quests.active.salines_route = -1
			expect(schema.validate(data)).to.equal(false)
			data.quests = nil
			data.discovered = nil
			expect(schema.validate(data)).to.equal(true)
		end)

		it("les remotes n'acceptent que des identifiants connus", function()
			local definitions = RemoteDefinitions.build(
				Validators,
				PlayerDefaults.statNames,
				PlayerDefaults.classIds,
				nil,
				nil,
				{
					npcs = { "aureval_passeur" },
					quests = { "salines_route" },
					places = { "aureval" },
				}
			)
			local guarded = {}
			for _, definition in definitions do
				if definition.kind ~= "serverEvent" then
					table.insert(guarded, definition)
				end
			end
			local guard = RemoteGuard.new(guarded, RateLimiter.new, {
				maxStrikes = 100,
				strikeWindowSeconds = 10,
				maxDrops = 100,
				dropWindowSeconds = 10,
			})
			expect(guard:check("NpcTravel", 1, 0, { "aureval_passeur", "aureval" }, 2)).to.equal(
				true
			)
			expect(guard:check("NpcTravel", 1, 0, { "aureval_passeur", "lune" }, 2)).to.equal(false)
			expect(
				guard:check("NpcQuest", 1, 0, { "aureval_passeur", "salines_route", "accept" }, 3)
			).to.equal(true)
			expect(
				guard:check("NpcQuest", 1, 0, { "aureval_passeur", "salines_route", "voler" }, 3)
			).to.equal(false)
		end)
	end)

	describe("marche", function()
		local roundDeps = {
			continent = ContinentData,
			kit = BuildingKit,
			cityPlan = CityPlan,
			buildings = Buildings,
		}

		local function peopleOf(placeId)
			local people = {}
			for _, npc in NpcData.npcs do
				if npc.place == placeId then
					table.insert(people, {
						id = npc.id,
						role = npc.role,
						x = npc.x,
						z = npc.z,
						faceX = npc.faceX,
						faceZ = npc.faceZ,
						fixed = npc.forge == true,
					})
				end
			end
			return people
		end

		it("garde des rondes déterministes, hors des bâtiments et loin des autres", function()
			local total = 0
			for index, city in ContinentData.cities do
				local free = NpcRoster.walkArea(roundDeps, city, index, NpcMarcheData.obstacles)
				local people = peopleOf(city.id)
				local first = Marche.planRounds(people, free, NpcMarcheData.rounds)
				local again = Marche.planRounds(people, free, NpcMarcheData.rounds)
				for id, round in first do
					total += 1
					expect(Marche.encode(round)).to.equal(Marche.encode(again[id]))
					for i, a in round do
						local b = round[i % #round + 1]
						for step = 0, 10 do
							local f = step / 10
							expect(free(a.x + (b.x - a.x) * f, a.z + (b.z - a.z) * f)).to.equal(
								true
							)
						end
					end
				end
			end
			expect(total > 0).to.equal(true)
		end)

		it("ne fait marcher personne dans les lieux de départ ni le forgeron", function()
			local city = ContinentData.cities[1]
			local free = NpcRoster.walkArea(roundDeps, city, 1, NpcMarcheData.obstacles)
			local rounds = Marche.planRounds(peopleOf(city.id), free, NpcMarcheData.rounds)
			for id in rounds do
				expect(NpcData.byId[id].role == "passeur").to.equal(false)
			end
			expect(NpcData.byId.anse_aux_mouettes_forgeron.forge).to.equal(true)
		end)

		it("calcule la même position chez le serveur et le client", function()
			local points = { { x = 0, z = 0, pause = 2 }, { x = 6, z = 0, pause = 3 } }
			local text = Marche.encode(points)
			local a = Marche.compile(Marche.decode(text), 3, 150)
			local b = Marche.compile(Marche.decode(text), 3, 150)
			for t = 0, 40, 3.7 do
				local p, q = Marche.sample(a, t), Marche.sample(b, t)
				expect(p.x).to.equal(q.x)
				expect(p.z).to.equal(q.z)
			end
			-- Boucle fermée : une durée plus tard, même point.
			local start, finish = Marche.sample(a, 1), Marche.sample(a, 1 + a.duration)
			expect(math.abs(start.x - finish.x) < 1e-6).to.equal(true)
		end)
	end)
end
