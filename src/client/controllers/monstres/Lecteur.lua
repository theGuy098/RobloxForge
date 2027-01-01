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
local ServerConfig = require(Shared.data.ServerConfig)
local Types = require(Shared.data.monstres.types)

-- Poses vivantes (drapeau animMonstres, éteint) : voir logic/monstres/poses/Vivant.
local VIVANT = (ServerConfig.features :: any).animMonstres == true
-- Un geste propre à chaque attaque (drapeau animAttaques, éteint) : logic/monstres/poses/Attaque. Sans effet sans animMonstres.
local GESTES = VIVANT and (ServerConfig.features :: any).animAttaques == true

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
	-- Compétence de boss annoncée (AnnoncesBoss), en secondes du serveur.
	speciale: { geste: string, debut: number, impacts: { number }, fin: number, numero: number }?,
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
	local params = Poses.params(morphotype, animParams, phase)
	if VIVANT then
		(params :: any).vivant = true -- `mesures` : posé par MonsterVisuals d'après le modèle
	end
	return {
		morphotype = morphotype,
		params = params,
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
	l.speciale = nil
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
-- `facteur` : vitesse de lecture du monstre (1 : normale).
local function observer(l: Lecteur, anchor: BasePart, facteur: number)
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
			-- Le serveur a déjà étiré ces durées pour un monstre ralenti ; l'horloge du monstre l'est aussi. Compter
			-- deux fois le ralenti montrait le coup après les dégâts (poses vivantes seulement).
			local lecture = if VIVANT and facteur > 0 then facteur else 1
			l.attaque = {
				genre = genre,
				debut = l.horloge - math.min(ecoule, 1) * lecture,
				preparation = nombre(anchor:GetAttribute("AttackPrepare"), 0.5) * lecture,
				duree = nombre(anchor:GetAttribute("AttackDuration"), 1) * lecture,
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
	if VIVANT and l.attaque then
		l.gel = 0 -- l'arrêt à l'impact retarderait le coup du monstre par rapport aux dégâts du serveur
	end
	if l.gel > 0 then
		local perdu = math.min(l.gel, avance)
		l.gel -= perdu
		avance -= perdu
	end
	l.horloge += avance
	observer(l, anchor, facteur)

	-- Foulées parcourues : la cadence suit la vitesse réelle, pas une horloge.
	local deplacement = Poses.animDeplacement(l.etat, vitesse)
	if deplacement then
		local longueur = Poses.foulee(l.morphotype, deplacement, l.hauteur, l.params)
		if longueur > 0 then
			l.cycles += vitesse * avance / longueur
		end
	end

	local attaque = l.attaque
	local traine = if VIVANT and attaque and attaque.genre == "m1" then Poses.TRAINE_M1 else 0
	if attaque and l.horloge - attaque.debut >= attaque.duree + traine then
		l.attaque = nil
		attaque = nil
	end
	local coup = l.coupHorloge
	if coup and l.horloge - coup >= Performance.reaction then
		l.coupHorloge = nil
		coup = nil
	end

	local speciale = l.speciale
	local depuisAnnonce = 0
	if speciale then
		depuisAnnonce = Workspace:GetServerTimeNow() - speciale.debut
		if depuisAnnonce > speciale.fin or l.mortHorloge then
			l.speciale = nil
			speciale = nil
		end
	end

	local choix = Poses.choisir(l.morphotype, {
		gestes = GESTES,
		espece = (l.params :: any).espece,
		style = l.params.style,
		hauteur = l.hauteur,
		speciale = if speciale
			then {
				geste = speciale.geste,
				depuis = math.max(0, depuisAnnonce),
				impacts = speciale.impacts,
				numero = speciale.numero,
			}
			else nil,
		etat = l.etat,
		depuisEtat = l.horloge - l.etatDepuis,
		horloge = l.horloge,
		cycles = l.cycles,
		vitesse = vitesse,
		vivant = VIVANT,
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
	if VIVANT then
		local params = l.params :: any
		params.prep, params.coups = choix.prep, choix.coups
		params.intervalle, params.traine = choix.intervalle, choix.traine
		params.geste, params.instants = choix.geste, choix.instants
	end
	local fondu = if choix.bref then Performance.fonduBref else Performance.fondu
	return Lecteur.jouer(l, choix.anim, choix.t, choix.duree, choix.cle, fondu, dt)
end

return Lecteur
