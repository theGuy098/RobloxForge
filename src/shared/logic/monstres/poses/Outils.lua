--!strict
-- Petits outils communs aux poses « vivantes » (VivantQuadrupede, VivantBipede, VivantAutres). Calcul pur.

local Types = require("../../../data/monstres/types")

type Pose = Types.Pose
type Transform = Types.Transform

-- Mesures d'un modèle, en fraction de sa hauteur (ModelAnimator les prend sur les pièces).
export type Mesures = {
	jambe: number, -- hauteur des hanches : règle la longueur des pas
	garde: number, -- vide sous le ventre : de combien le corps descend quand il s'écrase
	envergure: number, -- largeur totale : un corps large tombe sur le ventre, pas sur le flanc
	couche: boolean, -- corps plus long que haut (raie, abeille) : mort à plat, sans basculer
	tete: number, -- largeur de la tête : une très grosse tête empêche de tomber à plat
	patte: Portee?, -- patte qui limite le pas (Appuis.portee)
	plie: boolean?, -- pattes arrière repliées au repos (grenouille, lapin) : l'allure « bondissant » fait de vrais bonds
	aile: boolean?, -- le modèle a des ailes : il ne finit pas sur le dos
	queue: number?, -- longueur de la queue : trop courte, elle ne peut pas frapper
}
-- Patte au repos : longueur tendue, hauteur de la hanche au-dessus de la cheville, avance de la cheville.
export type Portee = { longueur: number, haut: number, avance: number }

local Outils = {}

-- Valeurs moyennes des modèles de fiches, quand le moteur ne donne pas de mesures.
Outils.MESURES_DEFAUT = {
	jambe = 0.36,
	garde = 0.18,
	envergure = 0.7,
	couche = false,
	tete = 0.4,
} :: Mesures

function Outils.mesures(params: any): Mesures
	return params.mesures or Outils.MESURES_DEFAUT
end

-- Plus grand demi-pas (part de la hauteur) que les pattes permettent si le corps ne descend pas sous `bas` fois la
-- hauteur de ses hanches. Sans mesure : aucune limite.
function Outils.demiMax(params: any, bas: number): number
	local p = Outils.mesures(params).patte
	if p == nil then
		return math.huge
	end
	local l, h = 0.965 * p.longueur, bas * p.haut
	return math.max(0.05, math.sqrt(math.max(0, l * l - h * h)) - 0.5 * math.abs(p.avance))
end

function Outils.borne(x: number): number
	return math.clamp(x, 0, 1)
end

function Outils.lisse(x: number): number
	local k = math.clamp(x, 0, 1)
	return k * k * (3 - 2 * k)
end

function Outils.mix(a: number, b: number, k: number): number
	return a + (b - a) * k
end

-- Avancement adouci entre deux instants (0 avant `debut`, 1 après `fin`).
function Outils.entre(t: number, debut: number, fin: number): number
	return Outils.lisse((t - debut) / (fin - debut))
end

function Outils.ajoute(pose: Pose, nom: string, d: Transform)
	local t = pose[nom]
	if t == nil then
		pose[nom] = d
		return
	end
	pose[nom] = {
		x = (t.x or 0) + (d.x or 0),
		y = (t.y or 0) + (d.y or 0),
		z = (t.z or 0) + (d.z or 0),
		rx = (t.rx or 0) + (d.rx or 0),
		ry = (t.ry or 0) + (d.ry or 0),
		rz = (t.rz or 0) + (d.rz or 0),
	}
end

-- Instants d'un M1. Le serveur frappe à `prep` (puis toutes les `intervalle` secondes) : le geste y est toujours au
-- bout de sa course, quelle que soit la durée. `arme` : montée puis tenue (0 à 1) ; `frappe` : détente (0 à 1).
local FRAPPE = 0.11 -- s : durée de la détente, courte pour claquer
local FRAPPE_PART = 0.35 -- au plus cette part de la préparation
local MONTEE = 0.7 -- la montée occupe cette part du temps avant la détente ; le reste est tenu, tendu
local TENUE = 0.07 -- s : l'impact reste affiché avant le retour
local REARME = 0.55 -- élan repris entre deux coups d'un enchaînement

export type Coup = { arme: number, frappe: number, numero: number }

function Outils.coup(t: number, prep: number, fin: number, coups: number, intervalle: number): Coup
	local detente = math.min(FRAPPE, FRAPPE_PART * prep)
	local depart = prep - detente
	if t < depart then
		return { arme = Outils.lisse(t / (MONTEE * depart)), frappe = 0, numero = 1 }
	elseif t < prep then
		local u = (t - depart) / detente
		return { arme = 1 - u * u, frappe = u * u, numero = 1 }
	end
	local numero = math.min(coups, 1 + math.floor((t - prep) / intervalle + 1e-6))
	local impact = prep + (numero - 1) * intervalle
	if numero < coups then
		-- Reprise d'élan vers le coup suivant, puis nouvelle détente.
		local reste = intervalle - detente
		local s = t - impact
		if s < reste then
			local k = Outils.lisse(s / reste)
			return { arme = REARME * k, frappe = 1 - k, numero = numero + 1 }
		end
		local u = Outils.borne((s - reste) / detente)
		return { arme = REARME * (1 - u * u), frappe = u * u, numero = numero + 1 }
	end
	local debut = impact + TENUE
	return {
		arme = 0,
		frappe = 1 - Outils.lisse((t - debut) / math.max(0.05, fin - debut)),
		numero = numero,
	}
end

-- Trajet du point d'appui d'un pied dans une foulée. `tau` : 0 à l'instant où le pied se pose. Pendant l'appui il
-- recule à vitesse constante : le corps avance d'autant, le pied ne glisse pas. Renvoie z, y (mêmes unités que
-- `demi` et `leve`) et le tangage du pied (positif : pointe en l'air).
function Outils.pas(
	tau: number,
	appui: number,
	demi: number,
	leve: number,
	roule: number,
	pointe: number
): (number, number, number)
	if tau < appui then
		local u = tau / appui
		local tangage = pointe * (1 - Outils.entre(u, 0, 0.18)) - roule * Outils.entre(u, 0.62, 1)
		return -demi + 2 * demi * u, 0, tangage
	end
	local u = (tau - appui) / (1 - appui)
	-- Retour en courbe d'Hermite : la vitesse du pied au décollage et à la pose est celle de l'appui.
	local m = math.max(-2, -2 * (1 - appui) / appui)
	local u2, u3 = u * u, u * u * u
	local s = -(2 * u3 - 3 * u2 + 1) + (u3 - 2 * u2 + u) * m + (-2 * u3 + 3 * u2) + (u3 - u2) * m
	local haut = math.sin(math.pi * u ^ 0.85)
	local tangage = Outils.mix(-roule, pointe, Outils.entre(u, 0.3, 0.95))
		- 0.35 * roule * math.sin(math.pi * u)
	return -s * demi, leve * haut, tangage
end

-- Appui d'un pied, lu par poses/Appuis : décalage du point de contact (fractions de la hauteur), tangage du pied et
-- poids (1 : le pied va exactement là, 0 : la patte garde les angles de la pose).
function Outils.sol(
	pose: Pose,
	nom: string,
	x: number,
	y: number,
	z: number,
	tangage: number,
	poids: number
)
	pose["Sol" .. nom] = { x = x, y = y, z = z, rx = tangage, ry = poids }
end

return Outils
