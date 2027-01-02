--!nonstrict
-- Quêtes secondaires des régions des chapitres 4 à 8 (drapeau `quetesRegions`) : données seulement, côté serveur.
-- Chaque habitant est un personnage déjà posé par son chapitre ; ses demandes s'ouvrent après la quête du récit qui
-- le fait rencontrer (`apres`) et ne disent rien de la suite. La logique est dans shared/logic/QuetesRegions.
-- Positions : décalages autour de l'habitant, jamais vus en place.
--
-- `sorte` : enquete (3 indices), escorte (3 repères), reparation (3 points), objet (2 cachettes), choix (deux
-- réponses au retour), metier (`metier` : herbe, arbre, minerai, peche ou forge ; geste simple si éteint).

local R = {}

R.villes = {
	selvent = { x = -15251, z = 11970 },
	cantelame = { x = -1468, z = 20346 },
	vigile_sur_neige = { x = 5850, z = -21912 },
	cruxmont = { x = 16700, z = -4860 },
	feuillancre = { x = 24700, z = -8260 },
	brasillon = { x = 13700, z = 8340 },
	dernier_feu = { x = -9650, z = -9160 },
}

-- Habitants qui ne se tiennent pas au centre ci-dessus : leurs demandes se prennent près d'eux.
R.postes = {
	temir = { x = -15197, z = 11768 },
	ozan = { x = -1314, z = 20098 },
	mina = { x = -1390, z = 20487 },
	thessa = { x = 5882, z = -21880 },
}

R.quetes = {
	-- Selvent
	{
		id = "rg_sel_seaux",
		ville = "selvent",
		qui = { fr = "Temir", en = "Temir" },
		chez = "temir",
		apres = "c4_01",
		level = 59,
		sorte = "objet",
		titre = { fr = "Le seau de Temir", en = "Temir's Bucket" },
		demande = {
			fr = "Le vent a roulé mon seau quelque part. Sans lui je n'ai pas mon tour au puits.",
			en = "The wind rolled my bucket off somewhere. Without it I lose my turn at the well.",
		},
		but = { fr = "Chercher le seau", en = "Look for the bucket" },
		chose = { fr = "Creux dans l'herbe", en = "Hollow in the grass" },
		fin = {
			fr = "Il est cabossé, il tiendra quand même. Merci, je cours au puits.",
			en = "It's dented, it'll still hold. Thanks, I'm running to the well.",
		},
	},
	{
		id = "rg_sel_essieu",
		ville = "selvent",
		qui = { fr = "Dresseur Baïrek", en = "Baïrek the Tamer" },
		apres = "c4_03",
		level = 63,
		sorte = "reparation",
		titre = { fr = "Avant la levée du camp", en = "Before the Camp Moves" },
		demande = {
			fr = "On lève le camp bientôt et trois roues grincent. Resserre-les avant qu'une bête s'affole.",
			en = "We move camp soon and three wheels are creaking. Tighten them before a beast takes fright.",
		},
		but = { fr = "Resserrer les trois roues", en = "Tighten the three wheels" },
		chose = { fr = "Roue de chariot", en = "Wagon wheel" },
		fin = {
			fr = "Plus un bruit. Le clan retient ceux qui pensent aux roues.",
			en = "Not a sound. The clan remembers people who think about wheels.",
		},
	},
	{
		id = "rg_sel_poulain",
		ville = "selvent",
		qui = { fr = "Dresseur Baïrek", en = "Baïrek the Tamer" },
		apres = "c4_03",
		level = 66,
		sorte = "escorte",
		titre = { fr = "Le poulain qui traîne", en = "The Straggling Foal" },
		demande = {
			fr = "Un poulain s'attarde à chaque bosse. Marche devant lui jusqu'aux autres, sans le presser.",
			en = "A foal dawdles at every rise. Walk ahead of it to the others, and don't rush it.",
		},
		but = { fr = "Mener le poulain au troupeau", en = "Lead the foal to the herd" },
		chose = { fr = "Piste du troupeau", en = "Herd trail" },
		fin = {
			fr = "Sa mère l'a grondé. Toi, elle t'a laissé approcher.",
			en = "His mother scolded him. She let you come close.",
		},
	},
	{
		id = "rg_sel_feutre",
		ville = "selvent",
		qui = { fr = "Temir", en = "Temir" },
		chez = "temir",
		apres = "c4_04",
		level = 70,
		sorte = "choix",
		titre = { fr = "Le dernier feutre", en = "The Last Felt" },
		demande = {
			fr = "Il reste un feutre et deux tentes le veulent. Va voir les deux et dis-moi qui l'aura.",
			en = "There's one felt left and two tents want it. Go and see both, then tell me who gets it.",
		},
		but = { fr = "Visiter les deux tentes", en = "Visit both tents" },
		chose = { fr = "Tente rapiécée", en = "Patched tent" },
		fin = { fr = "Alors, à qui le feutre ?", en = "So, who gets the felt?" },
		choix = {
			{ fr = "Aux anciens, ils ont froid.", en = "The elders. They're cold." },
			{ fr = "À la famille du nouveau-né.", en = "The family with the newborn." },
		},
	},
	-- Cantelame
	{
		id = "rg_can_mesures",
		ville = "cantelame",
		qui = { fr = "Négociant Sef Alir", en = "Sef Alir the Trader" },
		apres = "c5_02",
		level = 79,
		sorte = "enquete",
		titre = { fr = "Les mesures trop courtes", en = "Short Measures" },
		demande = {
			fr = "On dit que mes gobelets rétrécissent. Trouve d'où vient la rumeur avant qu'elle vide mon étal.",
			en = "People say my cups are shrinking. Find where the talk comes from before it empties my stall.",
		},
		but = { fr = "Suivre la rumeur", en = "Follow the rumour" },
		chose = { fr = "Comptoir d'eau", en = "Water counter" },
		indices = {
			{
				fr = "Le gobelet du premier comptoir a le fond martelé.",
				en = "The first counter's cup has a hammered-in bottom.",
			},
			{
				fr = "Ici, les gobelets sont intacts.",
				en = "Here the cups are sound.",
			},
			{
				fr = "Un marteau de chaudronnier traîne derrière le premier étal. Ce n'est pas celui de Sef.",
				en = "A tinker's hammer lies behind the first stall. It isn't Sef's.",
			},
		},
		fin = {
			fr = "Un revendeur qui triche en mon nom. Je vais lui offrir une gorgée. Une petite.",
			en = "A reseller cheating in my name. I'll offer him a sip. A small one.",
		},
	},
	{
		id = "rg_can_ozan",
		ville = "cantelame",
		qui = { fr = "Caravanier Ozan", en = "Ozan the Caravaneer" },
		chez = "ozan",
		apres = "c5_02",
		level = 82,
		sorte = "escorte",
		titre = { fr = "Baliser la piste", en = "Marking the Trail" },
		demande = {
			fr = "Les dunes ont mangé mes piquets. Refais la piste avec moi, repère par repère.",
			en = "The dunes ate my stakes. Walk the trail again with me, mark by mark.",
		},
		but = { fr = "Suivre les repères", en = "Follow the marks" },
		chose = { fr = "Ancien repère", en = "Old marker" },
		fin = {
			fr = "Demain une caravane passera sans me réveiller. Je n'en demande pas plus.",
			en = "Tomorrow a caravan will get through without waking me. That's all I ask.",
		},
	},
	{
		id = "rg_can_rouleaux",
		ville = "cantelame",
		qui = { fr = "Archiviste Mina", en = "Mina the Archivist" },
		chez = "mina",
		apres = "c5_03",
		level = 86,
		sorte = "objet",
		titre = { fr = "Le rouleau prêté", en = "The Lent Scroll" },
		demande = {
			fr = "J'ai prêté un rouleau de recettes et oublié à qui. Regarde où les gens lisent à l'ombre.",
			en = "I lent out a scroll of recipes and forgot to whom. Check where people read in the shade.",
		},
		but = { fr = "Retrouver le rouleau", en = "Find the scroll" },
		chose = { fr = "Banc à l'ombre", en = "Shaded bench" },
		fin = {
			fr = "Taché de sauce. Quelqu'un s'en est servi, c'est déjà une bonne nouvelle.",
			en = "Sauce all over it. Someone actually used it, so that's good news.",
		},
	},
	{
		id = "rg_can_sable",
		ville = "cantelame",
		qui = { fr = "Archiviste Mina", en = "Mina the Archivist" },
		chez = "mina",
		apres = "c5_03",
		level = 92,
		sorte = "metier",
		metier = "minerai",
		titre = { fr = "Des poids pour les toiles", en = "Weights for the Sheets" },
		demande = {
			fr = "Le vent soulève les toiles des rayonnages. Rapporte-moi de quoi les lester.",
			en = "The wind keeps lifting the dust sheets. Bring me something to weigh them down.",
		},
		but = { fr = "Rapporter du minerai", en = "Bring back some ore" },
		chose = { fr = "Tas de pierres", en = "Pile of stones" },
		fin = {
			fr = "Rien ne bouge. Les rouleaux te saluent.",
			en = "Nothing stirs. The scrolls send their regards.",
		},
	},
	-- Vigile-sur-Neige
	{
		id = "rg_vig_braseros",
		ville = "vigile_sur_neige",
		qui = { fr = "Maréchale Thessa", en = "Marshal Thessa" },
		chez = "thessa",
		apres = "c6_03",
		level = 109,
		sorte = "reparation",
		titre = { fr = "Les braseros du tour de garde", en = "The Watch Braziers" },
		demande = {
			fr = "Trois braseros fument de travers. Mes gardes ne sentent plus leurs doigts.",
			en = "Three braziers are smoking wrong. My guards can't feel their fingers.",
		},
		but = { fr = "Remettre les braseros d'aplomb", en = "Set the braziers right" },
		chose = { fr = "Brasero penché", en = "Tilted brazier" },
		fin = {
			fr = "La garde de nuit te doit ses dix doigts. Je le noterai.",
			en = "The night watch owes you ten fingers each. I'll write it down.",
		},
	},
	{
		id = "rg_vig_baume",
		ville = "vigile_sur_neige",
		qui = { fr = "Guérisseuse Lunne", en = "Lunne the Healer" },
		apres = "c6_03",
		level = 113,
		sorte = "metier",
		metier = "herbe",
		titre = { fr = "Le baume des gelures", en = "Frost Salve" },
		demande = {
			fr = "Plus de baume et le col souffle. Il me faut des herbes, n'importe lesquelles tiennent la graisse.",
			en = "I'm out of salve and the pass is blowing. I need herbs, any kind will bind the grease.",
		},
		but = { fr = "Cueillir pour Lunne", en = "Gather for Lunne" },
		chose = { fr = "Herbes sous la neige", en = "Herbs under the snow" },
		fin = {
			fr = "Donne tes mains. La première noisette est pour toi.",
			en = "Give me your hands. The first dab is yours.",
		},
	},
	{
		id = "rg_vig_releve",
		ville = "vigile_sur_neige",
		qui = { fr = "Maréchale Thessa", en = "Marshal Thessa" },
		chez = "thessa",
		apres = "c6_03",
		level = 117,
		sorte = "enquete",
		titre = { fr = "La relève manquée", en = "The Missed Relief" },
		demande = {
			fr = "Un veilleur n'a pas pris son tour. Avant de punir, je veux savoir pourquoi.",
			en = "A sentry missed his turn. Before I punish anyone, I want to know why.",
		},
		but = { fr = "Refaire le chemin du veilleur", en = "Retrace the sentry's path" },
		chose = { fr = "Traces dans la neige", en = "Tracks in the snow" },
		indices = {
			{
				fr = "Des traces quittent le poste à la nuit tombée.",
				en = "Tracks leave the post at nightfall.",
			},
			{
				fr = "Elles s'arrêtent chez une vieille dont le toit a cédé.",
				en = "They stop at an old woman's house where the roof gave way.",
			},
			{
				fr = "Le manteau du veilleur bouche encore le trou.",
				en = "The sentry's cloak is still plugging the hole.",
			},
		},
		fin = { fr = "Qu'est-ce que je fais de lui ?", en = "What do I do with him?" },
		choix = {
			{ fr = "Qu'on l'aide à finir le toit.", en = "Help him finish the roof." },
			{
				fr = "Un tour de garde en plus, avec un manteau.",
				en = "One extra watch, with a cloak.",
			},
		},
	},
	{
		id = "rg_vig_pelerins",
		ville = "vigile_sur_neige",
		qui = { fr = "Guérisseuse Lunne", en = "Lunne the Healer" },
		apres = "c6_03",
		level = 121,
		sorte = "escorte",
		titre = { fr = "Le malade du refuge", en = "The Patient at the Shelter" },
		demande = {
			fr = "Un homme tousse au refuge et refuse de venir seul. Montre-lui le chemin.",
			en = "A man is coughing at the shelter and won't come alone. Show him the way.",
		},
		but = { fr = "Ramener le malade", en = "Bring the patient back" },
		chose = { fr = "Piquet de neige", en = "Snow pole" },
		fin = {
			fr = "Il râle, donc il ira mieux. Merci de l'avoir porté à moitié.",
			en = "He's grumbling, so he'll mend. Thanks for half carrying him.",
		},
	},
	-- Cruxmont
	{
		id = "rg_cru_moules",
		ville = "cruxmont",
		qui = { fr = "Fondeuse Oda", en = "Oda the Founder" },
		apres = "c7_01",
		level = 127,
		sorte = "metier",
		metier = "minerai",
		titre = { fr = "La commande de clochettes", en = "The Order of Handbells" },
		demande = {
			fr = "Quarante clochettes à couler et la réserve est vide. Descends au filon pour moi.",
			en = "Forty handbells to cast and the store is empty. Go down to the seam for me.",
		},
		but = { fr = "Rapporter du minerai à Oda", en = "Bring Oda some ore" },
		chose = { fr = "Filon abandonné", en = "Old seam" },
		fin = {
			fr = "Ça suffira pour trente-neuf. La dernière, je la ferai petite.",
			en = "That'll do for thirty-nine. I'll make the last one small.",
		},
	},
	{
		id = "rg_cru_cloche",
		ville = "cruxmont",
		qui = { fr = "Fondeuse Oda", en = "Oda the Founder" },
		apres = "c7_01",
		level = 136,
		sorte = "enquete",
		titre = { fr = "La note fausse", en = "The Sour Note" },
		demande = {
			fr = "Une cloche sonne faux depuis trois jours. Écoute aux trois terrasses et dis-moi laquelle.",
			en = "One bell has been ringing sour for three days. Listen on the three terraces and tell me which.",
		},
		but = { fr = "Écouter les terrasses", en = "Listen on the terraces" },
		chose = { fr = "Cloche de terrasse", en = "Terrace bell" },
		indices = {
			{ fr = "Celle-ci sonne juste.", en = "This one rings true." },
			{ fr = "Juste aussi, un peu lente.", en = "True too, a little slow." },
			{
				fr = "Un nid bouche le battant. Voilà la note fausse.",
				en = "A nest is muffling the clapper. There's your sour note.",
			},
		},
		fin = {
			fr = "Un nid ! J'allais la refondre. Les oisillons me devront un mois de calme.",
			en = "A nest! I was about to melt it down. Those chicks owe me a quiet month.",
		},
	},
	{
		id = "rg_cru_marches",
		ville = "cruxmont",
		qui = { fr = "Fondeuse Oda", en = "Oda the Founder" },
		apres = "c7_02",
		level = 144,
		sorte = "reparation",
		titre = { fr = "Les marches descellées", en = "The Loose Steps" },
		demande = {
			fr = "Les porteurs trébuchent sur l'escalier. Cale les trois mauvaises marches.",
			en = "The porters keep tripping on the stairs. Wedge the three bad steps.",
		},
		but = { fr = "Caler les marches", en = "Wedge the steps" },
		chose = { fr = "Marche descellée", en = "Loose step" },
		fin = {
			fr = "Mes chevilles te remercient avant moi.",
			en = "My ankles thank you before I do.",
		},
	},
	{
		id = "rg_cru_apprenti",
		ville = "cruxmont",
		qui = { fr = "Fondeuse Oda", en = "Oda the Founder" },
		apres = "c7_02",
		level = 154,
		sorte = "choix",
		titre = { fr = "L'apprenti qui chante", en = "The Singing Apprentice" },
		demande = {
			fr = "Mon apprenti rate ses moules et chante mieux que mes cloches. Va l'écouter.",
			en = "My apprentice spoils his moulds and sings better than my bells. Go and hear him.",
		},
		but = { fr = "Écouter l'apprenti", en = "Hear the apprentice" },
		chose = { fr = "Coin de l'atelier", en = "Corner of the workshop" },
		fin = { fr = "Que veux-tu que je lui dise ?", en = "What should I tell him?" },
		choix = {
			{
				fr = "Garde-le le matin, qu'il chante le soir.",
				en = "Keep him mornings, let him sing nights.",
			},
			{
				fr = "Envoie-le chanter, il reviendra s'il veut.",
				en = "Let him go and sing. He can come back.",
			},
		},
	},
	-- Feuillancre
	{
		id = "rg_feu_encre",
		ville = "feuillancre",
		qui = { fr = "Encrière Ombeline", en = "Ombeline the Inkmaker" },
		apres = "c7_02",
		level = 130,
		sorte = "metier",
		metier = "arbre",
		titre = { fr = "L'écorce à encre", en = "Ink Bark" },
		demande = {
			fr = "Mon noir tourne au gris. Il me faut du bois frais à faire tremper.",
			en = "My black is turning grey. I need fresh wood to soak.",
		},
		but = { fr = "Rapporter du bois", en = "Bring back some wood" },
		chose = { fr = "Branches tombées", en = "Fallen branches" },
		fin = {
			fr = "Trois nuits dans la cuve et il sera noir comme il faut.",
			en = "Three nights in the vat and it'll be properly black.",
		},
	},
	{
		id = "rg_feu_pages",
		ville = "feuillancre",
		qui = { fr = "Encrière Ombeline", en = "Ombeline the Inkmaker" },
		apres = "c7_02",
		level = 138,
		sorte = "objet",
		titre = { fr = "Les pages envolées", en = "The Loose Pages" },
		demande = {
			fr = "Un courant d'air a pris mes croquis. L'encre vivante déteste dormir dehors.",
			en = "A draught took my sketches. Living ink hates sleeping outdoors.",
		},
		but = { fr = "Ramasser les croquis", en = "Gather the sketches" },
		chose = { fr = "Page accrochée", en = "Snagged page" },
		fin = {
			fr = "L'oiseau que j'avais dessiné a boudé. Il s'en remettra.",
			en = "The bird I drew is sulking. He'll get over it.",
		},
	},
	{
		id = "rg_feu_passerelle",
		ville = "feuillancre",
		qui = { fr = "Encrière Ombeline", en = "Ombeline the Inkmaker" },
		apres = "c7_02",
		level = 146,
		sorte = "reparation",
		titre = { fr = "Les cordes du pont", en = "The Bridge Ropes" },
		demande = {
			fr = "Mon pont tangue et mes flacons aussi. Retends les trois cordes.",
			en = "My bridge sways and so do my bottles. Tighten the three ropes.",
		},
		but = { fr = "Retendre les cordes", en = "Tighten the ropes" },
		chose = { fr = "Corde détendue", en = "Slack rope" },
		fin = {
			fr = "Pas une goutte renversée depuis. Merci.",
			en = "Not a drop spilled since. Thank you.",
		},
	},
	{
		id = "rg_feu_portrait",
		ville = "feuillancre",
		qui = { fr = "Encrière Ombeline", en = "Ombeline the Inkmaker" },
		apres = "c7_02",
		level = 155,
		sorte = "choix",
		titre = { fr = "Le portrait commandé", en = "The Commissioned Portrait" },
		demande = {
			fr = "Un père veut le portrait de sa fille plus sage qu'elle n'est. Va la voir jouer.",
			en = "A father wants his daughter's portrait to look better behaved than she is. Go watch her play.",
		},
		but = { fr = "Observer la petite", en = "Watch the girl" },
		chose = { fr = "Cour de jeu", en = "Play yard" },
		fin = { fr = "Je la dessine comment ?", en = "How do I draw her?" },
		choix = {
			{
				fr = "Comme elle est, avec ses genoux sales.",
				en = "As she is, muddy knees and all.",
			},
			{
				fr = "Sage, et un second dessin caché pour elle.",
				en = "Well behaved, plus a hidden one for her.",
			},
		},
	},
	-- Brasillon
	{
		id = "rg_bra_soufflets",
		ville = "brasillon",
		qui = { fr = "Forge-maître Kolven", en = "Forgemaster Kolven" },
		apres = "c7_05",
		level = 142,
		sorte = "reparation",
		titre = { fr = "Les soufflets percés", en = "The Leaking Bellows" },
		demande = {
			fr = "TROIS SOUFFLETS SIFFLENT. Paraît-il. Rapièce-les, moi je les vois seulement faiblir.",
			en = "THREE BELLOWS ARE HISSING. So they tell me. Patch them. All I see is them going weak.",
		},
		but = { fr = "Rapiécer les soufflets", en = "Patch the bellows" },
		chose = { fr = "Soufflet percé", en = "Leaking bellows" },
		fin = {
			fr = "LE FEU REMONTE. Ça, je le vois très bien.",
			en = "THE FIRE'S UP. That I can see just fine.",
		},
	},
	{
		id = "rg_bra_commande",
		ville = "brasillon",
		qui = { fr = "Forge-maître Kolven", en = "Forgemaster Kolven" },
		apres = "c7_05",
		level = 148,
		sorte = "metier",
		metier = "forge",
		titre = { fr = "Une lame pour le guet", en = "A Blade for the Watch" },
		demande = {
			fr = "Le guet veut une arme et mes mains sont prises. Forge-la. Je jugerai la trempe.",
			en = "The watch wants a weapon and my hands are full. Forge it. I'll judge the temper.",
		},
		but = { fr = "Forger une arme", en = "Forge a weapon" },
		chose = { fr = "Enclume libre", en = "Spare anvil" },
		fin = { fr = "Droite. Un peu fière. Elle ira.", en = "Straight. A bit proud. It'll do." },
	},
	{
		id = "rg_bra_porteur",
		ville = "brasillon",
		qui = { fr = "Forge-maître Kolven", en = "Forgemaster Kolven" },
		apres = "c7_05",
		level = 153,
		sorte = "escorte",
		titre = { fr = "Le porteur de charbon", en = "The Coal Carrier" },
		demande = {
			fr = "Mon porteur est nouveau et les coulées changent de place. Passe devant lui.",
			en = "My carrier is new and the flows keep shifting. Walk ahead of him.",
		},
		but = { fr = "Guider le porteur", en = "Guide the carrier" },
		chose = { fr = "Dalle sûre", en = "Safe slab" },
		fin = {
			fr = "Arrivé avec le charbon et les deux pieds. Bien.",
			en = "Arrived with the coal and both feet. Good.",
		},
	},
	{
		id = "rg_bra_enseigne",
		ville = "brasillon",
		qui = { fr = "Forge-maître Kolven", en = "Forgemaster Kolven" },
		apres = "c7_05",
		level = 158,
		sorte = "enquete",
		titre = { fr = "Qui frappe la nuit", en = "Who Hammers at Night" },
		demande = {
			fr = "On me dit que ça cogne la nuit. Je n'entends rien. Toi, cherche.",
			en = "They say something hammers at night. I can't hear a thing. You go and look.",
		},
		but = { fr = "Chercher qui frappe", en = "Find who's hammering" },
		chose = { fr = "Forge éteinte", en = "Cold forge" },
		indices = {
			{ fr = "La première forge est froide.", en = "The first forge is cold." },
			{ fr = "Ici, des cendres encore tièdes.", en = "Here the ashes are still warm." },
			{
				fr = "Un enfant range un marteau trop lourd pour lui. Il apprend en cachette.",
				en = "A child is putting away a hammer too heavy for him. He practises in secret.",
			},
		},
		fin = { fr = "UN GAMIN ? Qu'est-ce que je fais ?", en = "A KID? What do I do?" },
		choix = {
			{ fr = "Apprends-lui, de jour.", en = "Teach him, by daylight." },
			{
				fr = "Donne-lui d'abord un marteau à sa taille.",
				en = "Give him a hammer his size first.",
			},
		},
	},
	-- Dernier-Feu (pas de bannière : le camp se tient sans faction)
	{
		id = "rg_der_bois",
		ville = "dernier_feu",
		qui = { fr = "Veuve Tarn", en = "Widow Tarn" },
		apres = "c8_01",
		level = 167,
		sorte = "metier",
		metier = "arbre",
		titre = { fr = "Le feu de la nuit", en = "The Night Fire" },
		demande = {
			fr = "On se relaie pour garder le feu. Ce soir il manque du bois.",
			en = "We take turns keeping the fire. Tonight we're short of wood.",
		},
		but = { fr = "Rapporter du bois", en = "Bring back some wood" },
		chose = { fr = "Bois mort", en = "Deadwood" },
		fin = {
			fr = "Assieds-toi un moment. Tu l'as gagné.",
			en = "Sit a while. You've earned it.",
		},
	},
	{
		id = "rg_der_objets",
		ville = "dernier_feu",
		qui = { fr = "Veuve Tarn", en = "Widow Tarn" },
		apres = "c8_01",
		level = 176,
		sorte = "objet",
		titre = { fr = "Ce qu'on a laissé", en = "What Was Left Behind" },
		demande = {
			fr = "Une famille est partie vite et regrette une boîte à couture. Regarde aux vieux campements.",
			en = "A family left in a hurry and misses a sewing box. Check the old campsites.",
		},
		but = { fr = "Retrouver la boîte", en = "Find the box" },
		chose = { fr = "Campement abandonné", en = "Abandoned camp" },
		fin = {
			fr = "Je la garde au sec jusqu'au prochain convoi. Elle leur reviendra.",
			en = "I'll keep it dry until the next convoy. It'll get back to them.",
		},
	},
	{
		id = "rg_der_abri",
		ville = "dernier_feu",
		qui = { fr = "Veuve Tarn", en = "Widow Tarn" },
		apres = "c8_01",
		level = 185,
		sorte = "reparation",
		titre = { fr = "L'abri des arrivants", en = "The Newcomers' Shelter" },
		demande = {
			fr = "Des gens arrivent demain et l'abri prend l'eau. Trois trous à boucher.",
			en = "People arrive tomorrow and the shelter leaks. Three holes to plug.",
		},
		but = { fr = "Boucher les trous", en = "Plug the holes" },
		chose = { fr = "Toile percée", en = "Torn canvas" },
		fin = {
			fr = "Ils dormiront au sec. C'est beaucoup, ici.",
			en = "They'll sleep dry. Out here, that's a lot.",
		},
	},
	{
		id = "rg_der_partage",
		ville = "dernier_feu",
		qui = { fr = "Veuve Tarn", en = "Widow Tarn" },
		apres = "c8_01",
		level = 194,
		sorte = "choix",
		titre = { fr = "La dernière marmite", en = "The Last Pot" },
		demande = {
			fr = "Il y a de la soupe pour dix et nous sommes douze. Va voir qui a marché aujourd'hui.",
			en = "There's soup for ten and twelve of us. Go and see who has walked today.",
		},
		but = { fr = "Faire le tour du camp", en = "Walk round the camp" },
		chose = { fr = "Couche du camp", en = "Camp bedroll" },
		fin = { fr = "Alors, on fait comment ?", en = "So, how do we do it?" },
		choix = {
			{ fr = "On allonge la soupe pour tous.", en = "Water the soup and feed everyone." },
			{
				fr = "Les marcheurs d'abord, je partage ma part.",
				en = "Walkers first, I'll share mine.",
			},
		},
	},
}

-- Mots du point de départ et du geste de retour.
R.accepter = { fr = "Je m'en occupe.", en = "I'll see to it." }
R.plusTard = { fr = "Plus tard.", en = "Later." }
R.demander = { fr = "Un coup de main", en = "A helping hand" }

return R
