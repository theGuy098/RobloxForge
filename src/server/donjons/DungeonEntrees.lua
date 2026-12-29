--!strict
-- Entrées des donjons, en studs du continent (docs/refonte/REFONTE_CARTE.md). `lieu` : place définitive ; `attente` :
-- place provisoire, prise tant que le terrain du lieu définitif n'existe pas dans la place.
return {
	cave_qui_respire = {
		-- Sous le grand moulin de Brèchemoulin (centre de la ville : -2950, 5050).
		lieu = { x = -2864, z = 4992 },
		-- Au bout du Chemin des Vergers, à l'ouest du village : sol plat (73 à 75 studs), 126 studs de la maison la
		-- plus proche.
		attente = { x = -600, z = 7055 },
	},
	souterrains_de_la_sylve = {
		-- À l'orée, au nord de Hautépine (centre : -1000, -10750).
		lieu = { x = -1000, z = -10830 },
		-- À côté de l'entrée provisoire de la Cave (sol à vérifier dans Studio).
		attente = { x = -600, z = 7095 },
	},
	galeries_du_phare = {
		-- Au pied du Phare des Brisants, dans le repère « galeries_du_phare » du chapitre 2.
		lieu = { x = -27000, z = 3530 },
		attente = { x = -600, z = 7135 },
	},
} :: { [string]: { lieu: { x: number, z: number }, attente: { x: number, z: number } } }
