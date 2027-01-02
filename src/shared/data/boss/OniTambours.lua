--!strict
-- Oni aux tambours (volcan). Son idée : le rythme. Chaque battement frappe le cercle suivant, toujours au même
-- tempo : on avance dans la zone qui vient de frapper.

local F = require("./Formes")

local TEMPO = 1.1

return F.boss({
	id = "oni_tambours",
	species = "oni_tambours",
	niveau = 39,
	secondes = 130,
	vitesse = 8,
	repos = { 2.4, 2.0, 1.6 },
	attaques = {
		{
			id = "poing",
			fr = "Poing de l'ogre",
			en = "Ogre fist",
			preavis = 1.2,
			geste = "coup_sol",
			son = "donjon_pierres",
			degats = 0.24,
			parry = true,
			formes = { F.disque("joueur", 0, 0, 11) },
		},
		{
			id = "roulement",
			fr = "Roulement (suis le battement)",
			en = "Drum roll (follow the beat)",
			preavis = 1.5,
			geste = "invocation",
			son = "donjon_cloches",
			degats = 0.19,
			formes = {
				F.disque("boss", 0, 0, 13),
				F.anneau("boss", 13, 23, TEMPO),
				F.anneau("boss", 23, 38, 2 * TEMPO),
			},
		},
		{
			id = "rappel",
			fr = "Rappel (du bord vers lui)",
			en = "Recall (from the edge in)",
			preavis = 1.5,
			geste = "cri",
			son = "donjon_brame",
			degats = 0.19,
			formes = {
				F.anneau("boss", 23, 38),
				F.anneau("boss", 13, 23, TEMPO),
				F.disque("boss", 0, 0, 13, 2 * TEMPO),
			},
		},
		{
			id = "trois_disques",
			fr = "Les trois disques",
			en = "The three discs",
			preavis = 1.4,
			geste = "tir",
			son = "donjon_vague",
			degats = 0.2,
			formes = {
				F.disque("joueur", 0, 0, 9),
				F.disque("joueur", -11, -8, 9, TEMPO),
				F.disque("joueur", 11, -8, 9, 2 * TEMPO),
			},
		},
		{
			id = "final",
			fr = "Grand final",
			en = "Grand finale",
			preavis = 1.8,
			geste = "tournoiement",
			son = "donjon_vague",
			degats = 0.21,
			danger = "rouge",
			formes = {
				F.anneau("boss", 11, 24),
				F.disque("boss", 0, 0, 11, TEMPO),
				F.anneau("boss", 24, 38, TEMPO),
				F.anneau("boss", 11, 24, 2 * TEMPO),
			},
		},
	} :: { any },
	phases = {
		{
			attaques = { "poing", "roulement" },
			fr = "Les tambours de l'oni résonnent.",
			en = "The oni's drums begin to boom.",
		},
		{
			attaques = { "rappel", "poing", "roulement", "trois_disques" },
			fr = "Le rythme change.",
			en = "The beat changes.",
		},
		{
			attaques = { "final", "trois_disques", "rappel", "poing" },
			fr = "Il frappe à tout rompre.",
			en = "It hammers with all its might.",
		},
	},
})
