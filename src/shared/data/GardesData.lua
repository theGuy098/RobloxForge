--!strict
-- Gardes des villes, cellules et tableaux des primes (PD §14.3). Données seulement. Distances en studs, temps en
-- secondes. Les postes et les cellules reprennent les points de ServicesVilleData (une seule source) ; le reste est
-- inventé et à revoir dans Studio.

local ServicesVilleData = require("./ServicesVilleData")

export type Point = { number } -- { x, y, z }

local postes: { [string]: Point } = {}
for ville, lieu in ServicesVilleData.villes do
	postes[ville] = lieu.poste
end

return {
	-- Un poste par ville ; les gardes rondent autour et ne sortent jamais du disque de la ville.
	postes = postes,
	cellules = ServicesVilleData.cellules,
	-- La geôle provisoire (la cathédrale n'est pas posée) : intérieur d'une cellule et hauteur des murs.
	cellule = { cote = 14, hauteur = 10 },
	-- Tableaux des primes : à la Tour, et un relais sur la place du Val d'Aube (la Tour est très loin du départ).
	tableaux = {
		ServicesVilleData.tour.tableau,
		{ -190, 66.4, 7056 },
	} :: { Point },
	-- Où sort un évadé : sur la route de Vigile-sur-Neige, HORS de la ville (dedans, il serait repris aussitôt).
	sortieEvasion = { x = 5850, z = -20150 },

	regles = {
		parPoste = 2,
		-- Distance de repérage.
		vue = 45,
		-- Temps laissé après « Halte ! » : se rendre, payer ou s'en aller.
		sommation = 8,
		-- Poursuite courte : durée, et éloignement maximal du poste.
		poursuite = 12,
		laisse = 110,
		-- Plus vite que la marche (16), bien moins vite que la course (26).
		vitesse = 18,
		portee = 6,
		-- Après un abandon, le même joueur est laissé tranquille.
		repit = 20,
		-- Après une arrivée ou une réapparition, personne n'est interpellé.
		grace = 10,
		rondeRayon = 16,
		rondeVitesse = 5,
		-- Les gardes n'existent que si un joueur est à cette distance du poste.
		eveil = 350,
		-- Un suspect de près est suivi du regard.
		regard = 20,
		cadence = 0.25,
	},
}
