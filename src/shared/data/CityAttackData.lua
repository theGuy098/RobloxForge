--!strict
-- « Une ville attaquée » (PD §19.1) : une fois par semaine, signes 24 h avant, trois vagues, un seul résultat
-- pour tous les serveurs. Aucune logique ici.

local CityAttackData = {}

CityAttackData.WEEK = 604800
CityAttackData.DAY = 86400
-- L'attaque commence entre ces heures (UTC), un jour tiré au sort dans la semaine.
CityAttackData.FIRST_HOUR = 15
CityAttackData.LAST_HOUR = 21
CityAttackData.DURATION = 900
CityAttackData.WAVE_STARTS = { 0, 300, 600 }
-- Le résultat n'est calculé qu'après ce délai (le temps que les rapports arrivent)...
CityAttackData.SETTLE_DELAY = 300
-- ... et plus jamais après celui-ci (les comptes en mémoire s'effacent).
CityAttackData.SETTLE_DEADLINE = 3600
-- 60 % des serveurs qui ont joué doivent tenir.
CityAttackData.HELD_PERCENT = 60
CityAttackData.CLOSED_SECONDS = 3 * 86400
CityAttackData.SERVICES = { "forge", "coffre", "marche" }

-- Signes visibles dans le monde avant toute interface : { identifiant, secondes avant l'attaque }.
CityAttackData.SIGNS = {
	{ id = "oiseaux", before = 86400 },
	{ id = "refugies", before = 21600 },
	{ id = "pain", before = 7200 },
	{ id = "cloches", before = 900 },
}

-- Équilibrage d'une bataille (par serveur). Les points de monstres sont par défenseur présent.
CityAttackData.GATE_HEALTH = 1000
CityAttackData.WAVE_POINTS = { 40, 55, 70 }
-- Dégâts à la porte par seconde, par point de monstre et par défenseur.
CityAttackData.PRESSURE = 0.033
CityAttackData.FIRE_DAMAGE = 0.3
CityAttackData.MAX_FIRES = 3
CityAttackData.COOLDOWN = 5
-- Effets d'un geste (à un défenseur ; divisés par le nombre de défenseurs pour la porte).
CityAttackData.COMBAT_POINTS = 2
CityAttackData.REPAIR = 30
CityAttackData.MEAL_SECONDS = 20
CityAttackData.MEAL_BONUS = 0.5
CityAttackData.ROLES = { "combat", "reparer", "cuisiner", "soigner", "evacuer" }
-- Distance à la ville pour compter.
CityAttackData.REACH_EXTRA = 200

return CityAttackData
