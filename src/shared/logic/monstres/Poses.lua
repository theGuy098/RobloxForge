--!strict
-- Répartit les poses par morphotype et aplanit les écarts de convention entre les modules,
-- pour que le moteur les traite tous pareil. Sans API Roblox.

local Performance = require("../../data/monstres/performance")
local Types = require("../../data/monstres/types")
local Amorphe = require("./poses/Amorphe")
local Bipede = require("./poses/Bipede")
local Flottant = require("./poses/Flottant")
local Generique = require("./poses/Generique")
local Quadrupede = require("./poses/Quadrupede")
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
	attaque: {
		genre: string, -- m1, charge ou cone
		depuis: number,
		preparation: number,
		duree: number,
		numero: number,
		variante: string?,
	}?,
}

-- Animation à jouer. `cle` change à chaque nouvelle prise, `bref` demande un fondu court.
export type Choix = { anim: AnimName, t: number, duree: number?, cle: string, bref: boolean }

local Poses = {}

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
		posture = if module == Generique or module == Volant or module == Bipede then posture + 1 else posture,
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
	-- Amorphe et Flottant : duree = préparation, puis une frappe de 0,12 s et un retour.
	if module == Amorphe then
		return preparation, preparation + 0.12, preparation + 0.42
	elseif module == Flottant then
		return preparation, preparation + 0.12, preparation + 0.62
	elseif module == Quadrupede then
		return duree, duree * 0.5, duree
	end
	-- Generique et Volant : la fente est au plus loin à 65 % de la durée.
	return duree, duree * 0.65, duree
end

-- Pose et échelle d'un morphotype à l'instant t. Une animation inconnue donne le repos.
function Poses.compute(
	morphotype: string,
	anim: string,
	t: number,
	params: PoseParams
): (Pose, Echelle?)
	local module = Poses.pour(morphotype)
	if not ANIMATIONS[anim] then
		anim = "repos"
	end
	return module.sample(anim :: AnimName, math.max(0, t), params)
end

-- Longueur d'une foulée (studs) de la marche ou de la course d'un morphotype.
function Poses.foulee(morphotype: string, anim: string, hauteur: number): number
	if anim ~= "marche" and anim ~= "course" then
		return 0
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

-- Animation d'une attaque en cours, ou nil si le geste est fini (le monstre retombe alors
-- sur son état continu).
local function choixAttaque(morphotype: string, e: Entree): Choix?
	local a = e.attaque
	if a == nil then
		return nil
	end
	local numero = tostring(a.numero)
	local prep = a.preparation
	if a.genre == "m1" then
		local duree, coup, fin = Poses.decoupeM1(morphotype, prep, a.duree)
		-- Le geste est calé pour que le coup tombe à la fin de la préparation du serveur.
		local t = a.depuis - math.max(0, prep - coup)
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
	if attaque and attaque.depuis < attaque.duree then
		local choix = choixAttaque(morphotype, e)
		if choix then
			return choix
		end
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
