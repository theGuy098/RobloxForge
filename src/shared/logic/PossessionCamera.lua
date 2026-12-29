--!strict
-- À qui est la caméra pendant un geste d'ouverture ? Un seul propriétaire à la fois : le geste la prend, la rend, et
-- s'efface devant une cinématique. Logique pure (aucun service Roblox, le temps est passé en paramètre) ; la lecture
-- et l'écriture de la vraie caméra sont dans client/controllers/CameraGeste.
--
-- Phases : libre → attente → tenue → retour → libre, et « cedee » quand une autre scène l'a prise.

local PossessionCamera = {}

export type Phase = "libre" | "attente" | "tenue" | "retour" | "cedee"

export type Possession = {
	phase: Phase,
	debut: number, -- instant où la caméra part (tenue), ou commence à revenir (retour)
	duree: number, -- durée du trajet vers les yeux (s)
	de: number, -- avancée au départ du trajet en cours
	k: number, -- avancée affichée : 0 la caméra du joueur, 1 les yeux du personnage
}

export type Contexte = {
	cinematique: boolean, -- une autre scène a besoin de la caméra (cinématique, ouverture, menu titre, dialogue)
	scriptable: boolean, -- CameraType vaut Scriptable
	chezNous: boolean, -- la caméra est encore là où le geste l'a posée à l'image d'avant
	vivant: boolean, -- même personnage, en vie
}

-- "rien" : ne pas toucher ; "prendre" : noter la caméra du joueur, puis écrire ; "ecrire" : écrire l'avancée `k` ;
-- "rendre" : remettre CameraType et CFrame notés ; "ceder" : tout lâcher sans toucher à la caméra.
export type Action = "rien" | "prendre" | "ecrire" | "rendre" | "ceder"

-- Retour à la caméra du joueur quand l'interface se ferme (s).
PossessionCamera.RETOUR = 0.25

function PossessionCamera.creer(): Possession
	return { phase = "libre", debut = 0, duree = 0, de = 0, k = 0 }
end

local function doux(a: number): number
	a = math.clamp(a, 0, 1)
	return a * a * (3 - 2 * a)
end

-- La caméra est-elle entre nos mains (elle doit donc être rendue) ?
function PossessionCamera.tenue(p: Possession): boolean
	return p.phase == "tenue" or p.phase == "retour"
end

local function permis(ctx: Contexte): boolean
	return ctx.vivant and not ctx.cinematique and not ctx.scriptable
end

-- Demande la caméra : elle partira dans `attente` secondes et arrivera `duree` secondes plus tard. Pendant un retour,
-- elle repart d'où elle est : la caméra du joueur reste celle qui a été notée la première fois.
function PossessionCamera.demander(p: Possession, now: number, attente: number, duree: number)
	if p.phase == "cedee" then
		return
	end
	p.duree = math.max(duree, 1e-3)
	p.de = p.k
	p.debut = now
	if PossessionCamera.tenue(p) then
		p.phase = "tenue"
	else
		p.phase = "attente"
		p.debut = now + math.max(0, attente)
	end
end

-- Fermeture normale : retour doux.
function PossessionCamera.relacher(p: Possession, now: number)
	if p.phase == "attente" then
		p.phase = "libre"
	elseif p.phase == "tenue" then
		p.phase, p.debut, p.de = "retour", now, p.k
	end
end

-- Coup, mort, erreur : fin dans la même image. Renvoie l'action à faire tout de suite.
function PossessionCamera.couper(p: Possession): Action
	local tenait = PossessionCamera.tenue(p)
	if p.phase ~= "cedee" then
		p.phase, p.k = "libre", 0
	end
	return if tenait then "rendre" else "rien"
end

-- Une image. Renvoie ce que l'appelant doit faire de la caméra.
function PossessionCamera.pas(p: Possession, now: number, ctx: Contexte): Action
	if p.phase == "libre" then
		return "rien"
	end
	if p.phase == "attente" then
		if now < p.debut then
			return "rien"
		end
		if not permis(ctx) then
			p.phase = "libre"
			return "rien"
		end
		p.phase, p.debut, p.de, p.k = "tenue", now, 0, 0
		return "prendre"
	end
	if p.phase == "cedee" then
		if not ctx.scriptable then
			p.phase = "libre"
		elseif not ctx.cinematique and ctx.chezNous then
			-- La scène est finie et a rendu ce qu'elle avait trouvé : notre caméra fixe. Personne d'autre ne la rendra.
			p.phase, p.k = "libre", 0
			return "rendre"
		end
		return "rien"
	end
	if ctx.cinematique or not ctx.scriptable or not ctx.chezNous then
		p.k = 0
		p.phase = if ctx.scriptable then "cedee" else "libre"
		return "ceder"
	end
	if not ctx.vivant then
		return PossessionCamera.couper(p)
	end
	if p.phase == "retour" then
		local a = (now - p.debut) / PossessionCamera.RETOUR
		if a >= 1 or p.de <= 0 then
			return PossessionCamera.couper(p)
		end
		p.k = p.de * (1 - doux(a))
		return "ecrire"
	end
	p.k = p.de + (1 - p.de) * doux((now - p.debut) / p.duree)
	return "ecrire"
end

---------------------------------------------------------------------------------------------------
-- Cadrage : des yeux du personnage vers ce qu'il tient. Studs, repère au choix (monde ou personnage).

export type Vue = {
	debut: number, -- instant du geste où la caméra part (s)
	fin: number, -- instant où elle est aux yeux
	cible: string, -- "marque" (avant-bras gauche) ou "mains" (milieu des deux mains)
	bas: number, -- angle (degrés) sous le milieu de l'écran où tombe la cible
	recul: number, -- distance reculée des yeux (studs, à l'échelle 1) : 0 colle au visage
	avancee: number, -- fin du geste : la caméra avance encore d'autant (studs)
}

-- Des yeux par rapport au centre de la tête (studs, à l'échelle 1).
local YEUX_AVANT, YEUX_HAUT = 0.55, 0.15
-- La caméra ne se prend pas si le joueur regarde son personnage de face : elle ferait un demi-tour en 0,3 s.
PossessionCamera.FACE = -0.45

-- Ce que le joueur voit de son propre corps, selon la distance entre la caméra et le centre de sa tête (studs, à
-- l'échelle 1) : la tête et ses accessoires s'effacent les premiers ; puis le buste, seulement devant la marque (sinon il
-- cache le bras). Les bras restent toujours là.
PossessionCamera.TETE_CACHEE, PossessionCamera.BUSTE_CACHE = 3, 1.4
local FONDU_CORPS = 1 -- distance sur laquelle un membre s'efface

function PossessionCamera.efface(distance: number, seuil: number): number
	return math.clamp(1 - (distance - seuil) / FONDU_CORPS, 0, 1)
end

-- Renvoie la position de la caméra et sa direction (unitaire). `avant`, `haut` : axes du personnage ; `a` : part de
-- l'avancée finale (0 à 1).
function PossessionCamera.cadrer(
	tete: vector,
	avant: vector,
	haut: vector,
	cible: vector,
	echelle: number,
	vue: Vue,
	a: number
): (vector, vector)
	local oeil = tete + avant * (YEUX_AVANT * echelle) + haut * (YEUX_HAUT * echelle)
	local vers = vector.normalize(cible - oeil)
	-- Le haut de l'image reste dans le plan vertical du regard.
	local dessus = haut - vers * vector.dot(haut, vers)
	if vector.magnitude(dessus) < 1e-3 then
		dessus = avant
	end
	dessus = vector.normalize(dessus)
	local angle = math.rad(vue.bas)
	local regard = vector.normalize(vers * math.cos(angle) + dessus * math.sin(angle))
	return oeil - regard * (vue.recul * echelle) + vers * (vue.avancee * echelle * doux(a)), regard
end

-- Vrai si la caméra peut glisser vers les yeux sans demi-tour. `camera`, `avant` : directions à plat ou non.
function PossessionCamera.accessible(camera: vector, avant: vector): boolean
	local a = vector.create(camera.x, 0, camera.z)
	local b = vector.create(avant.x, 0, avant.z)
	if vector.magnitude(a) < 1e-3 or vector.magnitude(b) < 1e-3 then
		return true
	end
	return vector.dot(vector.normalize(a), vector.normalize(b)) >= PossessionCamera.FACE
end

-- Place d'un point à l'écran pour une caméra donnée, ou nil s'il est derrière. `champ` : FieldOfView (degrés, vertical).
function PossessionCamera.projeter(
	point: vector,
	oeil: vector,
	regard: vector,
	champ: number,
	largeur: number,
	hauteur: number
): (number?, number?)
	local droite = vector.cross(regard, vector.create(0, 1, 0))
	if vector.magnitude(droite) < 1e-4 then
		return largeur / 2, hauteur / 2
	end
	droite = vector.normalize(droite)
	local dessus = vector.cross(droite, regard)
	local d = point - oeil
	local z = vector.dot(d, regard)
	if z <= 1e-3 then
		return nil, nil
	end
	local f = hauteur / 2 / math.tan(math.rad(champ) / 2)
	return largeur / 2 + vector.dot(d, droite) / z * f, hauteur / 2 - vector.dot(d, dessus) / z * f
end

return PossessionCamera
