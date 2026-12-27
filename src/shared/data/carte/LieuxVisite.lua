--!strict
-- Lieux où l'on peut se téléporter depuis la carte dans le mode « balade » (essais du créateur sur téléphone).
-- `dossier` : chemin sous Workspace.Carte ; le serveur ne propose un lieu que si ce dossier existe et n'est pas vide.
-- `x`, `z` : point dégagé où l'on arrive, face au lieu (`vers`). Le sol exact est cherché par le serveur.
-- Noms publics seulement (secret d'auteur, plan directeur §3).

export type Lieu = {
	id: string,
	fr: string,
	en: string,
	region: string,
	dossier: string,
	x: number,
	z: number,
	vers: { x: number, z: number }?,
}

local LieuxVisite: { Lieu } = {
	{
		id = "val_place",
		fr = "Val d'Aube, la place",
		en = "Val d'Aube, the square",
		region = "val_d_aube",
		dossier = "ValDAube/Village",
		x = -235,
		z = 7135,
		vers = { x = -192, z = 7112 },
	},
	{
		id = "val_forge",
		fr = "Forge de Haldren",
		en = "Haldren's forge",
		region = "val_d_aube",
		dossier = "ValDAube/Village",
		x = -62,
		z = 7036,
		vers = { x = -30, z = 7008 },
	},
	{
		id = "colosse",
		fr = "Le Colosse",
		en = "The Colossus",
		region = "val_d_aube",
		dossier = "ValDAube/Colosse",
		x = -190,
		z = 7330,
		vers = { x = -100, z = 7450 },
	},
	{
		id = "riviere_festival",
		fr = "La rivière",
		en = "The river",
		region = "val_d_aube",
		dossier = "Eau",
		x = -455,
		z = 6755,
		vers = { x = -495, z = 6700 },
	},
	{
		id = "bois_aube",
		fr = "Le bois de l'Aube",
		en = "Aube woods",
		region = "val_d_aube",
		dossier = "ValDAube/Arbres",
		x = -2085,
		z = 6215,
		vers = { x = -2160, z = 6060 },
	},
	{
		id = "pont_midi",
		fr = "Le pont du Midi",
		en = "The Midi bridge",
		region = "val_d_aube",
		dossier = "ValDAube/Route",
		x = -3270,
		z = 6335,
		vers = { x = -3364, z = 6356 },
	},
	{
		id = "mareval",
		fr = "Port-de-Mareval",
		en = "Port-de-Mareval",
		region = "cote_des_brisants",
		dossier = "Cote/Mareval",
		x = -27462,
		z = 1111,
		vers = { x = -27870, z = 1090 },
	},
}

return LieuxVisite
