--!strict
-- Pivots mal placés : une articulation dont le pivot est loin du maillage qu'elle fait tourner fait voyager ce maillage
-- (la pièce « se détache » de ses voisines dès que l'angle dépasse quelques degrés). Les modèles des fiches ont parfois
-- ce défaut (audit : mains, coudes, bouts d'aile). En attendant la correction du modèle, ModelAnimator réduit l'angle
-- de ces articulations : le déplacement du maillage reste de l'ordre de ECART_MAX par radian.
-- Sans API Roblox : testable avec Lune.

local Pivots = {}

-- Distance pivot-maillage tolérée, en part de la hauteur du monstre.
Pivots.ECART_MAX = 0.07
-- Jamais moins du quart de l'angle : une articulation ne doit pas être figée.
Pivots.FACTEUR_MIN = 0.25

-- Distance d'un point à une boîte centrée à l'origine (coordonnées locales de la boîte, demi-tailles h).
function Pivots.distanceBoite(
	lx: number,
	ly: number,
	lz: number,
	hx: number,
	hy: number,
	hz: number
): number
	local dx = math.max(math.abs(lx) - hx, 0)
	local dy = math.max(math.abs(ly) - hy, 0)
	local dz = math.max(math.abs(lz) - hz, 0)
	return math.sqrt(dx * dx + dy * dy + dz * dz)
end

-- Part de l'angle de la pose conservée pour une articulation dont le pivot est à `distance` (studs) de son maillage.
function Pivots.facteur(distance: number, hauteur: number): number
	local tolere = Pivots.ECART_MAX * hauteur
	if distance <= tolere then
		return 1
	end
	return math.max(Pivots.FACTEUR_MIN, tolere / distance)
end

return Pivots
