--!nocheck
-- Contrats de la Tour : Basses-Fanges. Format : voir Catalogue.lua.

local region: any = {
	region = "basses_fanges",
	base = "croquevase",
	monde = "repairesCote",
	recolte = "repairesCote",
	lots = {
		pilotis = {
			fr = "bois des brumes",
			en = "mistwood",
			"bois_bois_de_saule_des_brumes",
			"bois_bois_de_frene_des_brumes",
		},
		brumeuses = {
			fr = "herbes des brumes",
			en = "mist herbs",
			"herbe_romarin_des_brumes",
			"herbe_sauge_des_brumes",
			"herbe_millepertuis_des_brumes",
		},
		tourbe = { fr = "tourbe", en = "peat", "reactif_tourbe" },
		chapeaux = {
			fr = "champignons des marais",
			en = "marsh mushrooms",
			"champi_amanite_tue_mouches",
			"champi_pleurote",
		},
	},
	{
		"chasse",
		41,
		"crapaud_cristallin",
		q = { "La passeuse de gué", "The ford keeper" },
		fr = {
			"Des crapauds durs comme du verre occupent le gué.",
			"Les mules refusent d'avancer.",
		},
		en = { "Toads hard as glass have taken the ford.", "The mules will not budge." },
	},
	{
		"chasse",
		45,
		"serpent_des_bassins",
		q = { "Le pêcheur d'anguilles", "The eel fisher" },
		fr = {
			"Les serpents vident mes nasses et y restent.",
			"Je n'ose plus les relever à la main.",
		},
		en = { "Snakes empty my traps and stay inside.", "I no longer dare lift them by hand." },
	},
	{
		"chasse",
		49,
		"feu_follet_de_sel",
		debout = true,
		q = { "La veilleuse de la jetée", "The jetty watchwoman" },
		fr = { "Des feux follets mènent les barques vers la vase.", "Ils imitent mes lanternes." },
		en = { "Will-o'-wisps lead boats into the mud.", "They copy my lanterns." },
	},
	{
		"chasse",
		53,
		"fantome_blanc",
		q = { "Le sacristain", "The sexton" },
		fr = {
			"Des formes blanches dérivent autour des pontons à la tombée du jour.",
			"Plus personne ne rentre tard.",
		},
		en = {
			"White shapes drift round the walkways at dusk.",
			"No one comes home late any more.",
		},
	},
	{
		"recolte",
		40,
		"pilotis",
		q = { "Le charpentier sur pilotis", "The stilt builder" },
		fr = { "Une maison penche du côté de l'eau.", "Il faut changer ses pieux avant la crue." },
		en = { "A house is leaning toward the water.", "Its posts must go before the flood." },
	},
	{
		"recolte",
		46,
		"brumeuses",
		q = { "La femme aux sangsues", "The leech woman" },
		fr = { "La toux des marais fait le tour des cabanes.", "Mes infusions ne suffisent plus." },
		en = { "The marsh cough is going round the huts.", "My infusions are not enough." },
	},
	{
		"recolte",
		52,
		"tourbe",
		q = { "Le fumeur de poissons", "The fish smoker" },
		fr = {
			"Le fumoir s'est éteint et la pêche est fraîche.",
			"Sans tourbe, tout part aux chats.",
		},
		en = {
			"The smokehouse went out and the catch is fresh.",
			"Without peat the cats get it all.",
		},
	},
	{
		"recolte",
		58,
		"chapeaux",
		q = { "La teinturière", "The dyer" },
		fr = { "Une commande de drap rouge attend.", "La couleur pousse sous les saules." },
		en = { "An order for red cloth is waiting.", "The colour grows under the willows." },
	},
	{
		"livraison",
		43,
		{ "croquevase", "tourbiere_aux_lanternes" },
		q = { "Le marchand de suif", "The tallow merchant" },
		fr = {
			"Porter des chandelles à la Tourbière aux Lanternes.",
			"Les coupeurs y travaillent dans le noir.",
		},
		en = { "Take candles to the Lantern Bog.", "The peat cutters work there in the dark." },
	},
	{
		"livraison",
		55,
		{ "croquevase", "sept_cloches" },
		q = { "La tenancière", "The landlady" },
		fr = {
			"Porter un tonnelet à la Jetée des Sept Cloches.",
			"Les bateliers ont soif et la mémoire longue.",
		},
		en = { "Carry a keg to the Seven Bells Jetty.", "Boatmen are thirsty and never forget." },
	},
	{
		"exploration",
		47,
		{ "champignons_rois" },
		q = { "Le naturaliste", "The naturalist" },
		fr = {
			"Aller voir la Clairière des Champignons-rois.",
			"On dit qu'ils ont encore grandi.",
		},
		en = { "Visit the King Mushroom Glade.", "They say the caps have grown again." },
	},
	{
		"exploration",
		62,
		{ "champignons_rois", "sept_cloches" },
		q = { "La bailli", "The bailiff" },
		fr = {
			"Passer par la Clairière puis inspecter la Jetée.",
			"Les planches des chemins pourrissent.",
		},
		en = { "Go by the glade, then inspect the jetty.", "The path boards are rotting." },
	},
	{
		"donjon",
		50,
		"marais_des_noyes",
		q = { "Le doyen des bateliers", "The eldest boatman" },
		fr = {
			"Descendre le Marais des Noyés jusqu'au bout.",
			"Les sondes ne touchent plus le fond.",
		},
		en = {
			"Go all the way down the Marsh of the Drowned.",
			"Our sounding lines no longer reach bottom.",
		},
	},
	{
		"boss",
		60,
		"marais_des_noyes",
		q = { "La capitaine des perches", "The captain of the poles" },
		fr = { "Faire taire ce qui tient la grande eau.", "Aucune barque n'ose plus la traverser." },
		en = { "Silence whatever holds the deep water.", "No boat dares cross it now." },
	},
}

return region
