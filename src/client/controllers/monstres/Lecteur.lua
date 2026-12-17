--!strict
-- Lit l'état d'un monstre (attributs posés par MonsterService sur son Part) et en tire la pose
-- à jouer, en fondant une animation dans l'autre. Ne touche à aucune pièce : c'est ModelAnimator
-- qui applique le résultat.
--
-- Attributs lus (types.lua) : AnimState, AttackKind, AttackCount, AttackStart, AttackPrepare,
-- AttackDuration, AttackCancel, HitCount, Frozen, SpeedFactor.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Performance = require(Shared.data.monstres.performance)
local Poses = require(Shared.logic.monstres.Poses)
local Types = require(Shared.data.monstres.types)

type Pose = Types.Pose
type Transform = Types.Transform
type Echelle = Types.Echelle

type Attaque = {
	genre: string,
	debut: number, -- horloge du monstre au début de l'attaque
	preparation: number,
	duree: number,
	numero: number,
	variante: string?,
}

export type Lecteur = {
	morphotype: string,
	params: Types.PoseParams,
	hauteur: number, -- hauteur de référence (studs), pour la longueur des foulées
	-- Fondu entre deux animations.
	cle: string,
	pose: Pose, -- dernière pose rendue
	echelle: Echelle,
	depuis: Pose,
	depuisEchelle: Echelle,
	fondu: number, -- durée du fondu en cours
	reste: number,
	-- État suivi.
	horloge: number, -- secondes du monstre : gel, ralenti et arrêt à l'impact y comptent
	gel: number, -- reste de l'arrêt à l'impact
	etat: string,
	etatDepuis: number,
	cycles: number,
	attaque: Attaque?,
	attaqueCompte: number,
	annulations: number,
	coups: number,
	coupHorloge: number?,
	mortHorloge: number?,
}

local Lecteur = {}

local NEUTRE: Echelle = { x = 1, y = 1, z = 1 }

local function mix(a: number, b: number, k: number): number
	return a + (b - a) * k
end

local function melange(a: Transform?, b: Transform?, k: number): Transform
	local u: Transform, v: Transform = a or {}, b or {}
	return {
		x = mix(u.x or 0, v.x or 0, k),
		y = mix(u.y or 0, v.y or 0, k),
		z = mix(u.z or 0, v.z or 0, k),
		rx = mix(u.rx or 0, v.rx or 0, k),
		ry = mix(u.ry or 0, v.ry or 0, k),
		rz = mix(u.rz or 0, v.rz or 0, k),
	}
end

local function fondre(a: Pose, b: Pose, k: number): Pose
	local pose: Pose = {}
	for nom, t in b do
		pose[nom] = melange(a[nom], t, k)
	end
	for nom, t in a do
		if b[nom] == nil then
			pose[nom] = melange(t, nil, k)
		end
	end
	return pose
end

-- `phase` (0 à 1) décale les cycles pour que deux monstres d'une même espèce ne bougent pas
-- à l'unisson.
function Lecteur.nouveau(
	morphotype: string,
	animParams: Types.AnimParams?,
	hauteur: number,
	phase: number
): Lecteur
	return {
		morphotype = morphotype,
		params = Poses.params(morphotype, animParams, phase),
		hauteur = hauteur,
		cle = "",
		pose = {},
		echelle = NEUTRE,
		depuis = {},
		depuisEchelle = NEUTRE,
		fondu = 0,
		reste = 0,
		horloge = phase * 10,
		gel = 0,
		etat = "idle",
		etatDepuis = phase * 10,
		cycles = phase,
		attaque = nil,
		attaqueCompte = 0,
		annulations = 0,
		coups = 0,
		coupHorloge = nil,
		mortHorloge = nil,
	}
end

-- `cle` change à chaque nouvelle animation (ou nouvelle prise de la même) et lance le fondu.
function Lecteur.jouer(
	l: Lecteur,
	anim: Types.AnimName,
	t: number,
	duree: number?,
	cle: string,
	fondu: number,
	dt: number
): (Pose, Echelle)
	if cle ~= l.cle then
		-- La toute première animation s'affiche sans fondu.
		l.fondu = if l.cle == "" then 0 else fondu
		l.reste = l.fondu
		l.cle = cle
		l.depuis = l.pose
		l.depuisEchelle = l.echelle
	end
	l.params.duree = duree
	local pose, echelle = Poses.compute(l.morphotype, anim, t, l.params)
	local e: Echelle = echelle or NEUTRE
	l.reste = math.max(0, l.reste - dt)
	if l.reste > 0 then
		local k = 1 - l.reste / l.fondu
		k = k * k * (3 - 2 * k)
		pose = fondre(l.depuis, pose, k)
		local d = l.depuisEchelle
		e = { x = mix(d.x, e.x, k), y = mix(d.y, e.y, k), z = mix(d.z, e.z, k) }
	end
	l.pose, l.echelle = pose, e
	return pose, e
end

-- Repart de zéro (le monstre revient à la vie) : plus d'attaque ni de coup en cours.
function Lecteur.reinitialiser(l: Lecteur)
	l.mortHorloge = nil
	l.attaque = nil
	l.coupHorloge = nil
	l.cle = ""
	l.pose = {}
	l.echelle = NEUTRE
	l.etat = "idle"
	l.etatDepuis = l.horloge
end

local function nombre(valeur: unknown, defaut: number): number
	return if type(valeur) == "number" then valeur else defaut
end

-- Prend en compte les changements d'attributs depuis la dernière image.
local function observer(l: Lecteur, anchor: BasePart)
	local etat = anchor:GetAttribute("AnimState")
	local voulu = if type(etat) == "string" then etat else "idle"
	if voulu ~= l.etat then
		l.etat = voulu
		l.etatDepuis = l.horloge
	end

	local annulations = nombre(anchor:GetAttribute("AttackCancel"), 0)
	if annulations ~= l.annulations then
		l.annulations = annulations
		l.attaque = nil
	end

	local compte = nombre(anchor:GetAttribute("AttackCount"), 0)
	if compte ~= l.attaqueCompte then
		l.attaqueCompte = compte
		local genre = anchor:GetAttribute("AttackKind")
		if compte > 0 and type(genre) == "string" then
			-- L'attaque a commencé un peu avant que le client l'apprenne.
			local ecoule = math.max(
				0,
				Workspace:GetServerTimeNow() - nombre(anchor:GetAttribute("AttackStart"), 0)
			)
			l.attaque = {
				genre = genre,
				debut = l.horloge - math.min(ecoule, 1),
				preparation = nombre(anchor:GetAttribute("AttackPrepare"), 0.5),
				duree = nombre(anchor:GetAttribute("AttackDuration"), 1),
				numero = compte,
				variante = (function()
					local v = anchor:GetAttribute("AttackVariant")
					return if type(v) == "string" and v ~= "" then v else nil
				end)(),
			}
		end
	end

	local coups = nombre(anchor:GetAttribute("HitCount"), 0)
	if coups ~= l.coups then
		l.coups = coups
		l.coupHorloge = l.horloge
		l.gel = Performance.arretImpact
	end
end

-- Avance le monstre d'une image et renvoie la pose à appliquer.
-- `vitesse` : studs par seconde (déplacement du Part), `vivant` : le Part n'est pas encore
-- transparent. `dt` est le temps réel écoulé depuis la dernière mise à jour de CE monstre.
function Lecteur.mettreAJour(
	l: Lecteur,
	anchor: BasePart,
	dt: number,
	vitesse: number,
	vivant: boolean
): (Pose, Echelle)
	if vivant then
		if l.mortHorloge then
			Lecteur.reinitialiser(l)
		end
	elseif l.mortHorloge == nil then
		l.mortHorloge = l.horloge
		l.attaque = nil
	end

	-- Temps du monstre : figé par le gel, ralenti par SpeedFactor, suspendu à l'impact.
	local facteur = if anchor:GetAttribute("Frozen") == true
		then 0
		else math.max(0, nombre(anchor:GetAttribute("SpeedFactor"), 1))
	local avance = dt * facteur
	if l.gel > 0 then
		local perdu = math.min(l.gel, avance)
		l.gel -= perdu
		avance -= perdu
	end
	l.horloge += avance
	observer(l, anchor)

	-- Foulées parcourues : la cadence suit la vitesse réelle, pas une horloge.
	local deplacement = Poses.animDeplacement(l.etat, vitesse)
	if deplacement then
		local longueur = Poses.foulee(l.morphotype, deplacement, l.hauteur)
		if longueur > 0 then
			l.cycles += vitesse * avance / longueur
		end
	end

	local attaque = l.attaque
	if attaque and l.horloge - attaque.debut >= attaque.duree then
		l.attaque = nil
		attaque = nil
	end
	local coup = l.coupHorloge
	if coup and l.horloge - coup >= Performance.reaction then
		l.coupHorloge = nil
		coup = nil
	end

	local choix = Poses.choisir(l.morphotype, {
		etat = l.etat,
		depuisEtat = l.horloge - l.etatDepuis,
		horloge = l.horloge,
		cycles = l.cycles,
		vitesse = vitesse,
		mort = if l.mortHorloge then l.horloge - l.mortHorloge else nil,
		reaction = if coup then { depuis = l.horloge - coup, numero = l.coups } else nil,
		attaque = if attaque
			then {
				genre = attaque.genre,
				depuis = l.horloge - attaque.debut,
				preparation = attaque.preparation,
				duree = attaque.duree,
				numero = attaque.numero,
				variante = attaque.variante,
			}
			else nil,
	})
	l.params.variante = if attaque then attaque.variante else nil
	local fondu = if choix.bref then Performance.fonduBref else Performance.fondu
	return Lecteur.jouer(l, choix.anim, choix.t, choix.duree, choix.cle, fondu, dt)
end

return Lecteur
