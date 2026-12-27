--!strict
-- Comportement propre à chaque espèce, au-dessus de MonsterAI (qui ne sait que errer, repérer, poursuivre,
-- rentrer) : curieux, peureux, en meute, territorial, en embuscade ; heure du jour, feu, fuite, appel, calme.
-- Logique pure : l'état et le contexte sont passés en arguments, la décision est rendue sous forme de données
-- que MonsterService applique (rayon de repérage, immobilité, approche, fuite, annonce, appel).

local Data = require("../data/ReperesMonstresData")

export type Phase =
	"dort"
	| "veille"
	| "curieux"
	| "fuit"
	| "embuscade"
	| "prevenu"
	| "combat"
	| "appelle"
	| "calme"

export type Etat = {
	phase: Phase,
	-- Instant d'entrée dans la phase courante.
	depuis: number,
	-- Instant où l'annonce en cours se termine (le monstre ne frappe pas avant).
	annonceFin: number,
	-- Dernier instant où un joueur était proche (pour le retour au calme).
	vuDernier: number,
	-- Cri déjà poussé pour cet engagement.
	aAppele: boolean,
	-- Instant d'un premier éveil, pour le bond de l'embuscade.
	bondFin: number,
}

export type Contexte = {
	now: number,
	hour: number,
	-- Distance au joueur le plus proche qui n'est pas en zone sûre ; nil s'il n'y en a pas.
	distance: number?,
	-- Fraction de vie restante (0 à 1).
	vie: number,
	feuProche: boolean,
	-- Un autre monstre de la bande vient d'engager le combat.
	bandeAlertee: boolean,
	-- Le monstre est déjà en poursuite (il a été frappé ou a repéré quelqu'un).
	poursuite: boolean,
	-- Niveau trop bas pour attaquer de lui-même (MonsterAIData.peacefulMaxLevel).
	pacifique: boolean,
}

export type Decision = {
	phase: Phase,
	-- Rayon de repérage à donner à MonsterAI (0 : ne remarque personne).
	rayonRepere: number,
	-- Reste immobile (embuscade, sommeil, avertissement) : pas d'errance.
	immobile: boolean,
	-- Avance vers le joueur jusqu'à cette distance sans attaquer.
	approche: number?,
	-- S'éloigne du joueur (ou du feu) : multiplicateur de vitesse et distance à atteindre.
	fuite: { vitesse: number, distance: number }?,
	-- Annonce de l'attaque à venir : jusqu'à `annonceFin` aucun coup ne part.
	annonce: { secondes: number, signe: string }?,
	-- Cri à pousser maintenant (une fois par engagement).
	appel: { rayon: number, delai: number, signe: string }?,
	-- Peut engager le combat de lui-même.
	agressif: boolean,
	-- Multiplicateur de dégâts reçus du feu (monstre vulnérable).
	vulnerableFeu: number?,
	-- Multiplicateur de vitesse de poursuite (bond de l'embuscade).
	vitesse: number,
}

local SOMMEIL_RAYON = 5 -- studs : un dormeur ne remarque qu'un joueur qui lui marche dessus
local FEU_RAYON = 12 -- studs : distance où une bête qui craint le feu s'écarte
local FEU_VITESSE = 1.2
local CURIEUX_DISTANCE = 7 -- studs : distance où un curieux s'arrête pour regarder
local BOND_DUREE = 1.5 -- s : vitesse accrue après une embuscade
local BOND_VITESSE = 1.4
local PREVENU_RELACHE = 1.6 -- multiple de l'alerte au-delà duquel un territorial se calme
local FEU_DEGATS = 1.5

local Comportements = {}

local function estNuit(hour: number): boolean
	return hour >= 20 or hour < 6
end

local function heureActive(fenetres: { { number } }, hour: number): boolean
	hour = hour % 24
	for _, f in fenetres do
		local debut, fin = f[1], f[2]
		if debut <= fin then
			if hour >= debut and hour < fin then
				return true
			end
		elseif hour >= debut or hour < fin then
			return true
		end
	end
	return false
end

function Comportements.nouvelEtat(now: number): Etat
	return {
		phase = "veille",
		depuis = now,
		annonceFin = 0,
		vuDernier = -1e9,
		aAppele = false,
		bondFin = 0,
	}
end

function Comportements.reinitialiser(etat: Etat, now: number)
	etat.phase = "calme"
	etat.depuis = now
	etat.annonceFin = 0
	etat.aAppele = false
	etat.bondFin = 0
end

local function entrer(etat: Etat, phase: Phase, now: number)
	if etat.phase ~= phase then
		etat.phase = phase
		etat.depuis = now
	end
end

-- Durée d'annonce : jamais sous le minimum du jeu (0,5 s).
function Comportements.dureeAnnonce(profil: Data.Comportement): number
	return math.max(Data.annonceMin, profil.annonce.secondes)
end

local function base(phase: Phase): Decision
	return {
		phase = phase,
		rayonRepere = 0,
		immobile = false,
		agressif = false,
		vitesse = 1,
	}
end

-- Décide de la posture du monstre à cet instant. Modifie `etat` (phase, annonce, cri).
function Comportements.decider(
	profil: Data.Comportement,
	heures: { { number } },
	etat: Etat,
	ctx: Contexte
): Decision
	local now = ctx.now
	local actif = heureActive(heures, ctx.hour)
	local rayonPlein = if estNuit(ctx.hour) then profil.detection.nuit else profil.detection.jour
	local distance = ctx.distance
	local proche = distance ~= nil and distance <= profil.alerte
	-- Un peureux fuit aussi au cri des siens.
	if profil.archetype == "peureux" and ctx.bandeAlertee then
		proche = true
	end
	if distance ~= nil and distance <= math.max(profil.alerte, rayonPlein) * 1.5 then
		etat.vuDernier = now
	end

	-- Feu : la bête qui le craint s'écarte et n'attaque pas ; l'épouvantail s'affole et brûle plus fort.
	if ctx.feuProche and profil.feu ~= "indifferent" then
		local d = base("fuit")
		d.fuite = { vitesse = FEU_VITESSE, distance = FEU_RAYON * 2 }
		d.vulnerableFeu = if profil.feu == "vulnerable" then FEU_DEGATS else nil
		entrer(etat, "fuit", now)
		return d
	end

	-- Fuite : sous le seuil de vie, ou toujours pour un peureux qu'on approche.
	local fuite = profil.fuite
	local blesse = fuite ~= nil and ctx.vie <= fuite.pv and ctx.vie < 1
	if blesse and ctx.poursuite and fuite ~= nil then
		local d = base("fuit")
		d.fuite = { vitesse = fuite.vitesse, distance = fuite.distance }
		entrer(etat, "fuit", now)
		return d
	end
	if profil.archetype == "peureux" and proche and not ctx.poursuite and fuite ~= nil then
		local d = base("fuit")
		d.fuite = { vitesse = fuite.vitesse, distance = fuite.distance }
		if profil.appel and not etat.aAppele then
			d.appel = profil.appel
			etat.aAppele = true
		end
		entrer(etat, "fuit", now)
		return d
	end

	-- Hors de ses heures : il dort. Il ne se réveille que si on lui marche dessus.
	if not actif and not ctx.poursuite then
		local d = base("dort")
		d.immobile = true
		d.rayonRepere = SOMMEIL_RAYON
		d.agressif = not ctx.pacifique
		entrer(etat, "dort", now)
		return d
	end

	-- Engagé : combat, avec un cri unique pour appeler les siens.
	if ctx.poursuite then
		local d = base("combat")
		d.rayonRepere = rayonPlein
		d.agressif = true
		if profil.appel and not etat.aAppele and profil.archetype ~= "peureux" then
			d.appel = profil.appel
			etat.aAppele = true
		end
		if now < etat.bondFin then
			d.vitesse = BOND_VITESSE
		end
		entrer(etat, "combat", now)
		return d
	end
	etat.aAppele = false

	-- La bande a donné l'alerte : elle répond après le cri.
	if ctx.bandeAlertee and profil.archetype == "meute" then
		local d = base("appelle")
		d.rayonRepere = rayonPlein
		d.agressif = not ctx.pacifique
		entrer(etat, "appelle", now)
		return d
	end

	if profil.archetype == "curieux" then
		local d = base(if proche then "curieux" else "veille")
		-- Il regarde d'abord : il ne frappe que si on reste tout contre lui.
		d.rayonRepere = math.min(rayonPlein, profil.alerte * 0.5)
		d.approche = if proche then CURIEUX_DISTANCE else nil
		d.agressif = not ctx.pacifique
		entrer(etat, d.phase, now)
		return d
	elseif profil.archetype == "territorial" then
		if proche then
			local d = base("prevenu")
			d.immobile = true
			if etat.phase ~= "prevenu" then
				etat.annonceFin = now + Comportements.dureeAnnonce(profil)
				d.annonce = profil.annonce
			end
			entrer(etat, "prevenu", now)
			-- L'avertissement donné, il attaque celui qui reste.
			if now >= etat.annonceFin then
				d.rayonRepere = profil.alerte
				d.agressif = not ctx.pacifique
			end
			return d
		end
		local d = base(if etat.phase == "prevenu" then "calme" else "veille")
		if
			distance ~= nil
			and distance <= profil.alerte * PREVENU_RELACHE
			and etat.phase == "prevenu"
		then
			d.phase = "prevenu"
			d.immobile = true
		else
			entrer(etat, d.phase, now)
		end
		return d
	elseif profil.archetype == "embuscade" then
		local d = base("embuscade")
		d.immobile = true
		d.rayonRepere = profil.alerte
		d.agressif = not ctx.pacifique
		if proche then
			if etat.phase ~= "embuscade" or etat.annonceFin == 0 then
				etat.annonceFin = now + Comportements.dureeAnnonce(profil)
			end
			d.annonce = profil.annonce
			-- Tant que l'annonce dure, il se fige ; ensuite il bondit.
			if now >= etat.annonceFin then
				etat.bondFin = now + BOND_DUREE
			else
				d.rayonRepere = 0
			end
		else
			etat.annonceFin = 0
		end
		entrer(etat, "embuscade", now)
		return d
	end

	-- Meute et défaut : errance, repérage normal. Le retour au calme se lit à l'absence de joueurs.
	local d = base(if now - etat.vuDernier < profil.calme then "veille" else "calme")
	d.rayonRepere = rayonPlein
	d.agressif = not ctx.pacifique
	entrer(etat, d.phase, now)
	return d
end

-- Position où fuir : on s'éloigne de la menace, en glissant vers le repaire pour ne pas se perdre.
function Comportements.positionFuite(
	x: number,
	z: number,
	menaceX: number,
	menaceZ: number,
	homeX: number,
	homeZ: number,
	vitesse: number,
	dt: number,
	distanceVoulue: number
): (number, number, boolean)
	local dx, dz = x - menaceX, z - menaceZ
	local longueur = math.sqrt(dx * dx + dz * dz)
	if longueur >= distanceVoulue then
		return x, z, true
	end
	if longueur < 0.01 then
		dx, dz, longueur = 1, 0, 1
	end
	local hx, hz = homeX - x, homeZ - z
	local hl = math.sqrt(hx * hx + hz * hz)
	local vx, vz = dx / longueur, dz / longueur
	if hl > 0.01 then
		vx, vz = vx + hx / hl * 0.35, vz + hz / hl * 0.35
		local n = math.sqrt(vx * vx + vz * vz)
		vx, vz = vx / n, vz / n
	end
	return x + vx * vitesse * dt, z + vz * vitesse * dt, false
end

-- Position vers laquelle avancer pour regarder de près, sans aller plus près que `distance`.
function Comportements.positionApproche(
	x: number,
	z: number,
	cibleX: number,
	cibleZ: number,
	distance: number,
	vitesse: number,
	dt: number
): (number, number)
	local dx, dz = cibleX - x, cibleZ - z
	local longueur = math.sqrt(dx * dx + dz * dz)
	if longueur <= distance then
		return x, z
	end
	local pas = math.min(vitesse * dt, longueur - distance)
	return x + dx / longueur * pas, z + dz / longueur * pas
end

Comportements.heureActive = heureActive

return Comportements
