--!strict
-- Attaques des monstres : M1, charge et cône. Logique pure (aucune API Roblox) : quand attaquer,
-- à quels instants toucher, ce qui interrompt, et la géométrie des zones.
-- Le temps (`now`, en secondes) est fourni par l'appelant ; les réglages sont injectés
-- (shared/data/monstres/equilibrage.lua). Les zones sont celles de VfxZone : le marqueur dessiné
-- est exactement la surface testée.

local VfxZone = require("../VfxZone")

export type Genre = "m1" | "charge" | "cone"
-- "coup" : dégât direct d'un joueur ; "brulure" : pulsation de brûlure ; "controle" : étourdi, gelé.
export type Cause = "coup" | "brulure" | "controle"

-- Réglages résolus d'un monstre. Les rayons partent de son centre.
export type Profil = {
	largeur: number,
	m1: {
		rayon: number,
		angle: number,
		preparation: number,
		coups: number,
		cadence: number,
		tir: boolean,
		degats: number, -- par coup
	},
	charge: {
		longueur: number,
		preparation: number,
		recuperation: number,
		degats: number,
		variante: string?,
		effet: string?,
	},
	cone: {
		rayon: number,
		angle: number,
		preparation: number,
		degats: number,
		variante: string?,
		effet: string?,
	},
}

export type Attaque = {
	genre: Genre,
	debut: number,
	preparation: number, -- secondes avant le premier impact
	duree: number, -- attaque entière
	-- Instants absolus des impacts ; pour la charge, l'unique instant est le départ de la ruée.
	impacts: { number },
	suivant: number, -- index du prochain impact
	finFrappe: number, -- fin du geste (charge : arrivée), avant la récupération
	facteur: number, -- vitesse de lecture au lancement (ralentissement)
}

export type Etat = {
	attaque: Attaque?,
	pretM1: number,
	pretCharge: number,
	pretCone: number,
	pretSpeciale: number,
	pretBrulure: number,
	finSonne: number, -- fin de l'étourdissement léger
}

export type Controle = { etourdi: boolean, gele: boolean, ralenti: boolean }

export type Attaques = {
	profil: (def: any, largeur: number, taille: number) -> Profil,
	nouvelEtat: () -> Etat,
	engager: (etat: Etat, now: number) -> (),
	controle: (effets: { any }, now: number) -> Controle,
	facteur: (controle: Controle) -> number,
	choisir: (
		etat: Etat,
		profil: Profil,
		controle: Controle,
		distance: number,
		now: number
	) -> Genre?,
	lancer: (
		etat: Etat,
		profil: Profil,
		genre: Genre,
		now: number,
		facteur: number,
		trajet: number?
	) -> Attaque,
	avancer: (etat: Etat, now: number) -> ({ number }, boolean),
	interrompre: (etat: Etat, cause: Cause, now: number) -> boolean,
	enRecuperation: (etat: Etat, now: number) -> boolean,
}

local Attaques = {}

-- Vrai si une pulsation de brûlure va tomber au prochain calcul des effets à l'instant `now`.
function Attaques.brulurePrete(effets: { any }, now: number): boolean
	for _, actif in effets do
		if
			actif.type == "burn"
			and (actif.interval or 0) > 0
			and actif.nextTickAt <= math.min(now, actif.expiresAt) + 1e-9
		then
			return true
		end
	end
	return false
end

-- Retire les effets terminés sans pulsation ; les effets dans la durée restent à Skills.tick.
function Attaques.purger(effets: { any }, now: number)
	for index = #effets, 1, -1 do
		local actif = effets[index]
		if (actif.interval or 0) <= 0 and now >= actif.expiresAt then
			table.remove(effets, index)
		end
	end
end

-- Position d'un point dans le repère d'un monstre placé en (ox, oz) et tourné vers (dx, dz) :
-- (droite, avant), comme dans VfxZone.
local function local2D(
	ox: number,
	oz: number,
	dx: number,
	dz: number,
	x: number,
	z: number
): (number, number)
	local longueur = math.sqrt(dx * dx + dz * dz)
	local fx, fz = 0, -1
	if longueur > 1e-4 then
		fx, fz = dx / longueur, dz / longueur
	end
	local px, pz = x - ox, z - oz
	return px * -fz + pz * fx, px * fx + pz * fz
end

-- Rectangle de charge : du centre du monstre jusqu'à son avant une fois arrivé.
function Attaques.zoneCharge(profil: Profil, trajet: number): VfxZone.Zone
	return {
		kind = "line",
		anchor = "caster",
		radius = 0,
		angle = 360,
		length = trajet + profil.largeur / 2,
		width = profil.largeur,
	}
end

function Attaques.zoneCone(profil: Profil): VfxZone.Zone
	return {
		kind = "cone",
		anchor = "caster",
		radius = profil.cone.rayon,
		angle = profil.cone.angle,
		length = 0,
		width = 0,
	}
end

function Attaques.dansZone(
	zone: VfxZone.Zone,
	ox: number,
	oz: number,
	dx: number,
	dz: number,
	x: number,
	z: number
): boolean
	local droite, avant = local2D(ox, oz, dx, dz, x, z)
	return VfxZone.contains(zone, droite, avant)
end

-- Arc du M1 ; un joueur dans le corps du monstre est touché quelle que soit l'orientation.
function Attaques.toucheM1(
	profil: Profil,
	ox: number,
	oz: number,
	dx: number,
	dz: number,
	x: number,
	z: number
): boolean
	local droite, avant = local2D(ox, oz, dx, dz, x, z)
	local distance = math.sqrt(droite * droite + avant * avant)
	if distance <= profil.largeur / 2 then
		return true
	end
	local arc = VfxZone.circle(profil.m1.rayon)
	arc.kind = "cone"
	arc.angle = profil.m1.angle
	return VfxZone.contains(arc, droite, avant)
end

-- Partie du rectangle balayée par le corps entre deux positions de la ruée (distances parcourues
-- depuis (ox, oz)).
function Attaques.dansBalayage(
	profil: Profil,
	trajet: number,
	ox: number,
	oz: number,
	dx: number,
	dz: number,
	depuis: number,
	jusqua: number,
	x: number,
	z: number
): boolean
	local droite, avant = local2D(ox, oz, dx, dz, x, z)
	local demi = profil.largeur / 2
	return avant >= depuis - demi
		and avant <= jusqua + demi
		and VfxZone.contains(Attaques.zoneCharge(profil, trajet), droite, avant)
end

-- Préparation du M1 (s avant le premier impact) d'après la masse : `reglage` = { petit, moyen, gros }, `masses` =
-- { moyen, gros } (hauteurs en studs à partir desquelles un monstre est moyen ou gros).
function Attaques.preparationM1(
	reglage: { petit: number, moyen: number, gros: number },
	masses: { moyen: number, gros: number },
	hauteur: number
): number
	if hauteur >= masses.gros then
		return reglage.gros
	elseif hauteur >= masses.moyen then
		return reglage.moyen
	end
	return reglage.petit
end

function Attaques.new(reglages: any): Attaques
	local m1, charge, cone = reglages.m1, reglages.charge, reglages.cone
	local controles = reglages.controles

	local function profil(def: any, largeur: number, taille: number): Profil
		local repli = reglages.repli
		local entree = def or {}
		local defM1 = entree.m1 or repli.m1
		local defCharge = entree.charge or repli.charge
		local defCone = entree.cone or repli.cone
		local hauteur = entree.taille or taille
		local bornes = reglages.tailles
		local part = math.clamp((hauteur - bornes.petite) / (bornes.grande - bornes.petite), 0, 1)
		local function selon(plage: { number }): number
			return plage[1] + (plage[2] - plage[1]) * part
		end

		local portee = if m1.classes[defM1.portee] then defM1.portee else repli.m1.portee
		local classe = m1.classes[portee]
		local coups = math.clamp(math.floor(defM1.coups or repli.m1.coups), 1, 3)
		local cadence = reglages.cadences[defM1.cadenceKey]
			or reglages.cadences[repli.m1.cadenceKey]
		local function preparation(valeur: number?, defaut: number): number
			return math.max(reglages.preparationMin, valeur or defaut)
		end

		return {
			largeur = largeur,
			m1 = {
				rayon = largeur / 2 + selon(classe.portee),
				angle = classe.angle,
				preparation = Attaques.preparationM1(m1.preparation, m1.masses, hauteur),
				coups = coups,
				cadence = cadence,
				tir = portee == "Distance",
				degats = m1.degats / coups,
			},
			charge = {
				longueur = math.clamp(
					defCharge.longueur or repli.charge.longueur,
					charge.longueur.min,
					charge.longueur.max
				),
				preparation = preparation(defCharge.preparation, repli.charge.preparation),
				recuperation = selon(charge.recuperation),
				degats = charge.degats * math.clamp(defCharge.degats or 1, 0.5, 2.5),
				variante = defCharge.variante,
				effet = defCharge.effet,
			},
			cone = {
				rayon = largeur / 2 + (defCone.portee or repli.cone.portee),
				angle = math.clamp(
					defCone.angle or repli.cone.angle,
					cone.angle.min,
					if defCone.variante == "onde" then 360 else cone.angle.max
				),
				preparation = preparation(defCone.preparation, repli.cone.preparation),
				degats = cone.degats * math.clamp(defCone.degats or 1, 0.5, 2.5),
				variante = defCone.variante,
				effet = defCone.effet,
			},
		}
	end

	local function nouvelEtat(): Etat
		return {
			attaque = nil,
			pretM1 = 0,
			pretCharge = 0,
			pretCone = 0,
			pretSpeciale = 0,
			pretBrulure = 0,
			finSonne = 0,
		}
	end

	-- Au repérage : les attaques spéciales ne partent pas dans la première seconde.
	local function engager(etat: Etat, now: number)
		etat.pretCharge = math.max(etat.pretCharge, now + charge.premiere)
		etat.pretCone = math.max(etat.pretCone, now + cone.premiere)
	end

	local function controle(effets: { any }, now: number): Controle
		local result = { etourdi = false, gele = false, ralenti = false }
		for _, actif in effets do
			if now < actif.expiresAt then
				if actif.type == "stun" then
					result.etourdi = true
				elseif actif.type == "freeze" then
					result.gele = true
				elseif actif.type == "slow" then
					result.ralenti = true
				end
			end
		end
		return result
	end

	local function facteur(etat: Controle): number
		if etat.etourdi or etat.gele then
			return 0
		end
		return if etat.ralenti then controles.ralentissement else 1
	end

	local function choisir(
		etat: Etat,
		reglage: Profil,
		subi: Controle,
		distance: number,
		now: number
	): Genre?
		if etat.attaque or facteur(subi) <= 0 then
			return nil
		end
		-- Charge et cône restent possibles pendant l'étourdissement léger : seul le M1 est bloqué.
		if now >= etat.pretSpeciale then
			local demi = reglage.largeur / 2
			local peutCharger = now >= etat.pretCharge
				and distance >= demi + charge.marge
				and distance <= demi + reglage.charge.longueur
			local peutBalayer = now >= etat.pretCone
				and distance <= reglage.cone.rayon * cone.declenchement
			-- Les deux prêtes : celle qui attend depuis le plus longtemps.
			if peutCharger and not (peutBalayer and etat.pretCone < etat.pretCharge) then
				return "charge"
			elseif peutBalayer then
				return "cone"
			end
		end
		if now >= etat.pretM1 and now >= etat.finSonne and distance <= reglage.m1.rayon then
			return "m1"
		end
		return nil
	end

	local function lancer(
		etat: Etat,
		reglage: Profil,
		genre: Genre,
		now: number,
		lecture: number,
		trajet: number?
	): Attaque
		local preparation, impacts, finFrappe, fin
		if genre == "m1" then
			preparation = reglage.m1.preparation / lecture
			impacts = {}
			for index = 1, reglage.m1.coups do
				impacts[index] = now + preparation + (index - 1) * m1.intervalle / lecture
			end
			finFrappe = impacts[#impacts]
			fin = finFrappe + m1.recuperation / lecture
			etat.pretM1 = math.max(now + reglage.m1.cadence / lecture, fin)
		else
			local recuperation
			if genre == "charge" then
				preparation = reglage.charge.preparation / lecture
				local distance = trajet or reglage.charge.longueur
				finFrappe = now + preparation + distance / (charge.vitesse * lecture)
				recuperation = reglage.charge.recuperation / lecture
				etat.pretCharge = now + charge.recharge / lecture
			else
				preparation = reglage.cone.preparation / lecture
				finFrappe = now + preparation + cone.frappe / lecture
				recuperation = cone.recuperation / lecture
				etat.pretCone = now + cone.recharge / lecture
			end
			impacts = { now + preparation }
			fin = finFrappe + recuperation
			etat.pretSpeciale = fin + reglages.entreSpeciales
			etat.pretM1 = math.max(etat.pretM1, fin)
		end
		local attaque: Attaque = {
			genre = genre,
			debut = now,
			preparation = preparation,
			duree = fin - now,
			impacts = impacts,
			suivant = 1,
			finFrappe = finFrappe,
			facteur = lecture,
		}
		etat.attaque = attaque
		return attaque
	end

	-- Impacts arrivés à échéance (index), et vrai quand l'attaque est terminée.
	local function avancer(etat: Etat, now: number): ({ number }, boolean)
		local dus: { number } = {}
		local attaque = etat.attaque
		if not attaque then
			return dus, false
		end
		while attaque.suivant <= #attaque.impacts and now >= attaque.impacts[attaque.suivant] do
			table.insert(dus, attaque.suivant)
			attaque.suivant += 1
		end
		if attaque.suivant > #attaque.impacts and now >= attaque.debut + attaque.duree then
			etat.attaque = nil
			return dus, true
		end
		return dus, false
	end

	-- Vrai si l'attaque en cours est annulée.
	local function interrompre(etat: Etat, cause: Cause, now: number): boolean
		if cause == "coup" then
			etat.finSonne = math.min(
				math.max(etat.finSonne, now) + controles.etourdissementLeger,
				now + controles.etourdissementLegerMax
			)
		end
		local attaque = etat.attaque
		if not attaque then
			return false
		end
		if cause == "coup" then
			-- Un coup n'annule que le M1 qui doit encore toucher.
			if attaque.genre ~= "m1" or attaque.suivant > #attaque.impacts then
				return false
			end
		elseif cause == "brulure" then
			-- Seulement pendant la préparation, avant le premier impact.
			if attaque.suivant > 1 or now < etat.pretBrulure then
				return false
			end
			etat.pretBrulure = now + controles.brulureIntervalle
		end
		etat.attaque = nil
		return true
	end

	local function enRecuperation(etat: Etat, now: number): boolean
		local attaque = etat.attaque
		return attaque ~= nil and attaque.genre ~= "m1" and now >= attaque.finFrappe
	end

	return {
		profil = profil,
		nouvelEtat = nouvelEtat,
		engager = engager,
		controle = controle,
		facteur = facteur,
		choisir = choisir,
		lancer = lancer,
		avancer = avancer,
		interrompre = interrompre,
		enRecuperation = enRecuperation,
	}
end

return Attaques
