--!strict
-- Noms et descriptions des succès, en français et en anglais : clés `succes_<id>_nom` et `succes_<id>_desc`.
-- Le français est lu dans AchievementData (une seule source). L'anglais vient de gabarits pour les succès de boss
-- et de région (douze de chaque sorte) et d'une table pour les autres. Les identifiants ne changent pas.
-- Noms de boss : ceux de la table des noms anglais (data/noms/NomsMonstres).

local AchievementData = if script ~= nil
	then require(script.Parent.Parent.AchievementData)
	else (require :: any)("../AchievementData")

local BOSSES: { [string]: string } = {
	vieux_crabe_roi = "Old Crab King",
	meunier_fendu = "Split Miller",
	cerf_blanc_des_brumes = "White Stag of the Mists",
	mere_des_noyes = "Mother of the Drowned",
	contremaitre_de_fer = "Iron Foreman",
	matriarche_des_galeries = "Matriarch of the Tunnels",
	archiviste_desseche = "Withered Archivist",
	gardien_du_col_glace = "Guardian of the Frozen Pass",
	cendrier_premier = "First Cinder Burner",
	wyrm_de_la_faille = "Rift Wyrm",
	statue_veilleuse = "Watcher Statue",
	souvenir_du_premier_forgeron = "Memory of the First Smith",
}

local ZONES: { [string]: string } = {
	zone_rives = "Mareval Shores",
	zone_champs_de_sel = "Salt Furrows",
	zone_sylve_grise = "Grey Woods",
	zone_brume_noire = "Black Peatlands",
	zone_col_noir = "Pass Pits",
	zone_sablerune = "Glass Dunes",
	zone_couronne_blanche = "Frozen Ridges",
	zone_cendres_vives = "Brasillon Flows",
	zone_antique_couronne = "Crown Ruins",
}

-- Famille de métrique → { nom, description } ; %s : le nom anglais du boss ou de la région.
local GABARITS: { [string]: { string } } = {
	boss_killed = { "%s Slayer", "Defeat the boss: %s." },
	boss_loot = { "Trophies: %s", "Pick up the loot left by the boss: %s." },
	boss_attempts = { "Assault: %s", "Enter a fight against %s, win or lose." },
	boss_damage = { "Scar: %s", "Deal cumulative damage to %s." },
	boss_deaths = { "Fallen: %s", "Die during a fight against %s." },
	boss_solo_kill = { "Alone: %s", "Defeat %s without a group." },
	boss_party_kill = { "Together: %s", "Defeat %s in a group." },
	boss_phases_cleared = { "Phases: %s", "Get through the combat phases of %s." },
	boss_dodges = { "Sidestep: %s", "Dodge the attacks of %s." },
	boss_fast_kill = { "Masterstroke: %s", "Defeat %s in under 90 seconds." },
	boss_comeback = { "Comeback: %s", "Defeat %s after being knocked down." },
	boss_final_blow = { "Final Blow: %s", "Deal the final blow to %s." },
	zone_discovered = { "Discoverer: %s", "Discover the region: %s." },
	zone_monsters_killed = { "Hunter: %s", "Defeat monsters in this region: %s." },
	zone_deaths = { "Prey: %s", "Die in this region: %s." },
	zone_materials_gathered = { "Gatherer: %s", "Gather materials in this region: %s." },
	zone_gold_earned = { "Purse: %s", "Earn crowns in this region: %s." },
	zone_quests_done = { "Quests: %s", "Complete side quests in this region: %s." },
	zone_elite_kills = { "Elite: %s", "Defeat high-level monsters in this region: %s." },
	zone_points_visited = { "Curious: %s", "Visit remarkable places in this region: %s." },
	zone_distance_walked = { "Wayfarer: %s", "Travel this region on foot or mounted: %s." },
	zone_chests_opened = { "Chests: %s", "Open chests in this region: %s." },
	zone_wildlife_seen = { "Wildlife: %s", "Watch the wildlife of this region: %s." },
	zone_night_kills = { "Night: %s", "Defeat monsters at night in this region: %s." },
}

-- Les succès uniques, par identifiant.
local UNIQUES: { [string]: { string } } = {
	premier_sang = { "First Blood", "Defeat monsters across the whole continent." },
	fin_des_geants = { "Giants' End", "Defeat bosses, wherever they stand." },
	cendres_et_renaissance = { "Ashes and Rebirth", "Die, then walk back the way you came." },
	poids_lourd = { "Heavy Hitter", "Deal cumulative damage, all fights together." },
	rude_journee = { "Rough Day", "Take hits throughout the adventure." },
	enchainement = { "Chain Reaction", "Chain hits without ever catching your breath." },
	garde_haute = { "High Guard", "Parry enemy attacks at the right moment." },
	pas_de_danse = { "Dance Step", "Dodge an attack at the last instant." },
	terres_connues = { "Known Lands", "Discover the regions of Valdrenne." },
	carte_vivante = { "Living Map", "Discover places marked on the map." },
	hote_de_passage = { "Passing Guest", "Enter the towns and waystations of Valdrenne." },
	semelles_de_cuir = { "Leather Soles", "Cover metres of road under the open sky." },
	sentier_des_curieux = { "Trail of the Curious", "Reach marked points of interest." },
	premier_ouvrage = { "First Piece", "Make items at the forge or the workbench." },
	feu_de_forge = { "Forge Fire", "Raise your forge level." },
	main_sure = { "Steady Hand", "Reach a level in a crafting skill." },
	cuisine_de_route = { "Road Cooking", "Prepare dishes and potions." },
	lame_du_forgeron = { "The Smith's Blade", "Forge complete weapons." },
	mains_pleines = { "Full Hands", "Gather materials from any source." },
	gueule_de_mine = { "Mine Mouth", "Extract ore from veins." },
	bras_de_bucheron = { "Lumberjack's Arm", "Fell trees for their wood." },
	doigts_verts = { "Green Fingers", "Pick herbs and mushrooms." },
	main_du_champ = { "Field Hand", "Harvest cultivated fields." },
	bavard = { "Chatterbox", "Talk with townsfolk and merchants." },
	compagnons = { "Companions", "Join a combat group." },
	porte_de_guilde = { "Guild Door", "Join a guild." },
	client_fidele = { "Loyal Customer", "Buy from the merchants in town." },
	bourse_pleine = { "Full Purse", "Earn crowns from quests, sales or loot." },
	vendeur_du_marche = { "Market Seller", "Sell goods at the town market." },
	parole_donnee = { "Given Word", "Reach the Ally rank in several towns." },
	premier_chapitre = { "First Chapter", "Complete steps of the main quest." },
	mains_utiles = { "Helping Hands", "Complete side quests." },
	arrivee_a_valdrenne = { "Arrival in Valdrenne", "Watch the arrival cinematic to the end." },
	destinee_tracee = { "Charted Destiny", "Put experience into the destiny branches." },
	ascension = { "Ascension", "Reach a character level." },
	une_voie = { "A Path", "Choose a class." },
	bibliophile = { "Bibliophile", "Obtain class books." },
	ratelier = { "Weapon Rack", "Own different weapons." },
	harnais_complet = { "Full Harness", "Wear pieces of armour." },
	carnet_du_chasseur = { "Hunter's Notebook", "Observe different species from the bestiary." },
	eclat_legendaire = { "Legendary Gleam", "Obtain legendary items." },
	clefs_en_poche = { "Keys in Pocket", "Open chests across Valdrenne." },
}

local fr: { [string]: string } = {}
local en: { [string]: string } = {}
for _, def in AchievementData.achievements do
	local nom = `succes_{def.id}_nom`
	local desc = `succes_{def.id}_desc`
	fr[nom], fr[desc] = def.name, def.description
	local famille, cle = string.match(def.metric, "^([%w_]+):(.+)$")
	local gabarit = if famille then GABARITS[famille] else nil
	local lieu = if cle then BOSSES[cle] or ZONES[cle] else nil
	if gabarit ~= nil and lieu ~= nil then
		en[nom] = string.format(gabarit[1], lieu)
		en[desc] = string.format(gabarit[2], lieu)
	elseif UNIQUES[def.id] ~= nil then
		-- Un succès sans anglais manque à la table : tests/SuccesTextes.spec.lua échoue.
		en[nom], en[desc] = UNIQUES[def.id][1], UNIQUES[def.id][2]
	end
end

return { fr = fr, en = en }
