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
	{ id = "arbre", key = "arbre_titre", shortcut = "Unknown", feature = "arbreMarque" },
	{ id = "quests", key = "menu_quests", shortcut = "L", feature = "quests" },
	{ id = "achievements", key = "menu_achievements", shortcut = "U", feature = "rewards" },
	{ id = "characterSheet", key = "menu_fiche", shortcut = "P", feature = "characterSheet" },
	{
		id = "competences",
		key = "competences_titre",
		shortcut = "Unknown",
		feature = "pageCompetences",
	},
	{ id = "boss", key = "boss_titre", shortcut = "Unknown", feature = "pageBoss" },
	{ id = "ecurie", key = "ecurie_titre", shortcut = "Unknown", feature = "mounts" },
	{ id = "groupe", key = "groupe_titre", shortcut = "Unknown", feature = "social" },
	{ id = "echange", key = "echange_titre", shortcut = "Unknown", feature = "trade" },
	{ id = "liens", key = "liens_titre", shortcut = "Unknown", feature = "reputation" },
	{ id = "courrier", key = "courrier_menu", shortcut = "Unknown", feature = "courrier" },
	{ id = "maitriseArmes", key = "armes_menu", shortcut = "Unknown", feature = "maitriseArmes" },
	{
		id = "reserveGravure",
		key = "reserve_menu",
		shortcut = "Unknown",
		feature = "reserveGravure",
	},
	{ id = "eveil", key = "eveil_menu", shortcut = "Unknown", feature = "eveil" },
	{ id = "chefsOeuvre", key = "chef_menu", shortcut = "Unknown", feature = "chefsOeuvre" },
	{ id = "hospice", key = "hospice_menu", shortcut = "Unknown", feature = "hospice" },
	{ id = "chroniques", key = "chroniques_menu", shortcut = "Unknown", feature = "chroniques" },
	{ id = "fetes", key = "fetes_titre", shortcut = "Unknown", feature = "fetesSaison" },
	{ id = "carnet", key = "carnet_titre", shortcut = "Unknown", feature = "decouvertes" },
	{ id = "bannieres", key = "banniere_menu", shortcut = "Unknown", feature = "factionsVilles" },
	{ id = "guilde", key = "guilde_titre", shortcut = "Unknown", feature = "guilde" },
	{ id = "guildeJoueurs", key = "gj_menu", shortcut = "Unknown", feature = "guildeJoueurs" },
	{ id = "mentor", key = "mentor_titre", shortcut = "Unknown", feature = "mentor" },
	-- Pas des pages : des actions du HUD (changer de mode de combat, ouvrir le panneau de justice).
	{ id = "pvp", key = "crime_mode_attaque", shortcut = "Unknown", feature = "pvp" },
	{ id = "crime", key = "menu_crime", shortcut = "Unknown", feature = "crime" },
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
	"arbre",
	"destiny",
	"classes",
	"competences",
	"characterSheet",
	"quests",
	"boss",
	"ecurie",
	"map",
	"social",
	"groupe",
	"echange",
	"liens",
	"courrier",
	"maitriseArmes",
	"reserveGravure",
	"eveil",
	"chefsOeuvre",
	"hospice",
	"chroniques",
	"fetes",
	"carnet",
	"bannieres",
	"guilde",
	"guildeJoueurs",
	"mentor",
	"pvp",
	"crime",
	"achievements",
	"emotes",
	"settings",
	"arsenal",
	"test",
}

local MenuEntries = {}

-- Ce qui touche aux autres joueurs tient dans une seconde roue, ouverte par une seule entrée : la roue
-- principale reste sous sa limite même avec tous les drapeaux allumés.
MenuEntries.SOCIAL = "social"
local SOCIAL_IDS = {
	groupe = true,
	echange = true,
	liens = true,
	courrier = true,
	maitriseArmes = true,
	reserveGravure = true,
	eveil = true,
	chefsOeuvre = true,
	hospice = true,
	chroniques = true,
	fetes = true,
	carnet = true,
	bannieres = true,
	guilde = true,
	guildeJoueurs = true,
	mentor = true,
	pvp = true,
	crime = true,
}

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

-- Sépare des identifiants déjà rangés en (roue principale, roue des autres). Une seule entrée de ce genre
-- reste sur la roue principale : un détour ne se justifie qu'à partir de deux.
function MenuEntries.group(ids: { string }): ({ string }, { string })
	local others: { string } = {}
	for _, id in ids do
		if SOCIAL_IDS[id] then
			table.insert(others, id)
		end
	end
	if #others < 2 then
		return table.clone(ids), {}
	end
	local main: { string } = {}
	local placed = false
	for _, id in ids do
		if not SOCIAL_IDS[id] then
			table.insert(main, id)
		elseif not placed then
			placed = true
			table.insert(main, MenuEntries.SOCIAL)
		end
	end
	return main, others
end

return MenuEntries
