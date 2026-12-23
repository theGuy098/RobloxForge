--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local GameEventMap = Loader.load("logic", "GameEventMap")

-- Renvoie le nom des évènements de quête du plan, dans l'ordre.
local function questNames(plan: any): { string }
	local names = {}
	for _, signal in plan.quests do
		table.insert(names, signal.name)
	end
	return names
end

-- Renvoie le signal de quête portant ce nom (ou nil).
local function questNamed(plan: any, name: string): any
	for _, signal in plan.quests do
		if signal.name == name then
			return signal
		end
	end
	return nil
end

-- Renvoie le signal de succès portant ce nom et cette clé (clé absente = nil).
local function statNamed(plan: any, stat: string, key: string?): any
	for _, signal in plan.stats do
		if signal.stat == stat and signal.key == key then
			return signal
		end
	end
	return nil
end

return function()
	describe("GameEventMap.plan", function()
		it("refuse un nom d'évènement inconnu", function()
			local plan, reason = GameEventMap.plan("inconnu", {})
			expect(plan).to.never.be.ok()
			expect(reason).to.equal("unknown_event")
		end)

		it("refuse une charge utile qui n'est pas une table", function()
			local plan, reason = GameEventMap.plan("chestOpened", "texte")
			expect(plan).to.never.be.ok()
			expect(reason).to.equal("invalid_payload")
		end)

		it("accepte une charge utile absente et la traite comme une table vide", function()
			local plan = GameEventMap.plan("chestOpened", nil)
			expect(plan).to.be.ok()
			expect(statNamed(plan, "chests_opened", nil).delta).to.equal(1)
		end)

		it(
			"un monstre ordinaire compte pour le total, sans objectif de zone faute de zone",
			function()
				local plan = GameEventMap.plan("monsterKilled", nil)
				expect(plan).to.be.ok()
				expect(#plan.quests).to.equal(0)
				expect(statNamed(plan, "monsters_killed", nil).delta).to.equal(1)
			end
		)

		it("un monstre abattu avec sa zone envoie l'objectif « abattre » de la zone", function()
			local plan = GameEventMap.plan("monsterKilled", { target = "zone_rives" })
			expect(questNames(plan)[1]).to.equal("kill")
			expect(questNamed(plan, "kill").payload.target).to.equal("zone_rives")
		end)

		it(
			"un boss envoie l'objectif « abattre » et les deux succès (global et par boss)",
			function()
				local plan = GameEventMap.plan("bossKilled", { target = "vieux_crabe_roi" })
				expect(questNamed(plan, "kill").payload.target).to.equal("vieux_crabe_roi")
				expect(statNamed(plan, "bosses_killed", nil).delta).to.equal(1)
				expect(statNamed(plan, "boss_killed", "vieux_crabe_roi").delta).to.equal(1)
			end
		)

		it("un boss sans identifiant est refusé, sans rien signaler", function()
			local plan, reason = GameEventMap.plan("bossKilled", {})
			expect(plan).to.never.be.ok()
			expect(reason).to.equal("invalid_payload")
		end)

		it("une récolte envoie « récolté » et « récolter » avec la quantité", function()
			local plan = GameEventMap.plan(
				"resourceGathered",
				{ target = "fer_brut", amount = 3, kind = "minerai" }
			)
			expect(questNames(plan)[1]).to.equal("gathered")
			expect(questNames(plan)[2]).to.equal("gather")
			expect(questNamed(plan, "gather").payload.target).to.equal("fer_brut")
			expect(questNamed(plan, "gather").payload.amount).to.equal(3)
			expect(statNamed(plan, "materials_gathered", nil).delta).to.equal(3)
		end)

		it("une récolte ajoute le succès de la catégorie traduite depuis son type", function()
			local mine = GameEventMap.plan(
				"resourceGathered",
				{ target = "fer_brut", amount = 1, kind = "minerai" }
			)
			local herb = GameEventMap.plan(
				"resourceGathered",
				{ target = "menthe", amount = 2, kind = "herbe" }
			)
			local mushroom = GameEventMap.plan(
				"resourceGathered",
				{ target = "cep", amount = 1, kind = "champignon" }
			)
			expect(statNamed(mine, "materials_gathered", "mine").delta).to.equal(1)
			expect(statNamed(herb, "materials_gathered", "cueillette").delta).to.equal(2)
			expect(statNamed(mushroom, "materials_gathered", "cueillette").delta).to.equal(1)
		end)

		it("une récolte de type inconnu ne compte que pour le total", function()
			local plan = GameEventMap.plan(
				"resourceGathered",
				{ target = "x", amount = 1, kind = "inconnu" }
			)
			expect(plan).to.be.ok()
			expect(#plan.stats).to.equal(1)
			expect(statNamed(plan, "materials_gathered", nil).delta).to.equal(1)
		end)

		it("une récolte sans matériau ou avec une quantité invalide est refusée", function()
			expect(GameEventMap.plan("resourceGathered", { amount = 1 })).to.never.be.ok()
			expect(GameEventMap.plan("resourceGathered", { target = "fer_brut", amount = 0 })).to.never.be.ok()
			expect(GameEventMap.plan("resourceGathered", { target = "fer_brut", amount = 1.5 })).to.never.be.ok()
			expect(GameEventMap.plan("resourceGathered", { target = "fer_brut", amount = 0 / 0 })).to.never.be.ok()
			expect(GameEventMap.plan("resourceGathered", { target = "fer_brut", amount = 1001 })).to.never.be.ok()
		end)

		it("un identifiant vide ou trop long est refusé", function()
			expect(GameEventMap.plan("npcConversation", { target = "" })).to.never.be.ok()
			expect(GameEventMap.plan("npcConversation", { target = string.rep("a", 65) })).to.never.be.ok()
			expect(GameEventMap.plan("npcConversation", { target = string.rep("a", 64) })).to.be.ok()
		end)

		it("un coffre ouvert envoie « butin ramassé » et compte le coffre", function()
			local plan = GameEventMap.plan("chestOpened", { target = "coffre_1" })
			expect(questNames(plan)[1]).to.equal("lootPicked")
			expect(statNamed(plan, "chests_opened", nil).delta).to.equal(1)
		end)

		it("une conversation envoie deux évènements distincts, tutoriel et intrigue", function()
			local plan = GameEventMap.plan("npcConversation", { target = "forgeron" })
			expect(questNames(plan)[1]).to.equal("npcTalked")
			expect(questNames(plan)[2]).to.equal("talk")
			expect(questNamed(plan, "talk").payload.target).to.equal("forgeron")
			expect(statNamed(plan, "npc_conversations", nil).delta).to.equal(1)
		end)

		it(
			"une fabrication envoie « fabriqué » et « fabriquer » avec la quantité produite",
			function()
				local plan = GameEventMap.plan("itemCrafted", { target = "lingot_fer", amount = 2 })
				expect(questNames(plan)[1]).to.equal("crafted")
				expect(questNames(plan)[2]).to.equal("craft")
				expect(questNamed(plan, "craft").payload.target).to.equal("lingot_fer")
				expect(questNamed(plan, "craft").payload.amount).to.equal(2)
				expect(statNamed(plan, "items_crafted", nil).delta).to.equal(2)
			end
		)

		it("une fabrication sans quantité en produit une seule", function()
			local plan = GameEventMap.plan("itemCrafted", { target = "lingot_fer" })
			expect(questNamed(plan, "craft").payload.amount).to.equal(1)
		end)

		-- Règle changée avec l'histoire : « forger » est devenu un objectif (quête c0_02).
		it("une arme forgée envoie l'objectif « forger » et le succès", function()
			local plan = GameEventMap.plan("weaponForged", nil)
			expect(questNames(plan)[1]).to.equal("forge")
			expect(#plan.quests).to.equal(1)
			expect(plan.quests[1].payload.target).to.equal("arme")
			expect(statNamed(plan, "weapons_forged", nil).delta).to.equal(1)
			local named = GameEventMap.plan("weaponForged", { target = "epee" })
			expect(named.quests[1].payload.target).to.equal("epee")
		end)

		it("un monstre dit sa zone, son espèce et sa région en un seul évènement", function()
			local plan = GameEventMap.plan(
				"monsterKilled",
				{ zone = "zone_rives", species = "slime_vert", region = "rives" }
			)
			expect(#plan.quests).to.equal(1)
			local payload = questNamed(plan, "kill").payload
			expect(payload.target).to.equal("zone_rives")
			expect(payload.species).to.equal("slime_vert")
			expect(payload.region).to.equal("rives")
			expect(#plan.stats).to.equal(1)
		end)

		it("refuse un monstre dont l'espèce, la zone ou la région est mal formée", function()
			for _, key in { "species", "zone", "region" } do
				local plan, reason = GameEventMap.plan("monsterKilled", { [key] = 12 })
				expect(plan).to.never.be.ok()
				expect(reason).to.equal("invalid_payload")
			end
		end)

		it(
			"une arrivée ouvre l'objectif « aller à » et ne compte que la première fois",
			function()
				local again = GameEventMap.plan("placeReached", { target = "hautepine" })
				expect(questNames(again)[1]).to.equal("zoneEntered:hautepine")
				expect(questNames(again)[2]).to.equal("reach")
				expect(#again.stats).to.equal(0)
				local first = GameEventMap.plan(
					"placeReached",
					{ target = "hautepine", region = "sylve_grise", first = true, town = true }
				)
				expect(questNamed(first, "reach").payload.region).to.equal("sylve_grise")
				expect(statNamed(first, "places_discovered", nil).delta).to.equal(1)
				expect(statNamed(first, "towns_visited", nil).delta).to.equal(1)
				local spot = GameEventMap.plan("placeReached", { target = "souche", first = true })
				expect(statNamed(spot, "towns_visited", nil)).to.never.be.ok()
			end
		)

		it("une remise exige un PNJ, un matériau et une quantité entière", function()
			local plan = GameEventMap.plan(
				"deliveryDone",
				{ target = "brechemoulin_donneur", item = "fer_brut", amount = 6 }
			)
			local payload = questNamed(plan, "deliver").payload
			expect(payload.item).to.equal("fer_brut")
			expect(payload.amount).to.equal(6)
			for _, bad in
				{
					{ item = "fer_brut", amount = 6 },
					{ target = "a", amount = 6 },
					{ target = "a", item = "b" },
					{ target = "a", item = "b", amount = 0 },
					{ target = "a", item = "b", amount = 1.5 },
					{ target = "a", item = "b", amount = -3 },
					{ target = "a", item = "b", amount = 0 / 0 },
				}
			do
				expect(GameEventMap.plan("deliveryDone", bad)).to.never.be.ok()
			end
		end)

		it("les faits de l'histoire portent une cible et une valeur facultative", function()
			local names = {
				choiceMade = "choose",
				objectUsed = "interact",
				restTaken = "rest",
				markUsed = "useMark",
				escortStep = "escort",
				dungeonCleared = "dungeon",
			}
			for fact, name in names do
				local plan = GameEventMap.plan(fact, { target = "lanterne", value = "ami" })
				expect(questNames(plan)[1]).to.equal(name)
				expect(plan.quests[1].payload.value).to.equal("ami")
				expect(#plan.stats).to.equal(0)
				expect(GameEventMap.plan(fact, {})).to.never.be.ok()
				expect(GameEventMap.plan(fact, { target = "x", value = 3 })).to.never.be.ok()
			end
		end)

		it("ne modifie jamais la charge utile reçue", function()
			local payload = { target = "fer_brut", amount = 3, kind = "minerai" }
			GameEventMap.plan("resourceGathered", payload)
			expect(payload.target).to.equal("fer_brut")
			expect(payload.amount).to.equal(3)
			expect(payload.kind).to.equal("minerai")
		end)

		it("est déterministe : le même fait donne le même plan", function()
			local first = GameEventMap.plan("bossKilled", { target = "vieux_crabe_roi" })
			local second = GameEventMap.plan("bossKilled", { target = "vieux_crabe_roi" })
			expect(questNames(first)[1]).to.equal(questNames(second)[1])
			expect(#first.stats).to.equal(#second.stats)
			expect(first.stats[2].key).to.equal(second.stats[2].key)
		end)
	end)

	describe("GameEventMap.worldBossKill (fait « kill », boss mondial)", function()
		local ANNOUNCED = { "vieux_crabe_roi", "meunier_fendu", "cerf_blanc_des_brumes" }

		it("ne fait rien quand le drapeau worldEvents est coupé", function()
			local bossId, reason =
				GameEventMap.worldBossKill({ target = "vieux_crabe_roi" }, ANNOUNCED, false, true)
			expect(bossId).to.never.be.ok()
			expect(reason).to.equal("disabled")
		end)

		it("le drapeau coupé l'emporte même sur une charge invalide", function()
			local _, reason = GameEventMap.worldBossKill(42, ANNOUNCED, false, true)
			expect(reason).to.equal("disabled")
		end)

		it("ne fait rien si WorldEventService est absent, même drapeau activé", function()
			local bossId, reason =
				GameEventMap.worldBossKill({ target = "vieux_crabe_roi" }, ANNOUNCED, true, false)
			expect(bossId).to.never.be.ok()
			expect(reason).to.equal("no_service")
		end)

		it("un monstre ordinaire, sans charge, ne compte pas pour un boss", function()
			local bossId, reason = GameEventMap.worldBossKill(nil, ANNOUNCED, true, true)
			expect(bossId).to.never.be.ok()
			expect(reason).to.equal("no_boss")
		end)

		it("une charge sans identifiant de boss ne compte pas pour un boss", function()
			local bossId, reason = GameEventMap.worldBossKill({}, ANNOUNCED, true, true)
			expect(bossId).to.never.be.ok()
			expect(reason).to.equal("no_boss")
		end)

		it("refuse une charge qui n'est pas une table", function()
			local bossId, reason =
				GameEventMap.worldBossKill("vieux_crabe_roi", ANNOUNCED, true, true)
			expect(bossId).to.never.be.ok()
			expect(reason).to.equal("invalid_payload")
		end)

		it("refuse un identifiant vide, trop long ou qui n'est pas un texte", function()
			for _, target in { "", string.rep("a", 65), 12, true } do
				local bossId, reason =
					GameEventMap.worldBossKill({ target = target }, ANNOUNCED, true, true)
				expect(bossId).to.never.be.ok()
				expect(reason).to.equal("invalid_payload")
			end
		end)

		it("ignore un identifiant valide qui n'est pas un boss annoncé", function()
			local bossId, reason =
				GameEventMap.worldBossKill({ target = "boss_inconnu" }, ANNOUNCED, true, true)
			expect(bossId).to.never.be.ok()
			expect(reason).to.equal("not_announced")
		end)

		it("ignore tout boss quand la liste des boss annoncés est vide", function()
			local bossId, reason = GameEventMap.worldBossKill(
				{ target = "vieux_crabe_roi" },
				{},
				true,
				true
			)
			expect(bossId).to.never.be.ok()
			expect(reason).to.equal("not_announced")
		end)

		it("renvoie l'identifiant d'un boss mondial annoncé, sans raison", function()
			local bossId, reason =
				GameEventMap.worldBossKill({ target = "meunier_fendu" }, ANNOUNCED, true, true)
			expect(bossId).to.equal("meunier_fendu")
			expect(reason).to.never.be.ok()
		end)

		it("accepte un identifiant de boss à la longueur maximale", function()
			local longId = string.rep("b", 64)
			local bossId = GameEventMap.worldBossKill({ target = longId }, { longId }, true, true)
			expect(bossId).to.equal(longId)
		end)

		it(
			"un double appel donne le même résultat, sans état gardé d'un appel à l'autre",
			function()
				local payload = { target = "cerf_blanc_des_brumes" }
				local firstId, firstReason =
					GameEventMap.worldBossKill(payload, ANNOUNCED, true, true)
				local secondId, secondReason =
					GameEventMap.worldBossKill(payload, ANNOUNCED, true, true)
				expect(secondId).to.equal(firstId)
				expect(secondReason).to.equal(firstReason)
			end
		)

		it("ne modifie ni la charge ni la liste des boss annoncés", function()
			local payload = { target = "vieux_crabe_roi" }
			GameEventMap.worldBossKill(payload, ANNOUNCED, true, true)
			expect(payload.target).to.equal("vieux_crabe_roi")
			expect(#ANNOUNCED).to.equal(3)
			expect(ANNOUNCED[1]).to.equal("vieux_crabe_roi")
		end)
	end)

	describe("GameEventMap.arrivals", function()
		local places = {
			{ id = "ville", x = 0, z = 0, radius = 100 },
			{ id = "moulin", x = 60, z = 0, radius = 20 },
		}

		it("signale chaque entrée une fois, y compris deux lieux imbriqués", function()
			local entered, inside = GameEventMap.arrivals(places, {}, 60, 0, 10)
			expect(#entered).to.equal(2)
			entered, inside = GameEventMap.arrivals(places, inside, 61, 0, 10)
			expect(#entered).to.equal(0)
			expect(inside.moulin).to.equal(true)
		end)

		it("longer la limite ne fait pas arriver dix fois", function()
			local count = 0
			local inside = {}
			for step = 1, 20 do
				local entered
				entered, inside =
					GameEventMap.arrivals(places, inside, 0, if step % 2 == 0 then 99 else 105, 10)
				count += #entered
			end
			expect(count).to.equal(1)
		end)

		it("revenir après être vraiment sorti compte de nouveau", function()
			local _, inside = GameEventMap.arrivals(places, {}, 0, 0, 10)
			_, inside = GameEventMap.arrivals(places, inside, 0, 500, 10)
			expect(inside.ville).to.never.be.ok()
			local entered = GameEventMap.arrivals(places, inside, 0, 0, 10)
			expect(entered[1]).to.equal("ville")
		end)

		it("une position abîmée ne change rien", function()
			local before = { ville = true }
			local entered, inside = GameEventMap.arrivals(places, before, 0 / 0, 0, 10)
			expect(#entered).to.equal(0)
			expect(inside).to.equal(before)
		end)
	end)
end
