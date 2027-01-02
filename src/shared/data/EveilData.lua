--!strict
-- Éveil au niveau 100 (drapeau `eveil`) : une épreuve par groupe d'armes, puis une voie au choix, définitive.
-- TOUS LES CHIFFRES SONT INVENTÉS. Aucun nom de donjon ni de boss ici (le serveur lit les siens).

export type Trial = { id: string, families: { string }, kills: number, clears: number }

local Data = {}

Data.level = 100 -- niveau du joueur pour que l'épreuve compte
Data.monsterLevel = 95 -- niveau minimal d'un monstre compté
Data.dungeonLevel = 100 -- un donjon compte si son niveau maximal atteint cette valeur

-- Chaque famille de MaitriseArmesData appartient à une épreuve et une seule.
Data.trials = {
	{ id = "lame", families = { "epees", "dagues", "lances" }, kills = 150, clears = 3 },
	{ id = "choc", families = { "haches", "masses", "fleaux" }, kills = 120, clears = 4 },
	{ id = "trait", families = { "arcs", "arbaletes" }, kills = 200, clears = 2 },
	{
		id = "arcane",
		families = { "batons_feu", "batons_givre", "batons_damnes" },
		kills = 150,
		clears = 3,
	},
	-- Le soin abat peu : surtout des donjons, en groupe ou non.
	{ id = "secours", families = { "batons_lumiere" }, kills = 60, clears = 5 },
} :: { Trial }

-- Les deux voies. `degats` : part de dégâts en plus sur les monstres ; `garde` : part retirée aux coups des monstres.
-- Seulement avec une arme du groupe tenue, jamais contre un joueur.
Data.voies = {
	{ id = "ardent", degats = 0.03, garde = 0, color = { 240, 110, 40 } },
	{ id = "gardien", degats = 0, garde = 0.03, color = { 90, 170, 235 } },
}

Data.damageAttribute = "EveilDegats_" -- attribut du joueur, suivi de la famille
Data.guardAttribute = "EveilGarde_"
Data.auraAttribute = "EveilVoie" -- attribut du personnage : « épreuve:voie »
Data.gesture = "salut_maitre" -- geste existant, joué par le serveur au moment du choix

return Data
