--!strict
-- Poses des morphotypes à pattes multiples : Crustace (crabes, homards : 3 paires de pattes et 2 pinces), Hexapode
-- (insectes : 3 paires) et Octopode (araignées, scorpions : 4 paires, queue et dard). Le corps entier suit le
-- module Generique (Racine) ; on y ajoute les pattes, d'après les articulations de squelettes.lua :
--   Crustace  PinceBras<c>, PinceMain<c>, P1..P3 Cuisse<c> et Tarse<c>
--   Hexapode  Av, Mi, Ar + Cuisse<c> et Tarse<c>, Mandibules
--   Octopode  P1..P4 Cuisse<c> et Tarse<c>, Queue1, Queue2, Dard
-- (<c> : G ou D). Un modèle sans ces articulations ignore simplement les entrées en plus.
-- Repère : avant = -Z, haut = +Y, gauche = -X. Chaque patte part du corps vers son côté ; elle avance par une
-- rotation autour de Y (ry : positif, le bout recule à gauche et avance à droite) et se lève par une rotation autour
-- de Z (rz : positif, le bout baisse à gauche et monte à droite). Allure : deux groupes de pattes en opposition de
-- phase (trépied pour l'insecte : Av gauche, Mi droite et Ar gauche ensemble). Angles en radians. Sans API Roblox.

local Generique = require("./Generique")
local Types = require("../../../data/monstres/types")

type Pose = Types.Pose
type Echelle = Types.Echelle
type AnimName = Types.AnimName
type PoseParams = Types.PoseParams

local Arthropode = {}

local TAU = 2 * math.pi

-- Amplitude d'un pas (rad, à l'avant et à l'arrière du neutre) et levée de la patte pendant qu'elle avance.
local PAS = 0.4
local LEVEE = 0.34
-- Le tarse (dernier segment) se replie à l'opposé de la cuisse : le bout de la patte se pose au lieu de traîner.
local TARSE_PART = 0.7
-- Vitesse des pattes en charge (cycles par seconde) : la charge de Generique est une boucle de 0,5 s.
local CHARGE_CYCLES = 3
-- Au repos : léger piétinement (rad) et sa période (s).
local REPOS_AMPLITUDE = 0.05
local REPOS_PERIODE = 2.7
-- Coup reçu : les pattes se resserrent (rad) pendant la réaction.
local RECUL_LEVEE = 0.45
-- Mort : les pattes se replient vers le corps en fin de retournement (rad), avec un dernier frémissement.
local MORT_REPLI = 0.95
local MORT_FREMISSEMENT = 0.12
-- m1 : les pinces se referment sur la cible (rad), les mandibules claquent, le dard fouette.
local PINCE_FRAPPE = 0.7
local PINCE_FERMETURE = 0.9
local MANDIBULES_OUVERTURE = 0.5
local DARD_FOUET = 0.9
local QUEUE_FOUET = 0.4
-- Durée de repli quand aucune durée n'est donnée.
local M1_DUREE = 0.5

local PATTES: { [string]: { string } } = {
	Crustace = { "P1", "P2", "P3" },
	Hexapode = { "Av", "Mi", "Ar" },
	Octopode = { "P1", "P2", "P3", "P4" },
}

-- Morphotypes que ce module prend en charge.
Arthropode.MORPHOTYPES = { "Crustace", "Hexapode", "Octopode" }

local function ajoute(pose: Pose, nom: string, t: Types.Transform)
	pose[nom] = t
end

-- Patte `rang` du côté `cote` (G ou D) : pas et levée à la phase `u` (en cycles).
local function patte(pose: Pose, prefixe: string, cote: string, u: number, amplitude: number)
	local balancement = math.sin(u * TAU)
	local leve = math.max(0, math.cos(u * TAU)) -- la patte avance pendant qu'elle est levée
	local g = if cote == "G" then 1 else -1
	local ry = -g * PAS * balancement * amplitude
	local rz = -g * LEVEE * leve * amplitude
	ajoute(pose, prefixe .. "Cuisse" .. cote, { ry = ry, rz = rz })
	ajoute(pose, prefixe .. "Tarse" .. cote, { ry = ry * 0.3, rz = -rz * TARSE_PART })
end

-- Tout le jeu de pattes à la phase `cycles`. `decalage` : décalage de phase entre deux paires (en cycles).
local function marche(pose: Pose, pattes: { string }, cycles: number, amplitude: number)
	for rang, prefixe in pattes do
		for index, cote in { "G", "D" } do
			-- Groupes en opposition de phase : une paire sur deux, et un côté sur deux, décalés d'un demi-cycle.
			local groupe = (rang + index) % 2
			patte(pose, prefixe, cote, cycles + groupe * 0.5, amplitude)
		end
	end
end

local function pinces(pose: Pose, ouvert: number, frappe: number)
	for _, cote in { "G", "D" } do
		local g = if cote == "G" then 1 else -1
		ajoute(pose, "PinceBras" .. cote, { ry = g * PINCE_FRAPPE * frappe })
		ajoute(pose, "PinceMain" .. cote, { ry = g * PINCE_FERMETURE * ouvert })
	end
end

local function repli(pose: Pose, pattes: { string }, k: number, tremble: number)
	for _, prefixe in pattes do
		for _, cote in { "G", "D" } do
			local g = if cote == "G" then 1 else -1
			ajoute(pose, prefixe .. "Cuisse" .. cote, { rz = g * MORT_REPLI * k + tremble })
			ajoute(pose, prefixe .. "Tarse" .. cote, { rz = g * MORT_REPLI * 0.8 * k - tremble })
		end
	end
end

-- Ajoute les pattes d'un morphotype à la pose du moment (la table `pose` est modifiée : elle sort de Generique).
local function pattesDe(
	morphotype: string,
	anim: AnimName,
	t: number,
	amplitude: number,
	duree: number,
	pose: Pose
)
	local pattes = PATTES[morphotype]
	if pattes == nil then
		return
	end
	if anim == "marche" or anim == "course" then
		marche(pose, pattes, t, amplitude)
	elseif anim == "charge" or anim == "charge_fin" then
		marche(pose, pattes, t * CHARGE_CYCLES, amplitude * 1.2)
	elseif anim == "repos" then
		local u = t / REPOS_PERIODE
		for rang, prefixe in pattes do
			for index, cote in { "G", "D" } do
				local g = if cote == "G" then 1 else -1
				local oscille = math.sin((u + rang * 0.23 + index * 0.5) * TAU) * REPOS_AMPLITUDE
				ajoute(pose, prefixe .. "Cuisse" .. cote, { ry = -g * oscille })
			end
		end
	elseif anim == "reaction" then
		local k = math.sin(math.pi * math.clamp(t / 0.45, 0, 1))
		for _, prefixe in pattes do
			for _, cote in { "G", "D" } do
				local g = if cote == "G" then 1 else -1
				ajoute(pose, prefixe .. "Cuisse" .. cote, { rz = -g * RECUL_LEVEE * k })
			end
		end
	elseif anim == "mort" then
		local k = math.clamp(t / 0.9, 0, 1)
		repli(pose, pattes, k, MORT_FREMISSEMENT * math.sin(t * 9) * (1 - k * 0.7))
	end
	-- Pièces propres à chaque morphotype : pinces, mandibules, queue et dard.
	local u = math.clamp(t / math.max(0.05, duree), 0, 1)
	local frappe = if anim == "m1" or anim == "cone_frappe" then math.sin(math.pi * u) else 0
	if morphotype == "Crustace" then
		local ouvert = if anim == "m1"
			then math.sin(math.pi * math.clamp(u * 1.6 - 0.3, 0, 1))
			else 0
		local veille = if anim == "repos" then 0.06 * math.sin(t * TAU / REPOS_PERIODE) else 0
		pinces(pose, ouvert, frappe + veille)
	elseif morphotype == "Hexapode" then
		ajoute(pose, "Mandibules", {
			rx = MANDIBULES_OUVERTURE
				* (frappe + (if anim == "repos" then 0.1 * math.sin(t * 5) else 0)),
		})
	elseif morphotype == "Octopode" then
		local fouet = if anim == "m1" or anim == "cone_frappe" then math.sin(math.pi * u) else 0
		ajoute(pose, "Queue1", { rx = -QUEUE_FOUET * fouet })
		ajoute(pose, "Queue2", { rx = -QUEUE_FOUET * fouet })
		ajoute(pose, "Dard", { rx = -DARD_FOUET * fouet })
	end
end

-- Poses : le corps vient de Generique, les pattes sont posées par-dessus pour le morphotype demandé.
function Arthropode.sampleDe(
	morphotype: string,
	anim: AnimName,
	t: number,
	params: PoseParams
): (Pose, Echelle?)
	local pose, echelle = Generique.sample(anim, t, params)
	local copie: Pose = table.clone(pose)
	local duree = params.duree or M1_DUREE
	pattesDe(morphotype, anim, t, math.clamp(params.amplitude, 0, 1.5), duree, copie)
	return copie, echelle
end

-- Mort sur le dos (Poses.compute) : le corps est déjà retourné ; les pattes se replient en l'air.
function Arthropode.pattesMort(morphotype: string, t: number, pose: Pose): Pose
	local pattes = PATTES[morphotype]
	if pattes == nil then
		return pose
	end
	local copie: Pose = table.clone(pose)
	local k = math.clamp(t / 0.9, 0, 1)
	repli(copie, pattes, k, MORT_FREMISSEMENT * math.sin(t * 9) * (1 - k * 0.7))
	return copie
end

function Arthropode.pattesDe(morphotype: string): { string }?
	return PATTES[morphotype]
end

-- Interface PoseModule sans morphotype : le morphotype est choisi par Poses.pour. Utilisée avec Crustace par défaut.
function Arthropode.sample(anim: AnimName, t: number, params: PoseParams): (Pose, Echelle?)
	return Arthropode.sampleDe("Crustace", anim, t, params)
end

function Arthropode.foulee(anim: AnimName, hauteur: number): number
	return Generique.foulee(anim, hauteur)
end

return Arthropode
