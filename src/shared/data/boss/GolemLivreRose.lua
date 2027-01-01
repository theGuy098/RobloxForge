--!strict
-- Golem au grand livre (Bibliothèque). Son idée : le livre. Des pages en éventail, le marque-page qui pique,
-- puis la couverture qui se referme : au milieu d'abord, sur les côtés ensuite.

local F = require("./Formes")

return F.boss({
	id = "golem_livre_rose",
	species = "golem_livre_rose",
	niveau = 19,
	secondes = 120,
	vitesse = 6,
	repos = { 2.4, 2.0, 1.6 },
	attaques = {
		{
			id = "reliure",
			fr = "Coup de reliure",
			en = "Spine slam",
			preavis = 1.3,
			geste = "coup_sol",
			son = "donjon_pierres",
			degats = 0.23,
			parry = true,
			formes = { F.disque("joueur", 0, 0, 11) },
		},
		{
			id = "marque_page",
			fr = "Marque-page",
			en = "Bookmark lash",
			preavis = 1.2,
			geste = "estocade",
			son = "donjon_grattement",
			degats = 0.2,
			parry = true,
			push = 10,
			formes = { F.bande(0, 0, 0, 10, 42) },
		},
		{
			id = "pages",
			fr = "Pages en éventail",
			en = "Fanned pages",
			preavis = 1.4,
			geste = "tir",
			son = "donjon_ecume",
			degats = 0.18,
			formes = {
				F.bande(0, 0, -40, 8, 40),
				F.bande(0, 0, 0, 8, 40),
				F.bande(0, 0, 40, 8, 40),
				F.bande(0, 0, -20, 8, 40, 1.1),
				F.bande(0, 0, 20, 8, 40, 1.1),
			},
		},
		{
			id = "fermeture",
			fr = "Le livre se referme",
			en = "The book snaps shut",
			preavis = 1.6,
			geste = "invocation",
			son = "donjon_cloches",
			degats = 0.22,
			danger = "rouge",
			-- Les deux pages d'abord (reste au milieu), puis la tranche (sors du milieu).
			formes = {
				F.bande(-15, -6, 0, 18, 44),
				F.bande(15, -6, 0, 18, 44),
				F.bande(0, -6, 0, 12, 44, 1.5),
			},
		},
	} :: { any },
	phases = {
		{
			attaques = { "reliure", "marque_page", "pages" },
			fr = "Le golem ouvre le livre qu'il porte.",
			en = "The golem opens the book on its back.",
		},
		{
			attaques = { "fermeture", "pages", "reliure", "marque_page" },
			fr = "Les pages tournent toutes seules.",
			en = "The pages turn on their own.",
		},
		{
			attaques = { "fermeture", "marque_page", "pages", "reliure" },
			fr = "La reliure craque. Encore un peu.",
			en = "The binding cracks. Almost there.",
		},
	},
})
