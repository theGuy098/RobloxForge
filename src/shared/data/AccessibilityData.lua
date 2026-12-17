--!strict
-- Données d'accessibilité : modes daltoniens, palettes de remplacement pour les couleurs de rareté et de
-- statut, tailles de texte, options par défaut et touches par défaut. Les couleurs sont des triplets
-- RVB de 0 à 255. La logique est dans shared/logic/Accessibility.lua, qui vérifie par test que les
-- palettes restent distinctes.

local AccessibilityData = {}

AccessibilityData.modes = { "none", "protanopia", "deuteranopia", "tritanopia" }

AccessibilityData.modeLabels = {
	none = "Aucun",
	protanopia = "Protanopie (rouge)",
	deuteranopia = "Deutéranopie (vert)",
	tritanopia = "Tritanopie (bleu)",
}

-- Matrices de Machado, Oliveira et Fernandes (2009), gravité maximale, appliquées au RVB linéaire.
-- Chaque ligne somme à 1 : le gris reste gris après simulation.
AccessibilityData.matrices = {
	protanopia = {
		{ 0.152286, 1.052583, -0.204868 },
		{ 0.114503, 0.786281, 0.099216 },
		{ -0.003882, -0.048116, 1.051998 },
	},
	deuteranopia = {
		{ 0.367322, 0.860646, -0.227968 },
		{ 0.280085, 0.672501, 0.047413 },
		{ -0.011820, 0.042940, 0.968881 },
	},
	tritanopia = {
		{ 1.255528, -0.076749, -0.178779 },
		{ -0.078411, 0.930809, 0.147602 },
		{ 0.004733, 0.691367, 0.303900 },
	},
}

-- Écart minimal (ΔE CIE76) exigé entre deux couleurs d'une même palette, après simulation du mode.
-- 20 correspond à des teintes qu'on distingue d'un coup d'œil, même en vision réduite.
AccessibilityData.minDeltaE = 20

-- Palettes de rareté (commun, rare, épique, légendaire) et de statut (bon, mauvais, avertissement)
-- pour chaque mode. « none » reprend les couleurs de Theme.lua ; les autres sont trouvées par recherche
-- pour maximiser l'écart minimal sous simulation, en restant proches de l'original.
AccessibilityData.palettes = {
	none = {
		rarity = {
			commun = { 110, 98, 84 },
			rare = { 44, 98, 168 },
			epique = { 124, 62, 168 },
			legendaire = { 196, 116, 32 },
		},
		status = {
			good = { 88, 128, 70 },
			bad = { 160, 62, 48 },
			warn = { 190, 128, 52 },
		},
	},
	protanopia = {
		rarity = {
			commun = { 119, 109, 82 },
			rare = { 53, 106, 145 },
			epique = { 69, 59, 186 },
			legendaire = { 208, 123, 35 },
		},
		status = {
			good = { 88, 133, 70 },
			bad = { 160, 62, 48 },
			warn = { 202, 140, 52 },
		},
	},
	deuteranopia = {
		rarity = {
			commun = { 113, 102, 79 },
			rare = { 0, 79, 218 },
			epique = { 144, 82, 167 },
			legendaire = { 199, 122, 22 },
		},
		status = {
			good = { 10, 78, 171 },
			bad = { 161, 32, 56 },
			warn = { 255, 249, 0 },
		},
	},
	tritanopia = {
		rarity = {
			commun = { 110, 113, 89 },
			rare = { 30, 120, 195 },
			epique = { 146, 61, 166 },
			legendaire = { 198, 116, 33 },
		},
		status = {
			good = { 72, 191, 134 },
			bad = { 231, 0, 0 },
			warn = { 185, 140, 67 },
		},
	},
}

-- Tailles de texte proposées, en multiplicateur de la taille de base.
AccessibilityData.textScales = { 0.9, 1, 1.15, 1.3 }

AccessibilityData.defaults = {
	colorblind = "none",
	textScale = 1,
	reduceMotion = false,
	subtitles = false,
	highContrast = false,
}

-- Ordre d'affichage des actions remappables, avec leur libellé en français.
AccessibilityData.actionOrder = {
	"inventory",
	"character",
	"classes",
	"destiny",
	"forge",
	"workshop",
	"market",
	"arsenal",
	"skill1",
	"skill2",
	"skill3",
	"skill4",
	"armorSkill1",
	"armorSkill2",
	"armorSkill3",
	"dodge",
}

AccessibilityData.actionLabels = {
	inventory = "Inventaire",
	character = "Personnage",
	classes = "Classes",
	destiny = "Destin",
	forge = "Forge",
	workshop = "Atelier",
	market = "Marché",
	arsenal = "Arsenal",
	skill1 = "Compétence 1",
	skill2 = "Compétence 2",
	skill3 = "Compétence 3",
	skill4 = "Compétence 4",
	armorSkill1 = "Compétence d'armure 1",
	armorSkill2 = "Compétence d'armure 2",
	armorSkill3 = "Compétence d'armure 3",
	dodge = "Esquive",
}

-- Touches par défaut, sous forme de noms d'Enum.KeyCode.
AccessibilityData.defaultBindings = {
	inventory = "I",
	character = "C",
	classes = "K",
	destiny = "N",
	forge = "F",
	workshop = "J",
	market = "M",
	arsenal = "B",
	skill1 = "One",
	skill2 = "Two",
	skill3 = "Three",
	skill4 = "Four",
	armorSkill1 = "Z",
	armorSkill2 = "X",
	armorSkill3 = "Y",
	dodge = "LeftControl",
}

return AccessibilityData
