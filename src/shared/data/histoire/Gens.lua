--!strict
-- Personnages de l'histoire : noms affichés quand ils parlent, et ceux que l'histoire ajoute au monde.
-- `gens` : même forme que NpcData.npcs, en plus court (voir Recit). x, z : décalage depuis le centre du lieu.
-- Positions choisies sur plan, jamais vérifiées en Studio : à ajuster avec la nouvelle carte.

export type Person = {
	id: string,
	place: string,
	name: string,
	title: string,
	role: string,
	forge: boolean?,
	female: boolean?,
	x: number,
	z: number,
	-- Ce qu'il dit quand aucune scène ne l'attend.
	hello: { fr: string, en: string },
}

local Gens = {}

-- Clé -> { français, anglais }. « toi » : ce que le joueur voit ou fait, sans personne qui parle.
Gens.noms = {
	toi = { "Toi", "You" },
	voix = { "Une voix", "A voice" },
	haldren = { "Maître Haldren", "Master Haldren" },
	odile = { "Doyenne Odile", "Elder Odile" },
	nils = { "Nils", "Nils" },
	mahaut = { "Boulangère Mahaut", "Mahaut the Baker" },
	bastien = { "Vieux Bastien", "Old Bastien" },
	jorna = { "Meunière Jorna", "Jorna the Miller" },
	ulric = { "Sergent Ulric", "Sergeant Ulric" },
	nell = { "Charretière Nell", "Nell the Carter" },
	garde = { "Garde de la porte", "Gate Guard" },
	brune = { "Commandante Brune Estoc", "Commander Brune Estoc" },
	pelagie = { "Greffière Pélagie", "Pélagie the Registrar" },
	maelis = { "Bûcheron Maëlis", "Maëlis the Woodcutter" },
	redan = { "Chasseuse Rédan", "Rédan the Hunter" },
	morvane = { "Prévôt Morvane", "Provost Morvane" },
	lison = { "Lison", "Lison" },
	aubin = { "Aubin", "Aubin" },
} :: { [string]: { string } }

Gens.gens = {
	{
		id = "val_daube_forgeron",
		place = "anse_aux_mouettes",
		name = "Maître Haldren",
		title = "Forgeron",
		role = "habitant",
		forge = true,
		x = 34,
		z = 18,
		hello = {
			fr = "Je t'écoute. Mes mains aussi, mais elles travaillent.",
			en = "I'm listening. So are my hands. They're just busy.",
		},
	},
	{
		id = "val_daube_doyenne",
		place = "anse_aux_mouettes",
		name = "Doyenne Odile",
		title = "Doyenne",
		role = "habitant",
		female = true,
		x = 14,
		z = -26,
		hello = {
			fr = "Tu as mangé ? On parle mieux après.",
			en = "Have you eaten? Talking goes better after.",
		},
	},
	{
		id = "val_daube_nils",
		place = "anse_aux_mouettes",
		name = "Nils",
		title = "Enfant",
		role = "habitant",
		x = 28,
		z = 30,
		hello = {
			fr = "Je tiens le soufflet dans ma tête. Pour m'entraîner.",
			en = "I'm working the bellows in my head. For practice.",
		},
	},
	{
		id = "tour_commandante",
		place = "aureval",
		name = "Commandante Brune Estoc",
		title = "Commandante",
		role = "habitant",
		female = true,
		x = 58,
		z = -44,
		hello = {
			fr = "Tu pars ? Alors tu me dois un retour.",
			en = "Heading out? Then you owe me a coming back.",
		},
	},
	{
		id = "tour_greffiere",
		place = "aureval",
		name = "Greffière Pélagie",
		title = "Greffière",
		role = "habitant",
		female = true,
		x = 66,
		z = -38,
		hello = {
			fr = "Votre dossier est à jour. C'est rare. Merci.",
			en = "Your file is up to date. That's rare. Thank you.",
		},
	},
	{
		id = "cathedrale_prevot",
		place = "hautepine",
		name = "Prévôt Morvane",
		title = "Prévôt",
		role = "habitant",
		female = true,
		x = -36,
		z = 40,
		hello = {
			fr = "Prenez soin de vous. Je le dis à tout le monde, et je le pense chaque fois.",
			en = "Do look after yourself. I say it to everyone, and I mean it every time.",
		},
	},
} :: { Person }

return Gens
