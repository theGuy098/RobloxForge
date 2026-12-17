--!nocheck
-- Effets visuels des monstres (format : shared/logic/Vfx.lua).
-- Chaque espèce : attack_<id> et death_<id>. Chaque boss : attack_<id>, death_<id>, special_<id>.
-- Couleurs reprises de Bestiary.lua (colors[1] = corps, colors[3] = détail) ; texture selon la famille.

local FEU = { tex = "flame", c = { 240, 120, 30 }, motif = "flammes", variant = "poing" }
local GLACE = { tex = "shard", c = { 170, 220, 255 }, motif = "givre", variant = "champ" }
local MARAIS = { tex = "drop", c = { 90, 160, 80 }, motif = "vide", variant = "nuee" }
local SPECTRE = { tex = "smoke", c = { 140, 100, 190 }, motif = "vide", variant = "griffes" }
local PIERRE = { tex = "shard", c = { 150, 150, 150 }, motif = "seisme", variant = "crater" }
local ANIMAL = { tex = "spark", c = { 140, 30, 30 }, motif = "taille", variant = "triple" }

local function lighter(color)
	return {
		math.min(255, color[1] + 70),
		math.min(255, color[2] + 70),
		math.min(255, color[3] + 70),
	}
end

-- Attaque : mise en scène de la famille sur la cible, traînée et petite gerbe.
local function attaque(fam, c)
	return {
		motif = {
			family = fam.motif,
			variant = fam.variant,
			color = fam.c,
			color2 = lighter(c),
			tempo = 0.45,
		},
		layers = {
			{
				kind = "trail",
				anchor = "weapon",
				texture = fam.tex,
				color = c,
				color2 = fam.c,
				size = 1.2,
				duration = 0.2,
				count = 6,
				speed = 20,
			},
			{
				kind = "burst",
				anchor = "target",
				texture = fam.tex,
				color = fam.c,
				color2 = c,
				size = 1.5,
				duration = 0.25,
				count = 12,
				speed = 14,
			},
		},
	}
end

-- Mort : gerbe, onde au sol, éclair.
local function mort(fam, c)
	return {
		layers = {
			{
				kind = "burst",
				anchor = "target",
				texture = fam.tex,
				color = fam.c,
				color2 = c,
				size = 2,
				duration = 0.6,
				count = 20,
				speed = 10,
			},
			{
				kind = "shockwave",
				anchor = "ground",
				texture = fam.tex,
				color = c,
				size = 6,
				duration = 0.6,
			},
			{
				kind = "flash",
				anchor = "target",
				texture = "spark",
				color = c,
				size = 3,
				duration = 0.2,
				delay = 0.1,
			},
		},
	}
end

-- Attaque spéciale de boss : sa propre mise en scène sur toute la zone de frappe, et une gerbe.
local function speciale(fam, _, c2, family, variant)
	return {
		motif = {
			family = family,
			variant = variant,
			color = fam.c,
			color2 = c2,
			tempo = 0.8,
			big = true,
			boss = true,
		},
		layers = {
			{
				kind = "burst",
				anchor = "caster",
				texture = fam.tex,
				color = fam.c,
				color2 = c2,
				size = 2,
				duration = 0.8,
				count = 30,
				speed = 30,
			},
		},
	}
end

return {
	-- Zone : Grèves de Mareval
	["attack_gelatin"] = attaque(MARAIS, { 96, 190, 112 }),
	["death_gelatin"] = mort(MARAIS, { 96, 190, 112 }),
	["attack_crabe_de_roche"] = attaque(PIERRE, { 178, 86, 60 }),
	["death_crabe_de_roche"] = mort(PIERRE, { 178, 86, 60 }),
	["attack_mouette_charognarde"] = attaque(ANIMAL, { 222, 220, 208 }),
	["death_mouette_charognarde"] = mort(ANIMAL, { 222, 220, 208 }),
	["attack_rat_des_cales"] = attaque(ANIMAL, { 104, 82, 70 }),
	["death_rat_des_cales"] = mort(ANIMAL, { 104, 82, 70 }),
	["attack_lamproie_des_marees"] = attaque(MARAIS, { 72, 96, 108 }),
	["death_lamproie_des_marees"] = mort(MARAIS, { 72, 96, 108 }),
	["attack_naufrage_errant"] = attaque(SPECTRE, { 110, 128, 112 }),
	["death_naufrage_errant"] = mort(SPECTRE, { 110, 128, 112 }),
	["attack_vieux_crabe_roi"] = attaque(PIERRE, { 146, 52, 44 }),
	["death_vieux_crabe_roi"] = mort(PIERRE, { 146, 52, 44 }),
	["special_vieux_crabe_roi"] = speciale(
		PIERRE,
		{ 146, 52, 44 },
		{ 230, 190, 70 },
		"seisme",
		"crater"
	),

	-- Zone : Sillons de sel
	["attack_epouvantail_cendre"] = attaque(FEU, { 156, 130, 80 }),
	["death_epouvantail_cendre"] = mort(FEU, { 156, 130, 80 }),
	["attack_loup_gris"] = attaque(ANIMAL, { 112, 112, 118 }),
	["death_loup_gris"] = mort(ANIMAL, { 112, 112, 118 }),
	["attack_heron_de_sel"] = attaque(GLACE, { 232, 228, 224 }),
	["death_heron_de_sel"] = mort(GLACE, { 232, 228, 224 }),
	["attack_saunier_creux"] = attaque(PIERRE, { 196, 190, 178 }),
	["death_saunier_creux"] = mort(PIERRE, { 196, 190, 178 }),
	["attack_croute_vive"] = attaque(GLACE, { 214, 208, 200 }),
	["death_croute_vive"] = mort(GLACE, { 214, 208, 200 }),
	["attack_mulot_meunier"] = attaque(ANIMAL, { 168, 128, 84 }),
	["death_mulot_meunier"] = mort(ANIMAL, { 168, 128, 84 }),
	["attack_meunier_fendu"] = attaque(PIERRE, { 176, 160, 132 }),
	["death_meunier_fendu"] = mort(PIERRE, { 176, 160, 132 }),
	["special_meunier_fendu"] = speciale(
		PIERRE,
		{ 176, 160, 132 },
		{ 238, 160, 52 },
		"vent",
		"tornade"
	),

	-- Zone : Futaies grises
	["attack_sanglier_cuirasse"] = attaque(ANIMAL, { 94, 72, 58 }),
	["death_sanglier_cuirasse"] = mort(ANIMAL, { 94, 72, 58 }),
	["attack_araignee_de_bruine"] = attaque(ANIMAL, { 72, 78, 92 }),
	["death_araignee_de_bruine"] = mort(ANIMAL, { 72, 78, 92 }),
	["attack_cerf_spectre"] = attaque(SPECTRE, { 150, 180, 176 }),
	["death_cerf_spectre"] = mort(SPECTRE, { 150, 180, 176 }),
	["attack_souche_marcheuse"] = attaque(PIERRE, { 98, 74, 52 }),
	["death_souche_marcheuse"] = mort(PIERRE, { 98, 74, 52 }),
	["attack_chouette_grise"] = attaque(ANIMAL, { 128, 122, 116 }),
	["death_chouette_grise"] = mort(ANIMAL, { 128, 122, 116 }),
	["attack_spore_errante"] = attaque(MARAIS, { 150, 110, 130 }),
	["death_spore_errante"] = mort(MARAIS, { 150, 110, 130 }),
	["attack_cerf_blanc_des_brumes"] = attaque(GLACE, { 228, 232, 228 }),
	["death_cerf_blanc_des_brumes"] = mort(GLACE, { 228, 232, 228 }),
	["special_cerf_blanc_des_brumes"] = speciale(
		GLACE,
		{ 228, 232, 228 },
		{ 140, 240, 230 },
		"givre",
		"couronne"
	),

	-- Zone : Tourbières noires
	["attack_crapaud_de_tourbe"] = attaque(MARAIS, { 88, 102, 52 }),
	["death_crapaud_de_tourbe"] = mort(MARAIS, { 88, 102, 52 }),
	["attack_noye"] = attaque(MARAIS, { 94, 124, 116 }),
	["death_noye"] = mort(MARAIS, { 94, 124, 116 }),
	["attack_feu_follet"] = attaque(FEU, { 96, 200, 190 }),
	["death_feu_follet"] = mort(FEU, { 96, 200, 190 }),
	["attack_sangsue_geante"] = attaque(MARAIS, { 70, 44, 50 }),
	["death_sangsue_geante"] = mort(MARAIS, { 70, 44, 50 }),
	["attack_libellule_des_vases"] = attaque(MARAIS, { 52, 112, 104 }),
	["death_libellule_des_vases"] = mort(MARAIS, { 52, 112, 104 }),
	["attack_tortue_de_fange"] = attaque(PIERRE, { 92, 80, 58 }),
	["death_tortue_de_fange"] = mort(PIERRE, { 92, 80, 58 }),
	["attack_mere_des_noyes"] = attaque(SPECTRE, { 66, 104, 100 }),
	["death_mere_des_noyes"] = mort(SPECTRE, { 66, 104, 100 }),
	["special_mere_des_noyes"] = speciale(
		SPECTRE,
		{ 66, 104, 100 },
		{ 170, 245, 205 },
		"vide",
		"nuee"
	),

	-- Zone : Fosses du Col
	["attack_gobelin_mineur"] = attaque(PIERRE, { 112, 146, 70 }),
	["death_gobelin_mineur"] = mort(PIERRE, { 112, 146, 70 }),
	["attack_golem_de_schiste"] = attaque(PIERRE, { 84, 90, 102 }),
	["death_golem_de_schiste"] = mort(PIERRE, { 84, 90, 102 }),
	["attack_chauve_souris_de_fosse"] = attaque(ANIMAL, { 66, 52, 60 }),
	["death_chauve_souris_de_fosse"] = mort(ANIMAL, { 66, 52, 60 }),
	["attack_scolopendre_de_veine"] = attaque(ANIMAL, { 128, 66, 44 }),
	["death_scolopendre_de_veine"] = mort(ANIMAL, { 128, 66, 44 }),
	["attack_bouquetin_ferreux"] = attaque(PIERRE, { 122, 108, 96 }),
	["death_bouquetin_ferreux"] = mort(PIERRE, { 122, 108, 96 }),
	["attack_cloporte_de_minerai"] = attaque(PIERRE, { 70, 76, 86 }),
	["death_cloporte_de_minerai"] = mort(PIERRE, { 70, 76, 86 }),
	["attack_contremaitre_de_fer"] = attaque(FEU, { 92, 94, 102 }),
	["death_contremaitre_de_fer"] = mort(FEU, { 92, 94, 102 }),
	["special_contremaitre_de_fer"] = speciale(
		FEU,
		{ 92, 94, 102 },
		{ 255, 150, 40 },
		"chaines",
		"cyclone"
	),
	["attack_matriarche_des_galeries"] = attaque(ANIMAL, { 52, 38, 50 }),
	["death_matriarche_des_galeries"] = mort(ANIMAL, { 52, 38, 50 }),
	["special_matriarche_des_galeries"] = speciale(
		ANIMAL,
		{ 52, 38, 50 },
		{ 255, 90, 50 },
		"vide",
		"implosion"
	),

	-- Zone : Dunes de verre
	["attack_scorpion_de_verre"] = attaque(GLACE, { 120, 196, 190 }),
	["death_scorpion_de_verre"] = mort(GLACE, { 120, 196, 190 }),
	["attack_momie_de_sel"] = attaque(SPECTRE, { 216, 204, 176 }),
	["death_momie_de_sel"] = mort(SPECTRE, { 216, 204, 176 }),
	["attack_ver_des_dunes"] = attaque(ANIMAL, { 190, 142, 90 }),
	["death_ver_des_dunes"] = mort(ANIMAL, { 190, 142, 90 }),
	["attack_chacal_vitreux"] = attaque(ANIMAL, { 204, 156, 92 }),
	["death_chacal_vitreux"] = mort(ANIMAL, { 204, 156, 92 }),
	["attack_vautour_des_ruines"] = attaque(ANIMAL, { 92, 66, 52 }),
	["death_vautour_des_ruines"] = mort(ANIMAL, { 92, 66, 52 }),
	["attack_mirage"] = attaque(SPECTRE, { 236, 184, 110 }),
	["death_mirage"] = mort(SPECTRE, { 236, 184, 110 }),
	["attack_archiviste_desseche"] = attaque(SPECTRE, { 206, 190, 150 }),
	["death_archiviste_desseche"] = mort(SPECTRE, { 206, 190, 150 }),
	["special_archiviste_desseche"] = speciale(
		SPECTRE,
		{ 206, 190, 150 },
		{ 100, 230, 235 },
		"runes",
		"sceau"
	),

	-- Zone : Crêtes gelées
	["attack_loup_blanc"] = attaque(ANIMAL, { 232, 238, 244 }),
	["death_loup_blanc"] = mort(ANIMAL, { 232, 238, 244 }),
	["attack_yeti_de_crete"] = attaque(GLACE, { 222, 228, 232 }),
	["death_yeti_de_crete"] = mort(GLACE, { 222, 228, 232 }),
	["attack_revenant_gele"] = attaque(GLACE, { 146, 184, 204 }),
	["death_revenant_gele"] = mort(GLACE, { 146, 184, 204 }),
	["attack_gelee_de_givre"] = attaque(GLACE, { 150, 208, 236 }),
	["death_gelee_de_givre"] = mort(GLACE, { 150, 208, 236 }),
	["attack_harfang_tranchant"] = attaque(GLACE, { 240, 242, 244 }),
	["death_harfang_tranchant"] = mort(GLACE, { 240, 242, 244 }),
	["attack_tique_des_neiges"] = attaque(ANIMAL, { 176, 196, 214 }),
	["death_tique_des_neiges"] = mort(ANIMAL, { 176, 196, 214 }),
	["attack_gardien_du_col_glace"] = attaque(GLACE, { 150, 200, 228 }),
	["death_gardien_du_col_glace"] = mort(GLACE, { 150, 200, 228 }),
	["special_gardien_du_col_glace"] = speciale(
		GLACE,
		{ 150, 200, 228 },
		{ 210, 250, 255 },
		"givre",
		"champ"
	),

	-- Zone : Coulées de Brasillon
	["attack_salamandre"] = attaque(FEU, { 208, 82, 36 }),
	["death_salamandre"] = mort(FEU, { 208, 82, 36 }),
	["attack_elementaire_de_lave"] = attaque(FEU, { 52, 42, 42 }),
	["death_elementaire_de_lave"] = mort(FEU, { 52, 42, 42 }),
	["attack_forgeron_calcine"] = attaque(FEU, { 58, 50, 48 }),
	["death_forgeron_calcine"] = mort(FEU, { 58, 50, 48 }),
	["attack_scarabee_braise"] = attaque(FEU, { 44, 36, 40 }),
	["death_scarabee_braise"] = mort(FEU, { 44, 36, 40 }),
	["attack_phalene_de_cendre"] = attaque(FEU, { 138, 128, 124 }),
	["death_phalene_de_cendre"] = mort(FEU, { 138, 128, 124 }),
	["attack_scorie_bouillante"] = attaque(FEU, { 82, 40, 34 }),
	["death_scorie_bouillante"] = mort(FEU, { 82, 40, 34 }),
	["attack_cendrier_premier"] = attaque(FEU, { 46, 36, 38 }),
	["death_cendrier_premier"] = mort(FEU, { 46, 36, 38 }),
	["special_cendrier_premier"] = speciale(
		FEU,
		{ 46, 36, 38 },
		{ 255, 208, 70 },
		"flammes",
		"explosion"
	),
	["attack_wyrm_de_la_faille"] = attaque(FEU, { 98, 36, 32 }),
	["death_wyrm_de_la_faille"] = mort(FEU, { 98, 36, 32 }),
	["special_wyrm_de_la_faille"] = speciale(
		FEU,
		{ 98, 36, 32 },
		{ 255, 220, 100 },
		"pluie",
		"meteores"
	),

	-- Zone : Ruines de la Couronne
	["attack_sentinelle_de_pierre"] = attaque(PIERRE, { 178, 172, 156 }),
	["death_sentinelle_de_pierre"] = mort(PIERRE, { 178, 172, 156 }),
	["attack_ombre_des_archives"] = attaque(SPECTRE, { 48, 40, 66 }),
	["death_ombre_des_archives"] = mort(SPECTRE, { 48, 40, 66 }),
	["attack_gargouille_ebrechee"] = attaque(PIERRE, { 138, 138, 134 }),
	["death_gargouille_ebrechee"] = mort(PIERRE, { 138, 138, 134 }),
	["attack_limier_de_marbre"] = attaque(PIERRE, { 214, 210, 200 }),
	["death_limier_de_marbre"] = mort(PIERRE, { 214, 210, 200 }),
	["attack_scribe_mecanique"] = attaque(PIERRE, { 178, 138, 62 }),
	["death_scribe_mecanique"] = mort(PIERRE, { 178, 138, 62 }),
	["attack_encre_vivante"] = attaque(SPECTRE, { 36, 30, 54 }),
	["death_encre_vivante"] = mort(SPECTRE, { 36, 30, 54 }),
	["attack_statue_veilleuse"] = attaque(PIERRE, { 204, 198, 180 }),
	["death_statue_veilleuse"] = mort(PIERRE, { 204, 198, 180 }),
	["special_statue_veilleuse"] = speciale(
		PIERRE,
		{ 204, 198, 180 },
		{ 150, 220, 255 },
		"colonne",
		"couronne"
	),
	["attack_souvenir_du_premier_forgeron"] = attaque(SPECTRE, { 70, 60, 110 }),
	["death_souvenir_du_premier_forgeron"] = mort(SPECTRE, { 70, 60, 110 }),
	["special_souvenir_du_premier_forgeron"] = speciale(
		SPECTRE,
		{ 70, 60, 110 },
		{ 255, 236, 170 },
		"foudre",
		"couronne"
	),
	-- Espèces de style « vidéos de référence »
	["attack_rainette_perlee"] = attaque(MARAIS, { 96, 200, 96 }),
	["death_rainette_perlee"] = mort(MARAIS, { 96, 200, 96 }),
	["attack_paon_de_cristal"] = attaque(ANIMAL, { 60, 190, 200 }),
	["death_paon_de_cristal"] = mort(ANIMAL, { 60, 190, 200 }),
	["attack_mage_des_brumes"] = attaque(SPECTRE, { 120, 100, 200 }),
	["death_mage_des_brumes"] = mort(SPECTRE, { 120, 100, 200 }),
	["attack_heron_pale"] = attaque(ANIMAL, { 235, 240, 250 }),
	["death_heron_pale"] = mort(ANIMAL, { 235, 240, 250 }),
	["attack_yack_blanc"] = attaque(ANIMAL, { 245, 245, 250 }),
	["death_yack_blanc"] = mort(ANIMAL, { 245, 245, 250 }),
	["attack_renard_flamboyant"] = attaque(ANIMAL, { 255, 150, 60 }),
	["death_renard_flamboyant"] = mort(ANIMAL, { 255, 150, 60 }),
	["attack_lion_de_cristal"] = attaque(ANIMAL, { 170, 110, 230 }),
	["death_lion_de_cristal"] = mort(ANIMAL, { 170, 110, 230 }),
	["attack_loup_rose"] = attaque(ANIMAL, { 250, 170, 200 }),
	["death_loup_rose"] = mort(ANIMAL, { 250, 170, 200 }),
	["attack_chevalier_azur"] = attaque(PIERRE, { 240, 170, 60 }),
	["death_chevalier_azur"] = mort(PIERRE, { 240, 170, 60 }),
}
