--!strict
-- Forge côté serveur. Deux voies : la forge libre (matériaux envoyés, sans recette : niveau et rareté
-- tirés, arme choisie dans la catégorie) et les recettes historiques (Craft). Achat chez le forgeron
-- (armes communes les plus simples). Équipement d'une arme possédée. Toute la logique vient de
-- shared/logic ; ce service applique le résultat au profil et prévient le client.

local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Catalog = require(Shared.logic.Catalog)
local ClassData = require(Shared.data.ClassData)
local Classes = require(Shared.logic.Classes)
local DataSchema = require(Shared.logic.DataSchema)
local EquipmentData = require(Shared.data.EquipmentData)
local Forge = require(Shared.logic.Forge)
local ForgeGestesData = require(Shared.data.ForgeGestesData)
local MaterialData = require(Shared.data.MaterialData)
local Melt = require(Shared.logic.Melt)
local ProgressionData = require(Shared.data.ProgressionData)
local RecipeData = require(Shared.data.RecipeData)
local ServerAssignment = require(Shared.logic.ServerAssignment)
local ServerConfig = require(Shared.data.ServerConfig)
local Smithing = require(Shared.logic.Smithing)
local Stats = require(Shared.logic.Stats)
local StatsAuto = require(Shared.logic.StatsAuto)
local WeaponCatalog = require(Shared.data.WeaponCatalog)
local ArmorData = require(Shared.data.ArmorData)
local DestinyService = require(script.Parent.DestinyService)
local ForgeFeux = require(script.Parent.ForgeFeux)
local TradeGel = require(script.Parent.TradeGel)
local Loot = require(Shared.logic.Loot)
local ItemStats = require(Shared.logic.ItemStats)
local ItemHistory = require(Shared.logic.ItemHistory)
local AuditLog = require(script.Parent.AuditLog)
local DataService = require(script.Parent.Parent.persistence.DataService)
local GameEvents = require(script.Parent.GameEvents)
local LoadoutService = require(script.Parent.LoadoutService)
local RemoteService = require(script.Parent.Parent.remotes.RemoteService)
local SuccesEnvois = require(script.Parent.SuccesEnvois)

local forge = Forge.new(EquipmentData)
local catalog = Catalog.new(WeaponCatalog, MaterialData, RecipeData)
local classes = Classes.new(ClassData, ProgressionData.stats.affinity)
local stats =
	Stats.new(ProgressionData.stats, ProgressionData.advancements, ProgressionData.economy)

local random = Random.new()

local FORGE_TAG = "Forge"
-- Enclumes de la carte de la refonte : attaches étiquetées par l'agent `pose`, nommées d'après leur usage.
local MAP_POINT_TAG = "PointCarte"
local MAP_ANVIL = "enclume"
local FORGE_RANGE = 12
local FORGE_RANGE_TOLERANCE = 6
local DEBUG_MATERIAL_AMOUNT = 50
local EQUIPMENT_SLOTS = 1 -- un seul emplacement équipable pour l'instant : l'arme

local materialLevel: { [string]: number } = {}
local materialFamily: { [string]: string } = {}
local materialStats: { [string]: { [string]: number } } = {}
local lootMaterials: { { id: string, level: number, rarity: string?, boss: boolean? } } = {}
for _, material in MaterialData.materials do
	materialLevel[material.id] = material.level
	materialFamily[material.id] = material.family
	materialStats[material.id] = material.stats
	table.insert(lootMaterials, {
		id = material.id,
		level = material.level,
		rarity = material.rarity,
		boss = material.boss,
	})
end
-- Forge d'armure : catégories « armure_<emplacement> » à côté des catégories d'armes.
local ARMOR_PREFIX = "armure_"

local weaponById: { [string]: any } = {}
for _, weapon in WeaponCatalog.weapons do
	weaponById[weapon.id] = weapon
end

local shopOffers = Smithing.shopOffers(WeaponCatalog.weapons, WeaponCatalog.categories)

local ForgeService = {}
ForgeService.forgeTag = FORGE_TAG

-- Drapeau `forgeGestes` allumé : une arme que les cinq gestes savent faire ne se crée plus ici (les arcs, arbalètes
-- et bâtons, si). Les armes trouvées (butin, coffres, boss, marchands) restent : plan §15.1.
local function gestesSeuls(): boolean
	return (ServerConfig.features :: any).forgeGestes == true
end
local function categorieRefusee(category: string): boolean
	return gestesSeuls() and table.find(ForgeGestesData.armes, category) ~= nil
end
local function armeRefusee(defId: string): boolean
	local weapon = weaponById[defId]
	return weapon ~= nil and categorieRefusee(weapon.category)
end

-- L'objet fabriqué porte le nom de son artisan (PD §15.5).
local function sign(player: Player, item: any)
	ItemHistory.sign(item, player.DisplayName, os.time() // 86400)
end

-- Enclume à portée du joueur (pièce ou attache), ou nil.
local function nearestForge(player: Player): Instance?
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if root == nil or not root:IsA("BasePart") then
		return nil
	end
	local best: Instance?, bestGap = nil, FORGE_RANGE + FORGE_RANGE_TOLERANCE
	local function consider(station: Instance, position: Vector3)
		local gap = (position - root.Position).Magnitude
		if gap <= bestGap then
			best, bestGap = station, gap
		end
	end
	for _, station in CollectionService:GetTagged(FORGE_TAG) do
		if station:IsA("BasePart") then
			consider(station, station.Position)
		end
	end
	for _, point in CollectionService:GetTagged(MAP_POINT_TAG) do
		if point.Name == MAP_ANVIL and point:IsA("Attachment") then
			consider(point, point.WorldPosition)
		end
	end
	return best
end
ForgeService.nearestForge = nearestForge

local function isNearForge(player: Player): boolean
	return nearestForge(player) ~= nil
end

-- Les coffres de ville comptent dans le plafond : au-delà, la sauvegarde serait refusée.
local function isInventoryFull(data: DataService.PlayerData): boolean
	return DataSchema.bagCount(data) >= DataSchema.MAX_ITEMS
end

-- Vrai si le joueur a promis dans un échange une partie de ce qu'on veut lui prendre.
local function promis(
	player: Player,
	data: DataService.PlayerData,
	id: string,
	count: number
): boolean
	local gele = TradeGel.frozenQuantity(player, "material:" .. id)
	return gele > 0 and (data.materials[id] or 0) - gele < count
end

-- Bonus de forge de la classe : classe de métier ou de domaine "tout" (légendaire : bonus de forge).
local function classBonus(classId: string?): number
	return forge.classBonus(classes.forgeBonusKind(classId))
end

-- Recalcule le score d'équipement du matchmaking à partir de l'arme réellement équipée.
local function refreshEquipmentScore(data: DataService.PlayerData)
	local rarities = {}
	local equipped = if data.equippedWeaponId then data.items[data.equippedWeaponId] else nil
	if equipped ~= nil then
		table.insert(rarities, equipped.rarity)
	end
	for _, uid in (data.equipment or {}) :: { [string]: string } do
		local worn = data.items[uid]
		if worn ~= nil then
			table.insert(rarities, worn.rarity)
		end
	end
	data.matchmaking.equipmentScore =
		ServerAssignment.equipmentScore(EquipmentData.rarityOrder, rarities, EQUIPMENT_SLOTS)
end

-- Score de stats de forge (0 à 1) : Concentration 70 %, Intelligence 30 %, rapporté au plafond.
local function statScore(data: DataService.PlayerData): number
	local cap = if StatsAuto.converti(data)
		then StatsAuto.maximum(data.level)
		else stats.maxPointsPerStat(data.level)
	if cap <= 0 then
		return 0
	end
	local points = StatsAuto.stats(data)
	local weighted = EquipmentData.forge.concentrationWeight * (points.Concentration or 0)
		+ EquipmentData.forge.intelligenceWeight * (points.Intelligence or 0)
	return math.clamp(weighted / cap, 0, 1)
end

local function context(data: DataService.PlayerData): (number, number, number)
	local effective = forge.effectiveForge(data.forgeLevel, classBonus(data.classId), 0)
	return effective, statScore(data), classes.affinity(data.classId, "craft")
end

-- Forge effective, score de stats et affinité : aussi pour la forge en cinq gestes.
ForgeService.context = context
ForgeService.forge = forge

local function variantOf(defId: string): number
	local piece = ArmorData.byId[defId]
	if piece then
		return piece.level
	end
	local weapon = weaponById[defId]
	return if weapon then weapon.itemLevel else 1
end

local function offres(): { any }
	local list = {}
	for _, offer in shopOffers do
		if not armeRefusee(offer.id) then
			table.insert(list, offer)
		end
	end
	return list
end

local function snapshot(data: DataService.PlayerData): { [string]: any }
	local effective, score, affinity = context(data)
	local materials = {}
	for id, count in data.materials do
		if count > 0 then
			table.insert(materials, { id = id, count = count })
		end
	end
	table.sort(materials, function(a, b)
		return a.id < b.id
	end)
	local items = {}
	for id, item in data.items do
		table.insert(items, {
			id = id,
			defId = item.defId,
			itemLevel = item.itemLevel,
			rarity = item.rarity,
			-- Puissance affichée : l'artisan et l'amélioration comptent.
			power = item.power * ItemStats.itemBonus(item),
			damaged = item.damaged,
			durability = item.durability,
			smithName = item.smithName,
			quality = item.quality,
			givenName = item.givenName,
			history = item.history,
			upgrade = item.upgrade,
			storyItem = item.storyItem,
			-- Chef-d'œuvre : rang chez l'artisan et numéro de série, absents des autres pièces.
			chef = item.chef,
			serie = item.serie,
			-- Qualités d'une lame faite en cinq gestes, calculées ici : le client ne connaît pas tous les feux.
			lame = ForgeFeux.regles.fiche(item),
			variant = variantOf(item.defId),
		})
	end
	table.sort(items, function(a, b)
		return a.id < b.id
	end)
	local recipes = {}
	for _, recipe in catalog.recipes() do
		if armeRefusee(recipe.output) then
			continue
		end
		table.insert(recipes, {
			id = recipe.id,
			output = recipe.output,
			inputs = recipe.inputs,
			failureChance = forge.failureChance(effective, recipe.level, score, affinity),
		})
	end
	return {
		forgeLevel = data.forgeLevel,
		forgeLevels = ItemStats.forgeLevels(data.forgeLevel),
		playerLevel = data.level,
		forgeXp = data.forgeXp,
		xpToNext = forge.xpToNext(data.forgeLevel),
		materials = materials,
		items = items,
		recipes = recipes,
		ecus = data.ecus,
		equippedWeaponId = data.equippedWeaponId,
		equipment = data.equipment or {},
		shop = offres(),
		failureChance = forge.failureChance(effective, 1, score, affinity),
	}
end

local function push(player: Player, data: DataService.PlayerData)
	RemoteService.push(player, "ForgeChanged", snapshot(data))
end

-- Ajoute des matériaux (butin, achat, démontage). Renvoie false si le matériau est inconnu.
function ForgeService.addMaterial(player: Player, materialId: string, count: number): boolean
	local data = DataService.get(player)
	if
		data == nil
		or catalog.material((ItemStats.parseMaterialKey(materialId))) == nil
		or count < 1
	then
		return false
	end
	local wanted = (data.materials[materialId] or 0) + count
	data.materials[materialId] = math.min(DataSchema.LIMITS.counter, wanted)
	if wanted > DataSchema.LIMITS.counter then
		AuditLog.record("reward_cut", {
			userId = player.UserId,
			material = materialId,
			count = wanted - DataSchema.LIMITS.counter,
		}, "warn")
	end
	push(player, data)
	return true
end

-- Tire une rareté d'équipement avec les mêmes probabilités que la forge du joueur.
function ForgeService.rollRarity(player: Player): string
	local data = DataService.get(player)
	local effective = if data then context(data) else 0
	return forge.rollRarity(effective, function()
		return random:NextNumber()
	end)
end

local lootContext: Loot.Context = {
	weapons = WeaponCatalog.weapons,
	categories = WeaponCatalog.categories,
	armor = ArmorData.pieces,
	materials = lootMaterials,
}
ForgeService.lootContext = lootContext

-- Donne un équipement tiré par Loot (arme ou armure). Renvoie false si le sac est plein.
function ForgeService.grantDrop(player: Player, drop: Loot.Drop): boolean
	local data = DataService.get(player)
	if data == nil or isInventoryFull(data) then
		return false
	end
	data.items[HttpService:GenerateGUID(false)] = {
		defId = drop.defId,
		itemLevel = drop.itemLevel,
		rarity = drop.rarity,
		power = ItemStats.power(drop.itemLevel, drop.rarity, drop.variant or 1),
		damaged = false,
		-- Objet trouvé : 20 à 60, les artisans font mieux (guide §7.2).
		quality = if gestesSeuls() then random:NextInteger(20, 60) else nil,
	}
	push(player, data)
	pcall(SuccesEnvois.objets, player, data, drop)
	return true
end

function ForgeService.pushInitial(player: Player)
	local data = DataService.get(player)
	if data ~= nil then
		push(player, data)
	end
end

-- Forge libre : aucune recette. Les matériaux donnent le niveau visé, la forge et le savoir-faire
-- donnent la rareté, et une catégorie techniques relève le niveau visé.
local function forgeFree(
	player: Player,
	category: string,
	text: string,
	requestedLevel: number?
): any
	local data = DataService.get(player)
	if data == nil then
		return nil
	end
	if not isNearForge(player) then
		return { ok = false, reason = "too_far", state = snapshot(data) }
	end
	local armorSlot = if string.sub(category, 1, #ARMOR_PREFIX) == ARMOR_PREFIX
		then string.sub(category, #ARMOR_PREFIX + 1)
		else nil
	if armorSlot ~= nil then
		if not table.find(ArmorData.slots, armorSlot) then
			return { ok = false, reason = "unknown_category", state = snapshot(data) }
		end
	elseif not table.find(WeaponCatalog.categories, category) then
		return { ok = false, reason = "unknown_category", state = snapshot(data) }
	end
	if armorSlot == nil and categorieRefusee(category) then
		return { ok = false, reason = "forge_gestes", state = snapshot(data) }
	end
	if isInventoryFull(data) then
		return { ok = false, reason = "inventory_full", state = snapshot(data) }
	end
	local list = Smithing.parseMaterials(text)
	if list == nil then
		return { ok = false, reason = "invalid_materials", state = snapshot(data) }
	end
	local families: { [string]: number } = {}
	local used = {}
	for _, entry in list do
		local baseId, materialRarity = ItemStats.parseMaterialKey(entry.id)
		if materialLevel[baseId] == nil then
			return { ok = false, reason = "unknown_material", state = snapshot(data) }
		end
		if (data.materials[entry.id] or 0) < entry.count then
			return { ok = false, reason = "not_enough_materials", state = snapshot(data) }
		end
		if promis(player, data, entry.id, entry.count) then
			return { ok = false, reason = "in_trade", state = snapshot(data) }
		end
		table.insert(used, {
			stats = materialStats[baseId],
			level = materialLevel[baseId],
			rarity = materialRarity,
			count = entry.count,
		})
		families[materialFamily[baseId]] = (families[materialFamily[baseId]] or 0) + entry.count
	end
	-- Des matériaux bien adaptés à la pièce donnent un peu plus de forge effective (5 % au plus).
	local analysis = Smithing.analyse(category, used)
	local effective, score, affinity = context(data)
	local itemLevel = ItemStats.clampForgeLevel(requestedLevel, data.forgeLevel)
	-- Fonte ouverte (atelier) : une pièce demande au moins autant de matériaux que sa fonte en rendrait, sinon forger
	-- puis fondre en fabriquerait sans fin.
	if (ServerConfig.features :: any).atelier == true then
		local total = 0
		for _, entry in list do
			total += entry.count
		end
		if total < Melt.units({ itemLevel = itemLevel, rarity = "commun" }) then
			return { ok = false, reason = "not_enough_materials", state = snapshot(data) }
		end
	end
	local target = forge.itemLevel(analysis.level, data.forgeLevel)
		+ (Smithing.hardness[category] or 0)

	-- Les matériaux sont consommés dans tous les cas (réussite ou échec).
	for _, entry in list do
		data.materials[entry.id] -= entry.count
	end
	if random:NextNumber() < forge.failureChance(effective, target, score, affinity) then
		AuditLog.record(
			"forge_free",
			{ userId = player.UserId, category = category, failed = true }
		)
		push(player, data)
		return { ok = false, reason = "failed", state = snapshot(data) }
	end

	local rarity = forge.rollRarity(
		(effective + analysis.rarityBonus) * analysis.quality,
		function()
			return random:NextNumber()
		end
	)
	if armorSlot ~= nil then
		-- Armure : la matière (tissu, cuir, plaque) suit les matériaux envoyés, le niveau aussi.
		local piece = Smithing.pickArmor(
			ArmorData.pieces,
			armorSlot,
			Smithing.armorMaterial(families),
			target,
			function()
				return random:NextNumber()
			end
		)
		if piece == nil then
			return { ok = false, reason = "no_weapon", state = snapshot(data) }
		end
		local armorId = HttpService:GenerateGUID(false)
		data.items[armorId] = {
			defId = piece.id,
			itemLevel = itemLevel,
			rarity = rarity,
			power = ItemStats.power(itemLevel, rarity, piece.level),
			damaged = false,
		}
		sign(player, data.items[armorId])
		local aLevel, aXp =
			forge.addForgeXp(data.forgeLevel, data.forgeXp, forge.xpForItem(itemLevel, rarity))
		data.forgeLevel, data.forgeXp = aLevel, aXp
		AuditLog.record("forge_free", {
			userId = player.UserId,
			category = category,
			rarity = rarity,
			itemLevel = itemLevel,
		})
		push(player, data)
		pcall(SuccesEnvois.objets, player, data, data.items[armorId])
		return {
			ok = true,
			itemId = armorId,
			weaponId = piece.id,
			rarity = rarity,
			state = snapshot(data),
		}
	end
	local weapon = Smithing.pickVariant(WeaponCatalog.weapons, category, target)
	if weapon == nil then
		return { ok = false, reason = "no_weapon", state = snapshot(data) }
	end
	local itemId = HttpService:GenerateGUID(false)
	data.items[itemId] = {
		defId = weapon.id,
		itemLevel = itemLevel,
		rarity = rarity,
		power = ItemStats.power(itemLevel, rarity, weapon.itemLevel),
		damaged = false,
	}
	sign(player, data.items[itemId])
	local level, xp =
		forge.addForgeXp(data.forgeLevel, data.forgeXp, forge.xpForItem(itemLevel, rarity))
	data.forgeLevel, data.forgeXp = level, xp
	AuditLog.record("forge_free", {
		userId = player.UserId,
		category = category,
		rarity = rarity,
		itemLevel = itemLevel,
	})
	push(player, data)
	pcall(SuccesEnvois.objets, player, data, data.items[itemId])
	return {
		ok = true,
		itemId = itemId,
		weaponId = weapon.id,
		rarity = rarity,
		state = snapshot(data),
	}
end

function ForgeService.start()
	RemoteService.on("GetForgeState", function(player: Player): any
		local data = DataService.get(player)
		return if data then snapshot(data) else nil
	end)

	RemoteService.on(
		"ForgeFree",
		function(player: Player, category: string, text: string, level: number?): any
			local result = forgeFree(player, category, text, level)
			-- Seules les armes comptent pour le succès « armes forgées » : les armures ont leur propre préfixe.
			local armor = string.sub(category, 1, #ARMOR_PREFIX) == ARMOR_PREFIX
			-- Expérience des métiers : le nombre de matériaux dépensés, et les armures paient comme les armes.
			local spent: number? = nil
			if result.ok and (ServerConfig.features :: any).experienceMetiers == true then
				local total = 0
				for _, entry in Smithing.parseMaterials(text) or {} do
					total += entry.count
				end
				spent = total
				if armor then
					pcall(GameEvents.emit, player, "armorForged", { materials = total })
				end
			end
			if result.ok and not armor then
				pcall(
					GameEvents.emit,
					player,
					"weaponForged",
					{ rarity = result.rarity, materials = spent }
				)
			end
			return result
		end
	)

	-- Achat chez le forgeron : armes communes les plus simples, prix fixe, objet ajouté au stockage.
	RemoteService.on("BuyWeapon", function(player: Player, weaponId: string): any
		local data = DataService.get(player)
		if data == nil then
			return nil
		end
		if not isNearForge(player) then
			return { ok = false, reason = "too_far", state = snapshot(data) }
		end
		local offer = nil
		for _, entry in shopOffers do
			if entry.id == weaponId then
				offer = entry
			end
		end
		if offer == nil then
			return { ok = false, reason = "not_for_sale", state = snapshot(data) }
		end
		if armeRefusee(weaponId) then
			return { ok = false, reason = "forge_gestes", state = snapshot(data) }
		end
		if isInventoryFull(data) then
			return { ok = false, reason = "inventory_full", state = snapshot(data) }
		end
		if data.ecus < offer.price then
			return { ok = false, reason = "not_enough_ecus", state = snapshot(data) }
		end
		local weapon = weaponById[weaponId]
		data.ecus -= offer.price
		data.items[HttpService:GenerateGUID(false)] = {
			defId = weapon.id,
			itemLevel = ItemStats.MIN_LEVEL,
			rarity = "commun",
			power = ItemStats.power(ItemStats.MIN_LEVEL, "commun", weapon.itemLevel),
			damaged = false,
		}
		AuditLog.record(
			"buy_weapon",
			{ userId = player.UserId, weapon = weaponId, price = offer.price }
		)
		push(player, data)
		pcall(SuccesEnvois.objets, player, data)
		return { ok = true, state = snapshot(data) }
	end)

	-- Équipe une arme possédée (ou "none" pour la retirer). Un objet inconnu ou non-arme est refusé.
	RemoteService.on("EquipWeapon", function(player: Player, itemId: string): any
		local data = DataService.get(player)
		if data == nil then
			return nil
		end
		if itemId == "none" then
			data.equippedWeaponId = nil
		else
			local item = data.items[itemId]
			if item == nil or weaponById[item.defId] == nil then
				return { ok = false, reason = "unknown_item", state = snapshot(data) }
			end
			if not ItemStats.canEquip(data.level, item.itemLevel) then
				return { ok = false, reason = "level_too_low", state = snapshot(data) }
			end
			data.equippedWeaponId = itemId
		end
		refreshEquipmentScore(data)
		-- Le choix de l'inventaire remplace celui de l'arsenal, et l'arme change sans attendre.
		LoadoutService.clearArsenal(player)
		LoadoutService.refresh(player)
		push(player, data)
		if itemId ~= "none" then
			pcall(GameEvents.quest, player, "itemEquipped")
		end
		return { ok = true, state = snapshot(data) }
	end)

	RemoteService.on("Craft", function(player: Player, recipeId: string, onFailure: string): any
		local data = DataService.get(player)
		if data == nil then
			return nil
		end
		local recipe = catalog.recipe(recipeId)
		if recipe == nil then
			return { ok = false, reason = "unknown_recipe" }
		end
		if armeRefusee(recipe.output) then
			return { ok = false, reason = "forge_gestes", state = snapshot(data) }
		end
		if not isNearForge(player) then
			return { ok = false, reason = "too_far", state = snapshot(data) }
		end
		if isInventoryFull(data) then
			return { ok = false, reason = "inventory_full", state = snapshot(data) }
		end
		for _, input in recipe.inputs do
			if promis(player, data, input.material, input.count) then
				return { ok = false, reason = "in_trade", state = snapshot(data) }
			end
		end
		local _effective, score, affinity = context(data)
		local result = forge.craft(data, {
			id = recipe.id,
			level = recipe.level,
			materialLevel = recipe.materialLevel,
			inputs = recipe.inputs,
			outputId = recipe.output,
		}, {
			rng = function()
				return random:NextNumber()
			end,
			newId = function()
				return HttpService:GenerateGUID(false)
			end,
			classBonus = classBonus(data.classId),
			specialization = 0,
			statScore = score,
			affinity = affinity,
			onFailure = onFailure,
		})
		if result.item and not result.failed then
			sign(player, result.item)
		end
		if result.ok then
			DestinyService.action(player, "forge")
			pcall(SuccesEnvois.objets, player, data, if result.failed then nil else result.item)
		end
		AuditLog.record("craft", {
			userId = player.UserId,
			recipe = recipeId,
			ok = result.ok,
			failed = result.failed,
			rarity = if result.item then result.item.rarity else nil,
			itemId = result.itemId,
		})
		push(player, data)
		return {
			ok = result.ok,
			reason = result.reason,
			failed = result.failed,
			item = result.item,
			levelsGained = result.levelsGained,
			state = snapshot(data),
		}
	end)

	-- Équipe une armure possédée : l'objet doit exister et correspondre à l'emplacement demandé.
	RemoteService.on("EquipArmor", function(player: Player, itemId: string): any
		local data = DataService.get(player)
		if data == nil then
			return nil
		end
		local item = data.items[itemId]
		local piece = if item then ArmorData.byId[item.defId] else nil
		if piece == nil then
			return { ok = false, reason = "unknown_item", state = snapshot(data) }
		end
		local equipment = data.equipment or {}
		if not ItemStats.canEquip(data.level, item.itemLevel) then
			return { ok = false, reason = "level_too_low", state = snapshot(data) }
		end
		equipment[piece.slot] = itemId
		data.equipment = equipment
		refreshEquipmentScore(data)
		LoadoutService.refresh(player)
		push(player, data)
		pcall(GameEvents.quest, player, "itemEquipped")
		return { ok = true, state = snapshot(data) }
	end)

	RemoteService.on("UnequipArmor", function(player: Player, slot: string): any
		local data = DataService.get(player)
		if data == nil then
			return nil
		end
		if data.equipment ~= nil and table.find(ArmorData.slots, slot) ~= nil then
			data.equipment[slot] = nil
		end
		refreshEquipmentScore(data)
		LoadoutService.refresh(player)
		push(player, data)
		return { ok = true, state = snapshot(data) }
	end)

	-- Pièces d'essai (aucune source de butin n'en produit encore) : réservé au créateur / Studio.
	RemoteService.on("DebugGrantArmor", function(player: Player): any
		local data = DataService.get(player)
		if data == nil then
			return nil
		end
		if not LoadoutService.canUseDebug(player) then
			return { ok = false, reason = "denied", state = snapshot(data) }
		end
		local owned: { [string]: boolean } = {}
		for _, item in data.items do
			owned[item.defId] = true
		end
		local rarities = { "commun", "rare", "epique", "legendaire" }
		for index, piece in ArmorData.pieces do
			if not owned[piece.id] and not isInventoryFull(data) then
				data.items[HttpService:GenerateGUID(false)] = {
					defId = piece.id,
					itemLevel = 10,
					rarity = rarities[(index % 4) + 1],
					power = 10,
					damaged = false,
				}
			end
		end
		push(player, data)
		return { ok = true, state = snapshot(data) }
	end)

	RemoteService.on("DebugGrantMaterials", function(player: Player): any
		local data = DataService.get(player)
		if data then
			-- Un seul envoi au client : un par matériau bloquerait le serveur (plus de 2 000).
			for _, material in MaterialData.materials do
				data.materials[material.id] = math.min(
					DataSchema.LIMITS.counter,
					(data.materials[material.id] or 0) + DEBUG_MATERIAL_AMOUNT
				)
			end
			push(player, data)
		end
		return if data then snapshot(data) else nil
	end)
end

return ForgeService
