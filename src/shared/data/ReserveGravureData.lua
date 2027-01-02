--!strict
-- Gravure et Réserve interdite (drapeau `reserveGravure`). Des formules sûres, écrites à l'avance : aucun texte
-- libre. La Réserve donne des livres rares contre des actes, jamais contre de l'argent ni au hasard.

export type Deed = {
	kind: "quete" | "quetes" | "lieux" | "niveau",
	quest: string?,
	target: number,
}

return {
	-- Quête principale à finir pour graver, puis pour entrer dans la Réserve.
	engraveQuest = "c5_03",
	reserveQuest = "c5_04",
	-- Livres : il faut être près d'un bibliothécaire (même étiquette que l'achat de livres).
	shopTag = "ClassShop",
	shopRange = 20,
	maxBooksEngraved = 100,

	formulas = {
		"nom_garde",
		"nom_rappelle",
		"lieu_maison",
		"lieu_route",
		"promesse_revenir",
		"promesse_proteger",
		"promesse_reparer",
		"souvenir_feu",
	},

	books = {
		{ classId = "mage_d_archives", deed = { kind = "quete", quest = "c5_06", target = 1 } },
		{ classId = "garde_des_archives", deed = { kind = "quetes", target = 15 } },
		-- Au plus 12 lieux entrent dans data.discovered par les PNJ (WorldPlaces), 18 avec le drapeau `voyage`.
		{ classId = "chasseur_d_ombres", deed = { kind = "lieux", target = 10 } },
		{ classId = "maitre_d_armes", deed = { kind = "niveau", target = 100 } },
		{ classId = "sceau_brise", deed = { kind = "quete", quest = "c6_08", target = 1 } },
	} :: { { classId: string, deed: Deed } },
}
