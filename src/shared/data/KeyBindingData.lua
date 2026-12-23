--!strict
-- Données du remappage des touches : actions remappables (identifiant stable, contexte, touche par
-- défaut, clé de libellé et libellé français de repli), actions figées avec leur raison, et touches
-- réservées. Les touches par défaut reprennent celles lues aujourd'hui dans le code client ; le champ
-- `source` indique le fichier qui les lit.
--
-- Un contexte regroupe les actions qui peuvent être déclenchées par la même situation de jeu. Deux
-- actions d'un même contexte ne partagent jamais une touche. Deux contextes différents le peuvent :
-- c'est le cas de F (forge, menus) et de F (deuxième capacité, combat), qui restent des doublons
-- existants signalés dans docs/touches_integration.md.
--
-- Les noms de touches sont des noms d'Enum.KeyCode, sans préfixe. La logique est dans
-- shared/logic/KeyBindings.lua.

local KeyBindingData = {}

-- Longueur maximale d'un nom de touche (le plus long nom d'Enum.KeyCode utilisé ici est court).
KeyBindingData.maxKeyNameLength = 32

-- Actions remappables, dans l'ordre d'affichage. Les identifiants repris d'AccessibilityData
-- (inventory, skill1...) gardent le même sens, pour que SettingsPage puisse s'appuyer sur ce module.
KeyBindingData.actions = {
	-- Menus : raccourcis du Hud (Hud.lua, table MENU) et des entrées optionnelles (MenuEntries.lua).
	{
		id = "inventory",
		context = "menus",
		defaultKey = "I",
		labelKey = "keybind_inventory",
		labelFr = "Inventaire",
		source = "src/client/ui/Hud.lua",
	},
	{
		id = "character",
		context = "menus",
		defaultKey = "C",
		labelKey = "keybind_character",
		labelFr = "Personnage",
		source = "src/client/ui/Hud.lua",
	},
	{
		id = "classes",
		context = "menus",
		defaultKey = "K",
		labelKey = "keybind_classes",
		labelFr = "Classes",
		source = "src/client/ui/Hud.lua",
	},
	{
		id = "destiny",
		context = "menus",
		defaultKey = "N",
		labelKey = "keybind_destiny",
		labelFr = "Destin",
		source = "src/client/ui/Hud.lua",
	},
	{
		id = "forge",
		context = "menus",
		defaultKey = "F",
		labelKey = "keybind_forge",
		labelFr = "Forge",
		source = "src/client/ui/Hud.lua",
	},
	{
		id = "workshop",
		context = "menus",
		defaultKey = "J",
		labelKey = "keybind_workshop",
		labelFr = "Atelier",
		source = "src/client/ui/Hud.lua",
	},
	{
		id = "market",
		context = "menus",
		defaultKey = "M",
		labelKey = "keybind_market",
		labelFr = "Marché",
		source = "src/client/ui/Hud.lua",
	},
	{
		id = "arsenal",
		context = "menus",
		defaultKey = "B",
		labelKey = "keybind_arsenal",
		labelFr = "Arsenal",
		source = "src/client/ui/Hud.lua",
	},
	{
		id = "quests",
		context = "menus",
		defaultKey = "L",
		labelKey = "keybind_quests",
		labelFr = "Quêtes",
		source = "src/shared/logic/MenuEntries.lua",
	},
	{
		id = "achievements",
		context = "menus",
		defaultKey = "U",
		labelKey = "keybind_achievements",
		labelFr = "Succès",
		source = "src/shared/logic/MenuEntries.lua",
	},
	{
		id = "characterSheet",
		context = "menus",
		defaultKey = "P",
		labelKey = "keybind_characterSheet",
		labelFr = "Fiche du personnage",
		source = "src/shared/logic/MenuEntries.lua",
	},
	-- Combat : touches de CombatController.bindings (lues par ContextActionService, InputAction).
	{
		id = "combatSkill1",
		context = "combat",
		defaultKey = "R",
		labelKey = "keybind_combatSkill1",
		labelFr = "Capacité 1 (combat)",
		source = "src/client/controllers/combat/CombatController.lua",
	},
	{
		id = "combatSkill2",
		context = "combat",
		defaultKey = "F",
		labelKey = "keybind_combatSkill2",
		labelFr = "Capacité 2 (combat)",
		source = "src/client/controllers/combat/CombatController.lua",
	},
	{
		id = "combatUltimate",
		context = "combat",
		defaultKey = "G",
		labelKey = "keybind_combatUltimate",
		labelFr = "Ultime",
		source = "src/client/controllers/combat/CombatController.lua",
	},
	{
		id = "combatGuard",
		context = "combat",
		defaultKey = "V",
		labelKey = "keybind_combatGuard",
		labelFr = "Garde",
		source = "src/client/controllers/combat/CombatController.lua",
	},
	{
		id = "combatDodge",
		context = "combat",
		defaultKey = "Q",
		labelKey = "keybind_combatDodge",
		labelFr = "Esquive",
		source = "src/client/controllers/combat/CombatController.lua",
	},
	-- Barre de compétences (SkillBar) : touches 1 à 4 du clavier principal.
	{
		id = "skill1",
		context = "combat",
		defaultKey = "One",
		labelKey = "keybind_skill1",
		labelFr = "Compétence 1",
		source = "src/client/ui/SkillBar.lua",
	},
	{
		id = "skill2",
		context = "combat",
		defaultKey = "Two",
		labelKey = "keybind_skill2",
		labelFr = "Compétence 2",
		source = "src/client/ui/SkillBar.lua",
	},
	{
		id = "skill3",
		context = "combat",
		defaultKey = "Three",
		labelKey = "keybind_skill3",
		labelFr = "Compétence 3",
		source = "src/client/ui/SkillBar.lua",
	},
	{
		id = "skill4",
		context = "combat",
		defaultKey = "Four",
		labelKey = "keybind_skill4",
		labelFr = "Compétence 4",
		source = "src/client/ui/SkillBar.lua",
	},
	-- Compétences d'armure (ArmorSkillBar).
	{
		id = "armorSkill1",
		context = "combat",
		defaultKey = "Z",
		labelKey = "keybind_armorSkill1",
		labelFr = "Compétence d'armure 1",
		source = "src/client/ui/ArmorSkillBar.lua",
	},
	{
		id = "armorSkill2",
		context = "combat",
		defaultKey = "X",
		labelKey = "keybind_armorSkill2",
		labelFr = "Compétence d'armure 2",
		source = "src/client/ui/ArmorSkillBar.lua",
	},
	{
		id = "armorSkill3",
		context = "combat",
		defaultKey = "Y",
		labelKey = "keybind_armorSkill3",
		labelFr = "Compétence d'armure 3",
		source = "src/client/ui/ArmorSkillBar.lua",
	},
	-- Montures (MountController) : fonctionnalité désactivée par ServerConfig.features.mounts.
	{
		id = "mountSummon",
		context = "mount",
		defaultKey = "M",
		labelKey = "keybind_mountSummon",
		labelFr = "Invoquer la monture",
		source = "src/client/controllers/MountController.lua",
	},
	{
		id = "mountGlider",
		context = "mount",
		defaultKey = "G",
		labelKey = "keybind_mountGlider",
		labelFr = "Planeur",
		source = "src/client/controllers/MountController.lua",
	},
}

-- Actions lues par le client mais figées, avec les touches qu'elles utilisent et la raison.
KeyBindingData.fixedKeys = {
	{
		id = "attack",
		keys = { "MouseLeftButton", "ButtonR2" },
		reason = "Clic de souris ou gâchette de manette : le remappage ne couvre que le clavier.",
	},
	{
		id = "guardMouse",
		keys = { "MouseMiddleButton", "ButtonL2" },
		reason = "Deuxième touche de garde, portée par la souris et la manette.",
	},
	{
		id = "keypadSkills",
		keys = { "KeypadOne", "KeypadTwo", "KeypadThree", "KeypadFour" },
		reason = "Doublons du pavé numérique des compétences 1 à 4, qui suivent skill1 à skill4.",
	},
	{
		id = "cinematicSkip",
		keys = { "Space", "Return" },
		reason = "Passer une cinématique : touches fixes, indiquées dans l'écran de séquence.",
	},
	{
		id = "dialogueClose",
		keys = { "Escape" },
		reason = "Fermer un dialogue ou une page : réservée à l'interface.",
	},
	{
		id = "sprintModifier",
		keys = { "LeftControl", "RightControl" },
		reason = "Modificateur maintenu lu par MovementController ; l'esquive reste sur combatDodge.",
	},
	{
		id = "mouseLock",
		keys = { "LeftAlt", "LeftShift", "RightShift" },
		reason = "Verrouillage de la souris (MouseLockController) : combinaisons fixes.",
	},
	{
		id = "diagnosticToggle",
		keys = { "F9" },
		reason = "Affichage du diagnostic (DiagnosticOverlay), outil technique.",
	},
	{
		id = "markMenu",
		keys = { "H", "DPadUp" },
		reason = "Menu en rond (MarkMenu) : la marque levée, à la même place pour tous.",
	},
	{
		id = "emoteWheel",
		keys = { "O", "DPadDown" },
		reason = "Roue des gestes et des phrases (EmoteController), drapeau emotes.",
	},
	{
		id = "testPage",
		keys = { "T" },
		reason = "Page de test, disponible seulement dans Studio.",
	},
}

-- Touches qu'aucune action ne peut prendre, avec la raison. Elles appartiennent à Roblox ou au système.
KeyBindingData.forbiddenKeys = {
	{ key = "Escape", reason = "Menu Roblox et fermeture des pages." },
	{
		key = "Unknown",
		reason = "Touche non identifiée : elle ne peut pas être reconnue au retour.",
	},
	{ key = "Tab", reason = "Navigation du menu Roblox." },
	{ key = "Return", reason = "Validation des champs de saisie et du chat." },
	{ key = "Slash", reason = "Ouverture du chat Roblox." },
	{ key = "Backspace", reason = "Effacement dans les champs de saisie." },
	{ key = "PrintScreen", reason = "Touche système (capture d'écran)." },
	{ key = "Pause", reason = "Touche système." },
	{ key = "ScrollLock", reason = "Touche système." },
}

return KeyBindingData
