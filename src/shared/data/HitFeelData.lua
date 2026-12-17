--!strict
-- Profils de « game feel » des coups : durée d'arrêt sur image (hit-stop), tremblement de caméra,
-- flash, recul visuel et timbre de l'impact. Donnée pure : les couleurs sont des triplets RVB
-- (0 à 255) pour rester utilisables hors de Roblox (tests Lune). Aucune logique ici.
--
-- Les identifiants de son (`sound`) sont des clés RÉELLES de SfxData.combat, vérifiées : un test
-- les contrôle. Une valeur nil signifie « pas de cue dédié » : le client joue alors le son
-- générique de la catégorie.

export type Rgb = { number }

export type Shake = {
	amplitude: number, -- déplacement maximal de la caméra (studs)
	roll: number, -- roulis maximal (degrés)
	duration: number, -- durée du tremblement (s)
	frequency: number, -- oscillations par seconde
}

export type Flash = {
	color: Rgb,
	duration: number, -- durée du halo de cible (s)
}

export type Impact = {
	pitch: number, -- multiplicateur de hauteur du son
	volume: number, -- multiplicateur de volume (0 à 1)
}

export type Category = {
	hitStop: number, -- arrêt sur image de l'animation du joueur local (s), entre 0 et 0,12
	shake: Shake,
	flash: Flash,
	recoil: number, -- recul visuel (studs), réservé au joueur local
	impact: Impact,
	sound: string, -- son d'impact générique (clé de SfxData.combat)
	materialSounds: boolean, -- vrai si la matière de la cible peut remplacer ce son
}

export type Material = {
	sound: string?, -- clé de SfxData.combat, ou nil
	pitch: number, -- multiplicateur de hauteur propre à la matière
}

local HitFeelData = {}

-- Seuils de classement d'un coup normal, en part des points de vie maximum infligée.
HitFeelData.thresholds = {
	medium = 0.05,
	heavy = 0.2,
}

HitFeelData.categories = {
	-- Coup léger : quasi imperceptible, on garde juste un petit claquement.
	light = {
		hitStop = 0.02,
		shake = { amplitude = 0.04, roll = 0.5, duration = 0.08, frequency = 28 },
		flash = { color = { 255, 255, 255 }, duration = 0.05 },
		recoil = 0.05,
		impact = { pitch = 1.0, volume = 0.5 },
		sound = "hit",
		materialSounds = true,
	},
	medium = {
		hitStop = 0.04,
		shake = { amplitude = 0.1, roll = 1.0, duration = 0.12, frequency = 24 },
		flash = { color = { 255, 240, 200 }, duration = 0.08 },
		recoil = 0.12,
		impact = { pitch = 1.0, volume = 0.7 },
		sound = "hit",
		materialSounds = true,
	},
	heavy = {
		hitStop = 0.07,
		shake = { amplitude = 0.22, roll = 2.0, duration = 0.2, frequency = 20 },
		flash = { color = { 255, 220, 160 }, duration = 0.12 },
		recoil = 0.3,
		impact = { pitch = 0.85, volume = 0.9 },
		sound = "hitHeavy",
		materialSounds = true,
	},
	-- Coup critique : la lueur dorée du chiffre de dégâts, un peu plus d'arrêt que « lourd ».
	critical = {
		hitStop = 0.09,
		shake = { amplitude = 0.3, roll = 2.5, duration = 0.22, frequency = 22 },
		flash = { color = { 255, 196, 66 }, duration = 0.14 },
		recoil = 0.35,
		impact = { pitch = 1.2, volume = 1.0 },
		sound = "critical",
		materialSounds = true,
	},
	-- Coup mortel : le plus long arrêt, pour que la mort se remarque.
	killed = {
		hitStop = 0.1,
		shake = { amplitude = 0.35, roll = 2.5, duration = 0.3, frequency = 18 },
		flash = { color = { 255, 90, 90 }, duration = 0.16 },
		recoil = 0.4,
		impact = { pitch = 0.7, volume = 1.0 },
		sound = "hitHeavy",
		materialSounds = true,
	},
	-- Coup paré ou bloqué : sec, aigu, court ; le tremblement reste faible.
	blocked = {
		hitStop = 0.03,
		shake = { amplitude = 0.12, roll = 1.0, duration = 0.1, frequency = 30 },
		flash = { color = { 150, 200, 255 }, duration = 0.08 },
		recoil = 0.08,
		impact = { pitch = 1.3, volume = 0.6 },
		sound = "block",
		materialSounds = false,
	},
	-- Le joueur local est touché : plus lent, plus grave, flash rouge.
	hurt = {
		hitStop = 0.06,
		shake = { amplitude = 0.25, roll = 2.0, duration = 0.25, frequency = 16 },
		flash = { color = { 255, 60, 60 }, duration = 0.18 },
		recoil = 0.2,
		impact = { pitch = 0.8, volume = 0.9 },
		sound = "hit",
		materialSounds = false,
	},
} :: { [string]: Category }

-- Variantes par matière de la cible. `sound` renvoie à SfxData.combat ; `nil` = son générique.
HitFeelData.materials = {
	chair = { sound = "hit", pitch = 1.0 },
	os = { sound = "hitHeavy", pitch = 0.9 },
	metal = { sound = "metal", pitch = 1.15 },
	roche = { sound = "pierre", pitch = 0.85 },
	bois = { sound = "bois", pitch = 1.0 },
	-- Pas de cue de magie générique dans SfxData : on ne lui en invente pas, le son générique reste.
	magie = { sound = nil, pitch = 1.2 },
	spectre = { sound = "sombre", pitch = 0.8 },
	-- SfxData.sounds contient une eau, mais aucun cue de combat ne la porte : son générique.
	eau = { sound = nil, pitch = 1.05 },
} :: { [string]: Material }

HitFeelData.defaultCategory = "light"
HitFeelData.defaultMaterial = "chair"

return HitFeelData
