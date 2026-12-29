--!strict
-- Entrées de menu optionnelles : quelles pages supplémentaires apparaissent dans le menu en rond, selon
-- les drapeaux de ServerConfig.features. Logique pure : aucun service Roblox et aucun Enum ici. La touche
-- est donnée par son nom (par exemple « L ») : c'est au HUD de la traduire en Enum.KeyCode.

export type Flags = { [string]: boolean }

export type Spec = {
	id: string,
	key: string,
	shortcut: string,
	feature: string,
}

-- Ordre d'affichage dans le menu. Chaque id correspond à l'identifiant de la page (QuestJournalPage.id, etc.)
-- et chaque touche doit rester libre : ni le HUD ni le combat (G = ultime, R, V, Z, X, Y, etc.) ne l'utilisent.
-- Les pages optionnelles s'insèrent après « Classes » : c'est la boucle de Hud qui les place.
local SPECS: { Spec } = {
	{ id = "quests", key = "menu_quests", shortcut = "L", feature = "quests" },
	{ id = "achievements", key = "menu_achievements", shortcut = "U", feature = "rewards" },
	{ id = "characterSheet", key = "menu_fiche", shortcut = "P", feature = "characterSheet" },
	{ id = "groupe", key = "groupe_titre", shortcut = "Unknown", feature = "social" },
	{ id = "echange", key = "echange_titre", shortcut = "Unknown", feature = "trade" },
	{ id = "liens", key = "liens_titre", shortcut = "Unknown", feature = "reputation" },
	{ id = "guilde", key = "guilde_titre", shortcut = "Unknown", feature = "guilde" },
	-- Réglages : pas de touche, on y va par le menu en rond.
	{
		id = "settings",
		key = "ui_reglages_titre",
		shortcut = "Unknown",
		feature = "settingsScreen",
	},
}

-- Place de chaque entrée dans le menu en rond, à partir du haut. Une place qui ne bouge jamais s'apprend avec la main.
local WHEEL_ORDER = {
	"inventory",
	"character",
	"destiny",
	"classes",
	"characterSheet",
	"quests",
	"map",
	"groupe",
	"echange",
	"liens",
	"guilde",
	"achievements",
	"emotes",
	"settings",
	"arsenal",
	"test",
}

local MenuEntries = {}

-- Vrai seulement si le drapeau vaut exactement `true`. Une valeur absente, nil ou d'un autre type reste
-- désactivée : une faute de frappe dans ServerConfig ne doit pas exposer une page non validée en Studio.
function MenuEntries.isEnabled(flags: any, feature: string): boolean
	if type(flags) ~= "table" then
		return false
	end
	return flags[feature] == true
end

-- Liste des entrées dont le drapeau est actif, dans l'ordre d'affichage. Chaque appel renvoie des copies
-- neuves : un appelant qui modifie son résultat ne change pas les appels suivants.
function MenuEntries.optional(flags: any): { Spec }
	local result: { Spec } = {}
	for _, spec in SPECS do
		if MenuEntries.isEnabled(flags, spec.feature) then
			table.insert(result, {
				id = spec.id,
				key = spec.key,
				shortcut = spec.shortcut,
				feature = spec.feature,
			})
		end
	end
	return result
end

-- Trie des identifiants dans l'ordre du menu en rond. Une page inconnue passe à la fin, dans son ordre d'arrivée ;
-- un doublon n'est gardé qu'une fois.
function MenuEntries.wheel(ids: { string }): { string }
	local present: { [string]: boolean } = {}
	for _, id in ids do
		present[id] = true
	end
	local result: { string } = {}
	for _, id in WHEEL_ORDER do
		if present[id] then
			table.insert(result, id)
			present[id] = nil
		end
	end
	for _, id in ids do
		if present[id] then
			table.insert(result, id)
			present[id] = nil
		end
	end
	return result
end

return MenuEntries
