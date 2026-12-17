--!strict
-- Palettes et matériaux de la région Champs de sel (espèces et boss).
-- Format : voir apparence.lua. Valeurs de départ, réglables en données.

return {
	epouvantail_cendre = {
		dominante = "corps",
		secondaire = "bois",
		accent = "detail",
		roles = {
			second = { rgb = { 88, 74, 62 }, materiau = "Fabric" },
			sombre = { rgb = { 34, 28, 30 }, materiau = "Basalt" },
			corps = { rgb = { 156, 130, 80 }, materiau = "Fabric" },
			detail = { rgb = { 232, 150, 50 }, materiau = "Plaster" },
			bois = { rgb = { 104, 74, 48 }, materiau = "Wood" },
			metal = { rgb = { 150, 154, 162 }, materiau = "Metal" },
		},
	},
	loup_gris = {
		dominante = "corps",
		secondaire = "second",
		accent = "ivoire",
		roles = {
			corps = { rgb = { 112, 112, 118 }, materiau = "Fabric" },
			second = { rgb = { 170, 166, 184 }, materiau = "Fabric" },
			sombre = { rgb = { 34, 28, 30 }, materiau = "Basalt" },
			ivoire = { rgb = { 232, 224, 200 }, materiau = "Limestone" },
		},
	},
	heron_de_sel = {
		dominante = "corps",
		secondaire = "second",
		accent = "detail",
		roles = {
			corps = { rgb = { 214, 210, 204 }, materiau = "Fabric" },
			second = { rgb = { 170, 184, 196 }, materiau = "Slate" },
			ivoire = { rgb = { 232, 224, 200 }, materiau = "Limestone" },
			sombre = { rgb = { 34, 28, 30 }, materiau = "Basalt" },
			detail = { rgb = { 216, 110, 70 }, materiau = "Leather" },
		},
	},
	saunier_creux = {
		dominante = "corps",
		secondaire = "second",
		accent = "detail",
		roles = {
			second = { rgb = { 112, 92, 72 }, materiau = "Leather" },
			sombre = { rgb = { 34, 28, 30 }, materiau = "Basalt" },
			corps = { rgb = { 170, 182, 190 }, materiau = "Fabric" },
			detail = { rgb = { 120, 200, 220 }, materiau = "Plaster" },
			bois = { rgb = { 104, 74, 48 }, materiau = "Wood" },
		},
	},
	croute_vive = {
		dominante = "corps",
		secondaire = "second",
		accent = "ivoire",
		roles = {
			corps = { rgb = { 210, 132, 124 }, materiau = "Plaster" },
			second = { rgb = { 236, 220, 212 }, materiau = "Plaster" },
			ivoire = { rgb = { 232, 224, 200 }, materiau = "Limestone" },
			sombre = { rgb = { 34, 28, 30 }, materiau = "Basalt" },
		},
	},
	mulot_meunier = {
		dominante = "corps",
		secondaire = "second",
		accent = "ivoire",
		roles = {
			corps = { rgb = { 112, 88, 64 }, materiau = "Fabric" },
			second = { rgb = { 222, 200, 168 }, materiau = "Fabric" },
			sombre = { rgb = { 34, 28, 30 }, materiau = "Basalt" },
			ivoire = { rgb = { 232, 224, 200 }, materiau = "Limestone" },
		},
	},
	meunier_fendu = {
		dominante = "second",
		secondaire = "corps",
		accent = "detail",
		roles = {
			second = { rgb = { 133, 85, 88 }, materiau = "Leather" },
			corps = { rgb = { 176, 160, 132 }, materiau = "Plaster" },
			detail = { rgb = { 86, 62, 42 }, materiau = "Wood" },
			ivoire = { rgb = { 232, 224, 200 }, materiau = "Limestone" },
		},
	},
	paon_de_cristal = {
		dominante = "corps",
		secondaire = "second",
		accent = "detail",
		roles = {
			corps = { rgb = { 200, 70, 190 }, materiau = "Plaster" },
			second = { rgb = { 250, 250, 255 }, materiau = "Leather" },
			ivoire = { rgb = { 232, 224, 200 }, materiau = "Limestone" },
			sombre = { rgb = { 72, 56, 96 }, materiau = "Basalt" },
			detail = { rgb = { 255, 200, 70 }, materiau = "Sandstone" },
		},
	},
}
