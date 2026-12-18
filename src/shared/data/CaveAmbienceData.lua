--!strict
-- Réglages de l'ambiance des grottes du plateau (données pures, aucun appel Roblox).
-- CaveAmbience calcule à partir d'ici ; CaveAmbienceController applique côté client.
-- Les couleurs sont des triplets RGB entre 0 et 1, pour rester pur et testable sous Lune.

export type Band = {
	from: number, -- profondeur à partir de laquelle la bande s'applique (studs, sous le bord)
	ambient: number, -- facteur multiplicatif sur l'ambiance venue d'AtmosphereController
	fog: number, -- facteur multiplicatif sur la distance de brouillard
	crystal: number, -- facteur multiplicatif sur la luminosité des cristaux
}

export type Kind = {
	ambient: number, -- facteur d'ambiance propre au type de salle
	fog: number, -- facteur de brouillard propre au type de salle
	brightness: number, -- ColorCorrection : négatif = plus sombre
	contrast: number,
	saturation: number,
	tint: { number }, -- teinte bleutée, RGB 0..1, mélangée à blanc selon le poids
	crystal: number, -- facteur des cristaux dans ce type de salle
	echoes: { string }, -- identifiants LOGIQUES de sons d'écho ; à fournir (voir docs/falaises_et_grottes.md)
}

local CaveAmbienceData = {}

-- Distance sur laquelle l'ambiance grotte monte de zéro à pleine, à partir de chaque entrée.
CaveAmbienceData.TRANSITION_STUDS = 25

-- Bandes de profondeur, de la plus proche du bord à la plus profonde. La chambre est à ~7000 studs.
CaveAmbienceData.bands = {
	{ from = 0, ambient = 0.9, fog = 0.9, crystal = 0.8 },
	{ from = 1500, ambient = 0.75, fog = 0.8, crystal = 1.0 },
	{ from = 5000, ambient = 0.6, fog = 0.7, crystal = 1.2 },
} :: { Band }

CaveAmbienceData.kinds = {
	couloir = {
		ambient = 0.55,
		fog = 0.6,
		brightness = -0.06,
		contrast = 0.12,
		saturation = -0.2,
		tint = { 0.8, 0.9, 1.0 },
		crystal = 1.0,
		-- Sons à fournir : aucun n'existe encore dans SfxCustom. SfxController.custom ne joue rien
		-- pour un nom inconnu, donc la liste peut être posée avant les assets.
		echoes = { "cave_drip", "cave_echo_stone" },
	},
	chambre = {
		ambient = 0.45,
		fog = 0.5,
		brightness = -0.1,
		contrast = 0.18,
		saturation = -0.3,
		tint = { 0.7, 0.8, 1.0 },
		crystal = 1.4,
		echoes = { "cave_echo_stone", "cave_wind_low", "cave_drip" },
	},
} :: { [string]: Kind }

-- Intervalle des échos, en secondes : bornes inclusives pour le tirage déterministe.
CaveAmbienceData.ECHO_MIN_SECONDS = 9
CaveAmbienceData.ECHO_MAX_SECONDS = 22

-- Scintillement des cristaux : fréquence (Hz) et amplitude relative de la pulsation sinusoïdale.
CaveAmbienceData.PULSE_HZ = 0.25
CaveAmbienceData.PULSE_AMPLITUDE = 0.2

return CaveAmbienceData
