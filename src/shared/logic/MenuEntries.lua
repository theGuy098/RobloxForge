--!strict
-- Entrées de menu optionnelles : quelles pages supplémentaires apparaissent dans le menu latéral, selon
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

return MenuEntries
