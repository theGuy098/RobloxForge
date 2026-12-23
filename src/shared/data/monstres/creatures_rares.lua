--!strict
-- Créatures rares (données) : les 38 monstres modélisés d'après les fiches (art/export/monstres_fiches). Chacune a son
-- nom, son niveau, son repaire dans la place, sa famille de butin et sa force. Certaines servent encore d'habit à une
-- espèce du bestiaire (rigs_fiches_attribution), le temps que celle-ci ait son propre modèle. Le repaire est posé par tools/monde_gen/21_creatures_rares.luau.
-- `silhouette` : famille de matériaux (LootService.monsterDrop). L'XP et les écus suivent le niveau
-- (ProgressionService.rewardKill), multipliés par CreaturesRares.REWARD_FACTOR.

export type Creature = {
	id: string,
	level: number,
	count: number,
	silhouette: string,
	color: { number },
	size: { number },
	damageFactor: number,
}

local CreaturesRares = {}

-- Une créature rare rapporte plus qu'un monstre ordinaire du même niveau, et lâche toujours un matériau.
CreaturesRares.REWARD_FACTOR = 2
CreaturesRares.HEALTH_FACTOR = 1.6
-- Temps de retour, en secondes : assez long pour que la rencontre reste un évènement.
CreaturesRares.RESPAWN_SECONDS = 90
-- Rayon d'un repaire, en studs.
CreaturesRares.RADIUS = 26

local function creature(
	id: string,
	level: number,
	count: number,
	silhouette: string,
	color: { number },
	size: { number },
	damageFactor: number
): Creature
	return {
		id = id,
		level = level,
		count = count,
		silhouette = silhouette,
		color = color,
		size = size,
		damageFactor = damageFactor,
	}
end

CreaturesRares.list = {
	creature("rongeur_gris_creme", 2, 4, "bete", { 214, 196, 160 }, { 1.4, 1.5, 2.4 }, 0.6),
	creature("ptero_jaune_blanc", 4, 3, "volant", { 236, 200, 70 }, { 2.5, 2.4, 4.0 }, 0.8),
	creature("fleur_carnivore", 6, 3, "bete", { 214, 24, 110 }, { 3.4, 4.4, 2.9 }, 0.9),
	creature("corbeau_turquoise", 7, 3, "volant", { 60, 190, 180 }, { 1.8, 2.7, 3.0 }, 0.9),
	creature("loup_etoile_bleu", 9, 3, "bete", { 62, 66, 170 }, { 2.0, 3.4, 4.4 }, 1.0),
	creature("golem_pierre_bleu", 10, 2, "golem", { 70, 120, 200 }, { 4.0, 3.0, 2.8 }, 1.0),
	creature(
		"dragonnet_rouge_ailes_beige",
		11,
		2,
		"volant",
		{ 190, 54, 50 },
		{ 3.4, 3.1, 3.4 },
		1.0
	),
	creature("bouffon_boite", 12, 2, "spectre", { 170, 60, 150 }, { 2.3, 3.5, 2.3 }, 1.0),
	creature("loup_cristal_violet", 13, 3, "bete", { 110, 50, 170 }, { 2.2, 3.6, 3.3 }, 1.1),
	creature("crocodile_violet_herbe", 14, 2, "bete", { 100, 70, 150 }, { 2.7, 1.9, 4.8 }, 1.1),
	creature("elephant_cirque", 15, 1, "bete", { 120, 130, 170 }, { 4.6, 4.6, 5.0 }, 1.1),
	creature("ours_polaire_lune", 16, 2, "bete", { 220, 228, 240 }, { 2.9, 2.9, 3.8 }, 1.1),
	creature("mante_geode_bouche", 17, 2, "carapace", { 80, 210, 170 }, { 2.8, 4.1, 4.4 }, 1.1),
	creature("dino_champignon", 18, 2, "bete", { 170, 90, 80 }, { 2.9, 3.9, 4.6 }, 1.1),
	creature("golem_livre_rose", 19, 1, "golem", { 210, 60, 120 }, { 3.1, 4.4, 2.8 }, 1.1),
	creature("smilodon_rose", 20, 2, "bete", { 230, 228, 240 }, { 2.7, 3.0, 4.5 }, 1.2),
	creature("pegase_mecanique", 21, 1, "volant", { 200, 160, 90 }, { 3.6, 3.0, 3.6 }, 1.1),
	creature("taupe_geode_violette", 22, 2, "bete", { 110, 80, 140 }, { 4.4, 3.2, 5.0 }, 1.2),
	creature("chauve_souris_geode", 23, 2, "volant", { 90, 60, 120 }, { 4.4, 3.3, 4.3 }, 1.2),
	creature("rhinoceros_corne_or", 24, 1, "bete", { 200, 110, 70 }, { 4.8, 4.4, 6.6 }, 1.2),
	creature("golem_duo_noir_blanc", 25, 1, "golem", { 130, 130, 140 }, { 4.0, 3.4, 2.0 }, 1.2),
	creature("kitsune_trois_queues", 26, 1, "bete", { 236, 110, 50 }, { 3.6, 4.6, 4.6 }, 1.2),
	creature("fee_etoile_violette", 27, 1, "spectre", { 90, 50, 170 }, { 3.6, 4.3, 2.1 }, 1.2),
	creature("cerf_celeste", 28, 1, "bete", { 120, 170, 230 }, { 2.0, 4.5, 3.3 }, 1.2),
	creature("dino_noir_croissants", 29, 1, "bete", { 60, 54, 64 }, { 3.4, 4.2, 5.2 }, 1.3),
	creature("phenix_eventails", 30, 1, "volant", { 230, 90, 60 }, { 5.0, 4.0, 2.6 }, 1.2),
	creature("orque_dino_magma", 31, 1, "bete", { 70, 60, 110 }, { 3.6, 3.7, 6.0 }, 1.3),
	creature("trex_rouge_flamme", 32, 1, "bete", { 170, 46, 50 }, { 2.8, 3.4, 2.8 }, 1.3),
	creature("requin_violet_planete", 33, 1, "volant", { 100, 70, 120 }, { 4.6, 3.8, 4.8 }, 1.3),
	creature("mage_horloge", 34, 1, "spectre", { 120, 90, 180 }, { 4.0, 4.9, 2.4 }, 1.2),
	creature("djinn_soleil_noir", 35, 1, "spectre", { 60, 50, 70 }, { 3.5, 3.9, 2.8 }, 1.3),
	creature("dragon_sakura_blanc", 36, 1, "bete", { 246, 200, 220 }, { 3.4, 3.8, 2.8 }, 1.3),
	creature("dragon_lune_orange", 37, 1, "volant", { 230, 140, 60 }, { 4.6, 4.4, 2.8 }, 1.3),
	creature("cerbere_couronne", 38, 1, "bete", { 90, 70, 90 }, { 3.7, 3.4, 4.4 }, 1.4),
	creature("oni_tambours", 39, 1, "humanoide", { 200, 50, 60 }, { 5.0, 6.2, 3.5 }, 1.4),
	creature("baleine_harpe", 40, 1, "volant", { 230, 226, 232 }, { 6.4, 7.0, 6.4 }, 1.3),
	creature("baleine_navire_squelette", 42, 1, "spectre", { 70, 80, 110 }, { 4.0, 6.4, 9.0 }, 1.4),
	creature("baleine_navire_etoile", 44, 1, "volant", { 60, 60, 160 }, { 5.6, 6.4, 8.6 }, 1.4),
} :: { Creature }

-- Nom d'un repaire (attribut NameKey du camp, clé de texte du monstre).
function CreaturesRares.nameKey(id: string): string
	return "monster_" .. id
end

CreaturesRares.byKey = {} :: { [string]: Creature }
for _, item in CreaturesRares.list do
	CreaturesRares.byKey[CreaturesRares.nameKey(item.id)] = item
end

return CreaturesRares
