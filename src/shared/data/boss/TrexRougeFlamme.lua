--!strict
-- T-Rex aux sept éclats (braises). Son idée : le sol qui reste chaud. Sa ruée laisse des braises qui éclatent
-- après son passage, et les éclats de son halo retombent en cercle.

local F = require("./Formes")

-- Sept éclats en couronne autour du joueur : le centre reste libre, puis s'embrase.
local function halo(): { any }
	local formes = {}
	for rang = 0, 6 do
		local angle = rang * math.pi * 2 / 7
		table.insert(formes, F.disque("joueur", math.sin(angle) * 14, math.cos(angle) * 14, 7))
	end
	table.insert(formes, F.disque("joueur", 0, 0, 10, 1.4))
	return formes
end

return F.boss({
	id = "trex_rouge_flamme",
	species = "trex_rouge_flamme",
	niveau = 32,
	secondes = 125,
	vitesse = 11,
	repos = { 2.4, 2.0, 1.6 },
	attaques = {
		{
			id = "machoire",
			fr = "Coup de mâchoire",
			en = "Jaw snap",
			preavis = 1.2,
			geste = "morsure_tenue",
			son = "donjon_brame",
			degats = 0.21,
			parry = true,
			formes = { F.cone(0, 80, 24) },
		},
		{
			id = "ruee",
			fr = "Ruée de braise",
			en = "Ember charge",
			preavis = 1.4,
			geste = "ruee",
			son = "donjon_sabot",
			degats = 0.19,
			push = 10,
			formes = {
				F.bande(0, 0, 0, 14, 44),
				F.disque("boss", 0, 12, 10, 1.3),
				F.disque("boss", 0, 32, 10, 1.3),
			},
		},
		{
			id = "halo",
			fr = "Le halo retombe",
			en = "The halo falls",
			preavis = 1.4,
			geste = "invocation",
			son = "donjon_pierres",
			degats = 0.17,
			formes = halo(),
		},
		{
			id = "pietinement",
			fr = "Piétinement",
			en = "Stomp",
			preavis = 1.5,
			geste = "pietinement",
			son = "donjon_pierres",
			degats = 0.2,
			danger = "rouge",
			formes = {
				F.disque("boss", 0, 0, 15),
				F.anneau("boss", 15, 27, 1.2),
				F.anneau("boss", 27, 40, 2.4),
			},
		},
	} :: { any },
	phases = {
		{
			attaques = { "machoire", "ruee", "halo" },
			fr = "Les sept éclats du roi s'allument.",
			en = "The king's seven shards light up.",
		},
		{
			attaques = { "pietinement", "machoire", "ruee", "halo" },
			fr = "La terre fume sous ses pas.",
			en = "The ground smokes beneath its feet.",
		},
		{
			attaques = { "halo", "pietinement", "ruee", "machoire" },
			fr = "Le roi est en rage.",
			en = "The king is enraged.",
		},
	},
})
