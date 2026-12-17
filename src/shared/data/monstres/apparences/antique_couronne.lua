--!strict
-- Palettes et matériaux des espèces de la région antique_couronne (zone Ruines de la Couronne) et de ses boss (§3.4).
-- Un rôle par pièce du maillage (art/export/monstres.json). Contraintes §3.2 et §3.3 vérifiées par script.

type Role = { rgb: { number }, materiau: string }
type Apparence = {
	dominante: string,
	secondaire: string,
	accent: string,
	roles: { [string]: Role },
}

local apparences: { [string]: Apparence } = {
	sentinelle_de_pierre = {
		dominante = "corps",
		secondaire = "second",
		accent = "detail",
		roles = {
			second = { rgb = { 96, 92, 104 }, materiau = "Slate" },
			corps = { rgb = { 196, 190, 178 }, materiau = "Limestone" },
			detail = { rgb = { 176, 140, 96 }, materiau = "Sandstone" },
			bois = { rgb = { 104, 74, 48 }, materiau = "Wood" },
			metal = { rgb = { 150, 154, 162 }, materiau = "Metal" },
			["or"] = { rgb = { 226, 178, 58 }, materiau = "Metal" },
		},
	},
	ombre_des_archives = {
		dominante = "corps",
		secondaire = "bois",
		accent = "detail",
		roles = {
			corps = { rgb = { 66, 54, 92 }, materiau = "Slate" },
			second = { rgb = { 200, 150, 255 }, materiau = "Neon" },
			sombre = { rgb = { 34, 28, 30 }, materiau = "Basalt" },
			detail = { rgb = { 120, 96, 160 }, materiau = "Fabric" },
			bois = { rgb = { 104, 74, 48 }, materiau = "Wood" },
			ivoire = { rgb = { 232, 224, 200 }, materiau = "Limestone" },
		},
	},
	gargouille_ebrechee = {
		dominante = "second",
		secondaire = "corps",
		accent = "detail",
		roles = {
			corps = { rgb = { 144, 140, 130 }, materiau = "Rock" },
			second = { rgb = { 92, 96, 98 }, materiau = "Basalt" },
			detail = { rgb = { 216, 176, 96 }, materiau = "Sandstone" },
			sombre = { rgb = { 100, 120, 104 }, materiau = "Slate" },
			ivoire = { rgb = { 232, 224, 200 }, materiau = "Limestone" },
		},
	},
	limier_de_marbre = {
		dominante = "corps",
		secondaire = "detail",
		accent = "second",
		roles = {
			corps = { rgb = { 204, 183, 180 }, materiau = "Limestone" },
			second = { rgb = { 200, 164, 72 }, materiau = "Sandstone" },
			sombre = { rgb = { 34, 28, 30 }, materiau = "Basalt" },
			detail = { rgb = { 120, 100, 168 }, materiau = "Slate" },
		},
	},
	scribe_mecanique = {
		dominante = "second",
		secondaire = "corps",
		accent = "detail",
		roles = {
			corps = { rgb = { 178, 138, 62 }, materiau = "Plaster" },
			second = { rgb = { 104, 82, 54 }, materiau = "Leather" },
			ivoire = { rgb = { 232, 224, 200 }, materiau = "Plaster" },
			sombre = { rgb = { 34, 28, 30 }, materiau = "Basalt" },
			detail = { rgb = { 140, 220, 250 }, materiau = "Neon" },
		},
	},
	encre_vivante = {
		dominante = "corps",
		secondaire = "second",
		accent = "detail",
		roles = {
			corps = { rgb = { 53, 102, 92 }, materiau = "Plaster" },
			second = { rgb = { 104, 80, 160 }, materiau = "Plaster" },
			ivoire = { rgb = { 232, 224, 200 }, materiau = "Limestone" },
			sombre = { rgb = { 34, 28, 30 }, materiau = "Basalt" },
			detail = { rgb = { 230, 200, 255 }, materiau = "Neon" },
		},
	},
	statue_veilleuse = {
		dominante = "corps",
		secondaire = "second",
		accent = "detail",
		roles = {
			second = { rgb = { 150, 220, 255 }, materiau = "Limestone" },
			corps = { rgb = { 204, 180, 191 }, materiau = "Limestone" },
			detail = { rgb = { 132, 134, 140 }, materiau = "Rock" },
			bois = { rgb = { 104, 74, 48 }, materiau = "Wood" },
			metal = { rgb = { 150, 154, 162 }, materiau = "Metal" },
			["or"] = { rgb = { 210, 170, 76 }, materiau = "Sandstone" },
		},
	},
	souvenir_du_premier_forgeron = {
		dominante = "corps",
		secondaire = "or",
		accent = "detail",
		roles = {
			corps = { rgb = { 58, 69, 112 }, materiau = "Fabric" },
			second = { rgb = { 212, 170, 76 }, materiau = "Metal" },
			sombre = { rgb = { 48, 40, 44 }, materiau = "Basalt" },
			detail = { rgb = { 150, 132, 96 }, materiau = "Limestone" },
			bois = { rgb = { 104, 74, 48 }, materiau = "Wood" },
			metal = { rgb = { 150, 154, 162 }, materiau = "Metal" },
			["or"] = { rgb = { 110, 128, 60 }, materiau = "Sandstone" },
		},
	},
	chevalier_azur = {
		dominante = "corps",
		secondaire = "second",
		accent = "detail",
		roles = {
			second = { rgb = { 245, 245, 255 }, materiau = "Leather" },
			sombre = { rgb = { 72, 56, 96 }, materiau = "Basalt" },
			corps = { rgb = { 90, 100, 230 }, materiau = "Plaster" },
			detail = { rgb = { 255, 200, 60 }, materiau = "Sandstone" },
			bois = { rgb = { 104, 74, 48 }, materiau = "Wood" },
			metal = { rgb = { 150, 154, 162 }, materiau = "Metal" },
			["or"] = { rgb = { 226, 178, 58 }, materiau = "Metal" },
		},
	},
}

return apparences
