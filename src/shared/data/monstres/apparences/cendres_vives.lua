--!strict
-- Palettes et matériaux des espèces de la région cendres_vives (zone Coulées de Brasillon) et de ses boss (§3.4).
-- Un rôle par pièce du maillage (art/export/monstres.json). Contraintes §3.2 et §3.3 vérifiées par script.

type Role = { rgb: { number }, materiau: string }
type Apparence = {
	dominante: string,
	secondaire: string,
	accent: string,
	roles: { [string]: Role },
}

local apparences: { [string]: Apparence } = {
	salamandre = {
		dominante = "corps",
		secondaire = "second",
		accent = "detail",
		roles = {
			corps = { rgb = { 186, 78, 44 }, materiau = "Leather" },
			second = { rgb = { 236, 168, 62 }, materiau = "Leather" },
			sombre = { rgb = { 58, 44, 42 }, materiau = "Basalt" },
			detail = { rgb = { 104, 58, 46 }, materiau = "Rock" },
		},
	},
	elementaire_de_lave = {
		dominante = "corps",
		secondaire = "second",
		accent = "detail",
		roles = {
			detail = { rgb = { 170, 130, 40 }, materiau = "Rock" },
			corps = { rgb = { 82, 50, 47 }, materiau = "Basalt" },
			second = { rgb = { 236, 98, 34 }, materiau = "Rock" },
		},
	},
	forgeron_calcine = {
		dominante = "corps",
		secondaire = "second",
		accent = "detail",
		roles = {
			corps = { rgb = { 120, 132, 150 }, materiau = "Slate" },
			second = { rgb = { 120, 76, 50 }, materiau = "Leather" },
			detail = { rgb = { 176, 92, 44 }, materiau = "Rock" },
			sombre = { rgb = { 58, 46, 44 }, materiau = "Basalt" },
			bois = { rgb = { 104, 74, 48 }, materiau = "Wood" },
			metal = { rgb = { 150, 154, 162 }, materiau = "Metal" },
		},
	},
	scarabee_braise = {
		dominante = "second",
		secondaire = "corps",
		accent = "detail",
		roles = {
			second = { rgb = { 70, 96, 80 }, materiau = "Leather" },
			ivoire = { rgb = { 168, 70, 40 }, materiau = "Leather" },
			sombre = { rgb = { 52, 44, 46 }, materiau = "Basalt" },
			corps = { rgb = { 44, 36, 40 }, materiau = "Basalt" },
			detail = { rgb = { 255, 196, 60 }, materiau = "Neon" },
		},
	},
	phalene_de_cendre = {
		dominante = "corps",
		secondaire = "second",
		accent = "detail",
		roles = {
			corps = { rgb = { 200, 194, 186 }, materiau = "Fabric" },
			second = { rgb = { 232, 128, 50 }, materiau = "Fabric" },
			detail = { rgb = { 214, 170, 70 }, materiau = "Fabric" },
			sombre = { rgb = { 58, 48, 50 }, materiau = "Basalt" },
		},
	},
	scorie_bouillante = {
		dominante = "corps",
		secondaire = "second",
		accent = "detail",
		roles = {
			corps = { rgb = { 88, 84, 62 }, materiau = "Basalt" },
			second = { rgb = { 244, 116, 32 }, materiau = "Rock" },
			ivoire = { rgb = { 214, 196, 150 }, materiau = "Limestone" },
			sombre = { rgb = { 46, 38, 40 }, materiau = "Basalt" },
			detail = { rgb = { 255, 220, 90 }, materiau = "Sandstone" },
		},
	},
	cendrier_premier = {
		dominante = "corps",
		secondaire = "second",
		accent = "detail",
		roles = {
			second = { rgb = { 255, 120, 40 }, materiau = "Sandstone" },
			corps = { rgb = { 82, 28, 35 }, materiau = "Basalt" },
			detail = { rgb = { 116, 56, 40 }, materiau = "Rock" },
			["or"] = { rgb = { 222, 170, 70 }, materiau = "Sandstone" },
			bois = { rgb = { 104, 74, 48 }, materiau = "Wood" },
			metal = { rgb = { 150, 154, 162 }, materiau = "Metal" },
		},
	},
	wyrm_de_la_faille = {
		dominante = "corps",
		secondaire = "second",
		accent = "detail",
		roles = {
			corps = { rgb = { 82, 60, 18 }, materiau = "Leather" },
			second = { rgb = { 240, 130, 36 }, materiau = "Leather" },
			detail = { rgb = { 206, 96, 46 }, materiau = "Slate" },
			ivoire = { rgb = { 232, 224, 200 }, materiau = "Limestone" },
			sombre = { rgb = { 46, 36, 38 }, materiau = "Basalt" },
		},
	},
	loup_rose = {
		dominante = "corps",
		secondaire = "second",
		accent = "ivoire",
		roles = {
			corps = { rgb = { 250, 170, 200 }, materiau = "Plaster" },
			second = { rgb = { 255, 245, 250 }, materiau = "Leather" },
			sombre = { rgb = { 72, 56, 96 }, materiau = "Basalt" },
			ivoire = { rgb = { 232, 224, 200 }, materiau = "Limestone" },
		},
	},
}

return apparences
