--!strict
-- Table de correspondance entre les faits de jeu (monstre abattu, récolte, coffre...) et les évènements
-- qu'ils produisent côté quête et côté succès. Module pur : aucun service Roblox, aucun appel de service.
-- Le hub serveur GameEvents exécute le plan renvoyé par `plan` ; ce module ne fait que le calculer.
--
-- Un même fait peut compter pour le tutoriel, pour l'intrigue et pour les succès à la fois. Les noms
-- d'évènements de quête ne se chevauchent pas (docs/quetes_integration.md) : un geste qui compte pour
-- le tutoriel et pour l'intrigue émet donc deux évènements distincts (`npcTalked` et `talk`, par exemple).

local GameEventMap = {}

export type QuestSignal = { name: string, payload: { [string]: any } }
export type StatSignal = { stat: string, key: string?, delta: number }
export type Plan = { quests: { QuestSignal }, stats: { StatSignal } }

-- Longueur maximale d'un identifiant : au-delà, QuestFlow refuse la charge utile.
local MAX_ID_LENGTH = 64
-- Montant maximal d'un évènement de quête : au-delà, QuestFlow refuse la charge utile.
local MAX_AMOUNT = 1000

-- Les succès de récolte ne reprennent pas les types de GatherData : « herbe » et « champignon »
-- sont tous deux comptés comme « cueillette ». À vérifier si une nouvelle catégorie de récolte apparaît.
local GATHER_KEY_OF_KIND: { [string]: string } = {
	minerai = "mine",
	arbre = "coupe",
	herbe = "cueillette",
	champignon = "cueillette",
	champ = "champ",
}

-- Renvoie l'identifiant si la valeur en est un valide, sinon nil (absent ou mal formé).
local function validId(value: any): string?
	if type(value) == "string" and value ~= "" and #value <= MAX_ID_LENGTH then
		return value
	end
	return nil
end

-- Renvoie le montant si c'est un entier entre 1 et MAX_AMOUNT. NaN, décimal et infini sont refusés.
local function validAmount(value: any): number?
	if
		type(value) == "number"
		and value == math.floor(value)
		and value >= 1
		and value <= MAX_AMOUNT
	then
		return value
	end
	return nil
end

-- Identifiant obligatoire : son absence ou sa forme invalide refuse l'évènement entier.
local function requiredId(fields: { [string]: any }, key: string): string?
	return validId(fields[key])
end

-- Identifiant facultatif : absent est accepté (nil), présent mais invalide est une erreur (`valid` faux).
local function optionalId(fields: { [string]: any }, key: string): (string?, boolean)
	if fields[key] == nil then
		return nil, true
	end
	local id = validId(fields[key])
	return id, id ~= nil
end

-- Quantité facultative, 1 par défaut ; une valeur présente mais invalide refuse l'évènement.
local function optionalAmount(fields: { [string]: any }): (number?, boolean)
	if fields.amount == nil then
		return 1, true
	end
	local amount = validAmount(fields.amount)
	return amount, amount ~= nil
end

local function quest(name: string, payload: { [string]: any }): QuestSignal
	return { name = name, payload = payload }
end

-- Un monstre ordinaire : compté pour les succès ; l'objectif « abattre dans une zone » n'est envoyé que si
-- l'appelant connaît la zone (sinon la quête n'a rien à compter, ce qui est voulu).
local function monsterKilled(fields: { [string]: any }): (Plan?, string?)
	local zone, valid = optionalId(fields, "target")
	if not valid then
		return nil, "invalid_payload"
	end
	local quests = {}
	local stats: { StatSignal } = { { stat = "monsters_killed", delta = 1 } }
	if zone ~= nil then
		table.insert(quests, quest("kill", { target = zone }))
		-- Succès « par zone » : ils ne portent que sur les zones du bestiaire (zone_rives, zone_champs_de_sel...).
		table.insert(stats, { stat = "zone_monsters_killed", key = zone, delta = 1 })
	end
	return { quests = quests, stats = stats }, nil
end

-- Un boss : objectif « abattre » de l'intrigue (cible = identifiant du boss), plus les succès globaux et par boss.
local function bossKilled(fields: { [string]: any }): (Plan?, string?)
	local boss = requiredId(fields, "target")
	if boss == nil then
		return nil, "invalid_payload"
	end
	return {
		quests = { quest("kill", { target = boss }) },
		stats = {
			{ stat = "bosses_killed", delta = 1 },
			{ stat = "boss_killed", key = boss, delta = 1 },
		},
	},
		nil
end

-- Une ressource récoltée : le tutoriel veut seulement « récolté », l'intrigue veut la quantité d'un matériau.
local function resourceGathered(fields: { [string]: any }): (Plan?, string?)
	local material = requiredId(fields, "target")
	local amount, validAmountField = optionalAmount(fields)
	if material == nil or not validAmountField or amount == nil then
		return nil, "invalid_payload"
	end
	local stats: { StatSignal } = { { stat = "materials_gathered", delta = amount } }
	local kind = if type(fields.kind) == "string" then GATHER_KEY_OF_KIND[fields.kind] else nil
	if kind ~= nil then
		table.insert(stats, { stat = "materials_gathered", key = kind, delta = amount })
	end
	return {
		quests = {
			quest("gathered", {}),
			quest("gather", { target = material, amount = amount }),
		},
		stats = stats,
	},
		nil
end

-- Un coffre ouvert : le tutoriel le compte comme butin ramassé.
local function chestOpened(_fields: { [string]: any }): (Plan?, string?)
	return {
		quests = { quest("lootPicked", {}) },
		stats = { { stat = "chests_opened", delta = 1 } },
	},
		nil
end

-- Une conversation ouverte avec un PNJ : deux noms de quête distincts (tutoriel et intrigue).
local function npcConversation(fields: { [string]: any }): (Plan?, string?)
	local npc = requiredId(fields, "target")
	if npc == nil then
		return nil, "invalid_payload"
	end
	return {
		quests = {
			quest("npcTalked", { target = npc }),
			quest("talk", { target = npc }),
		},
		stats = { { stat = "npc_conversations", delta = 1 } },
	},
		nil
end

-- Une fabrication réussie : « crafted » pour le tutoriel, « craft » pour l'intrigue (quantité fabriquée).
local function itemCrafted(fields: { [string]: any }): (Plan?, string?)
	local item = requiredId(fields, "target")
	local amount, validAmountField = optionalAmount(fields)
	if item == nil or not validAmountField or amount == nil then
		return nil, "invalid_payload"
	end
	local stats: { StatSignal } = { { stat = "items_crafted", delta = amount } }
	-- Une potion ou un plat compte aussi pour « Cuisine de route » (CraftRecipeData : output.kind).
	if fields.kind == "consumable" then
		table.insert(stats, { stat = "consumables_crafted", delta = amount })
	end
	return {
		quests = {
			quest("crafted", {}),
			quest("craft", { target = item, amount = amount }),
		},
		stats = stats,
	},
		nil
end

-- Une arme forgée : aucun objectif de quête ne la demande, seul le succès la compte.
local function weaponForged(_fields: { [string]: any }): (Plan?, string?)
	return {
		quests = {},
		stats = { { stat = "weapons_forged", delta = 1 } },
	}, nil
end

-- Un butin reçu hors coffre et hors récolte (monstre, gibier, boss) : le tutoriel le compte comme « butin ramassé ».
-- Le monde local n'a aucun coffre (les coffres sont placés d'après le continent) : sans ce fait, l'étape
-- « Ramasser un butin », non facultative, ne pouvait pas se valider.
local function lootCollected(_fields: { [string]: any }): (Plan?, string?)
	return { quests = { quest("lootPicked", {}) }, stats = {} }, nil
end

-- Niveaux gagnés d'un coup (une montée peut en donner plusieurs) : succès « Ascension ».
local function levelGained(fields: { [string]: any }): (Plan?, string?)
	local amount, valid = optionalAmount(fields)
	if not valid or amount == nil then
		return nil, "invalid_payload"
	end
	return { quests = {}, stats = { { stat = "level_reached", delta = amount } } }, nil
end

-- Un achat réussi chez un marchand : succès « Client fidèle ».
local function shopPurchase(_fields: { [string]: any }): (Plan?, string?)
	return { quests = {}, stats = { { stat = "shop_purchases", delta = 1 } } }, nil
end

-- Une quête rendue. `kind` : "side" (quête secondaire : succès « Mains utiles » et ses cousins par zone, dont
-- `zone` est la zone de chasse du donneur) ou "main" (étape de l'intrigue : succès « Premier chapitre »).
-- Le serveur n'émet ce fait qu'une fois par quête, au moment où elle passe à « faite ».
local function questCompleted(fields: { [string]: any }): (Plan?, string?)
	local kind = fields.kind
	if kind ~= "side" and kind ~= "main" then
		return nil, "invalid_payload"
	end
	local zone, valid = optionalId(fields, "zone")
	if not valid then
		return nil, "invalid_payload"
	end
	local stats: { StatSignal } = {}
	if kind == "main" then
		table.insert(stats, { stat = "main_quests_done", delta = 1 })
	else
		table.insert(stats, { stat = "quests_done", delta = 1 })
		if zone ~= nil then
			table.insert(stats, { stat = "zone_quests_done", key = zone, delta = 1 })
		end
	end
	return { quests = {}, stats = stats }, nil
end

-- Une ville ou un relais découvert pour la première fois (la découverte est enregistrée dans le profil : ce fait
-- n'est donc émis qu'une fois par lieu et par joueur) : succès « Hôte de passage ».
local function townVisited(fields: { [string]: any }): (Plan?, string?)
	if requiredId(fields, "target") == nil then
		return nil, "invalid_payload"
	end
	return { quests = {}, stats = { { stat = "towns_visited", delta = 1 } } }, nil
end

-- Calcule ce qu'un fait de jeu produit. Renvoie le plan, ou nil et la raison du refus :
-- `unknown_event` pour un nom inconnu, `invalid_payload` pour une charge utile mal formée.
-- `payload` peut être absent (nil) : il vaut alors une table vide. Ne modifie jamais `payload`.
function GameEventMap.plan(eventName: string, payload: any): (Plan?, string?)
	if payload ~= nil and type(payload) ~= "table" then
		return nil, "invalid_payload"
	end
	local fields: { [string]: any } = payload or {}
	if eventName == "monsterKilled" then
		return monsterKilled(fields)
	elseif eventName == "bossKilled" then
		return bossKilled(fields)
	elseif eventName == "resourceGathered" then
		return resourceGathered(fields)
	elseif eventName == "chestOpened" then
		return chestOpened(fields)
	elseif eventName == "npcConversation" then
		return npcConversation(fields)
	elseif eventName == "itemCrafted" then
		return itemCrafted(fields)
	elseif eventName == "weaponForged" then
		return weaponForged(fields)
	elseif eventName == "lootCollected" then
		return lootCollected(fields)
	elseif eventName == "levelGained" then
		return levelGained(fields)
	elseif eventName == "shopPurchase" then
		return shopPurchase(fields)
	elseif eventName == "questCompleted" then
		return questCompleted(fields)
	elseif eventName == "townVisited" then
		return townVisited(fields)
	end
	return nil, "unknown_event"
end

-- Fait « kill » : un boss mondial vient d'être tué. Ce n'est ni un fait de quête ni un fait de succès : il
-- alimente WorldEventService.recordKill, qui fait afficher « vaincu » dans la fenêtre du boss. Il ne passe donc
-- pas par `plan`. Renvoie l'identifiant du boss à enregistrer, ou nil et la raison :
--   `disabled`        : drapeau worldEvents coupé (le drapeau l'emporte sur tout le reste, charge comprise) ;
--   `no_service`      : WorldEventService absent ou non chargeable ;
--   `no_boss`         : pas d'identifiant de boss dans la charge (monstre ordinaire, cas normal) ;
--   `invalid_payload` : charge non table, ou identifiant vide, trop long ou non textuel ;
--   `not_announced`   : identifiant valide, mais absent du planning des boss mondiaux annoncés.
-- `enabled` et `serviceReady` sont passés en paramètre pour que ce module reste pur et testable sous Lune.
function GameEventMap.worldBossKill(
	payload: any,
	announcedIds: { string },
	enabled: boolean,
	serviceReady: boolean
): (string?, string?)
	if not enabled then
		return nil, "disabled"
	end
	if not serviceReady then
		return nil, "no_service"
	end
	if payload == nil then
		return nil, "no_boss"
	end
	if type(payload) ~= "table" then
		return nil, "invalid_payload"
	end
	local target = payload.target
	if target == nil then
		return nil, "no_boss"
	end
	local bossId = validId(target)
	if bossId == nil then
		return nil, "invalid_payload"
	end
	for _, announced in announcedIds do
		if announced == bossId then
			return bossId, nil
		end
	end
	return nil, "not_announced"
end

return GameEventMap
