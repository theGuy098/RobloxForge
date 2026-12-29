--!strict
-- Textes de la page Liens (français et anglais ensemble) : villes, rangs, saluts, souvenirs, factions au grand jour,
-- amitié. %s : arguments de la ligne. Les textes réservés à certains joueurs ne sont jamais ici : le serveur les
-- envoie déjà écrits.

local fr: { [string]: string } = {}
local en: { [string]: string } = {}

local function add(key: string, french: string, english: string)
	fr[key] = french
	en[key] = english
end

add("liens_titre", "Liens", "Bonds")
add("liens_villes", "Les villes", "The towns")
add("liens_factions", "Les factions", "The factions")
add("liens_amis", "Les amis", "Friends")
add("liens_indisponible", "Pas disponible pour le moment.", "Not available right now.")
add("liens_aucune_ville", "Aucune ville ne te connaît encore.", "No town knows you yet.")
add(
	"liens_aucun_ami",
	"Parle aux habitants : ils se souviendront de toi.",
	"Talk to people: they will remember you."
)
add("liens_prix_moins", "Prix : %s %% de moins", "Prices: %s%% off")
add("liens_prix_plus", "Prix : %s %% de plus", "Prices: %s%% more")
add("liens_prix_normal", "Prix normaux", "Normal prices")
add("liens_ferme", "Fermé : %s", "Closed: %s")
add("liens_ouvert", "Ouvert : %s", "Open: %s")
add("liens_cadeau", "Offrir", "Give")
add("liens_accepter", "Accepter", "Accept")
add("liens_plus_tard", "Pas maintenant", "Not now")
add("liens_choisir_cadeau", "Choisis un cadeau pour %s", "Pick a gift for %s")
add("liens_sac_vide", "Ton sac est vide.", "Your bag is empty.")
add("liens_annuler", "Annuler", "Cancel")
add("liens_entrer", "Entrer chez %s", "Join %s")
add("liens_quitter", "Quitter (tu perds un rang)", "Leave (you lose a rank)")
add("liens_quitter_sur", "Confirmer le départ", "Confirm leaving")
add("liens_rang", "Rang %s sur 5", "Rank %s of 5")
add("liens_merite", "Mérite : %s / %s", "Merit: %s / %s")
add("liens_missions", "Missions de la semaine", "This week's tasks")
add("liens_attente", "Tu pourras entrer ailleurs dans %s j.", "You can join again in %s d.")

add("liens_acces_rumeurs", "rumeurs", "rumours")
add("liens_acces_commandes", "commandes", "orders")
add("liens_acces_reserve", "réserve", "back room")
add("liens_acces_conseil", "conseil", "council")

add("liens_refus_unknown", "Impossible.", "That can't be done.")
add("liens_refus_already", "Tu en fais déjà partie.", "You're already a member.")
add("liens_refus_leave_first", "Quitte d'abord ta faction.", "Leave your faction first.")
add("liens_refus_too_early", "Plus tard dans ton histoire.", "Later in your story.")
add("liens_refus_unwelcome", "On ne veut pas de toi pour l'instant.", "You're not welcome for now.")
add("liens_refus_wait", "Attends encore un peu.", "Wait a little longer.")
add("liens_refus_no_faction", "Tu n'as pas de faction.", "You have no faction.")
add("liens_refus_far", "Va voir : %s", "Go and see: %s")
add("liens_refus_not_owned", "Tu n'as pas cet objet.", "You don't have that item.")
add("liens_refus_stranger", "Parlez d'abord ensemble.", "Talk together first.")
add("liens_refus_today", "Une fois par jour suffit.", "Once a day is enough.")
add("liens_refus_daily_cap", "Assez de cadeaux pour aujourd'hui.", "Enough gifts for today.")
add("liens_refus_not_enough", "Il te manque des écus.", "You don't have enough coins.")

add("liens_cadeau_aime", "Ce cadeau touche juste !", "That gift hits the mark!")
add(
	"liens_cadeau_deja",
	"Il y en a déjà un à la maison. Reprends-le.",
	"There's one at home already. Take it back."
)
add("liens_cadeau_poli", "Merci, mais garde-le.", "Thanks, but keep it.")
add("liens_cadeau_froid", "Non. Vraiment pas.", "No. Really not.")

local tiers = {
	{ "Inconnu", "Stranger" },
	{ "Visage connu", "Familiar face" },
	{ "Habitué", "Regular" },
	{ "Ami", "Friend" },
	{ "Proche", "Close friend" },
}
for index, names in tiers do
	add("liens_palier_" .. tostring(index - 1), names[1], names[2])
end
add(
	"liens_manque_complete",
	"Vous êtes aussi proches qu'on peut l'être.",
	"You're as close as can be."
)
add(
	"liens_manque_ville",
	"La ville t'en veut : personne ne se confie.",
	"The town resents you: nobody opens up."
)
add("liens_manque_temps", "Revenez vous parler un autre jour.", "Come back and talk another day.")
add(
	"liens_manque_cadeau",
	"Observe ce qui lui plaît, puis offre-le.",
	"Watch what they like, then give it."
)
add(
	"liens_manque_souvenir",
	"Il vous manque un moment vécu ensemble.",
	"You still need a moment shared together."
)
add(
	"liens_manque_histoire",
	"Un jour, plus tard dans ton histoire.",
	"One day, later in your story."
)
add(
	"liens_manque_rien",
	"Allez vous parler : quelque chose attend.",
	"Go and talk: something is waiting."
)

local ranks: { [string]: { string } } = {
	inconnu = { "Inconnu", "Unknown" },
	connu = { "Connu", "Known" },
	apprecie = { "Apprécié", "Liked" },
	honore = { "Honoré", "Honoured" },
	allie = { "Allié", "Ally" },
	mal_vu = { "Mal vu", "Frowned upon" },
	indesirable = { "Indésirable", "Unwanted" },
}
for id, names in ranks do
	add("rep_rang_" .. id, names[1], names[2])
end

-- Une ville : nom, puis saluts froid, neutre et chaud (français, anglais).
local towns: { [string]: { string } } = {
	val_daube = {
		"Val d'Aube",
		"Val d'Aube",
		"On te regarde de travers.",
		"People give you a side look.",
		"Bonjour, voisin.",
		"Morning, neighbour.",
		"Te voilà ! Il reste de la soupe.",
		"There you are! There's soup left.",
	},
	brechemoulin = {
		"Brèchemoulin",
		"Brèchemoulin",
		"Le moulin n'a pas de farine pour toi.",
		"The mill has no flour for you.",
		"Essuie tes pieds et entre.",
		"Wipe your feet and come in.",
		"Entre ! On t'a gardé du pain.",
		"Come in! We saved you some bread.",
	},
	aureval = {
		"Auréval",
		"Auréval",
		"Ton nom circule, et pas en bien.",
		"Your name is going round, and not kindly.",
		"Une marque ? Intéressant.",
		"A mark? Interesting.",
		"Tout le quartier parle de toi.",
		"The whole district talks about you.",
	},
	hautepine = {
		"Hautépine",
		"Hautépine",
		"Passe ton chemin.",
		"Keep walking.",
		"On t'a vu arriver.",
		"We saw you coming.",
		"Assieds-toi près du poêle.",
		"Sit by the stove.",
	},
	port_de_mareval = {
		"Port-de-Mareval",
		"Port-de-Mareval",
		"Paie d'avance.",
		"Pay up front.",
		"Que puis-je te vendre ?",
		"What can I sell you?",
		"Mon meilleur client !",
		"My best customer!",
	},
	anse_aux_mouettes = {
		"Anse-aux-Mouettes",
		"Gull Cove",
		"Les filets sont comptés.",
		"The nets are counted.",
		"Le vent est bon aujourd'hui.",
		"Good wind today.",
		"Monte dans la barque, on partage.",
		"Hop in the boat, we share.",
	},
	croquevase = {
		"Croquevase",
		"Croquevase",
		"Laisse nos morts tranquilles.",
		"Leave our dead alone.",
		"Pauvre petit, avec cette marque.",
		"Poor thing, with that mark.",
		"Les tombes te saluent.",
		"The graves greet you.",
	},
	selvent = {
		"Selvent",
		"Selvent",
		"Ta parole ne vaut rien ici.",
		"Your word is worth nothing here.",
		"On verra ce que tu vaux.",
		"We'll see what you're worth.",
		"Bois avec nous.",
		"Drink with us.",
	},
	cantelame = {
		"Cantelame",
		"Cantelame",
		"Les archives sont fermées pour toi.",
		"The archives are closed to you.",
		"Ton prénom, pour le registre ?",
		"Your name, for the ledger?",
		"On a écrit une page sur toi.",
		"We wrote a page about you.",
	},
	vigile_sur_neige = {
		"Vigile-sur-Neige",
		"Snowwatch",
		"Les Veilleurs t'observent.",
		"The Watchers have an eye on you.",
		"Tu n'as pas trop froid ? Montre.",
		"Not too cold? Let me see.",
		"Réchauffe-toi, tu es chez toi.",
		"Warm up, you're home here.",
	},
	feuillancre = {
		"Feuillancre",
		"Feuillancre",
		"Trop de bruit. Va-t'en.",
		"Too loud. Go away.",
		"Chut. Marche doucement.",
		"Hush. Walk softly.",
		"La forêt t'a adopté.",
		"The forest has taken you in.",
	},
	cruxmont = {
		"Cruxmont",
		"Cruxmont",
		"Tes mains, on les connaît trop.",
		"We know your hands too well.",
		"Montre tes mains.",
		"Show your hands.",
		"Voilà des mains qui savent.",
		"Now those hands know their work.",
	},
	brasillon = {
		"Brasillon",
		"Brasillon",
		"Le feu ne t'est pas prêté.",
		"No fire for you.",
		"Montre ce que tu fabriques.",
		"Show what you make.",
		"La grande forge t'est ouverte.",
		"The great forge is yours.",
	},
	dernier_feu = {
		"Dernier-Feu",
		"Last Fire",
		"Garde ta distance.",
		"Keep your distance.",
		"Il y a un feu. C'est tout.",
		"There's a fire. That's all.",
		"Ta place est chaude.",
		"Your seat is warm.",
	},
}
for id, t in towns do
	add("rep_ville_" .. id, t[1], t[2])
	add("rep_salut_froid_" .. id, t[3], t[4])
	add("rep_salut_neutre_" .. id, t[5], t[6])
	add("rep_salut_chaud_" .. id, t[7], t[8])
end
local relays: { [string]: { string } } = {
	relais_des_salines = { "Relais des Salines", "Salt Relay" },
	relais_du_gue = { "Relais du Gué", "Ford Relay" },
	relais_de_la_sylve = { "Relais de la Sylve", "Woodland Relay" },
	relais_du_lac = { "Relais du Lac", "Lake Relay" },
}
for id, names in relays do
	add("rep_ville_" .. id, names[1], names[2])
end
add("rep_salut_froid_relais", "Pas d'histoires ici.", "No trouble here.")
add("rep_salut_neutre_relais", "Bonne route ?", "Good road?")
add("rep_salut_chaud_relais", "Content de te revoir !", "Good to see you again!")
add(
	"rep_salut_recherche",
	"La garde te cherche. Fais vite.",
	"The guard is looking for you. Be quick."
)

local memories: { [string]: { string } } = {
	quest = { "On se souvient de ton aide.", "Your help is remembered." },
	contract = { "Le contrat rempli a fait parler.", "People talk about that finished contract." },
	delivery = { "Ta livraison est arrivée à point.", "Your delivery came just in time." },
	trade = { "Tu commerces honnêtement, dit-on.", "They say you trade fairly." },
	fine_work = { "Ton travail soigné se remarque.", "Your careful work gets noticed." },
	repair_other = {
		"Tu répares pour les autres. C'est noté.",
		"You mend things for others. Noted.",
	},
	worksite = { "Tu as mis la main au chantier.", "You lent a hand on the works." },
	shared_fire = { "Tu as partagé ton feu.", "You shared your fire." },
	discovery = { "On parle de ce que tu as trouvé.", "People talk about what you found." },
	clean_harvest = { "Tu cueilles sans abîmer.", "You gather without harm." },
	boss = { "On raconte ton combat contre la bête.", "They tell of your fight with the beast." },
	monster = { "Les chemins sont plus sûrs grâce à toi.", "The paths are safer thanks to you." },
	city_defended = { "Tu as défendu la ville.", "You defended the town." },
	heal = { "Les malades parlent de toi.", "The sick speak of you." },
	grave = { "Tu as pris soin d'une tombe.", "You tended a grave." },
	word_kept = { "Tu as tenu parole.", "You kept your word." },
	bounty = { "Un malfaiteur de moins, grâce à toi.", "One less crook, thanks to you." },
	amends = { "Tu répares tes torts.", "You're making amends." },
	sentence_served = { "Ta peine est purgée.", "You served your time." },
	fine_paid = { "Ton amende est payée.", "Your fine is paid." },
	quest_abandoned = { "Tu as laissé quelqu'un en plan.", "You left someone hanging." },
	delivery_late = { "Ta livraison est arrivée trop tard.", "Your delivery came too late." },
	contract_broken = {
		"Un contrat rompu, ça ne s'oublie pas.",
		"A broken contract isn't forgotten.",
	},
	theft = {
		"Des choses ont disparu après ton passage.",
		"Things went missing after you passed.",
	},
	aggression = { "On t'a vu lever la main.", "You were seen raising your hand." },
	murder = { "On parle à voix basse quand tu passes.", "Voices drop when you pass." },
	jailbreak = { "Les barreaux sciés, on s'en souvient.", "Sawn bars are remembered." },
	wasteful_harvest = {
		"Tu arraches tout, et ça se voit.",
		"You strip everything, and it shows.",
	},
	grave_robbed = { "On n'oublie pas une tombe fouillée.", "A robbed grave is not forgotten." },
	scandal = { "Ton nom fait scandale.", "Your name is a scandal." },
	redeemed = { "Tu t'es racheté. La ville respire.", "You made up for it. The town breathes." },
}
for id, texts in memories do
	add("rep_memoire_" .. id, texts[1], texts[2])
end

local work: { [string]: { string } } = {
	fine_work = { "Ouvrages soignés", "Fine pieces" },
	repair_other = { "Réparations pour autrui", "Repairs for others" },
	worksite = { "Coups de main au chantier", "Help on the works" },
	contract = { "Contrats remplis", "Contracts done" },
	boss = { "Grandes bêtes vaincues", "Great beasts beaten" },
	quest = { "Quêtes finies", "Quests done" },
	monster = { "Monstres chassés", "Monsters hunted" },
	word_kept = { "Paroles tenues", "Promises kept" },
	heal = { "Blessés soignés", "Wounded healed" },
	grave = { "Tombes entretenues", "Graves tended" },
	bounty = { "Primes ramenées", "Bounties claimed" },
}
for id, names in work do
	add("liens_acte_" .. id, names[1], names[2])
end

add("fac_enclumes", "La Guilde des Enclumes", "The Anvil Guild")
add("fac_enclumes_don", "Forge et réparations moins chères.", "Cheaper forging and repairs.")
add("fac_lames", "Les Lames d'Azur", "The Azure Blades")
add("fac_lames_don", "Contrats et montures moins chers.", "Cheaper contracts and mounts.")
add("fac_veilleurs", "Les Veilleurs d'Aube", "The Dawn Watchers")
add("fac_veilleurs_don", "Soins et auberge moins chers.", "Cheaper healing and inns.")

add(
	"fac_enclumes_maitre",
	"le Haut Enclumier Garrick Sol, à Auréval",
	"High Anvilmaster Garrick Sol, in Auréval"
)
add(
	"fac_lames_maitre",
	"la Commandante Brune Estoc, à la Tour",
	"Commander Brune Estoc, at the Tower"
)
add(
	"fac_veilleurs_maitre",
	"la Maréchale Thessa, à Vigile-sur-Neige",
	"Marshal Thessa, in Snowwatch"
)

return { fr = fr, en = en }
