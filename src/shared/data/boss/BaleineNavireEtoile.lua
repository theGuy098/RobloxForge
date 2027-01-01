--!strict
-- Baleine au mât étoilé (sort de la Fêlure). Son idée : la constellation. Des étoiles se posent une à une, puis
-- des traits les relient : il faut se souvenir de la figure.

local F = require("./Formes")

local function etoiles(points: { { number } }, ecart: number): { any }
	local formes = {}
	for rang, point in points do
		table.insert(formes, F.disque("joueur", point[1], point[2], 9, (rang - 1) * ecart))
	end
	return formes
end

return F.boss({
	id = "baleine_navire_etoile",
	species = "baleine_navire_etoile",
	niveau = 44,
	secondes = 130,
	vitesse = 8,
	repos = { 2.4, 2.1, 1.8, 1.5 },
	attaques = {
		{
			id = "queue",
			fr = "Coup de nageoire",
			en = "Fin slap",
			preavis = 1.3,
			geste = "balayage",
			son = "donjon_vague",
			degats = 0.19,
			parry = true,
			formes = { F.cone(0, 120, 24) },
		},
		{
			id = "constellation",
			fr = "Constellation",
			en = "Constellation",
			preavis = 1.4,
			geste = "invocation",
			son = "donjon_cloches",
			degats = 0.15,
			formes = etoiles({ { 0, 0 }, { 13, 6 }, { 5, -13 }, { -12, -4 }, { 0, 0 } }, 0.7),
		},
		{
			id = "traits",
			fr = "Les étoiles se relient",
			en = "The stars connect",
			preavis = 1.5,
			geste = "rayon",
			son = "donjon_cloches",
			degats = 0.17,
			formes = {
				F.bande(-18, -12, 55, 8, 44, 0, "joueur"),
				F.bande(18, -12, -55, 8, 44, 1.3, "joueur"),
				F.bande(-22, 0, 90, 8, 44, 2.6, "joueur"),
			},
		},
		{
			id = "voile",
			fr = "Vent de la voile",
			en = "Sail wind",
			preavis = 1.5,
			geste = "souffle",
			son = "donjon_souffle_naseaux",
			degats = 0.17,
			push = 16,
			formes = { F.cone(-35, 60, 42), F.cone(35, 60, 42), F.cone(0, 20, 42, 1.3) },
		},
		{
			id = "plongeon",
			fr = "Plongeon des étoiles",
			en = "Starfall dive",
			preavis = 1.9,
			geste = "plongeon",
			son = "donjon_brame",
			degats = 0.2,
			danger = "rouge",
			formes = {
				F.disque("joueur", 0, 0, 16),
				F.anneau("joueur", 16, 28, 1.3),
			},
		},
	} :: { any },
	phases = {
		{
			attaques = { "queue", "constellation" },
			fr = "Une voile violette sort de la nuit.",
			en = "A violet sail comes out of the night.",
		},
		{
			attaques = { "voile", "queue", "constellation" },
			fr = "Sa voile se gonfle.",
			en = "Its sail swells.",
		},
		{
			attaques = { "traits", "voile", "queue", "constellation" },
			fr = "Des traits de lumière relient les étoiles.",
			en = "Lines of light join the stars.",
		},
		{
			attaques = { "plongeon", "traits", "queue", "constellation" },
			fr = "La nef plonge. Tiens bon.",
			en = "The star ship dives. Hold on.",
		},
	},
})
