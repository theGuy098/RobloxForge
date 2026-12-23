--!nocheck
-- Évènements perdus (audit coherence_systemes) : chaque objectif de quête, de tutoriel et chaque succès doit avoir
-- un service du monde local qui émet réellement l'évènement. Les tests de plan sont purs ; les contrôles de
-- branchement lisent les sources (Lune seulement).
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local GameEventMap = Loader.load("logic", "GameEventMap")
local TutorialData = Loader.load("data", "TutorialData")
local AchievementData = Loader.load("data", "AchievementData")
local LocalZones = Loader.load("logic", "LocalZones")
local GatherPlan = Loader.load("logic", "GatherPlan")
local GatherData = Loader.load("data", "GatherData")
local MaterialData = Loader.load("data", "MaterialData")

local function hasQuest(plan: any, name: string): boolean
	for _, signal in plan.quests do
		if signal.name == name then
			return true
		end
	end
	return false
end

local function hasStat(plan: any, stat: string, key: string?): boolean
	for _, signal in plan.stats do
		if signal.stat == stat and signal.key == key then
			return true
		end
	end
	return false
end

local function readSource(path: string): string?
	if game ~= nil then
		return nil -- lecture de fichier : Lune seulement
	end
	local fs = (require :: any)("@lune/fs")
	return fs.readFile(path)
end

local function contains(source: string, needle: string): boolean
	return string.find(source, needle, 1, true) ~= nil
end

-- Où chaque déclencheur de tutoriel est émis : un fichier source et le texte exact qui l'émet.
local TUTORIAL_EMITTERS: { [string]: { file: string, needle: string } } = {
	moved = { file = "src/server/services/QuestService.lua", needle = '"moved"' },
	cameraMoved = { file = "src/client/controllers/QuestController.lua", needle = '"cameraMoved"' },
	attacked = { file = "src/server/services/CombatActionService.lua", needle = '"attacked"' },
	dodged = { file = "src/server/services/CombatActionService.lua", needle = '"dodged"' },
	skillUsed = { file = "src/server/services/CombatActionService.lua", needle = '"skillUsed"' },
	gathered = { file = "src/server/services/GatherService.lua", needle = '"resourceGathered"' },
	lootPicked = { file = "src/server/services/LootService.lua", needle = '"lootCollected"' },
	inventoryOpened = {
		file = "src/client/controllers/QuestController.lua",
		needle = '"inventoryOpened"',
	},
	itemEquipped = { file = "src/server/services/ForgeService.lua", needle = '"itemEquipped"' },
	npcTalked = { file = "src/server/services/NpcService.lua", needle = '"npcConversation"' },
	crafted = { file = "src/server/services/CraftingService.lua", needle = '"itemCrafted"' },
	potionUsed = { file = "src/server/services/CraftingService.lua", needle = '"potionUsed"' },
	mapOpened = { file = "src/client/controllers/QuestController.lua", needle = '"mapOpened"' },
}

return function()
	describe("tutoriel : chaque étape a un émetteur dans le monde local", function()
		it("tous les déclencheurs fixes sont émis par un fichier précis", function()
			for _, step in TutorialData.steps do
				local trigger: string = step.trigger
				if string.sub(trigger, 1, 11) == "zoneEntered" then
					-- Un seul point d'émission : l'arrivée vue par NpcService (« placeReached »), traduite par
					-- GameEventMap. QuestService ne doit plus émettre la même chose de son côté.
					local plan = GameEventMap.plan("placeReached", { target = "port_de_mareval" })
					expect(plan ~= nil).to.equal(true)
					expect(hasQuest(plan, "zoneEntered:port_de_mareval")).to.equal(true)
					expect(hasQuest(plan, "reach")).to.equal(true)
					local source = readSource("src/server/services/NpcService.lua")
					if source ~= nil then
						expect(contains(source, 'GameEvents.emit, player, "placeReached"')).to.equal(
							true
						)
					end
					local quests = readSource("src/server/services/QuestService.lua")
					if quests ~= nil then
						expect(contains(quests, '"zoneEntered:"')).to.equal(false)
						expect(contains(quests, 'notify(player, "reach"')).to.equal(false)
					end
				else
					local emitter = TUTORIAL_EMITTERS[trigger]
					expect(emitter ~= nil).to.equal(true)
					local source = readSource(emitter.file)
					if source ~= nil then
						expect(contains(source, emitter.needle)).to.equal(true)
					end
				end
			end
		end)

		it(
			"le butin d'un monstre, d'un gibier ou d'un boss compte pour l'étape « butin »",
			function()
				-- Le monde local n'a aucun coffre (ChestPlan lit les coordonnées du continent) : sans cet
				-- évènement, l'étape non facultative « butin » ne pouvait jamais se valider.
				local plan = GameEventMap.plan("lootCollected", nil)
				expect(plan ~= nil).to.equal(true)
				expect(hasQuest(plan, "lootPicked")).to.equal(true)
				expect(#plan.stats).to.equal(0)
			end
		)

		it("LootService signale le butin hors coffre et hors récolte", function()
			local source = readSource("src/server/services/LootService.lua")
			if source ~= nil then
				expect(contains(source, 'GameEvents.emit, player, "lootCollected"')).to.equal(true)
			end
		end)
	end)

	describe("succès : métriques réellement alimentées", function()
		it("monter de niveau compte pour « Ascension »", function()
			local plan = GameEventMap.plan("levelGained", { amount = 3 })
			expect(plan ~= nil).to.equal(true)
			expect(hasStat(plan, "level_reached", nil)).to.equal(true)
			expect(plan.stats[1].delta).to.equal(3)
		end)

		it("un achat chez un marchand compte pour « Client fidèle »", function()
			local plan = GameEventMap.plan("shopPurchase", nil)
			expect(plan ~= nil).to.equal(true)
			expect(hasStat(plan, "shop_purchases", nil)).to.equal(true)
		end)

		it("une potion ou un plat fabriqué compte pour « Cuisine de route »", function()
			local plan = GameEventMap.plan(
				"itemCrafted",
				{ target = "potion_soin", amount = 2, kind = "consumable" }
			)
			expect(plan ~= nil).to.equal(true)
			expect(hasStat(plan, "consumables_crafted", nil)).to.equal(true)
			local material =
				GameEventMap.plan("itemCrafted", { target = "lingot_fer", kind = "material" })
			expect(material ~= nil).to.equal(true)
			expect(hasStat(material, "consumables_crafted", nil)).to.equal(false)
		end)

		it("un monstre abattu dans une zone locale compte pour les succès de zone", function()
			local plan = GameEventMap.plan("monsterKilled", { target = "zone_rives" })
			expect(plan ~= nil).to.equal(true)
			expect(hasStat(plan, "zone_monsters_killed", "zone_rives")).to.equal(true)
			expect(hasStat(plan, "monsters_killed", nil)).to.equal(true)
		end)

		it(
			"une quête secondaire rendue compte pour « Mains utiles » et son succès de zone",
			function()
				local plan =
					GameEventMap.plan("questCompleted", { kind = "side", zone = "zone_rives" })
				expect(plan ~= nil).to.equal(true)
				expect(hasStat(plan, "quests_done", nil)).to.equal(true)
				expect(hasStat(plan, "zone_quests_done", "zone_rives")).to.equal(true)
				expect(hasStat(plan, "main_quests_done", nil)).to.equal(false)
				local noZone = GameEventMap.plan("questCompleted", { kind = "side" })
				expect(noZone ~= nil).to.equal(true)
				expect(hasStat(noZone, "zone_quests_done", nil)).to.equal(false)
			end
		)

		it("une étape de l'intrigue compte pour « Premier chapitre » seulement", function()
			local plan = GameEventMap.plan("questCompleted", { kind = "main" })
			expect(plan ~= nil).to.equal(true)
			expect(hasStat(plan, "main_quests_done", nil)).to.equal(true)
			expect(hasStat(plan, "quests_done", nil)).to.equal(false)
			expect(#plan.quests).to.equal(0)
		end)

		it("refuse une quête rendue de type inconnu ou de zone mal formée", function()
			expect(select(2, GameEventMap.plan("questCompleted", {}))).to.equal("invalid_payload")
			expect(select(2, GameEventMap.plan("questCompleted", { kind = "daily" }))).to.equal(
				"invalid_payload"
			)
			expect(select(2, GameEventMap.plan("questCompleted", { kind = "side", zone = 12 }))).to.equal(
				"invalid_payload"
			)
		end)

		it("une ville découverte compte pour « Hôte de passage »", function()
			local plan = GameEventMap.plan("townVisited", { target = "port_de_mareval" })
			expect(plan ~= nil).to.equal(true)
			expect(hasStat(plan, "towns_visited", nil)).to.equal(true)
			expect(select(2, GameEventMap.plan("townVisited", {}))).to.equal("invalid_payload")
		end)

		it("les services appellent bien ces évènements", function()
			local checks = {
				{ "src/server/services/QuestService.lua", '"questCompleted", { kind = "main" }' },
				{ "src/server/services/NpcService.lua", '"questCompleted"' },
				{ "src/server/services/QuestService.lua", "NpcService.setStoryProvider(storyFor)" },
				{ "src/server/services/WorldService.lua", "monster.vfxId\n\t)" },
				{
					"src/server/services/NpcService.lua",
					"sideQuests.recordKill(state, monsterLevel, species)",
				},
				{ "src/server/services/NpcService.lua", '"townVisited"' },
				{ "src/server/services/ProgressionService.lua", '"levelGained"' },
				{ "src/server/services/ShopService.lua", '"shopPurchase"' },
				{ "src/server/services/CraftingService.lua", "kind = output.kind" },
			}
			for _, check in checks do
				local source = readSource(check[1])
				if source ~= nil then
					expect(contains(source, check[2])).to.equal(true)
				end
			end
		end)

		it(
			"chaque métrique de succès est alimentée ou figure au registre des manques",
			function()
				-- Registre honnête : ces métriques n'ont encore aucun émetteur. Toute métrique nouvellement
				-- branchée doit en sortir ; toute nouvelle métrique sans émetteur doit y entrer.
				local NOT_WIRED = {
					deaths = true, -- DeathService (agent coherence_monde)
					damage_dealt = true,
					damage_taken = true,
					gold_earned = true,
					distance_walked = true,
					market_sales = true,
					class_chosen = true,
					weapons_owned = true,
					legendary_items = true,
					books_obtained = true,
					armor_pieces_worn = true,
					cities_allied = true,
					guild_joined = true,
					party_joined = true,
					intro_seen = true,
					parries = true,
					perfect_dodges = true,
					combo_hits = true,
					destiny_xp = true,
					species_seen = true,
					zones_discovered = true,
					poi_reached = true,
					skill_level_reached = true,
					forge_level_reached = true,
				}
				local wired: { [string]: boolean } = {
					monsters_killed = true,
					bosses_killed = true,
					materials_gathered = true,
					chests_opened = true,
					npc_conversations = true,
					items_crafted = true,
					weapons_forged = true,
					level_reached = true,
					shop_purchases = true,
					consumables_crafted = true,
					quests_done = true,
					main_quests_done = true,
					towns_visited = true,
					places_discovered = true, -- NpcService : « placeReached », première visite
				}
				local unknown: { string } = {}
				for _, achievement in AchievementData.achievements do
					local base = string.match(achievement.metric, "^([^:]+)")
					local family = string.match(achievement.metric, "^(zone_[a-z_]+):") or base
					local ok = wired[base]
						or NOT_WIRED[base]
						or family == "boss_killed"
						or family == "zone_monsters_killed"
						or string.sub(family, 1, 5) == "zone_"
						or string.sub(family, 1, 5) == "boss_"
					if not ok then
						table.insert(unknown, achievement.metric)
					end
				end
				expect(#unknown).to.equal(0)
			end
		)
	end)

	describe("récolte du monde local : matériaux de la région de départ", function()
		it("la région d'un point de la place est une région des niveaux 1 à 30", function()
			-- Sans cela GatherService lisait la région du continent à ces coordonnées (Antique Couronne,
			-- niveaux 180 et plus) : un joueur de niveau 3 récoltait du bois « ancestral ».
			expect(LocalZones.regionAt(0, 250)).to.equal("rives")
			expect(LocalZones.regionAt(-620, 650)).to.equal("rives")
			expect(LocalZones.regionAt(434, -720)).to.equal("champs_de_sel")
			expect(LocalZones.regionAt(100, -1400)).to.equal("champs_de_sel")
		end)

		it("chaque sorte de point donne un matériau de niveau bas dans ces régions", function()
			local seed = 7
			local function rng(): number
				seed = (seed * 16807) % 2147483647
				return seed / 2147483647
			end
			for _, region in { "rives", "champs_de_sel" } do
				for kind in GatherData.kinds do
					local material =
						GatherPlan.pick(GatherData, MaterialData.bySource, kind, region, rng)
					expect(material ~= nil).to.equal(true)
					expect(material.level <= 10).to.equal(true)
				end
			end
		end)

		it("GatherService applique la région locale", function()
			local source = readSource("src/server/services/GatherService.lua")
			if source ~= nil then
				expect(contains(source, "LocalZones.regionAt")).to.equal(true)
			end
		end)
	end)
end
