--!strict
-- Djinn au soleil noir (désert, tempête). Son idée : l'éclipse. Le disque noir brûle près de lui, sa couronne
-- brûle au loin ; et son étoile à quatre branches partage le sol.

local F = require("./Formes")

local function etoile(depart: number, delai: number?): { any }
	local formes = {}
	for rang = 0, 3 do
		table.insert(formes, F.bande(0, 0, depart + rang * 90, 9, 40, delai))
	end
	return formes
end

local croisee = etoile(0)
for _, forme in etoile(45, 1.3) do
	table.insert(croisee, forme)
end

return F.boss({
	id = "djinn_soleil_noir",
	species = "djinn_soleil_noir",
	niveau = 35,
	secondes = 125,
	vitesse = 9,
	repos = { 2.4, 2.0, 1.6 },
	attaques = {
		{
			id = "cornes",
			fr = "Coup de cornes",
			en = "Horn strike",
			preavis = 1.2,
			geste = "coup_de_tete",
			son = "donjon_brame",
			degats = 0.22,
			parry = true,
			formes = { F.bande(0, 0, 0, 14, 30) },
		},
		{
			id = "disque_noir",
			fr = "Disque noir (éloigne-toi)",
			en = "Black disc (back away)",
			preavis = 1.6,
			geste = "invocation",
			son = "donjon_inspiration",
			degats = 0.23,
			formes = { F.disque("boss", 0, 0, 20) },
		},
		{
			id = "couronne",
			fr = "Couronne (approche-toi)",
			en = "Corona (get close)",
			preavis = 1.6,
			geste = "cri",
			son = "donjon_cloches",
			degats = 0.21,
			formes = { F.anneau("boss", 11, 38) },
		},
		{
			id = "etoile",
			fr = "Étoile à quatre branches",
			en = "Four-point star",
			preavis = 1.4,
			geste = "rayon",
			son = "donjon_pierres",
			degats = 0.19,
			formes = croisee,
		},
		{
			id = "eclipse",
			fr = "Éclipse",
			en = "Eclipse",
			preavis = 1.8,
			geste = "tournoiement",
			son = "donjon_vague",
			degats = 0.22,
			push = 10,
			danger = "rouge",
			formes = {
				F.disque("boss", 0, 0, 16),
				F.anneau("boss", 16, 38, 1.4),
				F.disque("boss", 0, 0, 16, 2.8),
			},
		},
	} :: { any },
	phases = {
		{
			attaques = { "cornes", "disque_noir", "couronne" },
			fr = "Le soleil noir du djinn s'ouvre.",
			en = "The djinn's black sun opens.",
		},
		{
			attaques = { "etoile", "couronne", "cornes", "disque_noir" },
			fr = "Quatre branches d'or traversent le sable.",
			en = "Four golden rays cross the sand.",
		},
		{
			attaques = { "eclipse", "etoile", "cornes" },
			fr = "Le jour s'éteint autour de lui.",
			en = "Daylight dies around it.",
		},
	},
})
