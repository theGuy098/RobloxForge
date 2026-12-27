--!strict
-- Personnages du prologue : noms affichés quand ils parlent, et ceux que l'histoire ajoute au monde. Chaque chapitre
-- suivant apporte les siens. Positions sur le continent réel, contrôlées par tests/HistoireLieux.spec.lua ; jamais vues
-- en place. Si la carte connaît déjà un identifiant, c'est elle qui gagne (NpcService.addPeople).

export type Person = {
	id: string,
	-- Lieu habité (Lieux.centres).
	place: string,
	name: string,
	title: string,
	role: string,
	forge: boolean?,
	female: boolean?,
	-- Même écriture qu'un point de Lieux : en clair, ou dans un bâtiment.
	x: number?,
	z: number?,
	dans: string?,
	ici: { number }?,
	-- Point regardé : par défaut le centre du lieu.
	vers: { number }?,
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
} :: { [string]: { string } }

Gens.gens = {
	{
		id = "val_daube_forgeron",
		place = "val_daube",
		name = "Maître Haldren",
		title = "Forgeron",
		role = "habitant",
		forge = true,
		dans = "forge_haldren",
		ici = { 5.2, 0.6, 2.6 },
		vers = { -10, 7031 },
		hello = {
			fr = "Je t'écoute. Mes mains aussi, mais elles travaillent.",
			en = "I'm listening. So are my hands. They're just busy.",
		},
	},
	{
		id = "val_daube_doyenne",
		place = "val_daube",
		name = "Doyenne Odile",
		title = "Doyenne",
		role = "habitant",
		female = true,
		x = -240,
		z = 7108,
		vers = { -248, 7118 },
		hello = {
			fr = "Tu as mangé ? On parle mieux après.",
			en = "Have you eaten? Talking goes better after.",
		},
	},
	{
		id = "val_daube_nils",
		place = "val_daube",
		name = "Nils",
		title = "Enfant",
		role = "habitant",
		dans = "forge_haldren",
		ici = { 9, 0, 27 },
		vers = { -30, 7008 },
		hello = {
			fr = "Je tiens le soufflet dans ma tête. Pour m'entraîner.",
			en = "I'm working the bellows in my head. For practice.",
		},
	},
} :: { Person }

-- Personnages de la carte (NpcData) que le récit fait parler : où les trouver tant que leur ville n'est pas posée.
Gens.postes = {
	brechemoulin_habitant = { x = -2884, z = 5004, nom = "jorna" },
	brechemoulin_donneur = { x = -2912, z = 5062, nom = "ulric" },
	brechemoulin_passeur = { x = -2962, z = 5018, nom = "nell" },
} :: { [string]: { x: number, z: number, nom: string } }

return Gens
