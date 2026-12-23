--!strict
-- Effets et conditions des dialogues, reliés au profil. Logique pure : aucun service Roblox, l'heure et les
-- identifiants neufs sont passés par l'appelant.
--   `contextOf(data)` lit dans le profil tout ce que les conditions regardent ;
--   `plan(data, effets, options)` calcule TOUT sans rien écrire (copies), ou refuse en bloc ;
--   `commit(data, plan)` écrit le résultat d'un coup.
-- L'XP et les écus restent dans le plan (`xp`, `ecus`) : c'est ProgressionService qui les accorde, car une
-- montée de niveau donne des points et prévient le client.

-- Chargement d'un module voisin, dans Roblox comme dans les tests Lune.
local function load(group: string, name: string): any
	if game ~= nil then
		return (require :: any)((script :: any).Parent.Parent[group][name])
	end
	return (require :: any)("../" .. group .. "/" .. name)
end

local Books = load("logic", "Books")
local Classes = load("logic", "Classes")
local DataSchema = load("logic", "DataSchema")
local DialogueFlow = load("logic", "DialogueFlow")
local ItemHistory = load("logic", "ItemHistory")
local ItemStats = load("logic", "ItemStats")
local Reputation = load("logic", "Reputation")
local SideQuests = load("logic", "SideQuests")
local Transaction = load("logic", "Transaction")
local ClassData = load("data", "ClassData")
local ConsumableData = load("data", "ConsumableData")
local MainQuestData = load("data", "MainQuestData")
local MaterialData = load("data", "MaterialData")
local ProgressionData = load("data", "ProgressionData")
local ReputationData = load("data", "ReputationData")
local SideQuestData = load("data", "SideQuestData")
local WeaponCatalog = load("data", "WeaponCatalog")

export type Options = {
	-- Instant courant (os.time) : jour de réputation, date dans l'histoire d'un objet, délai de classe.
	now: number,
	-- Identifiant unique neuf (livre de classe).
	newId: () -> string,
	-- Arbre d'où viennent les effets : sert à ne donner chaque récompense qu'une fois. Absent = effets qui ne
	-- viennent pas d'un arbre (geste, récompense de quête) : l'appelant garantit qu'ils ne se répètent pas.
	tree: any?,
	-- PNJ qui parle : donneur des quêtes secondaires prises en parlant.
	npcId: string?,
}
export type Plan = {
	-- Champs du profil à remplacer.
	fields: { [string]: any },
	xp: number,
	ecus: number,
	-- Choix d'histoire posés par ces effets.
	choices: { { flag: string, value: string } },
	-- Demandes d'interface (ouvrir une boutique) : envoyées au client avec la réplique.
	actions: { { [string]: any } },
	-- Vrai si le sac, les livres ou les objets changent : l'affichage du client est à renvoyer.
	bagChanged: boolean,
	booksChanged: boolean,
}

local DialogueEffects = {}

-- Valeur d'un drapeau posé sans valeur.
DialogueEffects.SET = "oui"
-- Personnage dont la réputation ou l'amitié est modifiée par une conversation unique : pas de plafond du jour.
local NO_CAP = 1e9

local classes = Classes.new(ClassData, ProgressionData.stats.affinity)
local books = Books.new({
	changeCooldownSeconds = ClassData.changeCooldownSeconds,
	commonBookPrice = ClassData.commonBookPrice,
	maxBooksPerPlayer = ClassData.maxBooksPerPlayer,
}, classes)
local sideQuests = SideQuests.new(SideQuestData)

local isMaterial: { [string]: boolean } = {}
for _, material in MaterialData.materials do
	isMaterial[material.id] = true
end
local isConsumable: { [string]: boolean } = {}
for _, consumable in ConsumableData.consumables do
	isConsumable[consumable.id] = true
end
local isMainQuest: { [string]: boolean } = {}
for _, quest in MainQuestData.quests do
	isMainQuest[quest.id] = true
end
local isWeapon: { [string]: boolean } = {}
for _, weapon in WeaponCatalog.weapons do
	isWeapon[weapon.id] = true
end

-- Sac où se range un objet : « materials », « consumables », ou nil si l'objet n'existe pas.
function DialogueEffects.bagOf(itemId: string): string?
	if isConsumable[itemId] then
		return "consumables"
	elseif isMaterial[itemId] then
		return "materials"
	end
	return nil
end

-- Quantité possédée d'un objet, toutes raretés de matériau confondues (« fer_brut » et « fer_brut@rare »).
function DialogueEffects.owned(data: any, itemId: string): number
	local total = 0
	for _, bag in { "materials", "consumables" } do
		for key, count in data[bag] or {} do
			if (ItemStats.parseMaterialKey(key)) == itemId then
				total += count
			end
		end
	end
	return total
end

-- Ce que les conditions d'une réponse peuvent regarder, lu dans le profil. Un champ absent vaut « rien ».
function DialogueEffects.contextOf(data: any): any
	if type(data) ~= "table" then
		return { level = 0 }
	end
	local bag: { [string]: number } = {}
	for _, name in { "materials", "consumables" } do
		for key, count in data[name] or {} do
			local base = ItemStats.parseMaterialKey(key)
			bag[base] = (bag[base] or 0) + count
		end
	end
	local quests: { [string]: string } = {}
	local side = data.quests or { active = {}, done = {} }
	for id in side.active or {} do
		quests[id] = "active"
	end
	for id, done in side.done or {} do
		if done == true then
			quests[id] = "done"
		end
	end
	local main = data.mainQuest or {}
	if main.current ~= nil then
		quests[main.current] = "active"
	end
	for id, done in main.done or {} do
		if done == true then
			quests[id] = "done"
		end
	end
	local reputation: { [string]: number } = {}
	for city, entry in data.reputation or {} do
		reputation[city] = entry.points
	end
	return {
		level = data.level,
		items = bag,
		quests = quests,
		reputation = reputation,
		flags = data.storyFlags or {},
		friendship = data.friendship or {},
	}
end

local function countOf(map: { [any]: any }): number
	local count = 0
	for _ in map do
		count += 1
	end
	return count
end

-- Brouillon : copie d'un champ du profil, faite au premier usage seulement.
local function draft(data: any, fields: { [string]: any }, name: string): any
	local copy = fields[name]
	if copy == nil then
		copy = table.clone(data[name] or {})
		fields[name] = copy
	end
	return copy
end

local function setFlag(data: any, fields: any, flag: any, value: any, final: boolean): string?
	local limits = DataSchema.LIMITS
	if
		type(flag) ~= "string"
		or flag == ""
		or #flag > limits.idLength
		or type(value) ~= "string"
		or value == ""
		or #value > limits.flagValue
	then
		return "bad_flag"
	end
	local flags = draft(data, fields, "storyFlags")
	if flags[flag] == nil and countOf(flags) >= limits.storyFlags then
		return "too_many_flags"
	end
	if final and flags[flag] ~= nil and flags[flag] ~= value then
		return "already_chosen"
	end
	flags[flag] = value
	return nil
end

-- Retire `count` exemplaires, en commençant par la rareté commune. Renvoie les opérations, ou nil.
local function takeOps(bag: { [string]: number }, itemId: string, count: number): { any }?
	local keys: { string } = {}
	for key in bag do
		if key ~= itemId and (ItemStats.parseMaterialKey(key)) == itemId then
			table.insert(keys, key)
		end
	end
	table.sort(keys)
	table.insert(keys, 1, itemId)
	local ops = {}
	local left = count
	for _, key in keys do
		local amount = math.min(left, bag[key] or 0)
		if amount > 0 then
			table.insert(ops, { kind = "remove", key = key, amount = amount })
			left -= amount
		end
	end
	return if left == 0 then ops else nil
end

local function moveItem(data: any, fields: any, effect: any): string?
	local bagName = DialogueEffects.bagOf(effect.item)
	if bagName == nil then
		return "unknown_item"
	end
	local bag = draft(data, fields, bagName)
	local ops: { any }? = { { kind = "add", key = effect.item, amount = effect.count } }
	if effect.kind == "takeItem" then
		ops = takeOps(bag, effect.item, effect.count)
	end
	if ops == nil then
		return "not_enough"
	end
	local ok, result = Transaction.apply(bag, ops)
	if not ok then
		return "bag_refused"
	end
	fields[bagName] = result
	return nil
end

local function moveReputation(data: any, fields: any, effect: any, now: number): string?
	local settings = table.clone(ReputationData)
	settings.gains = { dialogue = effect.amount }
	settings.losses = { dialogue = -effect.amount }
	settings.dailyGainCap = NO_CAP
	settings.dailyLossCap = NO_CAP
	local move = if effect.amount > 0 then Reputation.gain else Reputation.loss
	local state, _, reason =
		move(settings, draft(data, fields, "reputation"), effect.city, "dialogue", now)
	if reason ~= nil then
		return reason
	end
	fields.reputation = state
	return nil
end

local function moveFriendship(data: any, fields: any, effect: any): string?
	local limits = DataSchema.LIMITS
	local friends = draft(data, fields, "friendship")
	if friends[effect.npc] == nil and countOf(friends) >= limits.friends then
		return "too_many_friends"
	end
	friends[effect.npc] =
		math.clamp((friends[effect.npc] or 0) + effect.amount, 0, limits.friendTier)
	return nil
end

-- Donne un livre de classe. Le premier livre s'équipe aussitôt ; un livre déjà possédé n'est pas un échec.
local function giveBook(data: any, fields: any, effect: any, options: Options): string?
	local list: { [string]: any } = {}
	for id, book in fields.books or data.books or {} do
		list[id] = table.clone(book)
	end
	local state = {
		classId = if fields.classId ~= nil then fields.classId else data.classId,
		ecus = data.ecus,
		books = list,
		classChangedAt = data.classChangedAt,
	}
	local bookId: string? = nil
	for id, book in list do
		if book.classId == effect.class then
			bookId = id
		end
	end
	if bookId == nil then
		local newId = options.newId()
		local ok, reason = books.grant(state, effect.class, newId)
		if not ok then
			return reason or "book_refused"
		end
		bookId = newId
	end
	if state.classId == nil then
		local ok, reason = books.equip(state, bookId, options.now)
		if not ok then
			return reason or "book_refused"
		end
		fields.classId = state.classId
		fields.classChangedAt = state.classChangedAt
	end
	fields.books = state.books
	return nil
end

-- Arme à nommer : l'arme portée si le joueur l'a forgée, sinon la première arme forgée sans nom.
local function weaponToName(items: { [string]: any }, equippedId: string?): string?
	local function fits(id: string): boolean
		local item = items[id]
		return item ~= nil
			and isWeapon[item.defId] == true
			and item.smithName ~= nil
			and item.givenName == nil
	end
	if equippedId ~= nil and fits(equippedId) then
		return equippedId
	end
	local ids: { string } = {}
	for id in items do
		if fits(id) then
			table.insert(ids, id)
		end
	end
	table.sort(ids)
	return ids[1]
end

local function nameWeapon(data: any, fields: any, effect: any, now: number): string?
	local items = draft(data, fields, "items")
	local id = weaponToName(items, data.equippedWeaponId)
	-- Plus d'arme à nommer (vendue, déjà nommée à l'atelier) : la conversation continue, rien ne change.
	if id == nil then
		return nil
	end
	local item = table.clone(items[id])
	local ok, reason = ItemHistory.setGivenName(item, effect.name, math.floor(now / 86400))
	if not ok then
		return reason or "invalid_name"
	end
	items[id] = item
	return nil
end

-- Une quête prise en parlant. Déjà prise ou déjà faite : rien à faire, ce n'est pas un échec.
local function startQuest(data: any, fields: any, effect: any, options: Options): string?
	if SideQuestData.byId[effect.quest] ~= nil then
		local source = fields.quests or data.quests or sideQuests.newState()
		local state =
			{ active = table.clone(source.active or {}), done = table.clone(source.done or {}) }
		if state.done[effect.quest] or state.active[effect.quest] ~= nil then
			return nil
		end
		local ok, reason =
			sideQuests.accept(state, effect.quest, options.npcId or "", data.level or 1)
		if not ok then
			return reason or "quest_refused"
		end
		fields.quests = state
		return nil
	elseif isMainQuest[effect.quest] then
		-- L'intrigue avance toute seule : prendre la quête, c'est la suivre à l'écran.
		draft(data, fields, "questJournal").tracked = effect.quest
		return nil
	end
	return "unknown_quest"
end

local function applyOne(data: any, plan: Plan, effect: any, options: Options): string?
	local kind, fields = effect.kind, plan.fields
	if kind == "giveXp" then
		plan.xp += effect.amount
	elseif kind == "giveEcus" then
		plan.ecus += effect.amount
	elseif kind == "giveItem" or kind == "takeItem" then
		plan.bagChanged = true
		return moveItem(data, fields, effect)
	elseif kind == "setFlag" then
		return setFlag(data, fields, effect.flag, effect.value or DialogueEffects.SET, false)
	elseif kind == "choice" then
		table.insert(plan.choices, { flag = effect.flag, value = effect.value })
		return setFlag(data, fields, effect.flag, effect.value, true)
	elseif kind == "reputation" then
		return moveReputation(data, fields, effect, options.now)
	elseif kind == "friendship" then
		return moveFriendship(data, fields, effect)
	elseif kind == "giveBook" then
		plan.booksChanged = true
		return giveBook(data, fields, effect, options)
	elseif kind == "nameWeapon" then
		plan.bagChanged = true
		return nameWeapon(data, fields, effect, options.now)
	elseif kind == "startQuest" then
		return startQuest(data, fields, effect, options)
	elseif kind == "openShop" then
		table.insert(plan.actions, { kind = "openShop", npc = effect.npc })
	else
		return "unknown_effect"
	end
	return nil
end

-- Calcule le résultat de tous les effets, sans toucher au profil. Un seul effet impossible refuse l'ensemble.
-- Renvoie (plan, nil) ou (nil, raison).
function DialogueEffects.plan(data: any, effects: { any }, options: Options): (Plan?, string?)
	if type(data) ~= "table" then
		return nil, "no_profile"
	end
	local plan: Plan = {
		fields = {},
		xp = 0,
		ecus = 0,
		choices = {},
		actions = {},
		bagChanged = false,
		booksChanged = false,
	}
	local list = effects
	if options.tree ~= nil then
		local rewarded = table.clone(data.dialogueRewarded or {})
		list = DialogueFlow.claimRewards(rewarded, options.tree, effects)
		if #rewarded > DataSchema.LIMITS.dialogueRewards then
			return nil, "too_many_rewards"
		end
		plan.fields.dialogueRewarded = rewarded
	end
	for _, effect in list do
		local reason = applyOne(data, plan, effect, options)
		if reason ~= nil then
			return nil, reason
		end
	end
	return plan, nil
end

-- Écrit le plan dans le profil. Aucune étape ne peut échouer ici : tout a été vérifié par `plan`.
function DialogueEffects.commit(data: any, plan: Plan)
	for name, value in plan.fields do
		data[name] = value
	end
end

return DialogueEffects
