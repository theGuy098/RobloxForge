--!strict
-- Palettes et matériaux de la région Sylve grise (espèces et boss).
-- Format : voir apparence.lua. Valeurs de départ, réglables en données.

return {
	sanglier_cuirasse = {
		dominante = "corps",
		secondaire = "second",
		accent = "ivoire",
		roles = {
			corps = { rgb = { 94, 72, 58 }, materiau = "Fabric" },
			second = { rgb = { 126, 128, 128 }, materiau = "Slate" },
			sombre = { rgb = { 34, 28, 30 }, materiau = "Basalt" },
			ivoire = { rgb = { 232, 220, 190 }, materiau = "Limestone" },
		},
	},
	araignee_de_bruine = {
		dominante = "corps",
		secondaire = "detail",
		accent = "second",
		roles = {
			corps = { rgb = { 72, 78, 92 }, materiau = "Leather" },
			second = { rgb = { 150, 170, 184 }, materiau = "Slate" },
			detail = { rgb = { 170, 230, 240 }, materiau = "Plaster" },
		},
	},
	cerf_spectre = {
		dominante = "corps",
		secondaire = "second",
		accent = "detail",
		roles = {
			corps = { rgb = { 150, 180, 176 }, materiau = "Fabric" },
			second = { rgb = { 206, 226, 220 }, materiau = "Limestone" },
			sombre = { rgb = { 34, 28, 30 }, materiau = "Basalt" },
			detail = { rgb = { 120, 240, 220 }, materiau = "Plaster" },
		},
	},
	souche_marcheuse = {
		dominante = "corps",
		secondaire = "second",
		accent = "detail",
		roles = {
			second = { rgb = { 86, 112, 58 }, materiau = "Ground" },
			corps = { rgb = { 92, 89, 53 }, materiau = "Wood" },
			detail = { rgb = { 190, 220, 90 }, materiau = "Plaster" },
		},
	},
	chouette_grise = {
		dominante = "corps",
		secondaire = "second",
		accent = "detail",
		roles = {
			corps = { rgb = { 128, 122, 116 }, materiau = "Fabric" },
			second = { rgb = { 200, 192, 178 }, materiau = "Fabric" },
			ivoire = { rgb = { 232, 224, 200 }, materiau = "Limestone" },
			sombre = { rgb = { 34, 28, 30 }, materiau = "Basalt" },
			detail = { rgb = { 240, 170, 40 }, materiau = "Leather" },
		},
	},
	spore_errante = {
		dominante = "corps",
		secondaire = "second",
		accent = "detail",
		roles = {
			corps = { rgb = { 150, 110, 130 }, materiau = "Fabric" },
			second = { rgb = { 214, 196, 170 }, materiau = "Plaster" },
			detail = { rgb = { 168, 128, 172 }, materiau = "Leather" },
			ivoire = { rgb = { 180, 240, 150 }, materiau = "Plaster" },
		},
	},
	cerf_blanc_des_brumes = {
		dominante = "corps",
		secondaire = "second",
		accent = "detail",
		roles = {
			corps = { rgb = { 214, 214, 188 }, materiau = "Fabric" },
			second = { rgb = { 172, 196, 196 }, materiau = "Slate" },
			sombre = { rgb = { 34, 28, 30 }, materiau = "Basalt" },
			detail = { rgb = { 214, 198, 206 }, materiau = "Limestone" },
			["or"] = { rgb = { 226, 178, 58 }, materiau = "Sandstone" },
		},
	},
	mage_des_brumes = {
		dominante = "corps",
		secondaire = "second",
		accent = "detail",
		roles = {
			second = { rgb = { 150, 190, 240 }, materiau = "Leather" },
			sombre = { rgb = { 72, 56, 96 }, materiau = "Basalt" },
			corps = { rgb = { 120, 100, 200 }, materiau = "Plaster" },
			detail = { rgb = { 255, 180, 90 }, materiau = "Sandstone" },
		},
	},
}
