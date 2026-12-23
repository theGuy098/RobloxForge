--!strict
-- Déclaration de tous les remotes du jeu. Le client n'envoie que des intentions ;
-- chaque argument est validé côté serveur (voir logic/RemoteGuard.lua).
-- `build` reçoit le module Validators pour rester pur et testable.
-- Types : "event" et "function" (client vers serveur, filtrés) ; "serverEvent" (serveur vers client).

type Validator = (value: any) -> (boolean, string?)

export type Definition = {
	name: string,
	kind: string,
	args: { Validator },
	rate: { capacity: number, refill: number },
}

type ValidatorsModule = {
	integer: (min: number?, max: number?) -> Validator,
	string: (minLength: number, maxLength: number) -> Validator,
	oneOf: (options: { string }) -> Validator,
	guid: () -> Validator,
	number: (min: number?, max: number?) -> Validator,
	optional: (inner: Validator) -> Validator,
}

local RemoteDefinitionsExtra = require("./RemoteDefinitionsExtra")

local RemoteDefinitions = {}

function RemoteDefinitions.build(
	validators: ValidatorsModule,
	statNames: { string },
	classIds: { string },
	recipeIds: { string }?,
	craft: {
		recipes: { string },
		consumables: { string },
		materials: { string },
	}?,
	npc: {
		npcs: { string },
		quests: { string },
		places: { string },
	}?,
	skillIds: { string }?
): { Definition }
	local statValidator = validators.oneOf(statNames)
	local classValidator = validators.oneOf(classIds)
	local recipeValidator = validators.oneOf(recipeIds or { "none" })
	local craftIds = craft
		or { recipes = { "none" }, consumables = { "none" }, materials = { "none" } }
	local craftRecipeValidator = validators.oneOf(craftIds.recipes)
	local consumableValidator = validators.oneOf(craftIds.consumables)
	local baseMaterial = validators.oneOf(craftIds.materials)
	-- Un matériau peut porter une rareté : « id », « id@rare », « id@epique » ou « id@legendaire ».
	local function materialValidator(value: any): (boolean, string?)
		if type(value) ~= "string" then
			return false, "expected string"
		end
		local base = string.match(value :: string, "^(.-)@%a+$") or value
		if
			base ~= value
			and not string.match(value :: string, "@(rare)$")
			and not string.match(value :: string, "@(epique)$")
			and not string.match(value :: string, "@(legendaire)$")
		then
			return false, "value not allowed"
		end
		return baseMaterial(base)
	end
	local failureValidator = validators.oneOf({ "salvage", "lose" })
	local npcIds = npc or { npcs = { "none" }, quests = { "none" }, places = { "none" } }
	local npcValidator = validators.oneOf(npcIds.npcs)
	local questValidator = validators.oneOf(npcIds.quests)
	local placeValidator = validators.oneOf(npcIds.places)
	local skillValidator = validators.oneOf(skillIds or { "none" })
	local definitions: { Definition } = {
		-- État public du serveur (nombre de joueurs). Aucune donnée sensible.
		{
			name = "GetServerInfo",
			kind = "function",
			args = {},
			rate = { capacity = 3, refill = 0.5 },
		},
		-- État de progression du joueur (niveau, XP, points, stats).
		{
			name = "GetPlayerState",
			kind = "function",
			args = {},
			rate = { capacity = 5, refill = 1 },
		},
		-- Répartit des points dans une stat. Le serveur recalcule tout.
		{
			name = "AllocatePoint",
			kind = "function",
			args = { statValidator, validators.integer(1, 1000) },
			rate = { capacity = 10, refill = 5 },
		},
		{
			name = "RespecAll",
			kind = "function",
			args = {},
			rate = { capacity = 2, refill = 0.2 },
		},
		{
			name = "RespecStat",
			kind = "function",
			args = { statValidator },
			rate = { capacity = 3, refill = 0.5 },
		},
		-- Le joueur a vu (ou passé) la cinématique d'arrivée.
		{
			name = "IntroSeen",
			kind = "event",
			args = {},
			rate = { capacity = 2, refill = 1 },
		},
		-- Artisanat, consommables et boutique (phase 7).
		{
			name = "GetCraftingState",
			kind = "function",
			args = {},
			rate = { capacity = 5, refill = 1 },
		},
		{
			name = "CraftRecipe",
			kind = "function",
			args = { craftRecipeValidator },
			rate = { capacity = 8, refill = 4 },
		},
		{
			name = "UseConsumable",
			kind = "function",
			args = { consumableValidator },
			rate = { capacity = 5, refill = 2 },
		},
		{
			name = "ShopOpen",
			kind = "function",
			args = { validators.string(1, 60) },
			rate = { capacity = 6, refill = 2 },
		},
		{
			name = "ShopBuy",
			kind = "function",
			args = { validators.string(1, 60), validators.string(1, 80), validators.integer(1, 99) },
			rate = { capacity = 10, refill = 4 },
		},
		{
			name = "SellMaterial",
			kind = "function",
			args = { materialValidator, validators.integer(1, 999) },
			rate = { capacity = 5, refill = 2 },
		},
		{
			name = "ChestState",
			kind = "serverEvent",
			args = {},
			rate = { capacity = 1, refill = 1 },
		},
		{
			name = "GetDestinyState",
			kind = "function",
			args = {},
			rate = { capacity = 5, refill = 1 },
		},
		{
			name = "DestinyChanged",
			kind = "serverEvent",
			args = {},
			rate = { capacity = 1, refill = 1 },
		},
		{
			name = "ChestOpened",
			kind = "serverEvent",
			args = {},
			rate = { capacity = 1, refill = 1 },
		},
		{
			name = "LootReceived",
			kind = "serverEvent",
			args = {},
			rate = { capacity = 1, refill = 1 },
		},
		{
			name = "CraftingChanged",
			kind = "serverEvent",
			args = {},
			rate = { capacity = 1, refill = 1 },
		},
		-- PNJ : dialogue, quêtes secondaires et transport. Le serveur vérifie la distance au PNJ.
		{
			name = "NpcTalk",
			kind = "function",
			args = { npcValidator, validators.string(1, 32) },
			rate = { capacity = 10, refill = 5 },
		},
		{
			name = "NpcQuest",
			kind = "function",
			args = {
				npcValidator,
				questValidator,
				validators.oneOf({ "accept", "turnin", "abandon" }),
			},
			rate = { capacity = 5, refill = 2 },
		},
		{
			name = "NpcTravel",
			kind = "function",
			args = { npcValidator, placeValidator },
			rate = { capacity = 2, refill = 0.2 },
		},
		-- Téléportation directe depuis la carte du monde (ouverte à tous, lieu et personnage vérifiés côté serveur).
		{
			name = "MapTeleport",
			kind = "function",
			args = { placeValidator },
			rate = { capacity = 3, refill = 1 },
		},
		{
			name = "NpcOpen",
			kind = "serverEvent",
			args = {},
			rate = { capacity = 1, refill = 1 },
		},
		{
			name = "NpcNotice",
			kind = "serverEvent",
			args = {},
			rate = { capacity = 1, refill = 1 },
		},
		-- Forge (phase 6).
		{
			name = "GetForgeState",
			kind = "function",
			args = {},
			rate = { capacity = 5, refill = 1 },
		},
		{
			name = "Craft",
			kind = "function",
			args = { recipeValidator, failureValidator },
			rate = { capacity = 5, refill = 2 },
		},
		{
			name = "ForgeFree",
			kind = "function",
			args = {
				validators.string(1, 300),
				validators.string(1, 300),
				validators.optional(validators.integer(1, 100000)),
			},
			rate = { capacity = 5, refill = 2 },
		},
		{
			name = "BuyWeapon",
			kind = "function",
			args = { validators.string(1, 60) },
			rate = { capacity = 5, refill = 2 },
		},
		{
			name = "EquipWeapon",
			kind = "function",
			args = { validators.string(1, 60) },
			rate = { capacity = 5, refill = 2 },
		},
		{
			name = "EquipArmor",
			kind = "function",
			args = { validators.string(1, 60) },
			rate = { capacity = 8, refill = 4 },
		},
		{
			name = "UnequipArmor",
			kind = "function",
			args = { validators.string(1, 20) },
			rate = { capacity = 8, refill = 4 },
		},
		{
			name = "DebugGrantArmor",
			kind = "function",
			args = {},
			rate = { capacity = 3, refill = 1 },
		},
		{
			name = "ForgeChanged",
			kind = "serverEvent",
			args = {},
			rate = { capacity = 1, refill = 1 },
		},
		{
			name = "DebugGrantMaterials",
			kind = "function",
			args = {},
			rate = { capacity = 5, refill = 1 },
		},
		-- Classes et livres (phase 5).
		{
			name = "GetClassState",
			kind = "function",
			args = {},
			rate = { capacity = 5, refill = 1 },
		},
		{
			name = "BuyClassBook",
			kind = "function",
			args = { classValidator },
			rate = { capacity = 4, refill = 1 },
		},
		{
			name = "UseBook",
			kind = "function",
			args = { validators.guid() },
			rate = { capacity = 4, refill = 1 },
		},
		{
			name = "ClassChanged",
			kind = "serverEvent",
			args = {},
			rate = { capacity = 1, refill = 1 },
		},
		-- Intention de combat : action, orientation, point visé, sens de l'esquive. Le serveur
		-- valide arme, état et recharge, puis calcule seul les impacts.
		{
			name = "CombatIntent",
			kind = "event",
			args = {
				validators.oneOf({
					"attack",
					"skill1",
					"skill2",
					"ultimate",
					"dodge",
					"guardStart",
					"guardStop",
				}),
				validators.number(-7, 7),
				validators.number(-200000, 200000),
				validators.number(-200000, 200000),
				validators.number(-200000, 200000),
				validators.oneOf({ "none", "front", "back", "left", "right" }),
			},
			rate = { capacity = 24, refill = 12 },
		},
		-- Actions des autres joueurs, impacts et recharges.
		{
			name = "CombatEvent",
			kind = "serverEvent",
			args = {},
			rate = { capacity = 1, refill = 1 },
		},
		-- Compétence active : le client envoie l'identifiant, le serveur vise et valide tout.
		{
			name = "UseSkill",
			kind = "function",
			args = { skillValidator },
			rate = { capacity = 6, refill = 3 },
		},
		-- Capacité de la pièce d'armure portée à cet emplacement (casque, plastron, bottes).
		{
			name = "UseArmorSkill",
			kind = "function",
			args = { validators.oneOf({ "casque", "plastron", "bottes" }) },
			rate = { capacity = 6, refill = 3 },
		},
		-- Effet visuel à jouer (famille, clé, positions).
		{
			name = "PlayVfx",
			kind = "serverEvent",
			args = {},
			rate = { capacity = 1, refill = 1 },
		},
		-- Finitions cosmétiques : le joueur choisit la sienne (le serveur vérifie l'identifiant).
		{
			name = "SetFinisher",
			kind = "function",
			args = { validators.string(1, 32) },
			rate = { capacity = 6, refill = 2 },
		},
		-- Finition à jouer (identifiant, position, copie de la cible).
		{
			name = "PlayFinisher",
			kind = "serverEvent",
			args = {},
			rate = { capacity = 1, refill = 1 },
		},
		-- Arsenal : équipe n'importe quelle arme du catalogue (« none » : retour à l'équipement normal).
		-- Remote présent en ligne ; le serveur n'accepte que le créateur du jeu (ou Studio).
		{
			name = "ArsenalEquip",
			kind = "function",
			args = { validators.string(1, 40) },
			rate = { capacity = 10, refill = 5 },
		},
		-- Test : obtient et équipe immédiatement une classe, sans délai.
		{
			name = "DebugEquipClass",
			kind = "function",
			args = { classValidator },
			rate = { capacity = 10, refill = 5 },
		},
		-- Serveur vers client : état de progression modifié.
		{
			name = "StateChanged",
			kind = "serverEvent",
			args = {},
			rate = { capacity = 1, refill = 1 },
		},
		-- Outils de test, uniquement en Studio (voir RemoteService : option `enableDebug`).
		{
			name = "DebugGrantXp",
			kind = "function",
			args = { validators.integer(1, 1000000) },
			rate = { capacity = 5, refill = 1 },
		},
		-- Modifie une variable du joueur : niveau, XP, Écus, points à répartir, délai de changement de classe.
		{
			name = "DebugSetVar",
			kind = "function",
			args = {
				validators.oneOf({ "level", "xp", "ecus", "points", "cooldown" }),
				validators.integer(0, 1000000000),
			},
			rate = { capacity = 10, refill = 5 },
		},
		-- Tirage de rareté : 1 tirage donne le livre, davantage renvoie seulement les statistiques.
		{
			name = "DebugRollBook",
			kind = "function",
			args = { validators.integer(1, 100000) },
			rate = { capacity = 5, refill = 1 },
		},
		{
			name = "DebugGrantClass",
			kind = "function",
			args = { classValidator },
			rate = { capacity = 10, refill = 5 },
		},
		-- Déclencheur de test des quêtes de rareté (les vraies quêtes arrivent en phase 9).
		{
			name = "DebugGrantNonCommon",
			kind = "function",
			args = {},
			rate = { capacity = 5, refill = 1 },
		},
		-- Marché entre joueurs. Le serveur vérifie la ville, les stocks et les écus.
		{
			name = "GetMarketState",
			kind = "function",
			args = {},
			rate = { capacity = 5, refill = 1 },
		},
		{
			name = "MarketTrade",
			kind = "function",
			args = {
				validators.oneOf({ "sell", "buyOrder", "buyNow", "sellNow" }),
				validators.string(3, 64),
				validators.integer(1, 9999),
				validators.integer(1, 100000000),
			},
			rate = { capacity = 5, refill = 2 },
		},
		{
			name = "MarketCancel",
			kind = "function",
			args = { validators.string(1, 64) },
			rate = { capacity = 8, refill = 2 },
		},
		{
			name = "MarketClaimEcus",
			kind = "function",
			args = {},
			rate = { capacity = 4, refill = 1 },
		},
		{
			name = "MarketClaimGoods",
			kind = "function",
			args = { validators.string(3, 64), validators.integer(1, 1000000) },
			rate = { capacity = 10, refill = 4 },
		},
		{
			name = "MarketChanged",
			kind = "serverEvent",
			args = {},
			rate = { capacity = 1, refill = 1 },
		},
		{
			name = "ReportClientError",
			kind = "event",
			args = { validators.string(1, 300), validators.string(0, 800) },
			rate = { capacity = 5, refill = 0.2 },
		},
		{
			name = "DebugEcho",
			kind = "function",
			args = { validators.string(1, 64), validators.integer(0, 1000) },
			rate = { capacity = 5, refill = 1 },
		},
	}
	-- Remotes des fonctions récentes : déclarés dans RemoteDefinitionsExtra (un fichier par fonction).
	for _, definition in RemoteDefinitionsExtra(validators) do
		table.insert(definitions, definition)
	end
	return definitions
end

return RemoteDefinitions
