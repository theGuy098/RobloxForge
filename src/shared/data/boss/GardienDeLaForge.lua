--!strict
-- Gardien de la forge. Son idée : le métier de forgeron. Chauffer (le soufflet), frapper (le marteau, à parer),
-- tremper : le fer chaud brûle au centre, puis la trempe tout autour.

local F = require("./Formes")

return F.boss({
	id = "gardien_de_la_forge",
	nom = { fr = "Gardien de la forge", en = "Keeper of the Forge" },
	niveau = 191,
	secondes = 135,
	vitesse = 8,
	repos = { 2.6, 2.2, 1.8 },
	attaques = {
		{
			id = "marteau",
			fr = "Marteau (pare-le)",
			en = "Hammer (parry it)",
			preavis = 1.2,
			geste = "coup_sol",
			son = "donjon_pierres",
			degats = 0.21,
			parry = true,
			formes = { F.bande(0, 0, 0, 14, 32) },
		},
		{
			id = "soufflet",
			fr = "Soufflet",
			en = "Bellows",
			preavis = 1.4,
			geste = "souffle",
			son = "donjon_souffle_naseaux",
			degats = 0.17,
			push = 14,
			formes = { F.cone(0, 110, 34) },
		},
		{
			id = "etincelles",
			fr = "Gerbe d'étincelles",
			en = "Spark shower",
			preavis = 1.4,
			geste = "tir",
			son = "donjon_ecume",
			degats = 0.15,
			formes = {
				F.disque("joueur", 0, 0, 9),
				F.disque("joueur", 13, 7, 8, 0.6),
				F.disque("joueur", -13, 7, 8, 0.6),
				F.disque("joueur", 0, -13, 8, 1.2),
				F.disque("joueur", 0, 0, 9, 1.8),
			},
		},
		{
			id = "trempe",
			fr = "La trempe (sors, puis reviens)",
			en = "Quench (out, then back)",
			preavis = 1.6,
			geste = "invocation",
			son = "donjon_vague",
			degats = 0.18,
			formes = { F.disque("boss", 0, 0, 18), F.anneau("boss", 12, 38, 1.5) },
		},
		{
			id = "enclume",
			fr = "Trois coups sur l'enclume",
			en = "Three anvil strikes",
			preavis = 1.4,
			geste = "coup_sol",
			son = "donjon_cloches",
			degats = 0.17,
			danger = "rouge",
			formes = {
				F.disque("joueur", 0, 0, 12),
				F.disque("joueur", 0, 0, 12, 1.4),
				F.disque("joueur", 0, 0, 12, 2.8),
			},
		},
	} :: { any },
	phases = {
		{
			attaques = { "marteau", "soufflet", "etincelles" },
			fr = "Le gardien de la forge se redresse.",
			en = "The keeper of the forge stands up.",
		},
		{
			attaques = { "trempe", "marteau", "soufflet", "etincelles" },
			fr = "Le foyer rougit.",
			en = "The hearth glows red.",
		},
		{
			attaques = { "enclume", "trempe", "marteau", "etincelles" },
			fr = "Le métal est à blanc.",
			en = "The metal is white hot.",
		},
	},
})
