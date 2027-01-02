--!strict
-- Combats des bêtes des repaires (drapeau `combatsVal`) : vie raccourcie et meute retenue. Au plus
-- quelques bêtes frappent le même joueur ; les autres tournent autour et prennent la place libérée.
-- Logique pure : le temps vient de l'appelant, les réglages de data/monstres/equilibrage (`combatsVal`).

export type Reglage = {
	vie: number,
	vieMin: number,
	vieMax: number,
	experience: number,
	attaquants: number,
	garde: number,
	ecart: number,
	allure: number,
}

type Place = { cible: any, jusqu: number }
export type Meute = { [any]: Place }

local CombatsVal = {}

-- Facteur de vie d'une espèce : borné, pour que la plus coriace reste dans la durée visée, puis raccourci.
function CombatsVal.facteurVie(healthFactor: number, reglage: Reglage): number
	return math.clamp(healthFactor, reglage.vieMin, reglage.vieMax) * reglage.vie
end

function CombatsVal.nouvelleMeute(): Meute
	return {}
end

-- Vrai si les places contre `cible` sont toutes prises par d'autres que `cle`.
function CombatsVal.complete(
	meute: Meute,
	cible: any,
	cle: any,
	now: number,
	maximum: number
): boolean
	local prises = 0
	for autre, place in meute do
		if now >= place.jusqu then
			meute[autre] = nil
		elseif place.cible == cible then
			if autre == cle then
				return false
			end
			prises += 1
		end
	end
	return prises >= maximum
end

-- Prend ou garde une place au moment de frapper. Elle tombe `garde` secondes après la dernière frappe.
function CombatsVal.demander(
	meute: Meute,
	cible: any,
	cle: any,
	now: number,
	maximum: number,
	garde: number
): boolean
	if CombatsVal.complete(meute, cible, cle, now, maximum) then
		return false
	end
	meute[cle] = { cible = cible, jusqu = now + garde }
	return true
end

function CombatsVal.rendre(meute: Meute, cle: any)
	meute[cle] = nil
end

-- Position suivante d'une bête qui attend : elle rejoint le cercle de `rayon` autour de la cible puis
-- le suit. `sens` vaut 1 ou -1.
function CombatsVal.tourner(
	x: number,
	z: number,
	cibleX: number,
	cibleZ: number,
	rayon: number,
	vitesse: number,
	dt: number,
	sens: number
): (number, number)
	local pas = vitesse * dt
	local angle = math.atan2(z - cibleZ, x - cibleX) + sens * pas / rayon
	local butX, butZ = cibleX + math.cos(angle) * rayon, cibleZ + math.sin(angle) * rayon
	local dx, dz = butX - x, butZ - z
	local longueur = math.sqrt(dx * dx + dz * dz)
	if longueur <= pas or longueur == 0 then
		return butX, butZ
	end
	return x + dx / longueur * pas, z + dz / longueur * pas
end

return CombatsVal
