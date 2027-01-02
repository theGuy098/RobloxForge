--!strict
-- Fabrique des fiches de boss jouées par shared/logic/DungeonBoss : zones au sol et mise en forme.
-- Repère d'une zone : x = droite du boss, z = devant, à partir de l'ancre ("boss" ou "joueur", visé à l'annonce).
-- `delay` : secondes après la première vague ; chaque vague garde son préavis entier.

local Formes = {}

export type Forme = { [string]: any }

function Formes.disque(ancre: string, x: number, z: number, rayon: number, delai: number?): Forme
	return { kind = "circle", ancre = ancre, x = x, z = z, radius = rayon, delay = delai or 0 }
end

function Formes.anneau(ancre: string, interieur: number, exterieur: number, delai: number?): Forme
	return {
		kind = "ring",
		ancre = ancre,
		x = 0,
		z = 0,
		inner = interieur,
		outer = exterieur,
		delay = delai or 0,
	}
end

-- `cap` : degrés depuis le devant du boss, vers sa droite.
local function direction(cap: number): (number, number)
	local angle = math.rad(cap)
	return math.sin(angle), math.cos(angle)
end

function Formes.cone(cap: number, ouverture: number, portee: number, delai: number?): Forme
	local dx, dz = direction(cap)
	return {
		kind = "cone",
		ancre = "boss",
		x = 0,
		z = 0,
		dirX = dx,
		dirZ = dz,
		radius = portee,
		angle = ouverture,
		delay = delai or 0,
	}
end

-- Bande qui part du point (x, z) dans la direction `cap`.
function Formes.bande(
	x: number,
	z: number,
	cap: number,
	largeur: number,
	longueur: number,
	delai: number?,
	ancre: string?
): Forme
	local dx, dz = direction(cap)
	return {
		kind = "line",
		ancre = ancre or "boss",
		x = x,
		z = z,
		dirX = dx,
		dirZ = dz,
		width = largeur,
		length = longueur,
		delay = delai or 0,
	}
end

-- Seuils de PV des phases, selon leur nombre.
local SEUILS = { [2] = { 1, 0.5 }, [3] = { 1, 0.66, 0.33 }, [4] = { 1, 0.75, 0.5, 0.25 } }
local CADENCE = { 1, 1.1, 1.2, 1.3 }

-- `fiche.attaques` : { id, fr, en, preavis, geste, son, degats (part des PV), formes, parry?, push?, danger? }.
-- `fiche.phases` : { attaques = { ids }, fr, en } (2 à 4). Les textes restent dans la fiche (data/textes).
function Formes.boss(fiche: any): any
	local prefixe = "boss_" .. fiche.id
	local textes = { fr = {} :: { [string]: string }, en = {} :: { [string]: string } }
	local skills: { [string]: any } = {}
	for _, attaque in fiche.attaques do
		local cle = `{prefixe}_{attaque.id}`
		textes.fr[cle], textes.en[cle] = attaque.fr, attaque.en
		skills[attaque.id] = {
			id = attaque.id,
			name = cle,
			windup = attaque.preavis,
			gesture = attaque.geste,
			sound = attaque.son,
			damage = attaque.degats,
			parry = attaque.parry == true,
			push = attaque.push,
			danger = attaque.danger,
			shapes = attaque.formes,
		}
	end
	local phases: { any } = {}
	local nombre = #fiche.phases
	for index, phase in fiche.phases do
		local cle = `{prefixe}_phase{index}`
		textes.fr[cle], textes.en[cle] = phase.fr, phase.en
		phases[index] = {
			from = assert(SEUILS[nombre], "de 2 à 4 phases")[index],
			attacks = phase.attaques,
			attackSpeed = CADENCE[index],
			transition = if index == 1 then 0 else 3,
			enrageAfter = if index == nombre then 120 else nil,
			enrageDamage = if index == nombre then 1.15 else nil,
			announce = cle,
		}
	end
	-- Un boss sans modèle n'a pas encore de nom dans les textes du jeu : la fiche le donne (`nom`).
	local nameKey = "monster_" .. (fiche.species or fiche.id)
	if fiche.nom ~= nil then
		textes.fr[nameKey], textes.en[nameKey] = fiche.nom.fr, fiche.nom.en
	end
	return {
		id = fiche.id,
		species = fiche.species,
		nameKey = nameKey,
		niveau = fiche.niveau,
		healthSeconds = fiche.secondes,
		speed = fiche.vitesse,
		rest = fiche.repos,
		phases = phases,
		skills = skills,
		textes = textes,
	}
end

return Formes
