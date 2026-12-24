--!strict
-- Calculs de l'eau : découpe d'une rivière en tronçons réguliers, largeur des bandes, matière du fond, affichage
-- selon la distance et la qualité. Logique pure, testée (tests/Eau.spec.lua).

export type Point = { x: number, z: number }
export type Repere = { x: number, z: number, dx: number, dz: number } -- position et sens du courant (unitaire)

local Eau = {}

-- Lit « x,z,altitude,largeur;… » (src/shared/data/carte/Eaux.lua).
function Eau.lire(texte: string): { Point }
	local points = {}
	for x, z in string.gmatch(texte, "(%-?[%d%.]+),(%-?[%d%.]+),[^;]*") do
		table.insert(points, { x = tonumber(x) :: number, z = tonumber(z) :: number })
	end
	return points
end

-- Repères tous les `pas` studs le long du tracé, avec le sens du courant lissé sur les voisins.
function Eau.reperes(points: { Point }, pas: number): { Repere }
	local suite: { Point } = {}
	local reste = 0
	for i = 1, #points - 1 do
		local a, b = points[i], points[i + 1]
		local longueur = math.sqrt((b.x - a.x) ^ 2 + (b.z - a.z) ^ 2)
		local d = reste
		while d < longueur do
			local t = d / longueur
			table.insert(suite, { x = a.x + (b.x - a.x) * t, z = a.z + (b.z - a.z) * t })
			d += pas
		end
		reste = d - longueur
	end
	return Eau.orienter(suite)
end

function Eau.orienter(suite: { Point }): { Repere }
	local sortie: { Repere } = {}
	for i, p in suite do
		local a, b = suite[math.max(1, i - 1)], suite[math.min(#suite, i + 1)]
		local dx, dz = b.x - a.x, b.z - a.z
		local n = math.max(1e-6, math.sqrt(dx * dx + dz * dz))
		table.insert(sortie, { x = p.x, z = p.z, dx = dx / n, dz = dz / n })
	end
	return sortie
end

function Eau.largeur(couche: { part: number, min: number, max: number }, eau: number): number
	-- Jamais plus large que l'eau elle-même.
	return math.min(eau, math.clamp(eau * couche.part, couche.min, couche.max))
end

function Eau.fond(lit: { { profondeur: number, matiere: string } }, profondeur: number): string
	for _, f in lit do
		if profondeur <= f.profondeur then
			return f.matiere
		end
	end
	return lit[#lit].matiere
end

-- Une couche s'affiche si la qualité la permet et si le tronçon est assez près.
function Eau.visible(
	distance: number,
	palierCouche: number,
	palier: number,
	portees: { number }
): boolean
	local rang = math.clamp(palier, 1, #portees)
	return palierCouche <= rang and distance <= portees[rang]
end

return Eau
