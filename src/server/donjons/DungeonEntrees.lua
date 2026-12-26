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
} :: { [string]: { lieu: { x: number, z: number }, attente: { x: number, z: number } } }
