--!strict
-- Gestes d'animaux, ajoutés par-dessus la pose du morphotype : brouter, lever la tête (alerte), picorer, s'envoler,
-- nager en surface. (La fuite au galop est l'allure « fuite » de poses/Quadrupede.) Ne remplace rien : ce module
-- ajoute des décalages aux articulations qui existent déjà dans squelettes.lua (Cou, Tete, Machoire, Poitrine,
-- Corps, Aile...), ou à « Racine » pour un modèle statique. Sans API Roblox, calculé seulement à distance proche.
-- Repère : l'avant est -Z ; rx positif lève le museau (donc rx négatif baisse la tête).

local Types = require("../../data/monstres/types")

type Transform = Types.Transform
type Pose = Types.Pose
type Echelle = Types.Echelle

export type Famille = "brouter" | "picorer"

export type Entree = {
	famille: Famille?, -- geste du repos
	envol: boolean?, -- l'oiseau décolle à la course
	nage: boolean?, -- nage quand dansEau
	morphotype: string,
	cle: string, -- animation en cours : repos, marche, course, reaction<n>, m1<n>, mort...
	horloge: number, -- secondes du monstre
	depuisEtat: number, -- secondes depuis le début de l'état en cours (marche, course)
	cycles: number, -- foulées cumulées
	phase: number, -- 0 à 1, propre à l'individu
	statique: boolean, -- modèle sans articulations : seul « Racine » bouge
	dansEau: boolean?, -- le monstre est dans l'eau (nager)
	alerte: boolean?, -- attribut Alerte du serveur : un joueur approche, l'animal lève la tête et guette au lieu de brouter
}

local Gestes = {}

local NEUTRE: Echelle = { x = 1, y = 1, z = 1 }

local TAU = 2 * math.pi

-- Brouter : un cycle de BROUTE_PERIODE secondes ; la tête descend, mâche, puis se lève en alerte et balaie du regard.
local BROUTE_PERIODE = 12
local BROUTE_BAISSE = 1.3 -- s : durée de la descente de la tête
local BROUTE_MACHE_FIN = 6.8 -- s : fin de la mastication
local BROUTE_LEVE = 0.45 -- s : la tête se lève d'un coup (alerte)
local BROUTE_ALERTE_FIN = 9.2 -- s : fin de l'alerte (regard qui balaie), puis retour au repos
local BROUTE_RETOUR = 0.8 -- s : retour de la tête au repos
local BROUTE_COU = -0.75 -- rad : cou baissé
local BROUTE_TETE = -0.35 -- rad : tête baissée par-dessus le cou
local BROUTE_POITRINE = -0.1 -- rad : le buste se penche, les épaules s'abaissent
local BROUTE_MACHOIRE = -0.16 -- rad : amplitude d'ouverture de la mâchoire
local BROUTE_CADENCE = 2.4 -- coups de mâchoire par seconde
local ALERTE_COU = 0.3 -- rad : cou dressé
local ALERTE_BALAYAGE = 0.35 -- balayages complets du regard par seconde, en alerte
local ALERTE_REGARD = 0.55 -- rad : balayage de la tête de chaque côté
local STATIQUE_REVERENCE = 0.18 -- rad : un modèle d'un bloc se penche en entier au lieu de baisser la tête

-- Picorer : séries de coups de bec (corps et tête piquent) puis la tête se redresse et regarde.
local PICORE_PERIODE = 7
local PICORE_COUPS = 4 -- coups par série
local PICORE_COUP = 0.5 -- s par coup de bec
local PICORE_CORPS = -0.55 -- rad : le corps bascule vers l'avant
local PICORE_TETE = -0.45 -- rad
local PICORE_GUET_FIN = 5.2 -- s : fin du regard autour (après la série)
local PICORE_REGARD = 0.7 -- rad

-- S'envoler : à la course, un oiseau de terre décolle (montée sur ENVOL_DUREE secondes) en battant des ailes.
local ENVOL_DUREE = 1.1 -- s
local ENVOL_HAUTEUR = 0.9 -- part de la hauteur de l'oiseau
local ENVOL_TANGAGE = 0.4 -- rad : le museau se lève au décollage
local ENVOL_BATTEMENT = 6.5 -- battements par seconde
local ENVOL_AILE = 0.85 -- rad
local ENVOL_SERRES = -0.9 -- rad : serres repliées

-- Nager : le corps s'enfonce jusqu'au dos, tête haute, les pattes pagayent doucement.
local NAGE_ENFONCEMENT = -0.28 -- part de la hauteur
local NAGE_TETE = 0.25 -- rad : museau relevé
local NAGE_CADENCE = 1.3 -- cycles par seconde
local NAGE_PAGAIE = 0.5 -- rad
local NAGE_ROULIS = 0.05 -- rad

local function lisse(x: number): number
	local u = math.clamp(x, 0, 1)
	return u * u * (3 - 2 * u)
end

-- Ajoute un décalage à une articulation (sur une copie : la pose reçue n'est jamais modifiée).
local function ajoute(pose: Pose, nom: string, d: Transform)
	local t = pose[nom]
	pose[nom] = {
		x = ((t and t.x) or 0) + (d.x or 0),
		y = ((t and t.y) or 0) + (d.y or 0),
		z = ((t and t.z) or 0) + (d.z or 0),
		rx = ((t and t.rx) or 0) + (d.rx or 0),
		ry = ((t and t.ry) or 0) + (d.ry or 0),
		rz = ((t and t.rz) or 0) + (d.rz or 0),
	}
end

-- Courbes du cycle de broute : `bas` (tête au sol), `haut` (alerte), `regard` (-1 à 1), `mache` (0 à 1).
function Gestes.brouteur(t: number): (number, number, number, number)
	local bas, haut, regard, mache = 0, 0, 0, 0
	if t < BROUTE_MACHE_FIN then
		bas = lisse(t / BROUTE_BAISSE)
		mache = bas * lisse((BROUTE_MACHE_FIN - t) / 0.5)
	elseif t < BROUTE_MACHE_FIN + BROUTE_LEVE then
		bas = 1 - lisse((t - BROUTE_MACHE_FIN) / BROUTE_LEVE)
		haut = 1 - bas
	elseif t < BROUTE_ALERTE_FIN then
		haut = 1
		local u = (t - BROUTE_MACHE_FIN - BROUTE_LEVE)
			/ (BROUTE_ALERTE_FIN - BROUTE_MACHE_FIN - BROUTE_LEVE)
		regard = math.sin(TAU * u * 1.5) -- un côté, l'autre, puis retour
	elseif t < BROUTE_ALERTE_FIN + BROUTE_RETOUR then
		haut = 1 - lisse((t - BROUTE_ALERTE_FIN) / BROUTE_RETOUR)
	end
	return bas, haut, regard, mache
end

-- Brouter : seulement au repos, seulement pour un modèle qui a de quoi baisser la tête.
local function brouter(pose: Pose, e: Entree)
	if e.cle ~= "repos" then
		return
	end
	local t = (e.horloge + e.phase * BROUTE_PERIODE) % BROUTE_PERIODE
	local bas, haut, regard, mache = Gestes.brouteur(t)
	if e.alerte == true then
		-- Alerte : tête haute en continu, regard qui balaie de chaque côté, aucune mastication.
		bas, mache = 0, 0
		haut = 1
		regard = math.sin(TAU * ALERTE_BALAYAGE * (e.horloge + e.phase * BROUTE_PERIODE))
	end
	if bas == 0 and haut == 0 then
		return
	end
	if e.statique then
		ajoute(
			pose,
			"Racine",
			{ rx = -STATIQUE_REVERENCE * bas + 0.35 * STATIQUE_REVERENCE * haut }
		)
		return
	end
	local chaine = 0.5 + 0.5 * math.sin(TAU * BROUTE_CADENCE * t)
	ajoute(pose, "Poitrine", { rx = BROUTE_POITRINE * bas })
	ajoute(pose, "Cou", { rx = BROUTE_COU * bas + ALERTE_COU * haut })
	ajoute(pose, "Tete", {
		rx = BROUTE_TETE * bas - 0.12 * haut,
		ry = ALERTE_REGARD * regard + 0.06 * bas * math.sin(TAU * 0.7 * t),
	})
	ajoute(pose, "Machoire", { rx = BROUTE_MACHOIRE * mache * chaine })
end

-- Picorer : au repos, un oiseau qui marche sur le sol (Corps et Tete existent dans le squelette Volant).
local function picorer(pose: Pose, e: Entree)
	if e.cle ~= "repos" then
		return
	end
	local t = (e.horloge + e.phase * PICORE_PERIODE) % PICORE_PERIODE
	local serie = PICORE_COUPS * PICORE_COUP
	local coup, regard = 0, 0
	if e.alerte == true then
		-- Alerte : plus de piqué, la tête guette de chaque côté.
		regard = math.sin(TAU * ALERTE_BALAYAGE * (e.horloge + e.phase * PICORE_PERIODE))
	elseif t < serie then
		local u = (t % PICORE_COUP) / PICORE_COUP
		-- Piqué rapide (premier tiers), remontée plus lente.
		coup = if u < 0.33 then lisse(u / 0.33) else 1 - lisse((u - 0.33) / 0.67)
	elseif t < PICORE_GUET_FIN then
		regard = math.sin(TAU * (t - serie) / (PICORE_GUET_FIN - serie) * 1.5)
	end
	if coup == 0 and regard == 0 then
		return
	end
	if e.statique then
		ajoute(
			pose,
			"Racine",
			{ rx = PICORE_CORPS * 0.6 * coup, ry = PICORE_REGARD * 0.5 * regard }
		)
		return
	end
	ajoute(pose, "Corps", { rx = PICORE_CORPS * coup, y = -0.03 * coup })
	ajoute(pose, "Tete", { rx = PICORE_TETE * coup, ry = PICORE_REGARD * regard })
end

-- S'envoler : à la course (la fuite), l'oiseau de terre quitte le sol.
local function envol(pose: Pose, e: Entree)
	if e.cle ~= "course" then
		return
	end
	local k = lisse(e.depuisEtat / ENVOL_DUREE)
	local aile = ENVOL_AILE * math.sin(TAU * ENVOL_BATTEMENT * e.horloge) * math.min(1, 0.4 + k)
	ajoute(pose, "Racine", { y = ENVOL_HAUTEUR * k, rx = ENVOL_TANGAGE * 4 * k * (1 - k) })
	if e.statique then
		return
	end
	ajoute(pose, "AileG", { rz = -aile })
	ajoute(pose, "AileD", { rz = aile })
	ajoute(pose, "BoutAileG", { rz = -0.5 * aile })
	ajoute(pose, "BoutAileD", { rz = 0.5 * aile })
	ajoute(pose, "SerreG", { rx = ENVOL_SERRES * k })
	ajoute(pose, "SerreD", { rx = ENVOL_SERRES * k })
end

-- Nager en surface : marche et course deviennent une nage ; au repos, le corps flotte.
local function nager(pose: Pose, e: Entree)
	if e.cle == "mort" then
		return
	end
	local mouvement = e.cle == "marche" or e.cle == "course"
	local c = TAU * NAGE_CADENCE * e.horloge
	ajoute(pose, "Racine", {
		y = NAGE_ENFONCEMENT + 0.012 * math.sin(c * 0.5),
		rz = NAGE_ROULIS * math.sin(c),
	})
	if e.statique then
		return
	end
	ajoute(pose, "Cou", { rx = NAGE_TETE })
	if mouvement then
		-- Pagaie : pattes en opposition de phase (diagonales), pliées par le haut.
		local p = NAGE_PAGAIE * math.sin(c)
		ajoute(pose, "EpauleAvG", { rx = p })
		ajoute(pose, "EpauleAvD", { rx = -p })
		ajoute(pose, "HancheArG", { rx = -p })
		ajoute(pose, "HancheArD", { rx = p })
	end
end

-- Ajoute le geste de la famille à la pose. Renvoie une nouvelle pose (la table reçue n'est pas modifiée) et l'échelle.
function Gestes.ajouter(pose: Pose, echelle: Echelle?, e: Entree): (Pose, Echelle)
	local base: Echelle = echelle or NEUTRE
	if e.cle == "mort" then
		return pose, base
	end
	local sortie: Pose = table.clone(pose)
	if e.famille == "brouter" then
		brouter(sortie, e)
	elseif e.famille == "picorer" then
		picorer(sortie, e)
	end
	if e.envol == true then
		envol(sortie, e)
	end
	if e.nage == true and e.dansEau == true then
		nager(sortie, e)
	end
	return sortie, base
end

-- Vrai si le geste, à cet instant, rend inutile de poser le monstre au sol (nage, envol).
function Gestes.quitteLeSol(e: Entree): boolean
	return (e.nage == true and e.dansEau == true) or (e.envol == true and e.cle == "course")
end

return Gestes
