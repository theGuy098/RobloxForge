--!strict
-- Dragon aux six pétales (jungle). Son idée : la fleur. Six pétales frappent autour de lui ; on se tient entre
-- deux, puis la fleur tourne d'un demi-pétale.

local F = require("./Formes")

local function fleur(depart: number, delai: number?, formes: { any }?): { any }
	local liste = formes or {}
	for rang = 0, 5 do
		table.insert(liste, F.cone(depart + rang * 60, 28, 36, delai))
	end
	return liste
end

return F.boss({
	id = "dragon_sakura_blanc",
	species = "dragon_sakura_blanc",
	niveau = 36,
	secondes = 125,
	vitesse = 9,
	repos = { 2.4, 2.0, 1.6 },
	attaques = {
		{
			id = "cou",
			fr = "Long cou",
			en = "Long neck",
			preavis = 1.2,
			geste = "morsure_tenue",
			son = "donjon_grattement",
			degats = 0.22,
			parry = true,
			formes = { F.bande(0, 0, 0, 10, 36) },
		},
		{
			id = "six_petales",
			fr = "Six pétales (mets-toi entre)",
			en = "Six petals (stand between)",
			preavis = 1.5,
			geste = "invocation",
			son = "donjon_ecume",
			degats = 0.2,
			formes = fleur(0),
		},
		{
			id = "chute",
			fr = "Pétales qui tombent",
			en = "Falling petals",
			preavis = 1.3,
			geste = "tir",
			son = "donjon_ecume",
			degats = 0.17,
			formes = {
				F.disque("joueur", 0, 0, 8),
				F.disque("joueur", 12, -8, 7, 0.7),
				F.disque("joueur", -12, 8, 7, 1.4),
				F.disque("joueur", 0, 0, 8, 2.1),
			},
		},
		{
			id = "floraison",
			fr = "La fleur tourne",
			en = "The flower turns",
			preavis = 1.6,
			geste = "tournoiement",
			son = "donjon_vague",
			degats = 0.18,
			danger = "rouge",
			formes = fleur(30, 1.3, fleur(0)),
		},
		{
			id = "souffle",
			fr = "Souffle parfumé",
			en = "Scented breath",
			preavis = 1.5,
			geste = "souffle",
			son = "donjon_souffle_naseaux",
			degats = 0.22,
			push = 10,
			formes = { F.cone(0, 100, 34) },
		},
	} :: { any },
	phases = {
		{
			attaques = { "cou", "six_petales", "chute" },
			fr = "Le dragon ouvre ses pétales.",
			en = "The dragon unfurls its petals.",
		},
		{
			attaques = { "souffle", "six_petales", "cou", "chute" },
			fr = "L'air se charge de pollen.",
			en = "The air fills with pollen.",
		},
		{
			attaques = { "floraison", "souffle", "cou", "chute" },
			fr = "Toute la fleur s'ouvre d'un coup.",
			en = "The whole flower bursts open.",
		},
	},
})
