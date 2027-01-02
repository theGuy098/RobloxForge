--!strict
-- Les personnes avec qui l'on peut se lier (PD §9, §18.4) : goûts, moment partagé, scènes des quatre paliers.
-- Côté serveur seulement : un joueur ne doit lire d'avance ni les bons cadeaux ni les confidences.
-- Logique dans shared/logic/Amitie.lua. Huit grands rôles sur quarante sont écrits ici ; douze personnes de plus
-- dans AmitiePremieresHeures (drapeau `amisPremieresHeures`), dont deux grands rôles (Maëlis et Rédan).

export type Line = { fr: string, en: string }
export type Person = {
	city: string,
	name: Line,
	-- Objets (identifiants de MaterialData) qui touchent juste ; objets ou familles mal reçus.
	loves: { string },
	dislikes: { string },
	-- Acte de réputation (ReputationData.acts) qui compte pour cette personne. Il doit venir d'un fait de jeu que
	-- l'on peut refaire : monster, shared_fire (table du Val d'Aube) ou fine_work.
	moment: string,
	-- Quête de l'histoire à finir avant la confidence (dernier palier).
	after: string?,
	scenes: { Line },
}

local function line(fr: string, en: string): Line
	return { fr = fr, en = en }
end

local AmitieData = {}

-- Conditions des paliers 1 à 4 : visage, habitué, ami, proche (voir Amitie.missing).
AmitieData.tiers = {
	{ talks = 1, gifts = 0 },
	{ talks = 3, gifts = 0, shared = "un" },
	{ talks = 7, gifts = 1, shared = "geste", trust = true },
	{ talks = 14, gifts = 2, shared = "moment", secret = true },
}
AmitieData.talksPerDay = 8
AmitieData.giftsPerDay = 3

AmitieData.people = {
	val_daube_forgeron = {
		city = "val_daube",
		name = line("Maître Haldren", "Master Haldren"),
		loves = { "bois_cendre", "lingot_fer" },
		dislikes = { "fleur" },
		moment = "fine_work",
		after = "c6_05",
		scenes = {
			line(
				"Toi, tu regardes le feu avant le fer. C'est bien.",
				"You watch the fire before the iron. Good."
			),
			line(
				"Assieds-toi. Le métal peut attendre, pas la soupe.",
				"Sit down. Metal can wait, soup can't."
			),
			line(
				"Le plus dur, ce n'est pas de frapper. C'est de savoir s'arrêter.",
				"The hard part isn't striking. It's knowing when to stop."
			),
			line(
				"Cette cicatrice, sur ma main... J'ai porté ce que tu portes. Ne fais pas comme moi.",
				"This scar on my hand... I once carried what you carry. Don't do as I did."
			),
		},
	},
	val_daube_doyenne = {
		city = "val_daube",
		name = line("Doyenne Odile", "Elder Odile"),
		loves = { "fleur_violette", "herbe_sauge_des_rives" },
		dislikes = { "os" },
		moment = "shared_fire",
		after = "c6_05",
		scenes = {
			line(
				"Je connais tout le monde ici. Maintenant toi aussi.",
				"I know everyone here. Now you too."
			),
			line(
				"Passe le soir. La porte colle, pousse fort.",
				"Come by at night. The door sticks, push hard."
			),
			line(
				"Un village, ça tient parce que quelqu'un se tait parfois. Je n'en suis pas fière.",
				"A village holds because someone keeps quiet sometimes. I'm not proud of it."
			),
			line(
				"Je savais. Depuis douze ans. Je n'ai rien dit.",
				"I knew. For twelve years. I said nothing."
			),
		},
	},
	val_daube_nils = {
		city = "val_daube",
		name = line("Nils", "Nils"),
		loves = { "fruit_pomme_des_rives", "trophee_bois_de_cerf" },
		dislikes = { "legume" },
		moment = "shared_fire",
		scenes = {
			line(
				"C'est vrai que tu as la marque, toi aussi ?",
				"Is it true you have the mark too?"
			),
			line(
				"Regarde, j'ai fait un clou. Il est presque droit.",
				"Look, I made a nail. It's almost straight."
			),
			line(
				"Je t'ai gardé une place près de la forge. Personne n'y touche.",
				"I saved you a spot by the forge. Nobody touches it."
			),
			line(
				"La nuit, j'ai peur. Ne le dis à personne. Promis ?",
				"At night I get scared. Don't tell anyone. Promise?"
			),
		},
	},
	brechemoulin_habitant = {
		city = "brechemoulin",
		name = line("Meunière Jorna", "Miller Jorna"),
		loves = { "cereale_ble", "fruit_prune_de_la_sylve_grise" },
		dislikes = { "monstre" },
		moment = "monster",
		scenes = {
			line(
				"Tu as de la farine sur le nez. Déjà.",
				"You've got flour on your nose. Already."
			),
			line(
				"Reste un peu. Les meules font moins peur à deux.",
				"Stay a while. The millstones are less scary with two."
			),
			line(
				"Je n'ai pas dormi une nuit entière depuis des mois.",
				"I haven't slept a whole night in months."
			),
			line(
				"La chose dans la cave... c'est moi qui la nourrissais.",
				"That thing in the cellar... I was the one feeding it."
			),
		},
	},
	brechemoulin_donneur = {
		city = "brechemoulin",
		name = line("Sergent Ulric", "Sergeant Ulric"),
		loves = { "legume_oignon", "herbe_camomille_des_salines" },
		dislikes = { "gemme" },
		moment = "monster",
		scenes = {
			line("Repos. Tu n'es pas sous mes ordres.", "At ease. You're not under my orders."),
			line(
				"Si tu veux monter la garde, il y a une chaise.",
				"If you want to stand watch, there's a chair."
			),
			line(
				"La relève n'est jamais venue. Alors je reste.",
				"My relief never came. So I stay."
			),
			line(
				"Une voiture blanche. Je l'ai conduite, une fois. Une seule.",
				"A white carriage. I drove it once. Only once."
			),
		},
	},
	brechemoulin_passeur = {
		city = "brechemoulin",
		name = line("Charretière Nell", "Carter Nell"),
		loves = { "legume_carotte", "fruit_noix_des_rives" },
		dislikes = { "viande" },
		moment = "monster",
		scenes = {
			line("Attention à la mule. Elle juge.", "Mind the mule. She judges."),
			line("Elle t'a laissé la toucher. C'est rare.", "She let you touch her. That's rare."),
			line(
				"Un jour, j'aurai la plus belle mule du continent.",
				"One day I'll have the finest mule on the continent."
			),
			line(
				"Les panneaux... je ne les lis pas. Je n'ai jamais su.",
				"The signposts... I can't read them. I never could."
			),
		},
	},
	aureval_donneur = {
		city = "aureval",
		name = line("Haut Enclumier Garrick Sol", "High Anvilmaster Garrick Sol"),
		loves = { "lingot_lingot_d_acier", "pierre_bloc_de_basalte" },
		dislikes = { "champignon" },
		moment = "fine_work",
		scenes = {
			line(
				"Montre tes mains. Bon. Elles travaillent.",
				"Show me your hands. Good. They work."
			),
			line("Tu peux regarder l'enclume. Regarder.", "You may look at the anvil. Look."),
			line(
				"Il me faut quelqu'un après moi. Je cherche depuis longtemps.",
				"I need someone to come after me. I've been looking a long time."
			),
			line(
				"Mon chef-d'œuvre, au mur... ce n'est pas moi qui l'ai forgé. C'est Haldren.",
				"My masterpiece on the wall... I didn't forge it. Haldren did."
			),
		},
	},
	tour_cuisinier = {
		city = "aureval",
		name = line("Cuisinier Gaspard", "Cook Gaspard"),
		loves = { "legume_ail", "champi_cepe" },
		dislikes = { "metal" },
		moment = "monster",
		scenes = {
			line(
				"Tu as une tête à sauter des repas. Assieds-toi.",
				"You look like you skip meals. Sit."
			),
			line(
				"Goûte. Ne dis pas que c'est bon, dis ce qui manque.",
				"Taste. Don't say it's good, say what's missing."
			),
			line(
				"Les tristes mangent d'abord. C'est la règle de ma marmite.",
				"The sad ones eat first. That's the rule of my pot."
			),
			line(
				"Champion d'arène, moi ? Oui. Je préfère les oignons.",
				"Me, an arena champion? Yes. I prefer onions."
			),
		},
	},
} :: { [string]: Person }

local ServerConfig = (require :: any)(
	if game ~= nil
		then game:GetService("ReplicatedStorage").Shared.data.ServerConfig
		else "../../shared/data/ServerConfig"
)
if ServerConfig.features.amisPremieresHeures == true then
	local plus = (require :: any)(
		if game ~= nil then script.Parent.AmitiePremieresHeures else "./AmitiePremieresHeures"
	)
	for id, person in plus do
		AmitieData.people[id] = person
	end
end

return AmitieData
