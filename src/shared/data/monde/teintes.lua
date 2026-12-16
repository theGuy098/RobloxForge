--!strict
-- Teintes de végétation par biome : couleurs RGB (0 à 255) appliquées aux pièces nommées des arbres
-- et buissons (`Trunk`, `Foliage_A`, `Foliage_B`, `Accent`, `Glow`). Les identifiants suivent biomes.lua.
-- Foliage_A (dessous, ombre) vaut environ 70 % de Foliage_B (dessus, clair).

export type RGB = { number }

export type Teinte = {
	Trunk: RGB,
	Foliage_A: RGB,
	Foliage_B: RGB,
	Accent: RGB,
	Glow: RGB,
}

local teintes: { [string]: Teinte } = {
	-- Tempéré
	prairie_vallonnee = {
		Trunk = { 150, 105, 60 },
		Foliage_A = { 30, 140, 20 },
		Foliage_B = { 60, 200, 30 },
		Accent = { 250, 220, 60 },
		Glow = { 235, 245, 200 },
	},
	bocage_agricole = {
		Trunk = { 140, 100, 60 },
		Foliage_A = { 110, 150, 25 },
		Foliage_B = { 160, 195, 50 },
		Accent = { 245, 205, 70 },
		Glow = { 240, 240, 190 },
	},
	foret_feuillus = {
		Trunk = { 120, 85, 50 },
		Foliage_A = { 22, 105, 35 },
		Foliage_B = { 40, 150, 45 },
		Accent = { 200, 60, 30 },
		Glow = { 210, 230, 170 },
	},
	foret_coniferes = {
		Trunk = { 95, 70, 50 },
		Foliage_A = { 20, 70, 45 },
		Foliage_B = { 35, 100, 60 },
		Accent = { 170, 90, 40 },
		Glow = { 190, 220, 200 },
	},
	vallee_fluviale = {
		Trunk = { 120, 95, 65 },
		Foliage_A = { 70, 120, 60 },
		Foliage_B = { 100, 170, 85 },
		Accent = { 210, 200, 120 },
		Glow = { 200, 235, 220 },
	},
	marais_tempere = {
		Trunk = { 90, 75, 50 },
		Foliage_A = { 85, 95, 40 },
		Foliage_B = { 120, 130, 60 },
		Accent = { 150, 140, 80 },
		Glow = { 170, 210, 120 },
	},
	lande_bruyere = {
		Trunk = { 100, 75, 60 },
		Foliage_A = { 95, 65, 80 },
		Foliage_B = { 135, 95, 115 },
		Accent = { 200, 140, 190 },
		Glow = { 215, 190, 235 },
	},
	falaises_calcaires = {
		Trunk = { 180, 170, 150 },
		Foliage_A = { 90, 130, 70 },
		Foliage_B = { 130, 170, 90 },
		Accent = { 240, 240, 220 },
		Glow = { 240, 240, 225 },
	},
	-- Froid
	taiga = {
		Trunk = { 80, 60, 50 },
		Foliage_A = { 25, 70, 70 },
		Foliage_B = { 40, 100, 95 },
		Accent = { 120, 60, 40 },
		Glow = { 180, 220, 230 },
	},
	toundra = {
		Trunk = { 120, 105, 85 },
		Foliage_A = { 140, 145, 100 },
		Foliage_B = { 185, 185, 130 },
		Accent = { 210, 160, 120 },
		Glow = { 215, 235, 225 },
	},
	glacier = {
		Trunk = { 200, 215, 225 },
		Foliage_A = { 200, 220, 235 },
		Foliage_B = { 235, 245, 255 },
		Accent = { 180, 215, 240 },
		Glow = { 190, 230, 255 },
	},
	hauts_pics_enneiges = {
		Trunk = { 130, 140, 150 },
		Foliage_A = { 185, 200, 215 },
		Foliage_B = { 220, 232, 242 },
		Accent = { 160, 190, 215 },
		Glow = { 200, 225, 250 },
	},
	foret_givree = {
		Trunk = { 95, 85, 80 },
		Foliage_A = { 105, 147, 168 },
		Foliage_B = { 150, 210, 240 },
		Accent = { 230, 250, 255 },
		Glow = { 120, 200, 255 },
	},
	fjords = {
		Trunk = { 90, 90, 85 },
		Foliage_A = { 75, 100, 90 },
		Foliage_B = { 110, 130, 115 },
		Accent = { 160, 175, 170 },
		Glow = { 170, 205, 200 },
	},
	-- Arides
	desert_dunes = {
		Trunk = { 120, 90, 60 },
		Foliage_A = { 112, 112, 49 },
		Foliage_B = { 160, 160, 70 },
		Accent = { 240, 190, 90 },
		Glow = { 255, 230, 170 },
	},
	desert_rocheux = {
		Trunk = { 115, 85, 60 },
		Foliage_A = { 120, 115, 60 },
		Foliage_B = { 160, 160, 80 },
		Accent = { 200, 140, 80 },
		Glow = { 250, 220, 160 },
	},
	canyons_mesas = {
		Trunk = { 140, 90, 60 },
		Foliage_A = { 130, 110, 70 },
		Foliage_B = { 170, 140, 90 },
		Accent = { 220, 120, 60 },
		Glow = { 250, 200, 140 },
	},
	savane = {
		Trunk = { 120, 90, 60 },
		Foliage_A = { 130, 130, 60 },
		Foliage_B = { 160, 160, 70 },
		Accent = { 230, 200, 80 },
		Glow = { 250, 235, 170 },
	},
	steppe = {
		Trunk = { 120, 95, 65 },
		Foliage_A = { 170, 140, 60 },
		Foliage_B = { 215, 180, 80 },
		Accent = { 240, 215, 110 },
		Glow = { 255, 240, 190 },
	},
	oasis = {
		Trunk = { 130, 95, 60 },
		Foliage_A = { 40, 170, 60 },
		Foliage_B = { 70, 220, 80 },
		Accent = { 200, 120, 50 },
		Glow = { 200, 255, 220 },
	},
	salines = {
		Trunk = { 200, 190, 170 },
		Foliage_A = { 215, 205, 180 },
		Foliage_B = { 240, 232, 210 },
		Accent = { 250, 250, 240 },
		Glow = { 255, 250, 230 },
	},
	-- Tropical
	jungle = {
		Trunk = { 90, 60, 35 },
		Foliage_A = { 14, 84, 28 },
		Foliage_B = { 20, 120, 40 },
		Accent = { 230, 60, 80 },
		Glow = { 180, 255, 120 },
	},
	mangrove = {
		Trunk = { 85, 65, 50 },
		Foliage_A = { 45, 85, 55 },
		Foliage_B = { 65, 115, 70 },
		Accent = { 230, 160, 90 },
		Glow = { 200, 255, 200 },
	},
	foret_bambous = {
		Trunk = { 120, 160, 80 },
		Foliage_A = { 105, 150, 84 },
		Foliage_B = { 150, 215, 120 },
		Accent = { 220, 240, 150 },
		Glow = { 220, 255, 190 },
	},
	archipel_tropical = {
		Trunk = { 120, 85, 55 },
		Foliage_A = { 35, 112, 63 },
		Foliage_B = { 50, 160, 90 },
		Accent = { 240, 230, 200 },
		Glow = { 200, 255, 240 },
	},
	foret_nuages = {
		Trunk = { 100, 95, 95 },
		Foliage_A = { 60, 130, 130 },
		Foliage_B = { 85, 180, 170 },
		Accent = { 210, 240, 230 },
		Glow = { 180, 240, 250 },
	},
	-- Volcanique
	volcan_actif = {
		Trunk = { 40, 35, 35 },
		Foliage_A = { 60, 30, 25 },
		Foliage_B = { 100, 45, 30 },
		Accent = { 255, 140, 40 },
		Glow = { 255, 110, 30 },
	},
	plaine_cendres = {
		Trunk = { 40, 35, 35 },
		Foliage_A = { 63, 56, 49 },
		Foliage_B = { 90, 80, 70 },
		Accent = { 150, 120, 90 },
		Glow = { 170, 110, 70 },
	},
	champs_geothermiques = {
		Trunk = { 90, 70, 60 },
		Foliage_A = { 110, 130, 60 },
		Foliage_B = { 150, 160, 80 },
		Accent = { 240, 220, 60 },
		Glow = { 255, 200, 90 },
	},
	plateau_foudroye = {
		Trunk = { 90, 95, 110 },
		Foliage_A = { 80, 90, 110 },
		Foliage_B = { 115, 125, 145 },
		Accent = { 200, 210, 240 },
		Glow = { 160, 200, 255 },
	},
	foret_petrifiee = {
		Trunk = { 130, 125, 120 },
		Foliage_A = { 105, 105, 105 },
		Foliage_B = { 150, 150, 150 },
		Accent = { 200, 190, 170 },
		Glow = { 220, 215, 200 },
	},
	-- Côtes
	cote_rocheuse = {
		Trunk = { 110, 95, 80 },
		Foliage_A = { 75, 95, 65 },
		Foliage_B = { 105, 135, 90 },
		Accent = { 200, 140, 120 },
		Glow = { 210, 235, 215 },
	},
	plages_dunes_cotieres = {
		Trunk = { 150, 130, 100 },
		Foliage_A = { 120, 140, 90 },
		Foliage_B = { 160, 175, 110 },
		Accent = { 240, 225, 190 },
		Glow = { 250, 245, 220 },
	},
	recifs = {
		Trunk = { 140, 110, 90 },
		Foliage_A = { 40, 120, 140 },
		Foliage_B = { 60, 160, 170 },
		Accent = { 255, 120, 140 },
		Glow = { 150, 240, 255 },
	},
	lacs_altitude = {
		Trunk = { 100, 85, 70 },
		Foliage_A = { 60, 110, 80 },
		Foliage_B = { 90, 150, 100 },
		Accent = { 190, 215, 230 },
		Glow = { 180, 230, 245 },
	},
	-- Souterrains
	grottes_cristallines = {
		Trunk = { 80, 70, 90 },
		Foliage_A = { 91, 63, 140 },
		Foliage_B = { 130, 90, 200 },
		Accent = { 220, 180, 255 },
		Glow = { 170, 120, 255 },
	},
	gouffres_profonds = {
		Trunk = { 35, 40, 60 },
		Foliage_A = { 30, 45, 80 },
		Foliage_B = { 45, 70, 110 },
		Accent = { 90, 140, 200 },
		Glow = { 120, 200, 160 },
	},
	-- Fantastiques
	foret_champignons = {
		Trunk = { 200, 190, 200 },
		Foliage_A = { 119, 63, 133 },
		Foliage_B = { 170, 90, 190 },
		Accent = { 255, 220, 120 },
		Glow = { 220, 150, 255 },
	},
	bois_feerique = {
		Trunk = { 150, 140, 130 },
		Foliage_A = { 133, 161, 154 },
		Foliage_B = { 190, 230, 220 },
		Accent = { 255, 240, 200 },
		Glow = { 200, 255, 230 },
	},
	iles_flottantes = {
		Trunk = { 150, 110, 80 },
		Foliage_A = { 110, 190, 110 },
		Foliage_B = { 150, 230, 140 },
		Accent = { 255, 240, 160 },
		Glow = { 220, 255, 200 },
	},
	terres_corrompues = {
		Trunk = { 45, 30, 40 },
		Foliage_A = { 63, 28, 77 },
		Foliage_B = { 90, 40, 110 },
		Accent = { 150, 60, 130 },
		Glow = { 190, 60, 220 },
	},
	champ_bataille_ancien = {
		Trunk = { 95, 75, 55 },
		Foliage_A = { 85, 80, 55 },
		Foliage_B = { 120, 110, 70 },
		Accent = { 150, 60, 40 },
		Glow = { 200, 170, 120 },
	},
}

return teintes
