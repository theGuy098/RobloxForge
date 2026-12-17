--!strict
-- Palettes et matériaux des espèces de la région couronne_blanche (zone Crêtes gelées) et de ses boss (§3.4).
-- Un rôle par pièce du maillage (art/export/monstres.json). Contraintes §3.2 et §3.3 vérifiées par script.

type Role = { rgb: { number }, materiau: string }
type Apparence = {
	dominante: string,
	secondaire: string,
	accent: string,
	roles: { [string]: Role },
}

local apparences: { [string]: Apparence } = {
	loup_blanc = {
		dominante = "corps",
		secondaire = "second",
		accent = "ivoire",
		roles = {
			corps = { rgb = { 206, 198, 186 }, materiau = "Fabric" },
			second = { rgb = { 110, 124, 140 }, materiau = "Fabric" },
			sombre = { rgb = { 52, 46, 48 }, materiau = "Leather" },
			ivoire = { rgb = { 232, 224, 200 }, materiau = "Limestone" },
		},
	},
	yeti_de_crete = {
		dominante = "corps",
		secondaire = "second",
		accent = "detail",
		roles = {
			second = { rgb = { 60, 96, 110 }, materiau = "Fabric" },
			corps = { rgb = { 188, 214, 214 }, materiau = "Fabric" },
			sombre = { rgb = { 34, 28, 30 }, materiau = "Basalt" },
			ivoire = { rgb = { 232, 224, 200 }, materiau = "Limestone" },
			detail = { rgb = { 70, 150, 220 }, materiau = "Ice" },
		},
	},
	revenant_gele = {
		dominante = "corps",
		secondaire = "second",
		accent = "detail",
		roles = {
			second = { rgb = { 96, 160, 190 }, materiau = "Slate" },
			sombre = { rgb = { 34, 28, 30 }, materiau = "Basalt" },
			corps = { rgb = { 168, 176, 190 }, materiau = "Leather" },
			detail = { rgb = { 128, 120, 158 }, materiau = "Fabric" },
			bois = { rgb = { 104, 74, 48 }, materiau = "Wood" },
			metal = { rgb = { 150, 154, 162 }, materiau = "Metal" },
		},
	},
	gelee_de_givre = {
		dominante = "corps",
		secondaire = "second",
		accent = "ivoire",
		roles = {
			corps = { rgb = { 95, 136, 163 }, materiau = "Plaster" },
			second = { rgb = { 120, 184, 176 }, materiau = "Plaster" },
			ivoire = { rgb = { 150, 220, 236 }, materiau = "Ice" },
			sombre = { rgb = { 40, 80, 130 }, materiau = "Slate" },
		},
	},
	harfang_tranchant = {
		dominante = "corps",
		secondaire = "second",
		accent = "detail",
		roles = {
			corps = { rgb = { 150, 128, 108 }, materiau = "Fabric" },
			second = { rgb = { 130, 150, 170 }, materiau = "Fabric" },
			ivoire = { rgb = { 206, 196, 176 }, materiau = "Fabric" },
			sombre = { rgb = { 46, 40, 42 }, materiau = "Basalt" },
			detail = { rgb = { 250, 196, 40 }, materiau = "Sandstone" },
		},
	},
	tique_des_neiges = {
		dominante = "second",
		secondaire = "corps",
		accent = "detail",
		roles = {
			second = { rgb = { 96, 128, 112 }, materiau = "Leather" },
			corps = { rgb = { 176, 196, 214 }, materiau = "Leather" },
			ivoire = { rgb = { 232, 224, 200 }, materiau = "Limestone" },
			sombre = { rgb = { 34, 28, 30 }, materiau = "Basalt" },
			detail = { rgb = { 200, 60, 70 }, materiau = "Leather" },
		},
	},
	gardien_du_col_glace = {
		dominante = "corps",
		secondaire = "second",
		accent = "detail",
		roles = {
			second = { rgb = { 76, 100, 136 }, materiau = "Slate" },
			corps = { rgb = { 183, 176, 214 }, materiau = "Slate" },
			detail = { rgb = { 60, 72, 120 }, materiau = "Rock" },
			["or"] = { rgb = { 222, 172, 80 }, materiau = "Sandstone" },
		},
	},
	lion_de_cristal = {
		dominante = "corps",
		secondaire = "second",
		accent = "detail",
		roles = {
			corps = { rgb = { 170, 110, 230 }, materiau = "Plaster" },
			second = { rgb = { 250, 245, 255 }, materiau = "Leather" },
			sombre = { rgb = { 72, 56, 96 }, materiau = "Basalt" },
			detail = { rgb = { 120, 220, 255 }, materiau = "Sandstone" },
		},
	},
}

return apparences
