--!nocheck
-- Contrats de la Tour : Marches Sylvestres. Format : voir Catalogue.lua.

local region: any = {
	region = "marches_sylvestres",
	base = "hautepine",
	monde = "repairesSylve",
	recolte = "repairesSylve",
	lots = {
		cendre = { fr = "bois cendré", en = "ashwood", "bois_cendre" },
		sylve = {
			fr = "bois de la Sylve",
			en = "Greywood timber",
			"bois_bois_de_chene_de_la_sylve_grise",
			"bois_bois_de_pin_de_la_sylve_grise",
			"bois_bois_de_bouleau_de_la_sylve_grise",
			"bois_bois_de_frene_de_la_sylve_grise",
		},
		sousbois = {
			fr = "herbes de sous-bois",
			en = "undergrowth herbs",
			"herbe_fougere_de_la_sylve_grise",
			"herbe_bardane_de_la_sylve_grise",
			"herbe_thym_de_la_sylve_grise",
		},
		cepes = { fr = "champignons", en = "mushrooms", "champi_lycoperdon", "champi_pleurote" },
	},
	{
		"chasse",
		22,
		"sanglier_cuirasse",
		q = { "La bûcheronne", "The woodcutter" },
		fr = {
			"Des sangliers retournent le sentier des coupes.",
			"Mes bûches restent dans la boue.",
		},
		en = { "Boars are churning up the logging path.", "My logs are stuck in the mud." },
	},
	{
		"chasse",
		25,
		"loup_gris",
		debout = true,
		q = { "Le berger des lisières", "The shepherd by the treeline" },
		fr = {
			"Des loups suivent le troupeau jusqu'à l'enclos.",
			"Je ne dors plus depuis trois nuits.",
		},
		en = { "Wolves trail the flock right up to the pen.", "I have not slept in three nights." },
	},
	{
		"chasse",
		28,
		"ours_brumeux",
		q = { "La femme du rucher", "The beekeeper" },
		fr = { "Un ours a visité les ruches, et il reviendra.", "Il me reste quatre essaims." },
		en = { "A bear raided the hives, and it will be back.", "I have four swarms left." },
	},
	{
		"recolte",
		22,
		"cendre",
		q = { "Le charron", "The wheelwright" },
		fr = {
			"Deux roues à refaire avant la foire.",
			"Rien ne vaut le bois cendré pour les rayons.",
		},
		en = { "Two wheels to rebuild before the fair.", "Nothing beats ashwood for spokes." },
	},
	{
		"recolte",
		27,
		"sylve",
		q = { "La charpentière", "The carpenter" },
		fr = {
			"La passerelle du lavoir plie sous le pas.",
			"Il faut des planches neuves cette semaine.",
		},
		en = { "The washhouse footbridge sags underfoot.", "It needs new planks this week." },
	},
	{
		"recolte",
		24,
		"sousbois",
		q = { "L'herboriste de Hautépine", "The Hautépine herbalist" },
		fr = {
			"Les sachets contre la fièvre sont vides.",
			"La fraîcheur des bois n'arrange personne.",
		},
		en = { "The fever pouches are empty.", "The damp woods are doing nobody any good." },
	},
	{
		"recolte",
		30,
		"cepes",
		q = { "Le cuisinier de l'auberge", "The inn cook" },
		fr = {
			"La fricassée du soir attend son panier.",
			"Une caravane entière s'est annoncée.",
		},
		en = { "Tonight's fry-up is waiting for its basket.", "A whole caravan is expected." },
	},
	{
		"livraison",
		23,
		{ "hautepine", "cloches_a_brume" },
		q = { "La sonneuse", "The bell ringer" },
		fr = {
			"Porter une corde neuve au relais des Cloches à brume.",
			"L'ancienne ne tient qu'à un fil.",
		},
		en = { "Take a new rope to the Fog Bells post.", "The old one hangs by a thread." },
	},
	{
		"livraison",
		34,
		{ "hautepine", "scierie_noire" },
		q = { "Le maître scieur", "The head sawyer" },
		fr = { "Porter les lames affûtées à la Scierie noire.", "Les scies tournent à vide." },
		en = { "Deliver the sharpened blades to the Black Sawmill.", "The saws are running blunt." },
	},
	{
		"exploration",
		26,
		{ "pierres_qui_boivent" },
		q = { "La cartographe", "The mapmaker" },
		fr = { "Aller voir le Cercle des Pierres-qui-boivent.", "Ma carte s'arrête juste avant." },
		en = { "Go and see the Circle of Drinking Stones.", "My map stops just short of it." },
	},
	{
		"exploration",
		36,
		{ "cloches_a_brume", "scierie_noire" },
		q = { "Le forestier", "The forester" },
		fr = { "Faire la tournée des cloches et de la scierie.", "La brume a caché les bornes." },
		en = { "Walk the round of the bells and the sawmill.", "Fog has hidden the markers." },
	},
	{
		"donjon",
		27,
		"souterrains_de_la_sylve",
		q = { "La capitaine des lisières", "The captain of the treeline" },
		fr = {
			"Mener une expédition au bout des Souterrains de la Sylve.",
			"On veut savoir que les galeries tiennent.",
		},
		en = {
			"Lead a party all the way through beneath the Greywood.",
			"We need to know the tunnels hold.",
		},
	},
	{
		"boss",
		33,
		"souterrains_de_la_sylve",
		q = { "Le vieux pisteur", "The old tracker" },
		fr = {
			"Quelque chose règne au fond de la Sylve. Le faire reculer.",
			"Les bêtes sortent plus nerveuses qu'avant.",
		},
		en = {
			"Something rules the depths of the Greywood. Push it back.",
			"The beasts come out more restless than before.",
		},
	},
	{
		"chasse",
		37,
		"araignee_de_bruine",
		donjon = "souterrains_de_la_sylve",
		q = { "La fileuse", "The spinner" },
		fr = {
			"Sous les racines, les toiles bouchent les passages.",
			"Les ramasseurs n'osent plus descendre.",
		},
		en = {
			"Webs are choking the passages under the roots.",
			"The gatherers no longer dare go down.",
		},
	},
}

return region
