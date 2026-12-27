--!strict
-- Réglages du terrain écrit autour des joueurs (server/services/TerrainContinent). Unités : studs, secondes.
-- Choix : les zones utiles sont sculptées et enregistrées dans la place ; le reste vient de la carte dessinée,
-- morceau par morceau. Raisons et mesures : .claude/agents_journal/terrain_monde.md.

export type Zone = { id: string, x0: number, x1: number, z0: number, z1: number }

-- Vide à creuser (grotte, cave, crypte). `sphere` : centre et rayon ; `capsule` : galerie d'un point à un autre ;
-- `boite` : centre et côtés, sans rotation.
export type Vide =
	{ type: "sphere", x: number, y: number, z: number, r: number }
	| {
		type: "capsule",
		x: number,
		y: number,
		z: number,
		x2: number,
		y2: number,
		z2: number,
		r: number,
	}
	| { type: "boite", x: number, y: number, z: number, dx: number, dy: number, dz: number }

export type Reglages = {
	voxel: number,
	morceau: number,
	epaisseur: number,
	bord: number,
	rayonMax: number,
	rayonMin: number,
	avance: number,
	surete: number,
	garde: number,
	oubli: number,
	plafond: number,
	budget: number,
	budgetTendu: number,
	budgetPasseur: number,
	imageTendue: number,
	replanifier: number,
	vitesseMonture: number,
	passeurRayon: number,
	passeurDelai: number,
	repli: { x: number, y: number, z: number },
	fond: number,
	sommet: number,
	retraitsParPlan: number,
	sculptees: { Zone },
	couloirs: string,
	vides: { Vide },
}

local Couloirs = require("./carte/Couloirs") :: any

local Data: Reglages = {
	voxel = 4,
	morceau = 128, -- côté d'un morceau : 32 cases, une écriture reste sous le budget d'une image
	epaisseur = 18, -- cases sous la surface : sous 16, Roblox peut masquer un sol vu de loin
	bord = 34000, -- au-delà, aucun morceau : la mer de la carte s'arrête à 33 000
	rayonMax = 768, -- demi-portée de vue écrite quand le serveur est à l'aise
	rayonMin = 384, -- portée gardée même avec trente cavaliers dispersés
	avance = 0.35, -- part de portée ajoutée devant un joueur au galop, retirée derrière lui
	surete = 192, -- distance où un sol absent est un retard : plus de 5 s de galop
	garde = 1536, -- au-delà de tous les joueurs, un morceau peut partir
	oubli = 240, -- durée avant de retirer un morceau que plus personne n'approche
	plafond = 4096, -- morceaux gardés au plus (67 km²)
	budget = 0.004, -- temps par image, sur 16,7 ms
	budgetTendu = 0.002, -- quand le serveur peine déjà
	budgetPasseur = 0.008, -- pendant un écran de voyage
	imageTendue = 1 / 45, -- durée d'image à partir de laquelle le serveur peine
	replanifier = 0.5,
	vitesseMonture = 35,
	passeurRayon = 320, -- sol prêt autour de l'arrivée avant d'ouvrir les yeux du voyageur
	passeurDelai = 10,
	repli = { x = -250, y = 80, z = 7150 }, -- place du Val d'Aube : retour d'un joueur sans aucun point sûr connu
	fond = -512, -- tranche effacée quand un morceau part : du fond marin au plus haut sommet
	sommet = 3072,
	retraitsParPlan = 6, -- morceaux effacés au plus par passage : effacer coûte autant qu'écrire
	-- Déjà dans la place : jamais écrit, jamais effacé. Bords alignés sur 4 studs.
	sculptees = {
		{ id = "val_d_aube", x0 = -4900, x1 = 1748, z0 = 1652, z1 = 9152 },
	},
	couloirs = Couloirs,
	vides = {},
}

return Data
