--!nocheck
-- Un texte identique en français et en anglais est un oubli de traduction, sauf raison écrite ci-dessous.
-- Couvre Strings.lua, MarketStrings et tous les modules data/textes.
return function()
	if game ~= nil then
		return
	end
	local fs = require("@lune/fs")
	local Locale = require("../src/shared/logic/Locale")

	-- Clé -> pourquoi le même texte est juste dans les deux langues.
	local RAISONS = {
		mot = "même mot en anglais",
		nom = "nom propre du monde",
		code = "abréviation, unité ou gabarit de code",
	}
	local EXCEPTIONS = {}
	local function excepte(raison, cles)
		for cle in string.gmatch(cles, "[%w_]+") do
			EXCEPTIONS[cle] = RAISONS[raison]
		end
	end
	excepte(
		"mot",
		[[stat_Intelligence stat_Endurance rarity_rare item_rarity_rare menu_classes menu_test menu_arsenal
		menu_forge forge_title touch_menu arsenal_skin_number ui_fiche_section_offense classes_title
		classes_domain_combat npc_role_passeur ui_destin_nom_exploration ui_destin_nom_forge
		ui_quetes_vm_categorie_combat ui_quetes_vm_categorie_exploration ui_quetes_vm_categorie_social
		ui_quetes_vm_categorie_collection ui_quetes_vm_palier_bronze ui_reglages_volume_interface
		ui_reglages_qualite_auto gj_invitations crime_etat_innocent cuisine_garniture_fruit interfaces_inv_cape
		interfaces_boss_nom interfaces_menu_bouton interfaces_inv_potion interfaces_menu_phrases
		interfaces_zone_village interfaces_accueil_options donjon_sylve_charge donjon_col_charge
		armes_titre_novice armes_titre_expert succes_bibliophile_nom succes_ascension_nom banniere_rang_notable
		arbre_constellations arbre_genre_technique contratj_famille_essence contratj_famille_condiment
		contratj_famille_fibre carnet_genre_secret boss_baleine_navire_etoile_constellation lot_fibres class_archer class_assassin chambre_item_table etage_item_table lot_d_grain lot_g_latex
		lot_i_gneiss lot_i_guano lot_potions menu_crime rang_bronze hospice_titre hospice_menu fam_social chroniques_filtre_records boss_orque_des_braises_geysers
		boss_smilodon_des_cimes_avalanche]]
	)
	excepte(
		"nom",
		[[intro_speaker intro_title monster_gelatin hist_lieu_seuil_de_bastien hist_lieu_seuil_de_mahaut
		rep_ville_selvent rep_ville_hautepine rep_ville_croquevase rep_ville_brasillon rep_ville_cantelame
		rep_ville_aureval rep_ville_cruxmont rep_ville_feuillancre rep_ville_val_daube
		rep_ville_port_de_mareval rep_ville_brechemoulin interfaces_carte_cartouche hab_lou_nom hab_loic_nom
		hab_tiphaine_nom hab_perrette_nom hab_fanchon_nom hab_nils_nom bete_gelatin hist_nom_aubin hist_nom_lison hist_nom_nils ouv_nom_nils ouv_titre
		lieu_aureval lieu_brechemoulin]]
	)
	excepte(
		"code",
		[[hud_add_point hud_book_line hud_book_buy_line hud_debug_ecus forge_free_placeholder stats_bar_hint
		guide_bearing guide_beacon guide_sector_0 guide_sector_1 guide_sector_2 guide_sector_3 guide_sector_4
		hud_xp_short hud_ecus_short char_stat_line char_add_one char_add_five classes_bonus_line test_var_xp
		test_var_ecus npc_title travel_line ui_quetes_statut ui_quetes_section ui_succes_section
		ui_succes_progression ui_quetes_vm_duree_heures_minutes ui_quetes_vm_duree_minutes
		ui_quetes_vm_materiau gj_ligne recolte_obtenu secondes minutes metres kilometres reste nord
		cuisine_duree cuisine_inconnu_case chantier_plaque_ligne qr_reste qr_suivi interfaces_carte_north
		coffre_ligne coffre_un banniere_ligne_note banniere_ligne_haut banniere_visage arbre_effet
		arbre_abr_Agilite arbre_abr_Concentration arbre_abr_Endurance arbre_abr_Intelligence contratj_minutes
		contratj_ligne contratj_heures contratj_moins contratj_plus encheres_ligne encheres_page
		encheres_minutes encheres_heures forge5_ligne boss_inconnu info_heures info_minutes fermer chroniques_bati_ligne]]
	)

	local function identiques()
		local trouves = {}
		local function comparer(fr, en)
			for cle, texte in fr do
				if en[cle] == texte then
					trouves[cle] = texte
				end
			end
		end
		comparer(
			Locale.parseTable(fs.readFile("src/shared/data/Strings.lua")),
			require("../src/shared/data/StringsEn")
		)
		comparer(
			require("../src/shared/data/MarketStrings"),
			require("../src/shared/data/MarketStringsEn")
		)
		for _, fichier in fs.readDir("src/shared/data/textes") do
			local pack =
				require("../src/shared/data/textes/" .. (string.gsub(fichier, "%.lua$", "")))
			comparer(pack.fr, pack.en)
		end
		return trouves
	end

	describe("Textes anglais", function()
		it("aucun texte resté en français sans raison écrite", function()
			local oublis = {}
			for cle, texte in identiques() do
				-- Noms de lieux des contrats régionaux : gardés tels quels exprès (textes/ContratsRegions).
				if EXCEPTIONS[cle] == nil and string.sub(cle, 1, 8) ~= "lieu_ct_" then
					table.insert(oublis, cle .. " = " .. texte)
				end
			end
			table.sort(oublis)
			assert(#oublis == 0, #oublis .. " identiques : " .. table.concat(oublis, " ; "))
		end)
	end)
end
