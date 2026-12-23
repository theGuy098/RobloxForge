--!strict
-- Cadence de mise à jour des monstres animés : combien de fois leur pose est recalculée selon la distance et la
-- qualité, et quand mesurer le contact au sol. Sans API Roblox : testable avec Lune. Valeurs : data/monstres/performance.

local Performance = require("../../data/monstres/performance")

local Cadence = {}

export type ModeColle = "aucune" | "legere" | "complete"

-- Animations dont le contact au sol est mesuré sur toutes les pièces à chaque mise à jour : le corps y change de
-- forme vite (effondrement, recul, étourdissement) et une queue ou une tête peut devenir le point le plus bas.
local COMPLETES: { string } = { "mort", "reaction", "etourdi" }
-- Marge de sécurité du champ de vision (radians) : le bord de l'écran n'est pas un seuil net.
local MARGE_CHAMP = 0.12
-- Plus près que cette distance rapportée au rayon du monstre, on ne le suppose jamais hors du champ.
local PROXIMITE_RAYONS = 2

-- Secondes entre deux mises à jour de la pose à cette distance (0 : à chaque image). `qualite` : id du préréglage.
function Cadence.intervalle(distance: number, qualite: string?): number
	local facteur = 1
	if qualite ~= nil then
		local f = (Performance.facteurQualite :: { [string]: number })[qualite]
		if f ~= nil then
			facteur = f
		end
	end
	for _, palier in Performance.paliersDistance do
		if distance <= palier.jusqua then
			if palier.intervalle == 0 and facteur > 1 then
				return (1 / 60) * facteur -- le palier « chaque image » suit la qualité
			end
			return palier.intervalle * facteur
		end
	end
	return Performance.intervalleRepos * facteur
end

-- Vrai si le monstre est hors du champ de la caméra : angle (par son cosinus) entre l'axe de visée et lui, moins
-- l'angle sous lequel on voit son rayon, au-delà du demi-champ (diagonale de l'écran) et de la marge.
function Cadence.horsChamp(
	distance: number,
	cosAngle: number,
	demiChamp: number,
	rayon: number
): boolean
	if distance <= rayon * PROXIMITE_RAYONS then
		return false
	end
	local angle = math.acos(math.clamp(cosAngle, -1, 1))
	local vu = math.asin(math.clamp(rayon / distance, 0, 1))
	return angle - vu > demiChamp + MARGE_CHAMP
end

-- Demi-angle (radians) de la diagonale du champ : `fov` vertical en degrés, `aspect` largeur/hauteur de l'écran.
function Cadence.demiChamp(fov: number, aspect: number): number
	local v = math.tan(math.rad(fov) / 2)
	local h = v * aspect
	return math.atan(math.sqrt(v * v + h * h))
end

-- Quelle mesure du contact au sol faire à cette mise à jour. `cle` : animation en cours ; `depuisChangement` :
-- mises à jour faites depuis que `cle` a changé ; `compteur` : numéro de la mise à jour de ce monstre.
function Cadence.modeColle(cle: string, depuisChangement: number, compteur: number): ModeColle
	for _, nom in COMPLETES do
		if string.sub(cle, 1, #nom) == nom then
			return "complete"
		end
	end
	if depuisChangement < Performance.colleImagesCompletes then
		return "complete"
	end
	if compteur % Performance.colleRafraichit == 0 then
		return "complete"
	end
	if compteur % Performance.colleCycle == 0 then
		return "legere"
	end
	return "aucune"
end

return Cadence
