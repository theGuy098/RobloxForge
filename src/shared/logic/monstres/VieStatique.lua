--!strict
-- Vie procédurale d'un modèle STATIQUE (sans articulations) : respiration, balancement, inclinaison en
-- marche, recul au coup reçu. Le bloc entier ne reçoit que la pose « Racine » du morphotype, trop discrète
-- au repos (moins de 2 % de la hauteur) : on y ajoute un décalage de Racine et une échelle, peu coûteux
-- (quelques sinus par monstre et par image). Calculé seulement à distance proche (MonsterVisuals).
-- Repère : l'avant est -Z ; rx positif lève le museau. Sans API Roblox.

local Types = require("../../data/monstres/types")

type Transform = Types.Transform
type Echelle = Types.Echelle

export type Entree = {
	morphotype: string,
	cle: string, -- animation en cours : repos, marche, course, reaction<n>, m1<n>, mort...
	horloge: number, -- secondes du monstre
	cycles: number, -- foulées cumulées
	vitesse: number, -- studs par seconde
	depuisCoup: number?, -- secondes depuis le dernier coup reçu
	phase: number, -- 0 à 1, propre à l'individu
}

local VieStatique = {}

local TAU = 2 * math.pi
-- Respiration : période (s) et amplitude relative de la hauteur ; le corps s'élargit un peu moins qu'il ne monte.
local RESPIRATION_PERIODE = 3.2
local RESPIRATION_AMPLITUDE = 0.03
local RESPIRATION_LARGEUR = 0.4 -- part de l'amplitude de hauteur reprise, en sens inverse, sur la largeur
-- Balancement lent à l'arrêt : période (s) et angle (rad, environ 1,4 degré).
local BALANCEMENT_PERIODE = 5.3
local BALANCEMENT_ANGLE = 0.025
-- En marche : roulis par foulée (rad, environ 4 degrés) et rebond (fraction de la hauteur).
local ROULIS_MARCHE = 0.07
local REBOND_MARCHE = 0.015
-- Inclinaison vers l'avant à pleine allure (rad, environ 4 degrés) atteinte à cette vitesse (studs/s).
local INCLINAISON_MAX = 0.07
local VITESSE_INCLINAISON = 10
-- Recul au coup : angle (rad, environ 9 degrés), écrasement de la hauteur, durée (s).
local RECUL_ANGLE = 0.16
local RECUL_ECRASEMENT = 0.06
local RECUL_DUREE = 0.35
-- Gélatine (Amorphe) à l'attente : toutes les REBOND_PERIODE secondes, un petit rebond (accroupi, saut, réception)
-- suivi d'un frémissement qui s'éteint. Le module Amorphe garde son repos discret (tests de bornes) ; c'est ce
-- qui fait la vie du premier monstre du joueur. Saut en fraction de la hauteur, déformation en part de la hauteur.
local REBOND_PERIODE = 4.6
local REBOND_DUREE = 0.8
local REBOND_SAUT = 0.06
local REBOND_ETIREMENT = 0.16
local REBOND_ECRASEMENT = 0.12
local REBOND_INCLINAISON = 0.07
local FREMISSEMENT_PERIODE = 0.31
local FREMISSEMENT_AMORTISSEMENT = 3.2
local FREMISSEMENT_AMPLITUDE = 0.06
-- Pattes multiples (crabe, insecte, araignée) sans modèle articulé : le bloc entier trotte. Les pattes d'un tel corps
-- se posent plusieurs fois par foulée du module de poses ; on le rend par un rebond rapide, un lacet et un roulis
-- à ce rythme. Quand le modèle est articulé (poses/Arthropode), ce sont ses pattes qui bougent, pas ce calque.
local TROTTEURS: { [string]: boolean } = { Crustace = true, Hexapode = true, Octopode = true }
local TROTTE_PAS_PAR_FOULEE = 3 -- pas de patte par foulée
local TROTTE_REBOND = 0.022 -- fraction de la hauteur
local TROTTE_LACET = 0.05 -- rad, environ 3 degrés
local TROTTE_ROULIS = 0.045 -- rad, en plus du roulis de la marche
-- Morphotypes dont le module de poses anime déjà la hauteur ou la forme à l'arrêt.
local DEJA_VIVANTS: { [string]: boolean } = { Amorphe = true, Flottant = true }

local NEUTRE: Echelle = { x = 1, y = 1, z = 1 }

-- Ajoute la vie procédurale à la pose du morphotype. Renvoie une nouvelle pose (la table reçue n'est pas
-- modifiée) et la nouvelle échelle. Rien n'est ajouté à un monstre mort.
function VieStatique.ajouter(pose: Types.Pose, echelle: Echelle?, e: Entree): (Types.Pose, Echelle)
	local base: Echelle = echelle or NEUTRE
	if e.cle == "mort" then
		return pose, base
	end
	local y, rx, rz, sy, sxz, ry = 0, 0, 0, 1, 1, 0
	local t = e.horloge + e.phase * 10
	local marche = e.cle == "marche" or e.cle == "course"
	if marche then
		local c = e.cycles * TAU
		rz = ROULIS_MARCHE * math.sin(c)
		y = REBOND_MARCHE * math.abs(math.sin(c))
		rx = -INCLINAISON_MAX * math.clamp(e.vitesse / VITESSE_INCLINAISON, 0, 1)
		if TROTTEURS[e.morphotype] then
			local pas = c * TROTTE_PAS_PAR_FOULEE
			y += TROTTE_REBOND * math.abs(math.sin(pas))
			ry = TROTTE_LACET * math.sin(pas)
			rz += TROTTE_ROULIS * math.sin(pas + 1)
		end
	elseif not DEJA_VIVANTS[e.morphotype] then
		local r = math.sin(t * TAU / RESPIRATION_PERIODE)
		sy = 1 + RESPIRATION_AMPLITUDE * r
		sxz = 1 - RESPIRATION_AMPLITUDE * RESPIRATION_LARGEUR * r
		rz = BALANCEMENT_ANGLE * math.sin(t * TAU / BALANCEMENT_PERIODE)
	end
	if e.morphotype == "Amorphe" and e.cle == "repos" then
		local cycle = (e.horloge + e.phase * REBOND_PERIODE) % REBOND_PERIODE
		if cycle < REBOND_DUREE then
			local p = cycle / REBOND_DUREE
			local avant = math.sin(math.pi * math.clamp(p / 0.3, 0, 1)) -- accroupi
			local air = math.sin(math.pi * math.clamp((p - 0.3) / 0.4, 0, 1)) -- en l'air
			local apres = math.sin(math.pi * math.clamp((p - 0.7) / 0.3, 0, 1)) -- réception
			y += REBOND_SAUT * air
			rx += REBOND_INCLINAISON * math.sin(2 * math.pi * math.clamp((p - 0.3) / 0.4, 0, 1))
			sy *= 1 + REBOND_ETIREMENT * air - REBOND_ECRASEMENT * (avant + 0.7 * apres)
			sxz *= 1 - 0.5 * REBOND_ETIREMENT * air + 0.5 * REBOND_ECRASEMENT * (avant + 0.7 * apres)
		else
			local depuis = cycle - REBOND_DUREE
			local k = math.exp(-FREMISSEMENT_AMORTISSEMENT * depuis)
				* math.sin(2 * math.pi * depuis / FREMISSEMENT_PERIODE)
			sy *= 1 - FREMISSEMENT_AMPLITUDE * k
			sxz *= 1 + 0.5 * FREMISSEMENT_AMPLITUDE * k
		end
	end
	local coup = e.depuisCoup
	if coup ~= nil and coup < RECUL_DUREE then
		local k = math.sin(math.pi * coup / RECUL_DUREE)
		rx += RECUL_ANGLE * k
		sy *= 1 - RECUL_ECRASEMENT * k
		sxz *= 1 + RECUL_ECRASEMENT * 0.5 * k
	end
	local racine = pose.Racine
	local somme: Transform = {
		x = if racine then racine.x else nil,
		y = (if racine then racine.y or 0 else 0) + y,
		z = if racine then racine.z else nil,
		rx = (if racine then racine.rx or 0 else 0) + rx,
		ry = (if racine then racine.ry or 0 else 0) + ry,
		rz = (if racine then racine.rz or 0 else 0) + rz,
	}
	local sortie: Types.Pose = table.clone(pose)
	sortie.Racine = somme
	return sortie, { x = base.x * sxz, y = base.y * sy, z = base.z * sxz }
end

return VieStatique
