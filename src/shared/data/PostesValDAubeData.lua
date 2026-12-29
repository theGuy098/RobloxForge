--!strict
-- Repères des postes du Val d'Aube (forge, atelier, boutique, livres, feu de repos) : des points invisibles que les
-- services cherchent par étiquette. Seul le nouveau monde en a besoin (profil val_daube).
-- Positions des bâtiments : docs/refonte/donnees/plan_val_daube.json. Points dans chaque bâtiment : « points » de
-- art/export/carte/val_daube_village/manifeste.json, passés au repère du jeu (x, hauteur, -y Blender).

export type Lot = {
	modele: string, -- nom sous Workspace.Carte.ValDAube.Village
	x: number,
	z: number,
	lacet: number, -- degrés ; façade vers +z à 0, vers +x à 90
	emprise: { x0: number, x1: number, z0: number, z1: number }, -- dans le repère du bâtiment
}

export type Invite = { nom: string, objet: string, action: string } -- objet et action : clés de Strings

export type Poste = {
	id: string,
	lot: string,
	-- Dans le repère du bâtiment : x, hauteur au-dessus de son sol, z.
	point: { x: number, y: number, z: number },
	etiquettes: { string },
	attribut: string?, -- attribut posé à vrai (le Hud reconnaît la boutique des classes par lui)
	invite: Invite?,
}

local Data = {}

Data.lots = {
	forge = {
		modele = "forge_haldren",
		x = -30,
		z = 7008,
		lacet = 0,
		emprise = { x0 = -23.46, x1 = 22.79, z0 = -18.22, z1 = 22.79 },
	},
	auberge = {
		modele = "auberge_lueur",
		x = -316,
		z = 7134,
		lacet = 82,
		emprise = { x0 = -29.43, x1 = 35.19, z0 = -19.12, z1 = 27.7 },
	},
	halle = {
		modele = "halle_marche",
		x = -122,
		z = 7022,
		lacet = -44,
		emprise = { x0 = -29.85, x1 = 29.73, z0 = -17.71, z1 = 17.91 },
	},
} :: { [string]: Lot }

-- Les hauteurs valent le sol de la pièce (0,62 à l'intérieur, 1 sous la halle) plus 2,5 (taille d'un joueur).
Data.postes = {
	{
		id = "enclume",
		lot = "forge",
		point = { x = 5.2, y = 3.1, z = 2.6 }, -- haldren_enclume
		etiquettes = { "Forge" },
		invite = { nom = "ForgeOuvrir", objet = "forge_title", action = "npc_open_forge" },
	},
	{
		id = "etabli",
		lot = "forge",
		point = { x = 6, y = 3.1, z = -6.2 }, -- haldren_etabli
		etiquettes = { "Workstation" },
		invite = {
			nom = "AtelierOuvrir",
			objet = "craft_station_name",
			action = "npc_open_workshop",
		},
	},
	{
		id = "etal",
		lot = "halle",
		point = { x = 9, y = 3.5, z = 6.2 }, -- marchand_1
		-- Sans invite : aucune page ne s'ouvre encore sans marchand (voir ShopPage.open).
		etiquettes = { "PotionShop" },
	},
	{
		id = "livres",
		lot = "auberge",
		point = { x = 7, y = 3.1, z = -1.8 }, -- client_comptoir
		etiquettes = { "ClassShop" },
		attribut = "ClassShop",
		invite = { nom = "ClassesOuvrir", objet = "menu_classes", action = "shop_prompt_action" },
	},
	{
		id = "atre",
		lot = "auberge",
		point = { x = -17, y = 3.1, z = -1 }, -- atre
		etiquettes = { "FeuDeRepos" },
	},
} :: { Poste }

-- Un vrai poste de même étiquette à cette distance (à plat) : on ne pose pas de repère.
Data.rayonDoublon = 30
-- Retrait de l'emprise pour mesurer le sol, comme tools/studio/poser_village.luau.
Data.debord = 2

return Data
