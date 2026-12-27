--!strict
-- Table des événements sonores nommés : les autres agents appellent un NOM, jamais un fichier.
-- Chaque événement a un ou plusieurs fichiers synthétisés (AudioAssets, variantes tirées au hasard) ET un
-- repli : un son officiel de SfxData.sounds (provenance vérifiée) ou "natif" (son du personnage Roblox).
-- Aucun nom ne dévoile l'histoire (plan §3).

export type Fallback = { sound: string, volume: number, pitch: number? }
export type Event = {
	-- Fichiers de AudioAssets.files ; variante tirée au hasard.
	files: { string }?,
	-- Repli tant qu'aucun fichier n'est envoyé ; nil seulement si `native`.
	fallback: Fallback?,
	-- Vrai : le moteur joue déjà ce son (pas du personnage) ; rien à jouer en repli.
	native: boolean?,
	volume: number,
	-- Délai minimal entre deux déclenchements (secondes).
	cooldown: number,
	-- "effects" ou "ui" (groupes de AudioMix).
	group: string,
}

local function steps(family: string): { string }
	return { `pas_{family}_1`, `pas_{family}_2`, `pas_{family}_3`, `pas_{family}_4` }
end

local events: { [string]: Event } = {
	["pas.herbe"] = {
		files = steps("herbe"),
		native = true,
		volume = 0.5,
		cooldown = 0.2,
		group = "effects",
	},
	["pas.chemin"] = {
		files = steps("terre"),
		native = true,
		volume = 0.5,
		cooldown = 0.2,
		group = "effects",
	},
	["pas.pierre"] = {
		files = steps("pierre"),
		native = true,
		volume = 0.6,
		cooldown = 0.2,
		group = "effects",
	},
	["pas.bois"] = {
		files = steps("bois"),
		native = true,
		volume = 0.55,
		cooldown = 0.2,
		group = "effects",
	},
	["pas.eau"] = {
		files = steps("eau"),
		native = true,
		volume = 0.55,
		cooldown = 0.2,
		group = "effects",
	},
	["ui.clic"] = {
		fallback = { sound = "click", volume = 0.35 },
		volume = 0.35,
		cooldown = 0.05,
		group = "ui",
	},
	["ui.ouvrir"] = {
		fallback = { sound = "paper", volume = 0.4 },
		volume = 0.4,
		cooldown = 0.1,
		group = "ui",
	},
	["ui.fermer"] = {
		fallback = { sound = "close", volume = 0.3 },
		volume = 0.3,
		cooldown = 0.1,
		group = "ui",
	},
	["ui.recompense"] = {
		fallback = { sound = "coins", volume = 0.45 },
		volume = 0.45,
		cooldown = 0.6,
		group = "ui",
	},
	["ui.alerte"] = {
		fallback = { sound = "notify", volume = 0.35 },
		volume = 0.35,
		cooldown = 1,
		group = "ui",
	},
	["recolte.cueillir"] = {
		fallback = { sound = "paper", volume = 0.35, pitch = 1.5 },
		volume = 0.35,
		cooldown = 0.3,
		group = "effects",
	},
	["recolte.couper"] = {
		fallback = { sound = "snap", volume = 0.4, pitch = 0.75 },
		volume = 0.4,
		cooldown = 0.3,
		group = "effects",
	},
	["recolte.miner"] = {
		fallback = { sound = "collide", volume = 0.45, pitch = 1.4 },
		volume = 0.45,
		cooldown = 0.3,
		group = "effects",
	},
	["recolte.lancer_ligne"] = {
		fallback = { sound = "swoosh", volume = 0.35, pitch = 1.3 },
		volume = 0.35,
		cooldown = 1,
		group = "effects",
	},
	["recolte.ferrer"] = {
		files = { "amb_goutte_1" },
		fallback = { sound = "splat", volume = 0.35, pitch = 1.2 },
		volume = 0.5,
		cooldown = 0.5,
		group = "effects",
	},
	["forge.marteau"] = {
		files = { "amb_enclume_1", "amb_enclume_2", "amb_enclume_3" },
		fallback = { sound = "collide", volume = 0.55, pitch = 1.6 },
		volume = 0.7,
		cooldown = 0.15,
		group = "effects",
	},
	["forge.trempe"] = {
		files = { "amb_trempe" },
		fallback = { sound = "water", volume = 0.4, pitch = 1.6 },
		volume = 0.6,
		cooldown = 1,
		group = "effects",
	},
	["forge.etincelle"] = {
		files = { "amb_etincelle_1", "amb_etincelle_2", "amb_etincelle_3" },
		fallback = { sound = "snap", volume = 0.2, pitch = 1.8 },
		volume = 0.8,
		cooldown = 0.2,
		group = "effects",
	},
	["forge.fini"] = {
		fallback = { sound = "ping", volume = 0.4, pitch = 0.9 },
		volume = 0.4,
		cooldown = 1,
		group = "effects",
	},
	["cuisine.couper"] = {
		fallback = { sound = "snap", volume = 0.3, pitch = 1.6 },
		volume = 0.3,
		cooldown = 0.2,
		group = "effects",
	},
	["cuisine.mijoter"] = {
		fallback = { sound = "water", volume = 0.2, pitch = 1.3 },
		volume = 0.3,
		cooldown = 1,
		group = "effects",
	},
	["cuisine.servir"] = {
		fallback = { sound = "cupboard", volume = 0.3, pitch = 1.3 },
		volume = 0.3,
		cooldown = 0.5,
		group = "effects",
	},
	["habitant.porte"] = {
		fallback = { sound = "door", volume = 0.25, pitch = 0.9 },
		volume = 0.25,
		cooldown = 1,
		group = "effects",
	},
	["monstre.grogne"] = {
		fallback = { sound = "groan", volume = 0.35, pitch = 0.6 },
		volume = 0.35,
		cooldown = 1,
		group = "effects",
	},
	["monde.cloche"] = {
		files = { "amb_cloche_a" },
		fallback = { sound = "stinger", volume = 0.3, pitch = 0.5 },
		volume = 1,
		cooldown = 20,
		group = "effects",
	},
	["monde.cloche_lointaine"] = {
		files = { "amb_cloche_b" },
		fallback = { sound = "stinger", volume = 0.15, pitch = 0.5 },
		volume = 1,
		cooldown = 20,
		group = "effects",
	},
	["monde.goutte"] = {
		files = { "amb_goutte_1", "amb_goutte_2", "amb_goutte_3", "amb_goutte_4" },
		fallback = { sound = "drip", volume = 0.3 },
		volume = 0.6,
		cooldown = 2,
		group = "effects",
	},
	["ouverture.craquement"] = {
		fallback = { sound = "explosion", volume = 0.6, pitch = 0.3 },
		volume = 0.7,
		cooldown = 5,
		group = "effects",
	},
	["ouverture.battement"] = {
		fallback = { sound = "thud", volume = 0.6, pitch = 0.5 },
		volume = 0.6,
		cooldown = 1,
		group = "effects",
	},
}

return { events = events }
