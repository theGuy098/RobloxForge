--!strict
-- Maîtrise d'arme par famille (drapeau `maitriseArmes`). La courbe d'expérience et les niveaux 1 à 100 sont ceux de
-- logic/Mastery. Les gains sont surtout visibles ; la puissance reste minuscule. TOUS LES CHIFFRES SONT INVENTÉS.

local Data = {}

-- Familles d'armes (catégories de WeaponCatalog). Leurs noms : Strings « ui_destin_nom_maitrise_<id> ».
Data.order = {
	"epees",
	"dagues",
	"lances",
	"haches",
	"masses",
	"fleaux",
	"arcs",
	"arbaletes",
	"batons_feu",
	"batons_givre",
	"batons_lumiere",
	"batons_damnes",
}

-- Expérience d'un monstre assez fort (aucune si son niveau est trop bas : Mastery.TRIVIAL_GAP).
Data.xpPerKill = 20

-- Titres : le plus haut atteint est affiché.
Data.titles = {
	{ id = "novice", level = 1 },
	{ id = "initie", level = 10 },
	{ id = "adepte", level = 25 },
	{ id = "expert", level = 50 },
	{ id = "maitre", level = 100 },
}

-- Traînées au choix, par famille. « origine » : celle de l'arme, comme sans maîtrise.
export type Trail = { id: string, level: number, colors: { { number } }? }
Data.trails = {
	{ id = "origine", level = 1 },
	{
		id = "argent",
		level = 10,
		colors = { { 255, 255, 255 }, { 200, 210, 225 }, { 110, 125, 150 } },
	},
	{
		id = "braise",
		level = 25,
		colors = { { 255, 235, 170 }, { 245, 120, 40 }, { 150, 35, 20 } },
	},
	{ id = "givre", level = 50, colors = { { 225, 250, 255 }, { 90, 185, 240 }, { 40, 70, 160 } } },
	{ id = "or", level = 100, colors = { { 255, 250, 215 }, { 240, 190, 60 }, { 150, 100, 20 } } },
} :: { Trail }

-- Geste « salut de l'arme » (EmoteData), à partir de ce niveau dans une famille.
Data.saluteLevel = 25
Data.saluteEmote = "salut_maitre"

-- Puissance : +0,5 % de dégâts avec la famille par palier, soit +2 % au plus.
Data.damageStep = 25
Data.damagePerStep = 0.005

-- Attributs lus ailleurs : sur le personnage (traînée) et sur le joueur (dégâts, un par famille).
Data.trailAttribute = "TraineeMaitrise"
Data.damageAttribute = "MaitriseDegats_"

return Data
