--!strict
-- Mage aux cadrans (Bibliothèque). Son idée : l'heure. Des aiguilles frappent tour à tour en tournant (on passe
-- derrière celle qui vient de frapper), et le tic-tac alterne dedans et dehors.

local F = require("./Formes")

-- Quatre aiguilles à la suite, une par quart d'heure. Elles partent à 12 studs : sous le cadran, on est à l'abri.
local function aiguilles(depart: number, sens: number, ecart: number): { any }
	local formes = {}
	for rang = 0, 3 do
		local cap = depart + sens * rang * 45
		local x, z = math.sin(math.rad(cap)) * 12, math.cos(math.rad(cap)) * 12
		table.insert(formes, F.bande(x, z, cap, 9, 30, rang * ecart))
	end
	return formes
end

return F.boss({
	id = "mage_horloge",
	species = "mage_horloge",
	niveau = 34,
	secondes = 125,
	vitesse = 8,
	repos = { 2.3, 2.0, 1.7, 1.4 },
	attaques = {
		{
			id = "lames",
			fr = "Lames du cadran",
			en = "Dial blades",
			preavis = 1.2,
			geste = "balayage",
			son = "donjon_pinces",
			degats = 0.21,
			parry = true,
			formes = { F.cone(0, 100, 24) },
		},
		{
			id = "aiguilles",
			fr = "Les aiguilles tournent",
			en = "The hands turn",
			preavis = 1.4,
			geste = "rayon",
			son = "donjon_cloches",
			degats = 0.19,
			formes = aiguilles(-60, 1, 0.8),
		},
		{
			id = "a_rebours",
			fr = "À rebours",
			en = "Counterclockwise",
			preavis = 1.4,
			geste = "tournoiement",
			son = "donjon_cloches",
			degats = 0.19,
			formes = aiguilles(60, -1, 0.7),
		},
		{
			id = "tic_tac",
			fr = "Tic-tac (dehors, puis dedans)",
			en = "Tick-tock (out, then in)",
			preavis = 1.5,
			geste = "invocation",
			son = "donjon_carapace",
			degats = 0.2,
			formes = { F.disque("boss", 0, 0, 14), F.anneau("boss", 14, 34, 1.3) },
		},
		{
			id = "douze_coups",
			fr = "Les douze coups",
			en = "Twelve strokes",
			preavis = 1.8,
			geste = "cri",
			son = "donjon_cloches",
			degats = 0.22,
			danger = "rouge",
			formes = {
				F.anneau("boss", 10, 34),
				F.disque("boss", 0, 0, 9.5, 1.3),
				F.anneau("boss", 10, 34, 2.6),
			},
		},
	} :: { any },
	phases = {
		{
			attaques = { "lames", "aiguilles" },
			fr = "Les cadrans du mage se mettent en marche.",
			en = "The mage's dials start ticking.",
		},
		{
			attaques = { "tic_tac", "aiguilles", "lames" },
			fr = "Le tic-tac accélère.",
			en = "The ticking speeds up.",
		},
		{
			attaques = { "a_rebours", "tic_tac", "lames", "aiguilles" },
			fr = "Les aiguilles repartent à l'envers.",
			en = "The hands run backwards.",
		},
		{
			attaques = { "douze_coups", "a_rebours", "lames", "tic_tac" },
			fr = "L'heure sonne. C'est la fin.",
			en = "The hour strikes. This is the end.",
		},
	},
})
