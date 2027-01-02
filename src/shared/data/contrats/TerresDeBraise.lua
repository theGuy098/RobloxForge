--!nocheck
-- Contrats de la Tour : Terres de Braise. Format : voir Catalogue.lua.

local region: any = {
	region = "terres_de_braise",
	base = "brasillon",
	recolte = "recolteRegions",
	lots = {
		calcine = {
			fr = "bois des cendres",
			en = "ember timber",
			"bois_bois_de_chene_des_cendres_vives",
			"bois_bois_de_if_des_cendres_vives",
			"bois_bois_de_charme_des_cendres_vives",
		},
		soufre = { fr = "soufre", en = "sulphur", "reactif_soufre" },
		cendre = {
			fr = "cendre fine et charbon",
			en = "fine ash and charcoal",
			"reactif_cendre_fine",
			"reactif_charbon_actif",
		},
		coulemelles = {
			fr = "champignons de braise",
			en = "ember mushrooms",
			"champi_coulemelle",
			"champi_bolet_pourpre",
		},
		basalte = {
			fr = "roche de lave",
			en = "lava rock",
			"pierre_bloc_de_pierre_de_lave",
			"pierre_bloc_de_basalte",
			"pierre_bloc_de_pierre_ponce",
		},
		titane = { fr = "minerai de titane", en = "titanium ore", "minerai_minerai_de_titane" },
	},
	{
		"recolte",
		122,
		"calcine",
		q = { "Le charbonnier", "The charcoal burner" },
		fr = { "Les fours de la ville mangent jour et nuit.", "Mon tas a fondu." },
		en = { "The town kilns eat day and night.", "My pile has melted away." },
	},
	{
		"recolte",
		129,
		"soufre",
		q = { "L'artificière", "The fireworks maker" },
		fr = {
			"Les fusées de signal sont épuisées.",
			"Sans elles, les mineurs perdus restent perdus.",
		},
		en = { "The signal rockets are used up.", "Without them lost miners stay lost." },
	},
	{
		"recolte",
		136,
		"cendre",
		q = { "La lavandière", "The laundress" },
		fr = { "La lessive ne blanchit plus rien.", "Il me faut de la cendre propre." },
		en = { "Nothing comes out white any more.", "I need clean ash." },
	},
	{
		"recolte",
		148,
		"coulemelles",
		q = { "L'aubergiste des bassins", "The innkeeper by the pools" },
		fr = { "Les curistes veulent dîner.", "Le garde-manger est grillé." },
		en = { "The bathers want supper.", "The larder is scorched." },
	},
	{
		"recolte",
		154,
		"basalte",
		q = { "Le paveur", "The paver" },
		fr = { "La rue haute s'est affaissée.", "Seule la roche de lave tient ici." },
		en = { "The upper street has caved in.", "Only lava rock lasts here." },
	},
	{
		"recolte",
		160,
		"titane",
		q = { "La maîtresse forgeronne", "The master smith" },
		fr = {
			"Une commande de creusets, et rien pour les couler.",
			"Le filon est connu, pas les bras.",
		},
		en = {
			"An order for crucibles and nothing to cast.",
			"The seam is known, the arms are missing.",
		},
	},
	{
		"livraison",
		124,
		{ "brasillon", "bassins_de_soufre" },
		q = { "Le médecin des bains", "The bath physician" },
		fr = {
			"Porter des linges propres aux Bassins de Soufre.",
			"Les malades attendent sur la pierre.",
		},
		en = { "Take clean linen to the Sulphur Pools.", "The patients are waiting on bare stone." },
	},
	{
		"livraison",
		147,
		{ "brasillon", "forge_ancienne" },
		q = { "L'apprenti des feux", "The fire apprentice" },
		fr = {
			"Porter un soufflet neuf à la Forge ancienne d'Ardent.",
			"Le maître m'attend depuis ce matin.",
		},
		en = { "Carry a new bellows to Ardent's old forge.", "My master has waited since morning." },
	},
	{
		"exploration",
		127,
		{ "plaine_des_cheminees" },
		q = { "La guetteuse de fumées", "The smoke watcher" },
		fr = { "Aller voir la Plaine des Cheminées.", "Compter ce qui fume me rassure." },
		en = { "Visit the Plain of Chimneys.", "Counting what smokes puts me at ease." },
	},
	{
		"exploration",
		152,
		{ "bassins_de_soufre", "forge_ancienne" },
		q = { "Le contrôleur des pistes", "The track inspector" },
		fr = {
			"Faire le tour des bassins puis de la vieille forge.",
			"La croûte craque par endroits.",
		},
		en = {
			"Make the round of the pools and the old forge.",
			"The crust is cracking in places.",
		},
	},
	{
		"chasse",
		146,
		"croute_vive",
		donjon = "faille_d_ardent",
		q = { "Le puisatier", "The well digger" },
		fr = { "Des croûtes vivantes rampent dans la faille.", "Elles bouchent nos conduits." },
		en = { "Living crusts creep through the rift.", "They clog our channels." },
	},
	{
		"chasse",
		155,
		"loutre_incandescente",
		donjon = "faille_d_ardent",
		q = { "La gardienne des sources", "The spring warden" },
		fr = {
			"Des loutres de feu chauffent l'eau jusqu'à la faire bouillir.",
			"Plus personne ne s'y baigne.",
		},
		en = { "Fire otters heat the water until it boils.", "Nobody can bathe there." },
	},
	{
		"chasse",
		163,
		"fantome_des_crateres",
		donjon = "faille_d_ardent",
		debout = true,
		q = { "Le contremaître", "The pit boss" },
		fr = {
			"Des spectres de cratère effraient l'équipe du fond.",
			"Mes mineurs ne redescendent plus.",
		},
		en = { "Crater wraiths terrify the deep shift.", "My miners refuse to go back down." },
	},
	{
		"donjon",
		150,
		"faille_d_ardent",
		q = { "La prévôte de Brasillon", "The provost of Brasillon" },
		fr = {
			"Descendre la Faille d'Ardent jusqu'au bout.",
			"La ville veut savoir ce qui gronde dessous.",
		},
		en = {
			"Descend Ardent's Rift to the very end.",
			"The town wants to know what rumbles below.",
		},
	},
	{
		"boss",
		162,
		"faille_d_ardent",
		q = { "Le vieux fondeur", "The old smelter" },
		fr = {
			"La gueule de la faille a un maître. L'éteindre.",
			"Les secousses fissurent mes fours.",
		},
		en = {
			"The maw of the rift has a master. Put it out.",
			"The tremors are cracking my furnaces.",
		},
	},
}

return region
