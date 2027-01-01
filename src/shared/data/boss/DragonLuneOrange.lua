--!strict
-- Dragon lune et soleil (steppe, pleine lune). Son idée : le devant et le derrière. Le croissant frappe devant en
-- arc, la queue balaie derrière ; les deux s'enchaînent, et l'on tourne autour de lui.

local F = require("./Formes")

-- Les deux demi-lunes partent à un stud l'une de l'autre : sous son ventre, seul le dernier coup touche.
local function demiLune(cap: number, z: number, delai: number?)
	local forme = F.cone(cap, 170, 34, delai)
	forme.z = z
	return forme
end

return F.boss({
	id = "dragon_lune_orange",
	species = "dragon_lune_orange",
	niveau = 37,
	secondes = 130,
	vitesse = 10,
	repos = { 2.4, 2.0, 1.6 },
	attaques = {
		{
			id = "cornes",
			fr = "Cornes en croissant",
			en = "Crescent horns",
			preavis = 1.2,
			geste = "coup_de_tete",
			son = "donjon_brame",
			degats = 0.22,
			parry = true,
			formes = { F.cone(0, 110, 22) },
		},
		{
			id = "queue",
			fr = "Queue d'ambre (passe devant)",
			en = "Amber tail (go in front)",
			preavis = 1.3,
			geste = "balayage_queue",
			son = "donjon_vague",
			degats = 0.2,
			push = 12,
			formes = { F.cone(180, 250, 30) },
		},
		{
			id = "croissant",
			fr = "Croissant de lune",
			en = "Crescent moon",
			preavis = 1.5,
			geste = "tir",
			son = "donjon_cloches",
			degats = 0.19,
			formes = {
				F.disque("joueur", 0, 0, 9),
				F.disque("joueur", -14, 7, 8, 0.9),
				F.disque("joueur", 14, 7, 8, 0.9),
				F.disque("joueur", -20, 20, 8, 1.8),
				F.disque("joueur", 20, 20, 8, 1.8),
			},
		},
		{
			id = "souffle",
			fr = "Souffle du soleil",
			en = "Sun breath",
			preavis = 1.6,
			geste = "souffle",
			son = "donjon_souffle_naseaux",
			degats = 0.24,
			formes = { F.cone(-30, 55, 40), F.cone(30, 55, 40, 1.2) },
		},
		{
			id = "pleine_lune",
			fr = "Pleine lune",
			en = "Full moon",
			preavis = 1.8,
			geste = "cri",
			son = "donjon_brame",
			degats = 0.22,
			danger = "rouge",
			formes = {
				demiLune(0, 1),
				demiLune(180, -1, 1.4),
				F.disque("boss", 0, 0, 13, 2.8),
			},
		},
	} :: { any },
	phases = {
		{
			attaques = { "cornes", "queue", "croissant" },
			fr = "Le dragon déploie ses ailes de lune.",
			en = "The dragon spreads its moon wings.",
		},
		{
			attaques = { "souffle", "queue", "cornes", "croissant" },
			fr = "Ses ailes virent au rouge.",
			en = "Its wings turn red.",
		},
		{
			attaques = { "pleine_lune", "souffle", "cornes", "queue" },
			fr = "La lune est pleine. Il donne tout.",
			en = "The moon is full. It holds nothing back.",
		},
	},
})
