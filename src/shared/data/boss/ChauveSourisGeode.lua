--!strict
-- Bête aux coques d'améthyste (Galerie murée). Son idée : les coques s'ouvrent sur les côtés, pas devant ;
-- la gueule prend le devant. On change de place selon ce qu'elle ouvre.

local F = require("./Formes")

return F.boss({
	id = "chauve_souris_geode",
	species = "chauve_souris_geode",
	niveau = 23,
	secondes = 120,
	vitesse = 9,
	repos = { 2.3, 1.9, 1.5 },
	attaques = {
		{
			id = "morsure",
			fr = "Morsure",
			en = "Bite",
			preavis = 1.2,
			geste = "morsure_tenue",
			son = "donjon_grattement",
			degats = 0.22,
			parry = true,
			formes = { F.cone(0, 70, 24) },
		},
		{
			id = "coques",
			fr = "Les coques s'ouvrent (reste devant)",
			en = "Shells open (stay in front)",
			preavis = 1.4,
			geste = "balayage",
			son = "donjon_carapace",
			degats = 0.2,
			formes = { F.cone(-105, 140, 32), F.cone(105, 140, 32) },
		},
		{
			id = "eclats",
			fr = "Pluie d'améthyste",
			en = "Amethyst rain",
			preavis = 1.3,
			geste = "invocation",
			son = "donjon_pierres",
			degats = 0.17,
			formes = {
				F.disque("joueur", 0, 0, 8),
				F.disque("joueur", 13, 5, 7, 0.6),
				F.disque("joueur", -13, -5, 7, 0.6),
				F.disque("joueur", 0, 0, 8, 1.5),
			},
		},
		{
			id = "cri",
			fr = "Cri de cristal",
			en = "Crystal screech",
			preavis = 1.6,
			geste = "cri",
			son = "donjon_cloches",
			degats = 0.2,
			danger = "rouge",
			formes = { F.anneau("boss", 10, 24), F.anneau("boss", 24, 40, 1.2) },
		},
	} :: { any },
	phases = {
		{
			attaques = { "morsure", "eclats", "coques" },
			fr = "Les géodes grincent en s'ouvrant.",
			en = "The geodes creak open.",
		},
		{
			attaques = { "coques", "morsure", "eclats", "cri" },
			fr = "Les cristaux de son dos se mettent à chanter.",
			en = "The crystals on its back begin to sing.",
		},
		{
			attaques = { "cri", "coques", "morsure", "eclats" },
			fr = "Des éclats tombent de partout. Elle se fatigue.",
			en = "Shards fall everywhere. It is tiring.",
		},
	},
})
