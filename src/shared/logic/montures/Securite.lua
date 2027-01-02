--!strict
-- Quand faut-il faire descendre un cavalier ? Calcul pur, sans API Roblox : MountService relève la
-- situation, ce module décide.

local Securite = {}

-- Après un coup reçu, le joueur reste « en combat » pour les montures pendant ce temps (s).
Securite.COMBAT_SECONDES = 6
-- Déplacement en un pas de serveur au-delà duquel c'est une téléportation (studs). Un galop replié
-- par le réseau reste loin en dessous (38 studs/s au plus).
Securite.SAUT_TELEPORTATION = 40
-- Chute rapide : marge par seconde ajoutée en hauteur (vitesse de chute maximale largement couverte).
Securite.CHUTE_MAX = 400
-- Vitesse de descente (studs/s) au-delà de laquelle la chute fait lâcher la monture.
Securite.CHUTE_DANGEREUSE = 90

export type Situation = {
	dansEau: boolean,
	plafondBas: boolean,
	enCombat: boolean,
	assis: boolean, -- assis sur un siège ou au sol, immobilisé (ragdoll)
	vitesseY: number,
}

-- Raison de refuser de monter, ou nil. Vaut pour la demande comme pour la fin de l'invocation.
function Securite.refus(s: Situation, enLAir: boolean): string?
	if s.dansEau then
		return "swimming"
	end
	if s.enCombat then
		return "in_combat"
	end
	if s.plafondBas then
		return "indoors"
	end
	if s.assis then
		return "seated"
	end
	if enLAir then
		return "airborne"
	end
	return nil
end

-- Raison de faire descendre un cavalier déjà monté, ou nil. Un saut ne fait pas descendre.
function Securite.descente(s: Situation): string?
	if s.dansEau then
		return "swimming"
	end
	if s.enCombat then
		return "in_combat"
	end
	if s.plafondBas then
		return "indoors"
	end
	if s.assis then
		return "seated"
	end
	if s.vitesseY < -Securite.CHUTE_DANGEREUSE then
		return "falling"
	end
	return nil
end

-- Vrai si le déplacement mesuré entre deux pas ne peut être qu'une téléportation.
function Securite.teleporte(dx: number, dy: number, dz: number, dt: number): boolean
	local horizontal = math.sqrt(dx * dx + dz * dz)
	return horizontal > Securite.SAUT_TELEPORTATION
		or math.abs(dy) > Securite.SAUT_TELEPORTATION + Securite.CHUTE_MAX * dt
end

return Securite
