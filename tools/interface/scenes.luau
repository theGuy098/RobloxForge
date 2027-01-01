--!nocheck
-- États de l'interface à contrôler : chaque scène met les vrais modules du jeu dans une situation (combat, dialogue,
-- page ouverte...) avec des données d'exemple aux noms et aux nombres longs. Rien n'est dessiné ici.
local Faux = require("./faux_roblox")

local Scenes = {}

local BAR = 58 -- barre du haut de Roblox (HudLayout.TOP_BAR)
local function phone(width, height, side, bottom)
	return {
		name = if width == 667 and side > 0
			then `{width}x{height}-bords{side}`
			else `{width}x{height}`,
		width = width,
		height = height,
		touch = true,
		insets = { top = BAR, bottom = bottom, left = side, right = side },
	}
end
local function computer(width, height)
	return {
		name = `{width}x{height}`,
		width = width,
		height = height,
		touch = false,
		insets = { top = BAR, bottom = 0, left = 0, right = 0 },
	}
end

-- Tailles de docs/refonte/INTERFACE_MOBILE.md. Bords : 27 sur Android (mesuré sur le téléphone du créateur),
-- 44 à 59 sur les iPhone à encoche, 21 en bas pour la barre d'accueil.
Scenes.ecrans = {
	phone(640, 360, 0, 0),
	phone(667, 375, 0, 0),
	phone(667, 375, 27, 0),
	phone(740, 360, 27, 0),
	phone(812, 375, 44, 21),
	phone(814, 380, 27, 0), -- téléphone du créateur
	phone(844, 390, 47, 21),
	phone(896, 414, 48, 21),
	phone(915, 412, 27, 0),
	phone(932, 430, 59, 21),
	phone(1024, 768, 0, 0),
	computer(1280, 720),
	computer(1920, 1080),
}

local FEATURES = {
	"settingsScreen",
	"characterSheet",
	"rewards",
	"quests",
	"guide",
	"tutorialHints",
	"dialogue",
	"worldEvents",
	"liveOps",
	"emotes",
	"death",
	"social",
}

local STARTS = {
	"ui/Hud",
	"ui/LootToast",
	"ui/StatusBar",
	"ui/ZoneTitle",
	"ui/BossBar",
	"controllers/ChestController",
	"ui/Minimap",
	"ui/DialoguePanel",
	"controllers/combat/CombatController",
	"ui/CombatHud",
	"ui/SkillBar",
	"ui/ArmorSkillBar",
	"controllers/DialogueController",
	"controllers/DeathController",
	"controllers/EmoteController",
	"controllers/QuestController",
	"ui/TutorialHint",
	"ui/GuideHud",
	"controllers/RewardController",
	"controllers/SocialController",
	"controllers/LiveOpsController",
	"controllers/WorldEventController",
	"ui/WorldEventBanner",
	"controllers/PlayerMomentsController",
}

-- Données d'exemple, au format envoyé par les services (snapshot de chaque service).
local function donnees(w)
	local d = "src/shared/data/"
	local ClassData = w.module(d .. "ClassData.lua")
	local ArmorData = w.module(d .. "ArmorData.lua")
	local WeaponCatalog = w.module(d .. "WeaponCatalog.lua")
	local MaterialData = w.module(d .. "MaterialData.lua")
	local ConsumableData = w.module(d .. "ConsumableData.lua")
	local CraftingData = w.module(d .. "CraftingData.lua")
	local CraftRecipeData = w.module(d .. "CraftRecipeData.lua")
	local RecipeData = w.module(d .. "RecipeData.lua")
	local DestinyData = w.module(d .. "DestinyData.lua")
	local ProgressionData = w.module(d .. "ProgressionData.lua")
	local ItemStats = w.module("src/shared/logic/ItemStats.lua")
	local data = { ArmorData = ArmorData, WeaponCatalog = WeaponCatalog }

	local stats, values = {}, {}
	for index, name in ProgressionData.stats.names do
		stats[name] = 120 + index
		values[name] = 1284.5 + index
	end
	data.player = {
		level = 128,
		xp = 1234567,
		xpRequired = 2345678,
		unspentPoints = 24,
		maxPointsPerStat = 180,
		stats = stats,
		values = values,
		ecus = 98765432,
		introSeen = true,
		respecAllCost = 125000,
		respecOneCost = 42000,
	}

	local books = {}
	for index, class in ClassData.classes do
		if index <= 6 then
			table.insert(books, { id = "livre" .. index, classId = class.id, state = "owned" })
		end
	end
	data.classId = ClassData.classes[1].id
	data.classes =
		{ classId = data.classId, books = books, cooldown = 0, price = ClassData.commonBookPrice }

	local rarities = { "commun", "rare", "epique", "legendaire" }
	local items, equipment = {}, {}
	local function item(id, defId, level, index)
		table.insert(items, {
			id = id,
			defId = defId,
			itemLevel = level,
			rarity = rarities[(index - 1) % 4 + 1],
			power = 12345,
			damaged = false,
			durability = 64,
			upgrade = index % 6,
			variant = level,
		})
	end
	for index, weapon in WeaponCatalog.weapons do
		if index <= 10 then
			item("arme" .. index, weapon.id, weapon.itemLevel, index)
		end
	end
	local worn = 0
	for index, piece in ArmorData.pieces do
		if worn < 24 and index % 7 == 1 then
			worn += 1
			item("piece" .. worn, piece.id, piece.level, worn)
			if equipment[piece.slot] == nil then
				equipment[piece.slot] = "piece" .. worn
			end
		end
	end
	local materials, stock = {}, {}
	for index, material in MaterialData.materials do
		if index <= 24 then
			table.insert(materials, { id = material.id, count = 1234, sellValue = 5678 })
			stock[material.id] = 1234
		end
	end
	local recipes = {}
	for index, recipe in RecipeData.recipes do
		if index <= 12 then
			table.insert(recipes, {
				id = recipe.id,
				output = recipe.output,
				inputs = recipe.inputs,
				failureChance = 0.12,
			})
		end
	end
	local offers = {}
	for index, weapon in WeaponCatalog.weapons do
		if index <= 6 then
			table.insert(
				offers,
				{ id = weapon.id, name = weapon.name, category = weapon.category, price = 123456 }
			)
		end
	end
	data.forge = {
		forgeLevel = 42,
		forgeLevels = ItemStats.forgeLevels(42),
		playerLevel = 128,
		forgeXp = 12345,
		xpToNext = 23456,
		materials = materials,
		items = items,
		recipes = recipes,
		ecus = 98765432,
		equippedWeaponId = "arme1",
		equipment = equipment,
		shop = offers,
		failureChance = 0.12,
	}

	local skills, owned, craft, shop = {}, {}, {}, {}
	for _, activity in CraftingData.activities do
		skills[activity] = { level = 58, xp = 12345, xpToNext = 23456 }
	end
	for index, consumable in ConsumableData.consumables do
		if index <= 10 then
			table.insert(owned, { id = consumable.id, count = 1234 })
		end
		table.insert(shop, { id = consumable.id, price = consumable.price })
	end
	for _, recipe in CraftRecipeData.recipes do
		table.insert(craft, {
			id = recipe.id,
			station = recipe.station,
			level = recipe.level,
			inputs = recipe.inputs,
			output = recipe.output,
		})
	end
	data.crafting = {
		skills = skills,
		consumables = owned,
		materials = materials,
		recipes = craft,
		shop = shop,
		ecus = 98765432,
	}

	local branches, bonuses = {}, {}
	for _, track in DestinyData.tracks do
		branches[track.id] = { level = 37, xp = 12345, need = 23456 }
	end
	for _, kind in DestinyData.bonusKinds do
		bonuses[kind] = 0.125
	end
	data.destiny = { branches = branches, bonuses = bonuses, specialization = {} }

	-- Marché : les mêmes marchandises que le sac.
	local marketOffers, inventory, listings, orders = {}, {}, {}, {}
	for index, material in materials do
		if index <= 12 then
			local line = {
				itemKey = material.id,
				bestSell = 1234567,
				bestBuy = 1234000,
				sellQuantity = 12345,
				buyQuantity = 6789,
			}
			table.insert(marketOffers, line)
			local mine = table.clone(line)
			mine.count = 1234
			table.insert(inventory, mine)
			table.insert(listings, {
				id = "o" .. index,
				seq = index,
				side = if index % 2 == 0 then "sell" else "buy",
				owner = index == 3,
				itemKey = material.id,
				remaining = 1234,
				unitPrice = 1234567,
				expiresIn = 86400,
			})
			if index <= 4 then
				table.insert(orders, {
					id = "m" .. index,
					seq = index,
					side = if index % 2 == 0 then "sell" else "buy",
					itemKey = material.id,
					remaining = 1234,
					unitPrice = 1234567,
					expiresIn = 86400,
				})
			end
		end
	end
	data.market = {
		inCity = true,
		cityId = "brechemoulin",
		elsewhere = {},
		ecus = 98765432,
		load = 123.4,
		capacity = 250,
		classId = data.classId,
		vip = false,
		orderCount = 4,
		maxOrders = 10,
		offers = marketOffers,
		listings = listings,
		inventory = inventory,
		orders = orders,
		depositEcus = 1234567,
		deposit = { { itemKey = materials[1].id, count = 1234, acceptable = 1200 } },
	}

	-- Boutique d'un marchand : mêmes calculs que ShopService.
	local Shop = w.module("src/shared/logic/Shop.lua")
	local ShopData = w.module(d .. "ShopData.lua")
	local NpcData = w.module(d .. "NpcData.lua")
	for _, npc in NpcData.npcs do
		if npc.role == "marchand" and data.shop == nil then
			local rows = {}
			local list = Shop.offers({
				data = ShopData,
				consumables = ConsumableData.consumables,
				materials = {},
				weapons = WeaponCatalog.weapons,
				categories = WeaponCatalog.categories,
				armor = ArmorData.pieces,
				priceMultiplier = w.module(d .. "EquipmentData.lua").priceMultiplier,
				materialValue = function()
					return 10
				end,
			}, npc.id, npc.name, 20, 12, 128)
			for _, offer in list do
				local row = table.clone(offer)
				row.bought = 1
				table.insert(rows, row)
			end
			data.shop = {
				npcId = npc.id,
				name = npc.name,
				profile = ShopData.profiles[Shop.profile(ShopData, npc.id, npc.name)].label,
				offers = rows,
				restockSeconds = 45296,
				ecus = 98765432,
			}
		end
	end

	-- Quêtes : les plus longs titres du jeu.
	local SideQuestData = w.module(d .. "SideQuestData.lua")
	local quests = table.clone(SideQuestData.quests)
	table.sort(quests, function(a, b)
		return #a.title > #b.title
	end)
	local journal = {}
	for index = 1, 12 do
		table.insert(journal, {
			id = quests[index].id,
			source = if index == 1 then "main" elseif index < 9 then "side" else "periodic",
			title = quests[index].title,
			level = 100 + index,
			status = if index < 6 then "active" elseif index < 10 then "available" else "done",
			label = "Rapporter les fragments de la cloche fêlée au passeur de Brèchemoulin avant la nuit",
			count = 1234,
			required = 5678,
			period = if index >= 9 then "daily" else nil,
			xp = 123456,
			ecus = 98765,
			ready = index == 2,
			training = index == 3,
		})
	end
	function data.questState(guide, hint)
		return {
			tutorial = {
				finished = hint == nil,
				skipped = false,
				stage = if hint then "hint" else "done",
				hint = hint,
				canSkipStep = true,
				step = hint,
			},
			journal = journal,
			trackedId = journal[1].id,
			messages = {},
			guide = if guide
				then {
					label = journal[1].label,
					title = journal[1].title,
					target = { x = 2400, z = -1800 },
					places = {},
					level = { kind = "above", level = 128 },
				}
				else nil,
		}
	end
	data.quests = quests
	return data
end

function Scenes.ouvre(ecran, langue)
	local w = Faux.monde(ecran)
	w.langue = langue
	w.retouches["src/shared/data/ServerConfig.lua"] = function(config)
		for _, name in FEATURES do
			config.features[name] = true
		end
	end
	w.retouches["src/shared/data/Strings.lua"] = function(strings)
		strings.setLanguage(langue)
	end
	local data
	w.fait(function()
		data = donnees(w)
	end)
	assert(#w.errors == 0, w.errors[1])
	w.donnees = data
	w.reponses.GetPlayerState = data.player
	w.reponses.GetClassState = data.classes
	w.reponses.GetForgeState = data.forge
	w.reponses.GetCraftingState = data.crafting
	w.reponses.GetDestinyState = data.destiny
	w.reponses.GetMarketState = data.market
	w.reponses.ShopOpen = { ok = true, shop = data.shop }
	w.player:SetAttribute("ArsenalAccess", true)
	w.player:SetAttribute("EnergyRatio", 1)
	w.fait(function()
		w.module("src/client/controllers/State.lua").start()
	end)
	for _, name in STARTS do
		w.fait(function()
			w.module("src/client/" .. name .. ".lua").start()
		end)
	end
	w.character:SetAttribute("WeaponId", "arme1")
	w.character:SetAttribute(
		"WeaponCategory",
		w.module("src/shared/data/WeaponCatalog.lua").weapons[1].category
	)
	w.character:SetAttribute("Sheathed", true)
	w.pages = w.module("src/client/ui/PageManager.lua")
	w.horsVue = false
	local camera = w.env.workspace.CurrentCamera
	camera.WorldToViewportPoint = function()
		return w.env.Vector3.new(ecran.width / 2, ecran.height / 2, 10), not w.horsVue
	end
	w.avance(9, 0.15)
	return w
end

-- Objet affiché portant ce nom ou ce texte (le premier trouvé).
function Scenes.trouve(w, test)
	w.layout()
	for _, entry in w.ecrans do
		if entry.gui.Enabled then
			for _, item in entry.items do
				if test(item.node) then
					return item.node
				end
			end
		end
	end
	return nil
end

function Scenes.clique(w, wanted)
	local node = Scenes.trouve(w, function(node)
		return node:IsA("GuiButton")
			and (node.Name == wanted or (node:IsA("TextButton") and node.Text == wanted))
	end)
	assert(node ~= nil, "bouton introuvable : " .. wanted)
	w.fire(node, "Activated")
	w.avance(0.5)
end

local list = {}
Scenes.liste = list
local function scene(name, run, options)
	local entry = options or {}
	entry.name, entry.run = name, run
	table.insert(list, entry)
end

local function blesse(w, health)
	w.humanoid.Health = health
	w.fire(w.humanoid, "HealthChanged", health)
end

-- Remet l'écran de jeu au repos entre deux scènes.
function Scenes.repos(w)
	w.fait(function()
		w.pages.dismiss()
		w.module("src/client/ui/DialoguePanel.lua").close()
		w.module("src/client/controllers/DialogueController.lua").forget()
	end)
	w.horsVue = false
	w.character:SetAttribute("Sheathed", true)
	blesse(w, 100)
	w.player:SetAttribute("EnergyRatio", 1)
	local greybox = w.env.workspace:FindFirstChild("Greybox")
	if greybox then
		greybox:Destroy()
	end
	w.envoie("StateChanged", w.donnees.player)
	w.envoie("QuestState", w.donnees.questState(false, nil))
	w.envoie("WorldEventState", { boss = {}, seasons = {} })
	w.avance(9, 0.15)
end

scene("exploration", function() end, { vide = true })
scene("quete_suivie", function(w)
	w.horsVue = true
	w.envoie("QuestState", w.donnees.questState(true, nil))
	w.avance(1)
end)
scene("combat", function(w)
	w.character:SetAttribute("Sheathed", false)
	w.player:SetAttribute("EnergyRatio", 0.5)
	blesse(w, 34)
	w.avance(1.5)
end)
scene("recharges", function(w)
	w.character:SetAttribute("Sheathed", false)
	blesse(w, 34)
	w.reponses.UseSkill = { ok = true, resource = 50, cooldown = 128 }
	w.reponses.UseArmorSkill = { ok = true, cooldown = 128 }
	local controller = w.module("src/client/controllers/combat/CombatController.lua")
	local before = controller.cooldown
	controller.cooldown = function()
		return 128, 200
	end
	w.avance(1.5)
	for _, name in { "SkillBar", "ArmorSkillBar" } do
		for _, node in w.playerGui:FindFirstChild(name):GetDescendants() do
			if node:IsA("GuiButton") then
				w.fire(node, "Activated")
				w.avance(0.1)
			end
		end
	end
	w.avance(0.5)
	controller.cooldown = before
end)
scene("niveau_un", function(w)
	w.character:SetAttribute("Sheathed", false)
	local low = table.clone(w.donnees.player)
	low.level = 1
	w.envoie("StateChanged", low)
	blesse(w, 34)
	w.avance(1.5)
end)
scene("combat_et_quete", function(w)
	w.horsVue = true
	w.envoie("QuestState", w.donnees.questState(true, nil))
	w.character:SetAttribute("Sheathed", false)
	blesse(w, 34)
	w.avance(1.5)
end)
scene("combat_boss_et_butin", function(w)
	w.character:SetAttribute("Sheathed", false)
	blesse(w, 34)
	local box = w.env.Instance.new("Folder")
	box.Name = "Greybox"
	local boss = w.env.Instance.new("Part")
	boss.Position = w.env.Vector3.new(5, 5, 5)
	for key, value in
		{
			Boss = true,
			Health = 1234567,
			MaxHealth = 2345678,
			Level = 128,
			DisplayName = "Morvane, la Reine des Braises éteintes",
		}
	do
		boss:SetAttribute(key, value)
	end
	boss.Parent = box
	box.Parent = w.env.workspace
	w.avance(1)
	Scenes.butin(w)
	w.avance(0.6)
end)
function Scenes.butin(w)
	local ArmorData = w.donnees.ArmorData
	w.envoie("LootReceived", {
		source = "boss",
		ecus = 1234567,
		materials = {
			{ id = w.donnees.forge.materials[1].id, count = 1234 },
			{ id = w.donnees.forge.materials[2].id, count = 12 },
		},
		items = {
			{ defId = ArmorData.pieces[1].id, rarity = "legendaire" },
			{ defId = ArmorData.pieces[2].id, rarity = "epique" },
		},
		full = true,
	})
end
scene("butin", function(w)
	Scenes.butin(w)
	w.avance(0.6)
end)
scene("indice_tutoriel", function(w)
	w.envoie(
		"QuestState",
		w.donnees.questState(false, {
			id = "combat",
			title = "Apprendre à se battre avec l'arme de son choix",
			pc = "Cliquez pour attaquer, puis esquivez avec la touche A quand la créature se prépare à frapper.",
			touch = "Touchez Attaque, puis Esquive quand la créature se prépare à frapper.",
		})
	)
	w.avance(1)
end)
scene("tout_arrive_a_la_fois", function(w)
	w.horsVue = true
	w.envoie(
		"QuestState",
		w.donnees.questState(
			true,
			{ id = "combat", title = "Combattre", pc = "Frappez.", touch = "Touchez Attaque." }
		)
	)
	w.envoie("WorldEventState", {
		boss = {
			{
				name = "Morvane, la Reine des Braises éteintes",
				phase = "apparition",
				minutesLeft = 12,
			},
		},
		seasons = {},
	})
	Scenes.butin(w)
	blesse(w, 34)
	w.avance(1.5)
end)
scene("evenement", function(w)
	w.envoie("WorldEventState", {
		boss = {
			{
				name = "Morvane, la Reine des Braises éteintes",
				phase = "apparition",
				minutesLeft = 12,
			},
		},
		seasons = {},
	})
	w.avance(1)
end)
scene("zone", function(w)
	w.fait(function()
		w.module("src/client/ui/DialoguePanel.lua")
			.notify("Vous arrivez à Brèchemoulin, 1 234 écus de péage.")
	end)
	w.avance(0.5)
end)
scene("menu", function(w)
	w.fait(function()
		w.module("src/client/ui/MarkMenu.lua").press("menu", 60, 100)
		w.module("src/client/ui/MarkMenu.lua").release()
	end)
	w.avance(1)
end, { menu = true })
scene("emotes", function(w)
	w.fait(function()
		w.module("src/client/ui/MarkMenu.lua").press("emotes", 60, 100)
		w.module("src/client/ui/MarkMenu.lua").release()
	end)
	w.avance(1)
end, { menu = true })

local function parole(w, more)
	local quests = w.donnees.quests
	local view = {
		npcId = w.donnees.shop.npcId,
		name = "Maître Aldebert de Hautecombe",
		place = "Brèchemoulin",
		job = "Marchand de curiosités et passeur de la rive nord",
		text = "Vous voilà enfin. La cloche s'est fêlée cette nuit, et personne au village n'ose monter voir ce qui l'a frappée. Si vous y allez, emportez une lanterne : l'escalier n'a plus de rampe.",
		quests = {
			{
				id = quests[1].id,
				title = quests[1].title,
				objective = "Rapporter 12 fragments de la cloche",
				status = "available",
				xp = 123456,
				ecus = 98765,
				level = 12,
			},
			{
				id = quests[2].id,
				title = quests[2].title,
				objective = "Vaincre 24 gélatins",
				status = "active",
				xp = 123456,
				ecus = 98765,
				level = 12,
			},
		},
		choices = {
			{
				label = "Parlez-moi de la cloche et de ceux qui l'ont fondue autrefois.",
				next = "a",
			},
			{ label = "Au revoir." },
		},
		shop = true,
		forge = true,
		destinations = { { id = "a", name = "Port-Mareval", km = 12.4, cost = 12345 } },
		ecus = 98765432,
		position = w.env.Vector3.new(0, 5, 0),
	}
	w.envoie("NpcOpen", view)
	w.avance(0.6)
	if more then
		w.fire(
			Scenes.trouve(w, function(node)
				return node:IsA("TextButton") and string.find(node.Text, "›") ~= nil
			end),
			"Activated"
		)
		w.avance(0.4)
	end
end
scene("dialogue", function(w)
	parole(w, false)
end, { fenetre = true })
scene("dialogue_reponses", function(w)
	parole(w, true)
end, { fenetre = true })
scene("dialogue_histoire", function(w)
	w.envoie("DialogueNode", {
		ok = true,
		node = "debut",
		npcId = w.donnees.shop.npcId,
		npc = w.donnees.shop.npcId,
		speaker = "Maître Aldebert de Hautecombe",
		text = "La cloche s'est fêlée cette nuit. Personne n'ose monter voir ce qui l'a frappée, et moi, je suis trop vieux pour l'escalier. Vous iriez ?",
		position = w.env.Vector3.new(0, 5, 0),
		options = {
			{
				exit = false,
				index = 1,
				text = "J'y vais tout de suite. Donnez-moi votre lanterne et la clé du clocher.",
			},
			{
				exit = false,
				index = 2,
				text = "Qu'est-ce qui pourrait fêler une cloche de cette taille ?",
			},
			{
				exit = false,
				index = 3,
				text = "Je ne suis pas assez payé pour monter là-haut en pleine nuit.",
			},
			{ index = 4, text = "Au revoir.", exit = true },
		},
	})
	w.avance(0.6)
end, { fenetre = true })

local function page(id, after, suffix)
	scene("page_" .. id .. (suffix or ""), function(w)
		w.fait(function()
			if id == "shop" then
				w.module("src/client/ui/pages/ShopPage.lua").open(w.donnees.shop.npcId)
			else
				w.pages.open(id)
			end
		end)
		w.avance(0.8)
		if after then
			after(w)
		end
	end, { fenetre = true, page = id })
end
page("inventory")
page("character")
page("classes")
page("destiny")
page("quests")
page("achievements")
page("characterSheet")
page("forge")
page("workshop")
page("shop")
page("market")
page("arsenal")
scene("carte", function(w)
	w.fait(function()
		w.module("src/client/ui/Minimap.lua").open()
	end)
	w.avance(1)
end, { fenetre = true })
scene("reglages", function(w)
	w.fait(function()
		w.module("src/client/ui/SettingsScreen.lua").open()
	end)
	w.avance(0.8)
end, { fenetre = true })
scene("fenetre_or", function(w)
	w.fait(function()
		w.module("src/client/ui/GoldWindow.lua").show({
			title = "La marque s'est réveillée",
			text = "Quelqu'un a prononcé votre nom sous la cloche. Il connaît le jour où vous l'avez oublié.",
			choices = { { text = "Écouter la voix" }, { text = "Refermer la main" } },
			urgent = true,
		})
	end)
	w.avance(2)
end, { fenetre = true })
scene("recompense_du_jour", function(w)
	w.envoie("DailyRewardState", {
		streak = 6,
		lastClaimDay = 0,
		claimable = true,
		secondsUntilNext = 3600,
		reward = {
			ecus = 1234567,
			materials = {
				[w.donnees.forge.materials[1].id] = 1234,
				[w.donnees.forge.materials[2].id] = 12,
			},
		},
	})
	w.avance(1)
end, { fenetre = true })
scene("nouveautes", function(w)
	w.fait(function()
		local notes = w.module("src/shared/data/PatchNotesData.lua")
		local versions = {}
		for _, note in notes do
			table.insert(versions, note.version)
		end
		w.module("src/client/ui/PatchNotesPopup.lua").show(versions, 2, function() end)
	end)
	w.avance(1)
end, { fenetre = true })
scene("mort", function(w)
	w.envoie("DeathState", { phase = "dead", seconds = 5 })
	blesse(w, 0)
	w.fire(w.humanoid, "Died")
	w.avance(1)
end)
scene("titre", function(w)
	w.fait(function()
		w.module("src/client/ui/MainMenu.lua").show(function() end)
	end)
	w.avance(4)
end, { fenetre = true, titre = true })

return Scenes
