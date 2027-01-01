--!strict
-- Répartit les poses par morphotype et aplanit les écarts de convention entre les modules,
-- pour que le moteur les traite tous pareil. Sans API Roblox.

local Equilibrage = require("../../data/monstres/equilibrage")
local GestesAttaques = require("../../data/monstres/gestes_attaques")
local Performance = require("../../data/monstres/performance")
local Types = require("../../data/monstres/types")
local Amorphe = require("./poses/Amorphe")
local Arthropode = require("./poses/Arthropode")
local Attaque = require("./poses/Attaque")
local Bipede = require("./poses/Bipede")
local Flottant = require("./poses/Flottant")
local Generique = require("./poses/Generique")
local Quadrupede = require("./poses/Quadrupede")
local Serpentiforme = require("./poses/Serpentiforme")
local Vivant = require("./poses/Vivant")
local Volant = require("./poses/Volant")

type PoseModule = Types.PoseModule
type PoseParams = Types.PoseParams
type AnimParams = Types.AnimParams
type AnimName = Types.AnimName
type Pose = Types.Pose
type Echelle = Types.Echelle

-- Ce que le client sait d'un monstre à cet instant (attributs du Part serveur, horloge locale).
export type Entree = {
	etat: string, -- AnimState : idle, walk, run, stunned, recover
	depuisEtat: number, -- secondes passées dans cet état
	horloge: number, -- secondes écoulées pour ce monstre (gel et ralenti compris)
	cycles: number, -- foulées cumulées, pour la marche et la course
	vitesse: number, -- studs par seconde, mesurée
	mort: number?, -- secondes depuis la mort ; nil : vivant
	reaction: { depuis: number, numero: number }?, -- dernier coup reçu
	vivant: boolean?, -- poses vivantes (drapeau animMonstres)
	attaque: {
		genre: string, -- m1, charge ou cone
		depuis: number,
		preparation: number,
		duree: number,
		numero: number,
		variante: string?,
	}?,
	-- Gestes propres à chaque attaque (drapeau animAttaques, seulement avec `vivant`).
	gestes: boolean?,
	espece: string?,
	style: string?,
	hauteur: number?,
	-- Compétence annoncée d'un boss (BossTelegraph) : geste, secondes depuis l'annonce, instants des impacts.
	speciale: { geste: string, depuis: number, impacts: { number }, numero: number }?,
}

-- Animation à jouer. `cle` change à chaque nouvelle prise, `bref` demande un fondu court.
-- `prep`, `coups`, `intervalle`, `traine` : instants du M1 des poses vivantes, à recopier dans les paramètres.
export type Choix = {
	anim: AnimName,
	t: number,
	duree: number?,
	cle: string,
	bref: boolean,
	prep: number?,
	coups: number?,
	intervalle: number?,
	traine: number?,
	geste: string?, -- animation « geste » : nom dans poses/attaques
	instants: Attaque.Instants?,
}

local Poses = {}

-- Retour du M1 vivant (s) après la fin de l'attaque du serveur, seulement tant que le monstre ne se déplace pas.
Poses.TRAINE_M1 = 0.3

local ANIMATIONS: { [string]: boolean } = {
	repos = true,
	marche = true,
	course = true,
	reaction = true,
	etourdi = true,
	mort = true,
	m1 = true,
	charge_prepare = true,
	charge = true,
	charge_fin = true,
	cone_prepare = true,
	cone_frappe = true,
}

local modules: { [string]: any } = {
	Quadrupede = Quadrupede,
	Bipede = Bipede,
	BipedeBestial = Bipede,
	Massif = Bipede,
	Amorphe = Amorphe,
	Flottant = Flottant,
	Serpentiforme = Serpentiforme,
	Volant = Volant,
}

function Poses.pour(morphotype: string): PoseModule
	return modules[morphotype] or (Generique :: any)
end

-- Paramètres de pose d'une espèce. Generique et Volant attendent une posture centrée sur 1,
-- le catalogue la donne centrée sur 0.
function Poses.params(morphotype: string, animParams: AnimParams?, phase: number): PoseParams
	local module: any = Poses.pour(morphotype)
	local posture = if animParams then animParams.posture else 0
	return {
		amplitude = if animParams then animParams.amplitude else 1,
		posture = if module == Generique
				or module == Volant
				or module == Bipede
			then posture + 1
			else posture,
		phase = phase,
		style = if animParams then animParams.style else nil,
		allure = if animParams then animParams.allure else nil,
	}
end

-- Découpage du « m1 », propre à chaque module : durée à lui passer, instant du coup dans son
-- animation, fin de son geste. `preparation` et `duree` sont celles de l'attaque, en secondes.
function Poses.decoupeM1(
	morphotype: string,
	preparation: number,
	duree: number
): (number, number, number)
	local module: any = Poses.pour(morphotype)
	-- Amorphe, Flottant et Serpentiforme : duree = préparation, puis une frappe de 0,12 s et un retour.
	if module == Amorphe then
		return preparation, preparation + 0.12, preparation + 0.42
	elseif module == Flottant or module == Serpentiforme then
		return preparation, preparation + 0.12, preparation + 0.62
	elseif module == Quadrupede then
		return duree, duree * 0.5, duree
	end
	-- Generique et Volant : la fente est au plus loin à 65 % de la durée.
	return duree, duree * 0.65, duree
end

-- Morphotypes larges et bas : la mort basculante du module Generique les dresse sur la tranche (un crabe de
-- 5,6 studs de large sur 2,2 de haut s'enfonçait de 2,6 studs). Ils se retournent sur le dos, pattes en l'air.
local MORT_SUR_LE_DOS: { [string]: boolean } = { Crustace = true, Hexapode = true, Octopode = true }
-- Durée du retournement (s) et enfoncement final dans le sol (fraction de la hauteur).
local RETOURNEMENT_DUREE = 0.9
local RETOURNEMENT_TASSEMENT = 0.03
-- Profondeur du corps rapportée à sa hauteur : sert à relever le corps à mi-chute pour qu'il ne traverse pas le sol.
local RETOURNEMENT_PROFONDEUR = 0.8

-- Retournement sur le dos autour du point au sol : le corps passe de [0, H] à [-H, 0] ; on le relève de H en
-- fin de geste (y = 1) et d'un peu plus à mi-chute, où son épaisseur plonge sous le sol (sin a).
local function morSurLeDos(t: number): Pose
	local u = math.clamp(t / RETOURNEMENT_DUREE, 0, 1)
	local k = u * u * (3 - 2 * u)
	local a = math.pi * k
	local tasse = math.clamp((t - RETOURNEMENT_DUREE) / 1.5, 0, 1)
	local y = 0.5 * (1 - math.cos(a))
		+ RETOURNEMENT_PROFONDEUR * math.sin(a)
		- RETOURNEMENT_TASSEMENT * tasse
	return { Racine = { rx = a, y = y } }
end

-- Pose et échelle d'un morphotype à l'instant t. Une animation inconnue donne le repos.
function Poses.compute(
	morphotype: string,
	anim: string,
	t: number,
	params: PoseParams
): (Pose, Echelle?)
	local module = Poses.pour(morphotype)
	if anim == "geste" then
		local p = params :: any
		if p.geste and p.instants then
			local pose, echelle = Attaque.sample(morphotype, p.geste, math.max(0, t), p.instants, p)
			if pose then
				return pose, echelle
			end
		end
	end
	if not ANIMATIONS[anim] then
		anim = "repos"
	end
	if (params :: any).vivant == true then
		local pose, echelle = Vivant.sample(morphotype, anim, math.max(0, t), params)
		if pose then
			return pose, echelle
		end
	end
	if anim == "mort" and MORT_SUR_LE_DOS[morphotype] then
		return Arthropode.pattesMort(morphotype, math.max(0, t), morSurLeDos(math.max(0, t))), nil
	end
	if Arthropode.pattesDe(morphotype) ~= nil then
		-- Corps de Generique, pattes et pinces en plus (poses/Arthropode).
		return Arthropode.sampleDe(morphotype, anim :: AnimName, math.max(0, t), params)
	end
	return module.sample(anim :: AnimName, math.max(0, t), params)
end

-- Longueur d'une foulée (studs) de la marche ou de la course d'un morphotype. `params` : utile aux poses vivantes, dont
-- le pas suit la longueur des pattes et l'allure.
function Poses.foulee(
	morphotype: string,
	anim: string,
	hauteur: number,
	params: PoseParams?
): number
	if anim ~= "marche" and anim ~= "course" then
		return 0
	end
	if params and (params :: any).vivant == true then
		local studs = Vivant.foulee(morphotype, anim, hauteur, params)
		if studs then
			return studs
		end
	end
	return Poses.pour(morphotype).foulee(anim :: AnimName, hauteur)
end

-- Animation de déplacement pour un état serveur, ou nil si le monstre est au repos.
function Poses.animDeplacement(etat: string, vitesse: number): AnimName?
	if vitesse < Performance.vitesseImmobile then
		return nil
	end
	if etat == "walk" then
		return "marche"
	elseif etat == "run" then
		return "course"
	end
	return nil
end

-- Accélération maximale de la préparation du geste quand son coup tombe après la préparation du serveur : au-delà
-- le geste ne se lirait plus (un M1 de 0,15 s de préparation et 3 coups voulait ×3,9).
local ACCELERATION_PREPARATION_MAX = 2

-- Instant du geste (s) quand l'attaque dure depuis `depuis` secondes : le coup du geste (`coup`) doit tomber quand
-- le serveur frappe (`prep`). Un geste dont le coup vient plus tôt démarre en retard ; un geste dont le coup vient
-- plus tard (gelée : coup à prep + 0,12 s, deux coups d'un quadrupède) voit sa préparation accélérée, sans saut.
function Poses.instantM1(prep: number, coup: number, depuis: number): number
	if coup <= prep then
		return depuis - (prep - coup)
	end
	local prepSure = math.max(prep, 1e-3)
	local vitesse = math.min(coup / prepSure, ACCELERATION_PREPARATION_MAX)
	if depuis < prepSure then
		return depuis * vitesse
	end
	return depuis + (vitesse - 1) * prepSure
end

-- Vitesse et récupération d'une charge : la fin du trajet se déduit de la durée donnée par le serveur.
local function trajetDe(duree: number, preparation: number, hauteur: number): number
	local bornes, recup = Equilibrage.tailles, Equilibrage.charge.recuperation
	local part = math.clamp((hauteur - bornes.petite) / (bornes.grande - bornes.petite), 0, 1)
	local recuperation = recup[1] + (recup[2] - recup[1]) * part
	return math.clamp(duree - preparation - recuperation, 0.1, 0.8)
end

-- Geste propre à l'attaque (drapeau animAttaques), ou nil : la pose commune reste.
local function choixGeste(morphotype: string, e: Entree): Choix?
	local a = e.attaque
	if a == nil or not (e.gestes and e.vivant) then
		return nil
	end
	if a.genre == "m1" and not Attaque.refaitM1(morphotype) then
		return nil -- déjà refait par Vivant, ou propre à la famille
	end
	local geste = GestesAttaques.pour(a.genre, a.variante, e.style, e.espece)
	if geste == nil or not Attaque.connait(morphotype, geste) then
		return nil
	end
	local instants: Attaque.Instants = { prep = a.preparation, duree = a.duree, numero = a.numero }
	if a.genre == "charge" then
		instants.trajet = trajetDe(a.duree, a.preparation, e.hauteur or 3)
	elseif a.genre == "m1" then
		local m1 = Equilibrage.m1
		instants.coups = math.clamp(
			1 + math.round((a.duree - a.preparation - m1.recuperation) / m1.intervalle),
			1,
			3
		)
		instants.intervalle = m1.intervalle
	end
	return {
		anim = "geste" :: any,
		t = a.depuis,
		cle = "geste" .. tostring(a.numero),
		bref = true,
		geste = geste,
		instants = instants,
	}
end

-- Compétence d'un boss : un geste par vague. Deux impacts rapprochés (cercle puis anneau) ne font qu'un coup.
local VAGUE_ECART = 0.8 -- s
local RETOUR_SPECIALE = 0.6 -- s : du dernier impact à la fin du geste
local function choixSpeciale(morphotype: string, e: Entree): Choix?
	local s = e.speciale
	if s == nil or not (e.gestes and e.vivant) or not Attaque.connait(morphotype, s.geste) then
		return nil
	end
	local debut, rang, dernier = 0, 0, -math.huge
	for _, impact in s.impacts do
		if impact - dernier < VAGUE_ECART then
			continue
		end
		dernier = impact
		rang += 1
		if s.depuis < impact + RETOUR_SPECIALE then
			if s.depuis < debut then
				return nil
			end
			return {
				anim = "geste" :: any,
				t = s.depuis - debut,
				cle = "geste_s" .. tostring(s.numero) .. "_" .. tostring(rang),
				bref = true,
				geste = s.geste,
				instants = {
					prep = impact - debut,
					duree = impact - debut + RETOUR_SPECIALE,
					numero = rang,
				},
			}
		end
		debut = impact + RETOUR_SPECIALE
	end
	return nil
end

-- Animation d'une attaque en cours, ou nil si le geste est fini (le monstre retombe alors
-- sur son état continu).
local function choixAttaque(morphotype: string, e: Entree): Choix?
	local a = e.attaque
	if a == nil then
		return nil
	end
	local geste = choixGeste(morphotype, e)
	if geste then
		return geste
	end
	local numero = tostring(a.numero)
	local prep = a.preparation
	if a.genre == "m1" and e.vivant and Vivant.coupJuste(morphotype) then
		-- Le geste connaît les instants du serveur : rien à accélérer ni à retarder. L'enchaînement se déduit de la
		-- durée (préparation, intervalles, récupération), même quand le ralenti les étire tous.
		local m1 = Equilibrage.m1
		local reste = a.duree - prep
		local coups = math.clamp(1 + math.round((reste - m1.recuperation) / m1.intervalle), 1, 3)
		return {
			anim = "m1",
			t = a.depuis,
			duree = a.duree,
			cle = "m1" .. numero,
			bref = true,
			prep = prep,
			coups = coups,
			intervalle = m1.intervalle,
			traine = Poses.TRAINE_M1,
		}
	elseif a.genre == "m1" then
		local duree, coup, fin = Poses.decoupeM1(morphotype, prep, a.duree)
		local t = Poses.instantM1(prep, coup, a.depuis)
		if t < 0 or t > fin then
			return nil
		end
		return { anim = "m1", t = t, duree = duree, cle = "m1" .. numero, bref = true }
	elseif a.genre == "charge" then
		if a.depuis < prep then
			return {
				anim = "charge_prepare",
				t = a.depuis,
				duree = prep,
				cle = "charge_prepare" .. numero,
				bref = true,
			}
		elseif e.etat == "recover" then
			return {
				anim = "charge_fin",
				t = e.depuisEtat,
				cle = "charge_fin" .. numero,
				bref = true,
			}
		end
		return { anim = "charge", t = a.depuis - prep, cle = "charge" .. numero, bref = true }
	elseif a.genre == "cone" then
		if a.depuis < prep then
			return {
				anim = "cone_prepare",
				t = a.depuis,
				duree = prep,
				cle = "cone_prepare" .. numero,
				bref = true,
			}
		end
		return {
			anim = "cone_frappe",
			t = a.depuis - prep,
			cle = "cone_frappe" .. numero,
			bref = true,
		}
	end
	return nil
end

-- Décide quoi jouer : mort, étourdissement, coup reçu, attaque, déplacement, repos (par priorité).
function Poses.choisir(morphotype: string, e: Entree): Choix
	if e.mort then
		return { anim = "mort", t = e.mort, duree = Performance.mort, cle = "mort", bref = false }
	end
	if e.etat == "stunned" then
		return { anim = "etourdi", t = e.depuisEtat, cle = "etourdi", bref = false }
	end
	local reaction = e.reaction
	-- Vivant : un coup reçu n'efface pas une attaque que le serveur n'a pas annulée. Sans cela le joueur était
	-- touché par un geste qu'il ne voyait pas.
	if e.vivant and e.attaque and e.attaque.depuis < e.attaque.duree then
		reaction = nil
	end
	if e.gestes and e.speciale then
		reaction = nil -- un boss qui annonce une zone ne tressaille pas
	end
	if reaction and reaction.depuis < Performance.reaction then
		return {
			anim = "reaction",
			t = reaction.depuis,
			duree = Performance.reaction,
			cle = "reaction" .. tostring(reaction.numero),
			bref = true,
		}
	end
	local attaque = e.attaque
	local traine = 0
	if e.vivant and attaque and attaque.genre == "m1" and Vivant.coupJuste(morphotype) then
		traine = if Poses.animDeplacement(e.etat, e.vitesse) then 0 else Poses.TRAINE_M1
	end
	if attaque and attaque.depuis < attaque.duree + traine then
		local choix = choixAttaque(morphotype, e)
		if choix then
			return choix
		end
	end
	-- L'attaque qui blesse passe avant l'annonce d'une zone : son geste doit se voir.
	local speciale = choixSpeciale(morphotype, e)
	if speciale then
		return speciale
	end
	local deplacement = Poses.animDeplacement(e.etat, e.vitesse)
	if deplacement then
		local choix: Choix = {
			anim = deplacement :: AnimName,
			t = e.cycles,
			cle = deplacement :: string,
			bref = false,
		}
		return choix
	end
	local repos: Choix = { anim = "repos", t = e.horloge, cle = "repos", bref = false }
	return repos
end

return Poses
