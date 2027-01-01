--!strict
-- Golem moitié noire, moitié blanche (Galerie murée). Son idée : deux moitiés. Chaque poing prend un côté ;
-- on passe de l'autre côté. Puis les deux l'un après l'autre : traverser deux fois.

local F = require("./Formes")

-- Les deux côtés se touchent au milieu : celui qui est devant doit choisir son camp.
local function gauche(delai: number?)
	return F.bande(-9, -4, 0, 17, 36, delai)
end
local function droite(delai: number?)
	return F.bande(9, -4, 0, 17, 36, delai)
end

return F.boss({
	id = "golem_duo_noir_blanc",
	species = "golem_duo_noir_blanc",
	niveau = 25,
	secondes = 130,
	vitesse = 7,
	repos = { 2.4, 2.0, 1.6 },
	attaques = {
		{
			id = "poing_noir",
			fr = "Poing de braise (à gauche)",
			en = "Ember fist (left)",
			preavis = 1.3,
			geste = "balayage",
			son = "donjon_pierres",
			degats = 0.2,
			formes = { gauche() },
		},
		{
			id = "poing_blanc",
			fr = "Poing de givre (à droite)",
			en = "Frost fist (right)",
			preavis = 1.3,
			geste = "balayage",
			son = "donjon_pierres",
			degats = 0.2,
			formes = { droite() },
		},
		{
			id = "poings_joints",
			fr = "Les deux poings",
			en = "Both fists",
			preavis = 1.2,
			geste = "coup_sol",
			son = "donjon_pinces",
			degats = 0.23,
			parry = true,
			formes = { F.disque("joueur", 0, 0, 11) },
		},
		{
			id = "anneau_d_or",
			fr = "Anneau d'or (colle-toi à lui)",
			en = "Golden ring (get close)",
			preavis = 1.6,
			geste = "rayon",
			son = "donjon_cloches",
			degats = 0.22,
			formes = { F.anneau("boss", 11, 36) },
		},
		{
			id = "deux_moities",
			fr = "Les deux moitiés",
			en = "Two halves",
			preavis = 1.4,
			geste = "tournoiement",
			son = "donjon_vague",
			degats = 0.2,
			danger = "rouge",
			formes = { gauche(), droite(1.4), gauche(2.8) },
		},
	} :: { any },
	phases = {
		{
			attaques = { "poing_noir", "poing_blanc", "poings_joints" },
			fr = "Le golem lève un poing noir et un poing blanc.",
			en = "The golem raises one black fist and one white fist.",
		},
		{
			attaques = { "anneau_d_or", "poing_blanc", "poing_noir", "poings_joints" },
			fr = "L'anneau sur son torse s'allume.",
			en = "The ring on its chest lights up.",
		},
		{
			attaques = { "deux_moities", "anneau_d_or", "poings_joints" },
			fr = "Ses deux moitiés ne s'attendent plus.",
			en = "Its two halves no longer wait for each other.",
		},
	},
})
