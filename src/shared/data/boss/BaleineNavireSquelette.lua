--!strict
-- Baleine qui porte une épave (côte, marée basse). Son idée : le navire. Des bordées de canons en travers, avec
-- des vides entre les boulets, et la marée qui avance en rouleaux.

local F = require("./Formes")

-- Bande en travers, à `z` studs devant la baleine.
local function travers(z: number, delai: number?)
	return F.bande(-32, z, 90, 10, 64, delai)
end

return F.boss({
	id = "baleine_navire_squelette",
	species = "baleine_navire_squelette",
	niveau = 42,
	secondes = 130,
	vitesse = 7,
	repos = { 2.5, 2.1, 1.7 },
	attaques = {
		{
			id = "gueule",
			fr = "Grande gueule",
			en = "Great maw",
			preavis = 1.3,
			geste = "morsure_tenue",
			son = "donjon_inspiration",
			degats = 0.23,
			parry = true,
			formes = { F.cone(0, 90, 24) },
		},
		{
			id = "ancre",
			fr = "Ancre jetée",
			en = "Anchor drop",
			preavis = 1.3,
			geste = "coup_sol",
			son = "donjon_pierres",
			degats = 0.22,
			formes = { F.disque("joueur", 0, 0, 11), F.disque("joueur", 0, 0, 11, 1.4) },
		},
		{
			id = "bordee",
			fr = "Bordée (entre deux boulets)",
			en = "Broadside (between the shots)",
			preavis = 1.4,
			geste = "tir",
			son = "donjon_vague",
			degats = 0.2,
			formes = { travers(8), travers(28), travers(18, 1.4), travers(38, 1.4) },
		},
		{
			id = "maree",
			fr = "La marée remonte",
			en = "The tide returns",
			preavis = 1.6,
			geste = "cri",
			son = "donjon_ecume",
			degats = 0.19,
			push = 14,
			danger = "rouge",
			formes = { travers(6), travers(16, 0.9), travers(26, 1.8), travers(36, 2.7) },
		},
		{
			id = "cotes",
			fr = "Les côtes s'illuminent",
			en = "The ribs light up",
			preavis = 1.6,
			geste = "tournoiement",
			son = "donjon_cloches",
			degats = 0.21,
			formes = { F.anneau("boss", 12, 36) },
		},
	} :: { any },
	phases = {
		{
			attaques = { "gueule", "ancre", "bordee" },
			fr = "L'épave grince. La baleine se soulève.",
			en = "The wreck creaks. The whale rises.",
		},
		{
			attaques = { "bordee", "cotes", "gueule", "ancre" },
			fr = "Une lueur court entre ses côtes.",
			en = "A glow runs between its ribs.",
		},
		{
			attaques = { "maree", "bordee", "gueule", "cotes" },
			fr = "La mer revient d'un coup.",
			en = "The sea rushes back.",
		},
	},
})
