--!nocheck
-- Contrats de la Tour : Couronne Blanche. Format : voir Catalogue.lua.

local region: any = {
	region = "couronne_blanche",
	base = "vigile_sur_neige",
	recolte = "recolteRegions",
	lots = {
		resineux = {
			fr = "bois d'altitude",
			en = "mountain timber",
			"bois_bois_de_epicea_de_la_couronne_blanche",
			"bois_bois_de_pin_de_la_couronne_blanche",
			"bois_bois_de_meleze_de_la_couronne_blanche",
		},
		cimes = {
			fr = "herbes des cimes",
			en = "summit herbs",
			"herbe_gentiane_de_la_couronne_blanche",
			"herbe_achillee_de_la_couronne_blanche",
			"herbe_romarin_de_la_couronne_blanche",
		},
		baies = {
			fr = "fruits de montagne",
			en = "mountain fruit",
			"fruit_raisin_de_la_couronne_blanche",
			"fruit_fraise_de_la_couronne_blanche",
			"fruit_eglantine_de_la_couronne_blanche",
		},
		gneiss = {
			fr = "pierre de montagne",
			en = "mountain stone",
			"pierre_bloc_de_gneiss",
			"pierre_bloc_de_albatre",
			"pierre_bloc_de_tuf",
		},
	},
	{
		"recolte",
		92,
		"resineux",
		q = { "La bûcheronne d'hiver", "The winter feller" },
		fr = { "Le bois de chauffe fond plus vite que la neige.", "Le froid ne négocie pas." },
		en = { "Firewood is going faster than the snow.", "The cold does not bargain." },
	},
	{
		"recolte",
		104,
		"cimes",
		q = { "Le frère infirmier", "The infirmary brother" },
		fr = { "Des engelures à chaque porte.", "Mon armoire est à sec." },
		en = { "Frostbite at every door.", "My cupboard is bare." },
	},
	{
		"recolte",
		114,
		"baies",
		q = { "La tavernière", "The tavern keeper" },
		fr = {
			"La fête des lanternes veut son vin chaud.",
			"Il manque tout ce qui lui donne du goût.",
		},
		en = {
			"The lantern feast wants its mulled wine.",
			"Everything that flavours it is missing.",
		},
	},
	{
		"recolte",
		126,
		"gneiss",
		q = { "Le maître du rempart", "The rampart master" },
		fr = { "Le gel a fendu un pan de mur.", "Il faut le fermer avant la prochaine rafale." },
		en = { "Frost has split a stretch of wall.", "It must be closed before the next gust." },
	},
	{
		"livraison",
		91,
		{ "vigile_sur_neige", "refuge_des_trois_feux" },
		q = { "La garde des refuges", "The hut warden" },
		fr = { "Porter des couvertures au Refuge des Trois-Feux.", "Deux voyageurs y grelottent." },
		en = { "Take blankets to the Three Fires refuge.", "Two travellers are shivering there." },
	},
	{
		"livraison",
		112,
		{ "vigile_sur_neige", "fonderie_de_givre" },
		q = { "Le fondeur", "The founder" },
		fr = {
			"Porter un moule neuf à la Fonderie de givre.",
			"Le mien s'est fêlé au démoulage.",
		},
		en = { "Take a new mould to the Frost Foundry.", "Mine cracked on turning out." },
	},
	{
		"livraison",
		130,
		{ "vigile_sur_neige", "fjord_des_ames" },
		q = { "Le passeur du fjord", "The fjord ferryman" },
		fr = {
			"Porter des rames de rechange au Fjord des Âmes claires.",
			"La glace a pris les dernières.",
		},
		en = { "Carry spare oars to the Fjord of Clear Souls.", "The ice took the last pair." },
	},
	{
		"exploration",
		95,
		{ "escalier_des_nuages" },
		q = { "La messagère aux faucons", "The falconer" },
		fr = { "Aller voir l'Escalier des Nuages.", "Mes oiseaux n'y passent plus." },
		en = { "Visit the Stair of Clouds.", "My birds no longer fly through." },
	},
	{
		"exploration",
		118,
		{ "refuge_des_trois_feux", "fonderie_de_givre" },
		q = { "Le chef des sonneurs", "The chief horn blower" },
		fr = {
			"Vérifier les cornes d'alerte du refuge à la fonderie.",
			"La neige étouffe tout.",
		},
		en = {
			"Check the warning horns from the refuge to the foundry.",
			"Snow swallows every sound.",
		},
	},
	{
		"chasse",
		100,
		"loup_des_cimes",
		donjon = "col_gele",
		q = { "Le muletier", "The muleteer" },
		fr = { "La meute tient les lacets du col.", "Aucune mule ne monte." },
		en = { "The pack holds the switchbacks of the pass.", "No mule will climb." },
	},
	{
		"chasse",
		108,
		"eboulis_du_col",
		donjon = "col_gele",
		q = { "La cantonnière", "The roadmender" },
		fr = {
			"Les pierres marchent toutes seules sur la corniche.",
			"Je déblaie, elles reviennent.",
		},
		en = { "Rocks are walking along the ledge by themselves.", "I clear them, they come back." },
	},
	{
		"chasse",
		120,
		"lion_de_cristal",
		donjon = "col_gele",
		debout = true,
		q = { "La doyenne des guides", "The eldest guide" },
		fr = { "Des lions de cristal rôdent dans les séracs.", "Mes cordées font demi-tour." },
		en = { "Crystal lions prowl among the ice towers.", "My rope teams turn back." },
	},
	{
		"donjon",
		110,
		"col_gele",
		q = { "Le capitaine de la vigie", "The watch captain" },
		fr = {
			"Franchir le Col Gelé d'un bout à l'autre.",
			"La vigie doit rallumer ses feux là-haut.",
		},
		en = {
			"Cross the Frozen Pass from end to end.",
			"The watch must relight its fires up there.",
		},
	},
	{
		"boss",
		122,
		"col_gele",
		q = { "La veuve du guide", "The guide's widow" },
		fr = {
			"Une chose énorme garde le cirque blanc. La chasser de là.",
			"Plus personne ne doit l'affronter seul.",
		},
		en = {
			"Something huge guards the white cirque. Drive it off.",
			"Nobody should ever face it alone.",
		},
	},
}

return region
