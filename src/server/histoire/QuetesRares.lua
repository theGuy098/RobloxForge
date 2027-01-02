--!strict
-- Contenu des quêtes rares (PD §12.1). CÔTÉ SERVEUR SEULEMENT : rien n'est envoyé au joueur avant l'ouverture,
-- ni titre, ni condition, ni liste (secret d'auteur). Graines du §12.1, ramenées aux lieux construits (monde local :
-- Anse-aux-Mouettes, Port-de-Mareval, Brèchemoulin). Objectifs du moteur existant (logic/MainQuest) :
-- talk, reach, kill, gather, craft, deliver. `interdit` : le geste qui fait tout perdre. `duree` en secondes.
-- `lieu`, `moment` : thème imposé ; sinon tiré par joueur et par semaine.

export type Texte = { fr: string, en: string }
export type Objectif = {
	type: string,
	target: string,
	count: number?,
	item: string?,
	label: string,
	en: string,
}
export type Quete = {
	id: string,
	level: number,
	duree: number,
	lieu: string?,
	moment: string?,
	objet: string?,
	titre: Texte,
	appel: Texte,
	echec: Texte,
	fin: Texte,
	objectifs: { Objectif },
	interdit: { type: string, target: string }?,
	reward: { xp: number, ecus: number, materials: { [string]: number } },
}

local function t(fr: string, en: string): Texte
	return { fr = fr, en = en }
end

local function o(kind: string, target: string, fr: string, en: string, extra: any?): Objectif
	local objective: any = { type = kind, target = target, label = fr, en = en }
	for key, value in extra or {} do
		objective[key] = value
	end
	return objective
end

local ANSE, PORT, BRECHE = "anse_aux_mouettes_", "port_de_mareval_", "brechemoulin_depart_"

local quetes: { Quete } = {
	{
		id = "lettre_jamais_envoyee",
		level = 2,
		duree = 45 * 60,
		titre = t("La lettre jamais envoyée", "The Unsent Letter"),
		appel = t(
			"Une lettre glisse à tes pieds. L'encre est ancienne, le cachet intact. Elle attend toujours quelqu'un.",
			"A letter slips to your feet. Old ink, unbroken seal. It is still waiting for someone."
		),
		echec = t(
			"Le temps passe, ou tu la montres à la greffière des Halles.",
			"Time runs out, or you show it to the clerk of the Port hall."
		),
		fin = t(
			"Elle lit la première ligne, puis s'assied. « Merci. Je ne l'attendais plus. »",
			"She reads the first line, then sits down. 'Thank you. I had stopped waiting.'"
		),
		interdit = { type = "talk", target = PORT .. "halles" },
		objectifs = {
			o(
				"talk",
				ANSE .. "halles",
				"Demander à qui est ce cachet, au greffier Osmer",
				"Ask clerk Osmer whose seal this is"
			),
			o("reach", "port_de_mareval", "Gagner Port-de-Mareval", "Reach Port-de-Mareval"),
			o(
				"talk",
				PORT .. "pecheuse",
				"Remettre la lettre à Tilda",
				"Hand the letter to Tilda"
			),
		},
		reward = { xp = 700, ecus = 500, materials = { lingot_fer = 3 } },
	},
	{
		id = "heure_qui_manque",
		level = 4,
		duree = 45 * 60,
		titre = t("L'heure qui manque", "The Missing Hour"),
		appel = t(
			"Toutes les horloges de la ville s'arrêtent. Toi seul as entendu le silence.",
			"Every clock in town stops. Only you heard the silence."
		),
		echec = t(
			"Le temps passe avant que l'horloge soit réparée.",
			"Time runs out before the clock is mended."
		),
		fin = t(
			"Un tic, puis un autre. Une heure entière revient, et personne ne sait où elle était.",
			"A tick, then another. A whole hour returns, and nobody knows where it went."
		),
		objectifs = {
			o("talk", BRECHE .. "artisan", "Prévenir l'artisane Soline", "Warn artisan Soline"),
			o(
				"gather",
				"fer_brut",
				"Récolter quatre morceaux de fer brut",
				"Gather four pieces of raw iron",
				{ count = 4 }
			),
			o(
				"craft",
				"lingot_fer",
				"Fondre un lingot pour le balancier",
				"Smelt one ingot for the pendulum"
			),
			o(
				"deliver",
				BRECHE .. "artisan",
				"Remettre le lingot à Soline",
				"Give the ingot to Soline",
				{ item = "lingot_fer" }
			),
		},
		reward = { xp = 900, ecus = 550, materials = { cristal_givre = 1 } },
	},
	{
		id = "client_de_minuit",
		level = 5,
		duree = 60 * 60,
		moment = "nuit",
		titre = t("Le client de minuit", "The Midnight Customer"),
		appel = t(
			"Quelqu'un frappe à une porte que tu n'as pas. « On m'a dit que tu savais forger. »",
			"Someone knocks on a door you do not own. 'I was told you can forge.'"
		),
		echec = t("La commande n'est pas livrée à temps.", "The order is not delivered in time."),
		fin = t(
			"Il paie sans compter et ne laisse aucune trace de pas.",
			"He pays without counting and leaves no footprints."
		),
		objectifs = {
			o(
				"gather",
				"bois_cendre",
				"Récolter cinq morceaux de bois cendré",
				"Gather five pieces of ashwood",
				{ count = 5 }
			),
			o(
				"gather",
				"fer_brut",
				"Récolter cinq morceaux de fer brut",
				"Gather five pieces of raw iron",
				{ count = 5 }
			),
			o("craft", "lingot_fer", "Fondre deux lingots", "Smelt two ingots", { count = 2 }),
			o(
				"talk",
				ANSE .. "forgeron",
				"Retrouver le client chez Dagur",
				"Meet the customer at Dagur's"
			),
		},
		reward = { xp = 1100, ecus = 900, materials = { braise_pure = 1 } },
	},
	{
		id = "cloche_sous_la_vague",
		level = 6,
		duree = 45 * 60,
		lieu = "port_de_mareval",
		titre = t("La cloche sous la vague", "The Bell Beneath the Wave"),
		appel = t(
			"Une cloche sonne sous l'eau, trois coups. La mer reste lisse.",
			"A bell rings underwater, three times. The sea stays flat."
		),
		echec = t(
			"Le temps passe, ou tu en parles à la meunière, qui répète tout.",
			"Time runs out, or you tell the miller woman, who repeats everything."
		),
		fin = t(
			"Au quatrième coup, l'eau rend ce qu'elle gardait.",
			"On the fourth stroke, the water gives back what it kept."
		),
		interdit = { type = "talk", target = BRECHE .. "meuniere" },
		objectifs = {
			o("talk", PORT .. "capitaine", "Avertir la capitaine Orsa", "Warn Captain Orsa"),
			o(
				"kill",
				"zone_rives",
				"Chasser six bêtes attirées par la cloche",
				"Drive off six beasts drawn by the bell",
				{ count = 6 }
			),
			o(
				"talk",
				PORT .. "bibliothecaire",
				"Consulter la bibliothécaire Odile",
				"Consult librarian Odile"
			),
		},
		reward = { xp = 1300, ecus = 800, materials = { cristal_givre = 2 } },
	},
	{
		id = "nom_raye",
		level = 7,
		duree = 60 * 60,
		titre = t("Le nom rayé", "The Struck-Out Name"),
		appel = t(
			"Une ligne d'un registre te brûle les yeux : un nom barré, et le tien à côté, au crayon.",
			"A line in a register stings your eyes: a crossed-out name, and yours beside it in pencil."
		),
		echec = t(
			"Le temps passe, ou tu en parles au veilleur.",
			"Time runs out, or you speak of it to the watchman."
		),
		fin = t(
			"Le nom est réécrit, lisible. Le tien s'efface.",
			"The name is written again, clear. Yours fades."
		),
		interdit = { type = "talk", target = BRECHE .. "garde" },
		objectifs = {
			o(
				"talk",
				BRECHE .. "halles",
				"Ouvrir le registre avec Barthélemy",
				"Open the register with Barthélemy"
			),
			o(
				"talk",
				ANSE .. "halles",
				"Comparer avec le registre d'Osmer",
				"Compare with Osmer's register"
			),
			o(
				"talk",
				PORT .. "halles",
				"Vérifier chez la greffière Maëlle",
				"Check with clerk Maëlle"
			),
			o("talk", BRECHE .. "halles", "Revenir près de Barthélemy", "Return to Barthélemy"),
		},
		reward = { xp = 1400, ecus = 900, materials = { lingot_fer = 5 } },
	},
	{
		id = "maree_d_en_dessous",
		level = 8,
		duree = 45 * 60,
		titre = t("La marée d'en dessous", "The Tide From Below"),
		appel = t(
			"La marée monte par les caves. Elle n'est pas salée.",
			"The tide rises through the cellars. It is not salty."
		),
		echec = t(
			"Le temps passe avant que la digue tienne.",
			"Time runs out before the dam holds."
		),
		fin = t(
			"L'eau redescend. Au fond de la cave, des marches qui n'y étaient pas, puis plus rien.",
			"The water recedes. At the bottom, steps that were not there, then nothing."
		),
		objectifs = {
			o("talk", ANSE .. "pecheuse", "Prévenir la pêcheuse Wenna", "Warn fisherwoman Wenna"),
			o(
				"gather",
				"bois_cendre",
				"Récolter huit morceaux de bois pour la digue",
				"Gather eight pieces of wood for the dam",
				{ count = 8 }
			),
			o(
				"deliver",
				ANSE .. "pecheuse",
				"Porter le bois à Wenna",
				"Bring the wood to Wenna",
				{ item = "bois_cendre", count = 8 }
			),
			o(
				"kill",
				"zone_rives",
				"Repousser huit créatures des Grèves",
				"Drive back eight shore creatures",
				{ count = 8 }
			),
		},
		reward = { xp = 1600, ecus = 900, materials = { cristal_givre = 2 } },
	},
	{
		id = "marteau_gauche",
		level = 10,
		duree = 75 * 60,
		lieu = "brechemoulin",
		titre = t("Le marteau gauche", "The Left-Handed Hammer"),
		appel = t(
			"Sur l'enclume, un marteau usé à l'envers. Celle qui le tenait était gauchère.",
			"On the anvil lies a hammer worn the wrong way. Whoever held it was left-handed."
		),
		echec = t(
			"Le temps passe avant que l'outil soit réparé.",
			"Time runs out before the tool is mended."
		),
		fin = t(
			"Maël le soupèse longtemps. « Je ne savais pas qu'il en restait un. Garde le silence. »",
			"Maël weighs it for a long while. 'I did not know one was left. Keep it to yourself.'"
		),
		objectifs = {
			o(
				"talk",
				BRECHE .. "forgeron",
				"Montrer le marteau au forgeron Maël",
				"Show the hammer to smith Maël"
			),
			o(
				"gather",
				"herbe_pale",
				"Cueillir six brins d'herbe pâle pour le manche",
				"Pick six pale herbs for the grip",
				{ count = 6 }
			),
			o(
				"craft",
				"lingot_fer",
				"Fondre trois lingots pour la tête",
				"Smelt three ingots for the head",
				{ count = 3 }
			),
			o(
				"deliver",
				BRECHE .. "forgeron",
				"Remettre les lingots à Maël",
				"Give the ingots to Maël",
				{ item = "lingot_fer", count = 3 }
			),
		},
		reward = { xp = 2000, ecus = 1100, materials = { braise_pure = 2 } },
	},
	{
		id = "quatrieme_passager",
		level = 12,
		duree = 60 * 60,
		moment = "soir",
		titre = t("Le quatrième passager", "The Fourth Passenger"),
		appel = t(
			"Le bateau compte trois passagers. La capitaine en a fait payer quatre.",
			"The boat carries three passengers. The captain charged four."
		),
		echec = t(
			"Le temps passe, ou tu interroges l'artisane Brann, qui n'aime pas les questions.",
			"Time runs out, or you question artisan Brann, who dislikes questions."
		),
		fin = t(
			"Sur le banc vide, une bourse et un merci gravé à la pointe d'un couteau.",
			"On the empty bench, a purse and a thank-you carved with a knife point."
		),
		interdit = { type = "talk", target = ANSE .. "artisan" },
		objectifs = {
			o("talk", PORT .. "capitaine", "Interroger la capitaine Orsa", "Question Captain Orsa"),
			o(
				"reach",
				"anse_aux_mouettes",
				"Suivre la piste jusqu'à Anse-aux-Mouettes",
				"Follow the trail to Anse-aux-Mouettes"
			),
			o("talk", ANSE .. "maitre_guilde", "Demander à Maître Halvard", "Ask Master Halvard"),
			o("reach", "port_de_mareval", "Revenir au port", "Return to the port"),
			o(
				"talk",
				PORT .. "capitaine",
				"Dire la vérité à la capitaine",
				"Tell the captain the truth"
			),
		},
		reward = { xp = 2400, ecus = 1400, materials = { cristal_givre = 3 } },
	},
	{
		id = "ombre_qui_vend",
		level = 15,
		duree = 60 * 60,
		moment = "nuit",
		titre = t("L'ombre qui vend", "The Shadow That Sells"),
		appel = t(
			"Une ombre te propose un marché sans dire son prix. Elle connaît ton prénom.",
			"A shadow offers you a deal without naming the price. It knows your first name."
		),
		echec = t(
			"Le temps passe, ou tu la dénonces au veilleur Hadrien.",
			"Time runs out, or you report it to watchman Hadrien."
		),
		fin = t(
			"« Marché tenu. Le reste, je le garde pour plus tard. »",
			"'Deal kept. The rest I will keep for later.'"
		),
		interdit = { type = "talk", target = BRECHE .. "garde" },
		objectifs = {
			o(
				"kill",
				"zone_rives",
				"Réunir ce qu'elle réclame : dix créatures",
				"Collect what it asks for: ten creatures",
				{ count = 10 }
			),
			o(
				"gather",
				"herbe_pale",
				"Cueillir cinq brins d'herbe pâle",
				"Pick five pale herbs",
				{ count = 5 }
			),
			o(
				"talk",
				PORT .. "bibliothecaire",
				"Lui faire lire le contrat par Odile",
				"Have Odile read the contract"
			),
			o("reach", "brechemoulin", "Payer à Brèchemoulin", "Pay up at Brèchemoulin"),
		},
		reward = { xp = 3000, ecus = 1800, materials = { braise_pure = 3 } },
	},
}

local byId: { [string]: Quete } = {}
for _, quete in quetes do
	byId[quete.id] = quete
end

return {
	quetes = quetes,
	byId = byId,
	-- Réservoirs des conditions tirées par joueur et par semaine.
	pools = {
		lieux = { "anse_aux_mouettes", "port_de_mareval", "brechemoulin" },
		moments = { "matin", "jour", "soir", "nuit" },
		-- Matériau à porter sur soi : ceux qu'on récolte dès le début.
		objets = { "fer_brut", "bois_cendre", "herbe_pale" },
	},
}
