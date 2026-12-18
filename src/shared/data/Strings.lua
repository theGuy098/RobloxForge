--!strict
-- Table de localisation : tout texte visible passe par ici (jamais en dur dans l'interface).
-- Langue par défaut : français. Après Strings.setLanguage("en"), Strings.get lit d'abord StringsEn
-- puis MarketStringsEn ; une clé absente de ces tables anglaises reste en français, comme avant.

local Locale = require("../logic/Locale")
local StringsEn = require("./StringsEn")
local MarketStringsEn = require("./MarketStringsEn")

local Strings: { [string]: string } = {
	stat_Force = "Force",
	stat_Agilite = "Agilité",
	stat_Intelligence = "Intelligence",
	stat_Endurance = "Endurance",
	stat_Esprit = "Esprit",
	stat_Concentration = "Concentration",
	hud_level = "Niveau %d",
	hud_xp = "XP : %d / %d",
	hud_points = "Points à répartir : %d  (maximum %d par stat)",
	hud_ecus = "Écus : %d",
	hud_stat_line = "%s : %d points  (valeur %.1f)",
	hud_add_point = "+1",
	hud_attack = "Attaquer",
	hud_respec_all = "Réattribuer tout (%d Écus)",
	hud_hint = "Touche ou clique pour attaquer les slimes. Les niveaux les plus hauts sont plus loin.",
	hud_levelup = "Niveau %d atteint ! +%d points",
	hud_error_not_enough_points = "Pas assez de points.",
	hud_error_invalid_amount = "Entre un nombre entier de points (au moins 1).",
	hud_error_unknown_stat = "Statistique inconnue.",
	stats_amount_label = "Points à attribuer",
	stats_allocate = "Attribuer",
	stats_allocated = "%d point(s) attribué(s).",
	hud_error_cap_reached = "Plafond de 60 % atteint pour cette stat.",
	hud_error_not_enough_ecus = "Pas assez d'Écus.",
	hud_error_nothing_to_reset = "Rien à réattribuer.",
	hud_error_generic = "Action impossible.",
	monster_label = "Slime niv. %d  (%d/%d)",
	monster_defeated = "Slime vaincu : +%d XP, +%d Écus",
	class_epeiste = "Épéiste",
	class_hacheur = "Hacheur",
	class_lancier = "Lancier",
	class_assassin = "Assassin",
	class_archer = "Archer",
	class_arbaletrier = "Arbalétrier",
	class_pyromancien = "Pyromancien",
	class_cryomancien = "Cryomancien",
	class_clerc = "Clerc",
	class_occultiste = "Occultiste",
	class_massier = "Massier",
	class_fleautier = "Fléautier",
	class_rempart = "Rempart",
	class_eclaireur = "Éclaireur",
	class_lame_sorciere = "Lame-sorcière",
	class_barde_de_guerre = "Barde de guerre",
	class_duelliste = "Duelliste",
	class_chasseur_de_primes = "Chasseur de primes",
	class_forgeron = "Forgeron",
	class_tailleur = "Tailleur",
	class_tanneur = "Tanneur",
	class_alchimiste = "Alchimiste",
	class_soigneur = "Soigneur",
	class_marchand = "Marchand",
	class_mineur = "Mineur",
	class_bucheron = "Bûcheron",
	class_pecheur = "Pêcheur",
	class_cuisinier = "Cuisinier",
	class_enchanteur = "Enchanteur",
	class_eleveur = "Éleveur",
	class_maitre_d_armes = "Maître d'armes",
	class_garde_lige = "Garde-lige",
	class_veilleur_de_breche = "Veilleur de brèche",
	class_lame_de_la_couronne = "Lame de la Couronne",
	class_briseur_de_siege = "Briseur de siège",
	class_tireur_d_elite = "Tireur d'élite",
	class_danseur_de_lames = "Danseur de lames",
	class_piqueur_des_marches = "Piqueur des Marches",
	class_mage_d_archives = "Mage d'archives",
	class_flamme_liee = "Flamme liée",
	class_sentinelle_de_givre = "Sentinelle de givre",
	class_oracle_d_aube = "Oracle d'aube",
	class_pretre_guerrier = "Prêtre-guerrier",
	class_chasseur_d_ombres = "Chasseur d'ombres",
	class_hache_des_cairns = "Hache des Cairns",
	class_fleau_des_ruines = "Fléau des ruines",
	class_arbaletrier_royal = "Arbalétrier royal",
	class_duelliste_de_la_cour = "Duelliste de la Cour",
	class_sceau_brise = "Sceau brisé",
	class_garde_des_archives = "Garde des Archives",
	class_champion_de_la_couronne = "Champion de la Couronne",
	class_archimage_des_eclats = "Archimage des Éclats",
	class_seigneur_des_lames = "Seigneur des lames",
	class_colosse_des_marches = "Colosse des Marches",
	class_ombre_des_archives = "Ombre des Archives",
	class_herault_de_l_aube = "Héraut de l'Aube",
	class_briseur_de_sceaux = "Briseur de Sceaux",
	class_veilleur_eternel = "Veilleur éternel",
	class_tempete_d_acier = "Tempête d'acier",
	class_prophete_des_cendres = "Prophète des Cendres",
	class_forgeur_des_sceaux = "Forgeur des Sceaux",
	class_tisseur_de_pactes = "Tisseur de Pactes",
	class_porteur_de_vie = "Porteur de Vie",
	rarity_commune = "Commune",
	rarity_rare = "Rare",
	rarity_epique = "Épique",
	rarity_legendaire = "Légendaire",
	hud_class_none = "Classe : aucune",
	hud_class_current = "Classe : %s (%s)",
	hud_book_buy = "Acheter (%d Écus)",
	hud_book_use = "Utiliser",
	hud_book_equipped = "Équipé",
	hud_books_title = "Bibliothèque (classes communes)",
	hud_my_books = "Mes livres",
	hud_cooldown = "Changement possible dans %d s",
	hud_error_unknown_class = "Classe inconnue.",
	hud_error_not_buyable = "Ce livre ne se vend pas ici.",
	hud_error_already_owned = "Tu possèdes déjà un livre de cette classe.",
	hud_error_book_limit = "Bibliothèque pleine.",
	hud_error_cooldown = "Changement de classe trop récent.",
	hud_error_already_equipped = "Cette classe est déjà équipée.",
	hud_error_unknown_book = "Livre introuvable.",
	hud_book_line = "%s (%s)",
	hud_book_buy_line = "%s - %d Écus",
	shop_npc_name = "Bibliothécaire",
	shop_prompt_action = "Parcourir les livres",
	hud_error_too_far = "Approche-toi du bibliothécaire.",
	hud_debug_ecus = "[Test] +1000 Écus",
	hud_debug_roll = "[Test] Tirage de rareté",
	hud_debug_quest = "[Test] Livre de quête rare",
	menu_inventory = "Inventaire",
	menu_character = "Personnage",
	forge_ecus = "Écus : %d",
	forge_free_title = "Forge libre",
	forge_free_category = "Catégorie : %s",
	forge_free_placeholder = "fer_brut:3,lingot_fer:2",
	forge_free_button = "Forger",
	forge_free_ok = "Forgé : %s (%s).",
	forge_free_failed = "La forge a échoué ; les matériaux sont perdus.",
	forge_shop_title = "Forgeron : armes simples",
	forge_shop_buy = "Acheter (%d Écus)",
	forge_shop_bought = "Achat : %s.",
	forge_err_generic = "Action impossible.",
	forge_err_unknown_category = "Catégorie inconnue.",
	forge_err_invalid_materials = "Format : matériau:quantité, séparés par des virgules (50 au maximum).",
	forge_err_unknown_material = "Matériau inconnu.",
	forge_err_not_enough_materials = "Pas assez de matériaux.",
	forge_err_no_weapon = "Aucune arme ne correspond.",
	forge_err_not_for_sale = "Cette arme n'est pas à vendre.",
	forge_err_not_enough_ecus = "Pas assez d'Écus.",
	equip_button = "Équiper",
	equip_none_button = "Retirer l'arme équipée",
	equip_done = "Arme équipée : %s.",
	equip_err_unknown_item = "Objet introuvable.",
	equip_err_level_too_low = "Niveau insuffisant : il faut au moins 20 niveaux de moins que l'objet.",
	menu_stats = "Statistiques",
	stats_title = "Statistiques",
	stats_bar_hint = "%d / %d points",
	menu_classes = "Classes",
	menu_destiny = "Destin",
	menu_test = "Test",
	menu_arsenal = "Arsenal",
	arsenal_equip = "Équiper",
	arsenal_equipped = "Équipée",
	arsenal_revert = "Reprendre mon équipement",
	arsenal_pick = "Choisis une arme.",
	arsenal_held = "En main : %s",
	arsenal_level = "Niveau %d · %s",
	arsenal_denied = "Arsenal réservé au créateur du jeu.",
	arsenal_failed = "Impossible d'équiper cette arme.",
	arsenal_no_model = "Aperçu indisponible",
	inv_remove = "Retirer",
	test_arsenal = "Ouvrir l'arsenal (toutes les armes)",
	page_close = "Fermer",
	hud_level_short = "Niv. %d",
	hud_xp_short = "%d / %d XP",
	hud_ecus_short = "%d Écus",
	hud_points_badge = "%d pt(s) à répartir",
	hud_no_class = "Sans classe",
	inv_title = "Inventaire",
	inv_books = "Livres de classe",
	inv_empty = "Aucun livre pour l'instant. Achète un livre de classe commune auprès du bibliothécaire ou obtiens-en par les quêtes.",
	inv_cooldown = "Prochain changement de classe possible dans %d s.",
	inv_cooldown_ready = "Tu peux changer de classe.",
	inv_equip = "Équiper",
	inv_equipped_tag = "Équipé",
	char_title = "Personnage",
	char_points = "Points à répartir : %d (maximum %d par stat)",
	char_stat_line = "%d points",
	char_stat_value = "valeur %.1f",
	char_stat_bonus = "dont +%d %% grâce à la classe",
	char_respec = "Tout réattribuer (%d Écus)",
	char_add_one = "+1",
	char_add_five = "+5",
	classes_title = "Classes",
	classes_current = "Classe actuelle : %s",
	classes_none = "Aucune classe équipée.",
	classes_shop_hint = "Les livres des classes communes se vendent %d Écus chez le bibliothécaire. Les autres s'obtiennent par les quêtes.",
	classes_owned = "Possédée",
	classes_not_owned = "Non possédée",
	classes_buy = "Acheter (%d Écus)",
	classes_domain_combat = "Combat",
	classes_domain_hybride = "Combat et soutien",
	classes_domain_metier = "Métier",
	classes_domain_tout = "Combat et métier",
	classes_bonus_line = "+%d %% %s",
	test_title = "Test (temporaire)",
	test_vars = "Variables du joueur",
	test_apply = "Appliquer",
	test_var_level = "Niveau",
	test_var_xp = "XP",
	test_var_ecus = "Écus",
	test_var_points = "Points à répartir",
	test_var_cooldown = "Délai avant changement de classe (s)",
	test_roll = "Tirage de livres",
	test_roll_one = "Tirer 1 livre",
	test_roll_many = "Simuler %d tirages",
	test_roll_result = "%d tirages : %d communes, %d rares, %d épiques, %d légendaires",
	test_quest = "Livre de quête (rare, épique ou légendaire)",
	test_give = "Donner une classe",
	test_granted = "Livre obtenu : %s (%s)",
	test_ok = "Appliqué.",
	attack_mobile = "Attaquer",
	intro_speaker = "Gélatin",
	intro_line_1 = "Oh... un visage nouveau. Les cendres ne t'ont pas fait fuir ?",
	intro_line_2 = "Orrevane s'éveille, voyageur. Rien n'y est offert, tout s'y forge.",
	intro_line_3 = "Prends tes premiers pas. Je veillerai sur toi... de loin.",
	intro_title = "O R R E V A N E",
	intro_subtitle = "Ce que tu forges te survivra.",
	intro_skip = "Clic ou espace pour passer",
	test_replay_intro = "Rejouer la cinématique d'arrivée",
	category_epees = "Épées",
	weapon_epees_001 = "Épée de cendre",
	category_haches = "Haches",
	weapon_haches_001 = "Hache de cendre",
	category_lances = "Lances",
	weapon_lances_001 = "Lance de cendre",
	category_dagues = "Dagues",
	weapon_dagues_001 = "Dague de cendre",
	category_arcs = "Arcs",
	weapon_arcs_001 = "Arc de cendre",
	category_arbaletes = "Arbalètes",
	weapon_arbaletes_001 = "Arbalète de cendre",
	category_batons_feu = "Bâtons de feu",
	weapon_batons_feu_001 = "Bâton de braise de cendre",
	category_batons_givre = "Bâtons de givre",
	weapon_batons_givre_001 = "Bâton de givre de cendre",
	category_batons_lumiere = "Bâtons de lumière",
	weapon_batons_lumiere_001 = "Bâton d'aube de cendre",
	category_batons_damnes = "Bâtons damnés",
	weapon_batons_damnes_001 = "Bâton des damnés de cendre",
	category_masses = "Masses",
	weapon_masses_001 = "Masse de cendre",
	category_fleaux = "Fléaux",
	weapon_fleaux_001 = "Fléau de cendre",
	material_fer_brut = "Fer brut",
	material_lingot_fer = "Lingot de fer",
	material_bois_cendre = "Bois de cendre",
	material_planche_cendre = "Planche de cendre",
	material_cuir_gris = "Cuir gris",
	material_fil_lin = "Fil de lin",
	material_braise_pure = "Braise pure",
	material_cristal_givre = "Cristal de givre",
	material_herbe_pale = "Herbe pâle",
	material_farine_cendre = "Farine de cendre",
	material_tissu_lin = "Tissu de lin",
	material_cuir_tanne = "Cuir tanné",
	consumable_potion_soin = "Potion de soin",
	consumable_potion_soin_sup = "Potion de soin supérieure",
	consumable_pain_cuit = "Pain cuit",
	consumable_ragout = "Ragoût d'Orrevane",
	consumable_potion_soin_majeure = "Potion de soin majeure",
	consumable_elixir_vital = "Élixir vital",
	consumable_panacee = "Panacée",
	consumable_festin = "Festin du voyageur",
	consumable_banquet = "Banquet d'Orrevane",
	craft_station_name = "Atelier",
	potion_shop_name = "Marchand",
	menu_workshop = "Atelier",
	menu_shop = "Boutique",
	shop_err_too_far = "Approche-toi du marchand.",
	shop_err_unknown_shop = "Ce marchand n'a pas de boutique.",
	shop_err_not_for_sale = "Cet article n'est plus en vente.",
	shop_err_limit_reached = "Limite quotidienne atteinte pour cet article.",
	shop_err_not_enough_ecus = "Pas assez d'écus.",
	shop_err_inventory_full = "Ton sac est plein.",
	shop_err_unknown_item = "Objet inconnu.",
	shop_err_generic = "Achat impossible.",
	workshop_skills = "Métiers",
	workshop_recipes = "Recettes",
	workshop_consumables = "Consommables",
	workshop_shop = "Marchand (Écus : %d)",
	workshop_skill_line = "%s : niveau %d (XP %d / %d)",
	workshop_recipe_line = "%s - niv. %d - %s",
	workshop_craft = "Fabriquer",
	workshop_use = "Utiliser",
	workshop_buy = "Acheter (%d)",
	workshop_sell = "Vendre (%d)",
	workshop_empty = "Rien pour l'instant",
	workshop_done = "Fait (+%d XP)",
	station_fonderie = "Fonderie",
	station_etabli = "Établi",
	station_tannerie = "Tannerie",
	station_alchimie = "Alchimie",
	station_cuisine = "Cuisine",
	craft_err_missing_materials = "Matériaux insuffisants",
	craft_err_too_far = "Approche-toi d'une station de travail",
	craft_err_level_too_low = "Niveau d'artisanat insuffisant",
	craft_err_unknown_recipe = "Recette inconnue",
	craft_err_unknown_consumable = "Objet inconnu",
	craft_err_none_owned = "Tu n'en possèdes pas",
	craft_err_cooldown = "Pas encore utilisable",
	craft_err_not_enough_ecus = "Pas assez d'Écus",
	craft_err_unknown_item = "Article inconnu",
	item_rarity_commun = "Commun",
	item_rarity_rare = "Rare",
	item_rarity_epique = "Épique",
	item_rarity_legendaire = "Légendaire",
	menu_forge = "Forge",
	forge_title = "Forge",
	monster_named_label = "%s niv. %d  (%d/%d)",
	monster_gelatin = "Gélatin",
	monster_crab = "Crabe de roche",
	monster_wolf = "Loup gris",
	npc_guild_master = "Maître de guilde",
	npc_merchant = "Marchand",
	npc_smith = "Forgeron",
	harvest_ore = "Filon de fer",
	harvest_wood = "Bois de cendre",
	harvest_herb = "Herbes pâles",
	harvest_action = "Récolter",
	forge_level = "Niveau de forge : %d (XP %d / %d)",
	forge_materials = "Matériaux",
	forge_recipes = "Recettes",
	forge_items = "Objets fabriqués",
	forge_failure_choice = "En cas d'échec : %s",
	forge_failure_salvage = "garder l'objet abîmé",
	forge_failure_lose = "perdre 40 % des matériaux",
	forge_result_ok = "Objet forgé : %s (%s, niveau %d)",
	forge_result_failed_item = "Échec : objet abîmé récupéré (%s)",
	forge_result_failed_lose = "Échec : une partie des matériaux est perdue",
	forge_err_missing_materials = "Matériaux insuffisants",
	forge_err_too_far = "Approche-toi d'une forge",
	forge_err_inventory_full = "Ton inventaire est plein",
	forge_err_unknown_recipe = "Recette inconnue",
	forge_empty = "Aucun objet pour l'instant",
	forge_item_line = "%s - niv. %d - %s - puissance %d%s",
	forge_damaged_suffix = " (abîmé)",
	test_grant_materials = "Obtenir 50 de chaque matériau",
	hud_book_found = "Livre trouvé : %s (%s)",
	npc_prompt = "Parler",
	npc_title = "%s - %s",
	npc_bye = "Au revoir.",
	npc_open_shop = "Voir les marchandises",
	npc_role_habitant = "Habitant",
	npc_role_donneur = "Quêtes",
	npc_role_marchand = "Marchand",
	npc_role_passeur = "Transport",
	npc_err_too_far = "Approche-toi.",
	npc_err_unknown_node = "Je n'ai rien à dire là-dessus.",
	npc_err_unknown_quest = "Quête inconnue.",
	npc_err_wrong_npc = "Ce n'est pas à moi qu'il faut le demander.",
	npc_err_already_done = "Tu as déjà accompli cette quête.",
	npc_err_already_active = "Tu as déjà accepté cette quête.",
	npc_err_level_too_low = "Reviens quand tu auras plus d'expérience.",
	npc_err_too_many = "Tu as trop de quêtes en cours.",
	npc_err_not_active = "Cette quête n'est pas en cours.",
	npc_err_incomplete = "L'objectif n'est pas encore atteint.",
	npc_err_unknown_place = "Je ne connais pas cet endroit.",
	npc_err_same_place = "Tu y es déjà.",
	npc_err_not_discovered = "Va d'abord découvrir ce lieu à pied.",
	npc_err_not_enough_ecus = "Pas assez d'Écus.",
	quest_accept = "Accepter",
	quest_turnin = "Rendre la quête",
	quest_abandon = "Abandonner",
	quest_locked = "Niveau %d requis",
	quest_accepted = "Quête acceptée : %s",
	quest_abandoned = "Quête abandonnée.",
	quest_reward = "Récompense : %d XP, %d Écus",
	quest_ready_notice = "Objectif atteint : %s",
	quest_objective_kill = "Monstres vaincus : %d / %d (niveau %d ou plus)",
	quest_objective_harvest = "%s : %d / %d",
	quest_objective_message = "Message pour %s, à %s",
	travel_title = "Destinations (tu as %d Écus)",
	travel_none = "Aucune destination : découvre d'autres villes et relais à pied.",
	travel_line = "%s - %.1f km - %d Écus",
	travel_arrived = "Arrivée : %s (-%d Écus)",
	place_discovered = "Lieu découvert : %s",
	skill_energy = "Énergie %d / %d",
	skill_locked = "Niv. %d",
	skill_err_cooldown = "Pas encore rechargée.",
	skill_err_not_enough_resource = "Pas assez d'énergie.",
	skill_err_no_target = "Aucune cible à portée.",
	skill_err_out_of_range = "Cible trop loin.",
	skill_err_level_too_low = "Niveau trop bas.",
	skill_err_stunned = "Tu es étourdi.",
	skill_err_other = "Impossible pour le moment.",
	test_skill_class = "Obtenir une classe avec compétences (suivante)",
	test_skill_class_done = "Classe équipée : %s. Touches 1 à 4.",
	test_vfx = "Aperçu des effets",
	vfx_family_weapon = "Armes",
	vfx_family_armor = "Armures",
	vfx_family_skill = "Compétences",
	vfx_family_monster = "Monstres",
	vfx_previous = "Précédent",
	vfx_next = "Suivant",
	vfx_replay = "Rejouer",
	vfx_close = "Fermer",
	vfx_empty = "Aucun effet dans cette famille pour l'instant.",
	vfx_counter = "%d / %d : %s",
	touch_menu = "Menu",
}

-- Les armes du catalogue portent déjà leur nom : la table les reprend sans le recopier.
local WeaponCatalog = require("./WeaponCatalog")
for _, weapon in WeaponCatalog.weapons do
	local key = "weapon_" .. weapon.id
	Strings[key] = Strings[key] or weapon.name
end

-- Les matériaux générés portent leur nom dans le catalogue.
local MaterialData = require("./MaterialData")
for id, name in MaterialData.names do
	Strings["material_" .. id] = name
end

local ConsumableData = require("./ConsumableData")
for id, name in ConsumableData.names do
	Strings["consumable_" .. id] = name
end

local Localizer = {}

-- Langue d'affichage. Tant que rien n'a été choisi (ou si le choix est invalide), elle reste « fr » :
-- Localizer.get se comporte alors exactement comme avant l'ajout de la localisation.
local currentLanguage: string = Locale.DEFAULT

-- Tables anglaises consultées dans l'ordre. Si une clé figure dans les deux, StringsEn l'emporte.
local englishTables: { { [string]: string } } = { StringsEn, MarketStringsEn }

-- Gabarit anglais de `key`, ou nil si aucune table anglaise ne le connaît (on repasse alors au français).
local function englishTemplate(key: string): string?
	for _, dictionary in englishTables do
		local template = dictionary[key]
		if template ~= nil then
			return template
		end
	end
	return nil
end

-- Choisit la langue d'affichage (« fr » ou « en », casse ignorée). Renvoie false et ne change rien
-- pour une langue non prise en charge ou une valeur qui n'est pas du texte : une mauvaise préférence
-- joueur ne doit jamais casser l'affichage.
function Localizer.setLanguage(code: any): boolean
	if type(code) ~= "string" then
		return false
	end
	local normalized = string.lower(code)
	if not Locale.isSupported(normalized) then
		return false
	end
	currentLanguage = normalized
	return true
end

function Localizer.getLanguage(): string
	return currentLanguage
end

function Localizer.get(key: string, ...: any): string
	if currentLanguage == "en" then
		local englishText = englishTemplate(key)
		if englishText ~= nil then
			-- En anglais, des arguments incompatibles ne doivent pas faire planter l'affichage : on renvoie
			-- le gabarit brut, lisible, comme le fait Locale.get. Le chemin français ci-dessous n'a pas
			-- cette protection, pour rester identique à son comportement d'origine.
			if select("#", ...) == 0 then
				return englishText
			end
			local ok, result = pcall(string.format, englishText, ...)
			if ok then
				return result :: string
			end
			return englishText
		end
	end

	local template = Strings[key]
	if template == nil then
		return key
	end
	if select("#", ...) == 0 then
		return template
	end
	return string.format(template, ...)
end

function Localizer.has(key: string): boolean
	return Strings[key] ~= nil
end

return Localizer
