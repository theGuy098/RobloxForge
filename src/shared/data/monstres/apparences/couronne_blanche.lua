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
	-- GEN:BEGIN
	basilic_de_la_couronne = {
		dominante = "corps",
		secondaire = "second",
		accent = "ivoire",
		roles = {
			corps = { rgb = { 158, 69, 24 }, materiau = "Plaster" },
			second = { rgb = { 171, 156, 113 }, materiau = "Leather" },
			ivoire = { rgb = { 232, 224, 200 }, materiau = "Limestone" },
			sombre = { rgb = { 72, 56, 96 }, materiau = "Basalt" },
		},
	},
	fennec_de_glace = {
		dominante = "corps",
		secondaire = "second",
		accent = "ivoire",
		roles = {
			corps = { rgb = { 250, 37, 108 }, materiau = "Plaster" },
			second = { rgb = { 255, 168, 233 }, materiau = "Leather" },
			sombre = { rgb = { 72, 56, 96 }, materiau = "Basalt" },
			ivoire = { rgb = { 232, 224, 200 }, materiau = "Limestone" },
		},
	},
	phenix_de_glace = {
		dominante = "corps",
		secondaire = "second",
		accent = "detail",
		roles = {
			corps = { rgb = { 102, 204, 119 }, materiau = "Plaster" },
			second = { rgb = { 173, 217, 199 }, materiau = "Leather" },
			ivoire = { rgb = { 232, 224, 200 }, materiau = "Limestone" },
			sombre = { rgb = { 72, 56, 96 }, materiau = "Basalt" },
			detail = { rgb = { 250, 37, 214 }, materiau = "Sandstone" },
		},
	},
	faucon_des_congeres = {
		dominante = "corps",
		secondaire = "second",
		accent = "detail",
		roles = {
			corps = { rgb = { 250, 37, 250 }, materiau = "Plaster" },
			second = { rgb = { 219, 168, 255 }, materiau = "Leather" },
			ivoire = { rgb = { 232, 224, 200 }, materiau = "Limestone" },
			sombre = { rgb = { 72, 56, 96 }, materiau = "Basalt" },
			detail = { rgb = { 37, 250, 37 }, materiau = "Sandstone" },
		},
	},
	antilope_des_neiges = {
		dominante = "corps",
		secondaire = "second",
		accent = "ivoire",
		roles = {
			corps = { rgb = { 158, 113, 24 }, materiau = "Plaster" },
			second = { rgb = { 166, 171, 113 }, materiau = "Leather" },
			sombre = { rgb = { 72, 56, 96 }, materiau = "Basalt" },
			ivoire = { rgb = { 232, 224, 200 }, materiau = "Limestone" },
		},
	},
	blaireau_scintillant = {
		dominante = "corps",
		secondaire = "second",
		accent = "detail",
		roles = {
			corps = { rgb = { 119, 158, 79 }, materiau = "Plaster" },
			second = { rgb = { 140, 171, 137 }, materiau = "Leather" },
			sombre = { rgb = { 72, 56, 96 }, materiau = "Basalt" },
			detail = { rgb = { 249, 37, 250 }, materiau = "Sandstone" },
			ivoire = { rgb = { 232, 224, 200 }, materiau = "Limestone" },
		},
	},
	ours_des_igloos = {
		dominante = "corps",
		secondaire = "second",
		accent = "detail",
		roles = {
			corps = { rgb = { 69, 24, 158 }, materiau = "Plaster" },
			second = { rgb = { 156, 113, 171 }, materiau = "Leather" },
			sombre = { rgb = { 72, 56, 96 }, materiau = "Basalt" },
			detail = { rgb = { 72, 250, 37 }, materiau = "Sandstone" },
		},
	},
	python_scintillant = {
		dominante = "corps",
		secondaire = "second",
		accent = "detail",
		roles = {
			corps = { rgb = { 250, 125, 208 }, materiau = "Plaster" },
			second = { rgb = { 251, 204, 255 }, materiau = "Leather" },
			detail = { rgb = { 37, 250, 215 }, materiau = "Sandstone" },
			sombre = { rgb = { 72, 56, 96 }, materiau = "Basalt" },
			ivoire = { rgb = { 232, 224, 200 }, materiau = "Limestone" },
		},
	},
	scarabee_de_glace = {
		dominante = "corps",
		secondaire = "second",
		accent = "detail",
		roles = {
			corps = { rgb = { 204, 158, 65 }, materiau = "Plaster" },
			second = { rgb = { 212, 217, 158 }, materiau = "Leather" },
			ivoire = { rgb = { 232, 224, 200 }, materiau = "Limestone" },
			sombre = { rgb = { 72, 56, 96 }, materiau = "Basalt" },
			detail = { rgb = { 73, 37, 250 }, materiau = "Sandstone" },
		},
	},
	papillon_scintillant = {
		dominante = "corps",
		secondaire = "second",
		accent = "detail",
		roles = {
			corps = { rgb = { 51, 86, 158 }, materiau = "Plaster" },
			second = { rgb = { 124, 159, 171 }, materiau = "Leather" },
			ivoire = { rgb = { 232, 224, 200 }, materiau = "Limestone" },
			sombre = { rgb = { 72, 56, 96 }, materiau = "Basalt" },
			detail = { rgb = { 250, 74, 37 }, materiau = "Sandstone" },
		},
	},
	sorciere_de_la_couronne = {
		dominante = "corps",
		secondaire = "second",
		accent = "detail",
		roles = {
			second = { rgb = { 217, 199, 173 }, materiau = "Leather" },
			sombre = { rgb = { 72, 56, 96 }, materiau = "Basalt" },
			corps = { rgb = { 204, 119, 102 }, materiau = "Plaster" },
			detail = { rgb = { 37, 108, 250 }, materiau = "Sandstone" },
			bois = { rgb = { 104, 74, 48 }, materiau = "Wood" },
			metal = { rgb = { 150, 154, 162 }, materiau = "Metal" },
		},
	},
	mouflon_cristallin = {
		dominante = "corps",
		secondaire = "second",
		accent = "detail",
		roles = {
			corps = { rgb = { 250, 125, 146 }, materiau = "Plaster" },
			second = { rgb = { 255, 217, 204 }, materiau = "Leather" },
			sombre = { rgb = { 72, 56, 96 }, materiau = "Basalt" },
			detail = { rgb = { 37, 250, 214 }, materiau = "Sandstone" },
		},
	},
	nautile_des_banquises = {
		dominante = "corps",
		secondaire = "second",
		accent = "ivoire",
		roles = {
			corps = { rgb = { 187, 102, 204 }, materiau = "Plaster" },
			second = { rgb = { 191, 173, 217 }, materiau = "Leather" },
			ivoire = { rgb = { 232, 224, 200 }, materiau = "Limestone" },
			sombre = { rgb = { 72, 56, 96 }, materiau = "Basalt" },
		},
	},
	ame_des_congeres = {
		dominante = "corps",
		secondaire = "second",
		accent = "detail",
		roles = {
			corps = { rgb = { 135, 65, 204 }, materiau = "Plaster" },
			second = { rgb = { 212, 158, 217 }, materiau = "Leather" },
			sombre = { rgb = { 72, 56, 96 }, materiau = "Basalt" },
			detail = { rgb = { 249, 250, 37 }, materiau = "Sandstone" },
		},
	},
	totem_des_congeres = {
		dominante = "corps",
		secondaire = "second",
		accent = "detail",
		roles = {
			second = { rgb = { 143, 217, 174 }, materiau = "Leather" },
			corps = { rgb = { 31, 204, 31 }, materiau = "Plaster" },
			detail = { rgb = { 250, 37, 144 }, materiau = "Sandstone" },
		},
	},
	brigand_des_congeres = {
		dominante = "corps",
		secondaire = "second",
		accent = "detail",
		roles = {
			second = { rgb = { 217, 158, 192 }, materiau = "Leather" },
			sombre = { rgb = { 72, 56, 96 }, materiau = "Basalt" },
			corps = { rgb = { 204, 65, 204 }, materiau = "Plaster" },
			detail = { rgb = { 144, 250, 37 }, materiau = "Sandstone" },
		},
	},
	faucheur_des_banquises = {
		dominante = "corps",
		secondaire = "second",
		accent = "detail",
		roles = {
			second = { rgb = { 204, 255, 234 }, materiau = "Leather" },
			sombre = { rgb = { 72, 56, 96 }, materiau = "Basalt" },
			corps = { rgb = { 125, 250, 146 }, materiau = "Plaster" },
			detail = { rgb = { 250, 37, 108 }, materiau = "Sandstone" },
			bois = { rgb = { 104, 74, 48 }, materiau = "Wood" },
			metal = { rgb = { 150, 154, 162 }, materiau = "Metal" },
			["or"] = { rgb = { 226, 178, 58 }, materiau = "Metal" },
		},
	},
	gelatin_des_aurores = {
		dominante = "corps",
		secondaire = "second",
		accent = "ivoire",
		roles = {
			corps = { rgb = { 140, 51, 158 }, materiau = "Plaster" },
			second = { rgb = { 171, 124, 159 }, materiau = "Leather" },
			ivoire = { rgb = { 232, 224, 200 }, materiau = "Limestone" },
			sombre = { rgb = { 72, 56, 96 }, materiau = "Basalt" },
		},
	},
	grenouille_des_neiges = {
		dominante = "corps",
		secondaire = "second",
		accent = "detail",
		roles = {
			corps = { rgb = { 51, 158, 104 }, materiau = "Plaster" },
			second = { rgb = { 124, 171, 167 }, materiau = "Leather" },
			sombre = { rgb = { 72, 56, 96 }, materiau = "Basalt" },
			detail = { rgb = { 249, 37, 250 }, materiau = "Sandstone" },
			ivoire = { rgb = { 232, 224, 200 }, materiau = "Limestone" },
		},
	},
	paon_des_aurores = {
		dominante = "corps",
		secondaire = "second",
		accent = "detail",
		roles = {
			corps = { rgb = { 113, 158, 24 }, materiau = "Plaster" },
			second = { rgb = { 171, 166, 113 }, materiau = "Leather" },
			detail = { rgb = { 37, 72, 250 }, materiau = "Sandstone" },
			sombre = { rgb = { 72, 56, 96 }, materiau = "Basalt" },
		},
	},
	lionne_de_la_couronne = {
		dominante = "corps",
		secondaire = "second",
		accent = "detail",
		roles = {
			corps = { rgb = { 208, 250, 125 }, materiau = "Plaster" },
			second = { rgb = { 255, 251, 204 }, materiau = "Leather" },
			sombre = { rgb = { 72, 56, 96 }, materiau = "Basalt" },
			detail = { rgb = { 215, 37, 250 }, materiau = "Sandstone" },
		},
	},
	lynx_des_congeres = {
		dominante = "corps",
		secondaire = "second",
		accent = "ivoire",
		roles = {
			corps = { rgb = { 125, 250, 187 }, materiau = "Plaster" },
			second = { rgb = { 204, 255, 208 }, materiau = "Leather" },
			sombre = { rgb = { 72, 56, 96 }, materiau = "Basalt" },
			ivoire = { rgb = { 232, 224, 200 }, materiau = "Limestone" },
		},
	},
	statue_des_igloos = {
		dominante = "corps",
		secondaire = "second",
		accent = "detail",
		roles = {
			second = { rgb = { 137, 151, 171 }, materiau = "Leather" },
			corps = { rgb = { 79, 79, 158 }, materiau = "Plaster" },
			detail = { rgb = { 250, 250, 37 }, materiau = "Sandstone" },
		},
	},
	barde_des_igloos = {
		dominante = "corps",
		secondaire = "second",
		accent = "detail",
		roles = {
			second = { rgb = { 124, 171, 152 }, materiau = "Leather" },
			sombre = { rgb = { 72, 56, 96 }, materiau = "Basalt" },
			corps = { rgb = { 51, 158, 69 }, materiau = "Plaster" },
			detail = { rgb = { 250, 37, 108 }, materiau = "Sandstone" },
			bois = { rgb = { 104, 74, 48 }, materiau = "Wood" },
			metal = { rgb = { 150, 154, 162 }, materiau = "Metal" },
			["or"] = { rgb = { 226, 178, 58 }, materiau = "Metal" },
		},
	},
	esprit_givre = {
		dominante = "corps",
		secondaire = "second",
		accent = "detail",
		roles = {
			corps = { rgb = { 80, 250, 108 }, materiau = "Plaster" },
			second = { rgb = { 186, 255, 226 }, materiau = "Leather" },
			sombre = { rgb = { 72, 56, 96 }, materiau = "Basalt" },
			detail = { rgb = { 179, 37, 250 }, materiau = "Sandstone" },
		},
	},
	-- GEN:END
}

return apparences
