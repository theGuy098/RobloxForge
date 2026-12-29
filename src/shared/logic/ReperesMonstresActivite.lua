--!strict
-- Qui est près de quoi : nombre de joueurs proches d'au moins un monstre de chaque espèce. MonsterModelService s'en
-- sert pour charger les seuls modèles 3D utiles. Logique pure, sans API Roblox.

export type Point = { x: number, z: number }
export type Monstre = { x: number, z: number, espece: string }

local Activite = {}

-- { [espèce] = joueurs à `distance` studs ou moins }. Un joueur compte une seule fois par espèce.
function Activite.especes(
	joueurs: { Point },
	monstres: { Monstre },
	distance: number
): { [string]: number }
	local totaux: { [string]: number } = {}
	local carre = distance * distance
	for _, joueur in joueurs do
		local vues: { [string]: boolean } = {}
		for _, monstre in monstres do
			if
				not vues[monstre.espece]
				and (monstre.x - joueur.x) ^ 2 + (monstre.z - joueur.z) ^ 2 <= carre
			then
				vues[monstre.espece] = true
				totaux[monstre.espece] = (totaux[monstre.espece] or 0) + 1
			end
		end
	end
	return totaux
end

return Activite
