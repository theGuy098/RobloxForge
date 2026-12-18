--!strict
-- Télégraphie des attaques de boss : zones d'alerte au sol (cercle, anneau, cône, ligne) avec une
-- annonce de durée équitable. Logique pure (aucune API Roblox), temps et réglages fournis par l'appelant.
--
-- Repère : plan (x, z) vu d'en haut. Chaque forme a une origine (x, z). Les formes orientées ont une
-- direction (dirX, dirZ) de longueur quelconque (normalisée ici). Les bords comptent comme « dedans ».

export type Kind = "circle" | "ring" | "cone" | "line"

-- Un champ est utilisé selon le genre de forme : radius (cercle, cône), inner/outer (anneau),
-- dirX/dirZ/angle/radius (cône, en degrés d'ouverture totale), dirX/dirZ/length/width (ligne).
-- `delay` (optionnel) : décalage en secondes du moment où cette zone frappe, après le premier impact.
export type Shape = {
	kind: Kind,
	x: number,
	z: number,
	radius: number?,
	inner: number?,
	outer: number?,
	dirX: number?,
	dirZ: number?,
	angle: number?,
	length: number?,
	width: number?,
	delay: number?,
}

export type Point = { x: number, z: number }

export type Telegraph = {
	shape: Shape,
	windup: number,
	startedAt: number,
	danger: string,
	color: { number },
	pattern: string,
}

export type AttackDef = {
	kind: string,
	windup: number,
	shapes: { Shape },
}

local Telegraph = {}

-- Catégories d'attaque : durée minimale d'annonce, sur clavier et souris.
-- « leger » : coup rapide (M1, petite zone) ; « lourd » : geste ample (charge, zone de boss).
local MIN_WINDUP: { [string]: number } = {
	leger = 0.6,
	lourd = 0.9,
}

-- Sur écran tactile, le joueur met plus de temps à repérer la zone et à sortir du doigt.
local TOUCH_MARGIN = 0.25

-- Tolérance numérique pour que les bords exacts restent dans la zone malgré les arrondis flottants.
local EPSILON = 1e-9

-- Niveaux de danger : couleurs de la palette Okabe-Ito (lisible en daltonisme), et motif obligatoire
-- pour qu'un niveau ne repose jamais sur la seule couleur.
local DANGERS: { [string]: { color: { number }, pattern: string } } = {
	jaune = { color = { 240, 228, 66 }, pattern = "dotted" },
	orange = { color = { 230, 159, 0 }, pattern = "striped" },
	rouge = { color = { 213, 94, 0 }, pattern = "solid" },
}
local DEFAULT_DANGER = "orange"

local KINDS: { [string]: boolean } = { circle = true, ring = true, cone = true, line = true }

local function isFinite(value: any): boolean
	-- NaN ne vaut pas lui-même ; l'infini dépasse les bornes finies.
	return type(value) == "number" and value == value and value > -math.huge and value < math.huge
end

local function isPositive(value: any): boolean
	return isFinite(value) and value > 0
end

-- Longueur d'un vecteur (dx, dz) ; 0 si le vecteur est nul.
local function norm(dx: number, dz: number): number
	return math.sqrt(dx * dx + dz * dz)
end

-- Valeur minimale d'annonce pour une catégorie. Une catégorie inconnue est une erreur de données.
function Telegraph.minWindup(attackKind: string, isTouch: boolean): number
	local base = MIN_WINDUP[attackKind]
	assert(base ~= nil, "catégorie d'attaque inconnue : " .. tostring(attackKind))
	return base + (if isTouch then TOUCH_MARGIN else 0)
end

-- Liste des défauts d'une forme (vide si elle est correcte). Les messages sont en français.
function Telegraph.shapeProblems(shape: Shape): { string }
	local problems: { string } = {}
	if not KINDS[shape.kind] then
		table.insert(problems, "genre de forme inconnu : " .. tostring(shape.kind))
		return problems
	end
	if not isFinite(shape.x) or not isFinite(shape.z) then
		table.insert(problems, "origine de la forme non finie")
	end
	if shape.delay ~= nil and (not isFinite(shape.delay) or shape.delay < 0) then
		table.insert(problems, "décalage négatif ou non fini")
	end
	local kind = shape.kind
	if kind == "circle" then
		if not isPositive(shape.radius) then
			table.insert(problems, "cercle sans rayon positif")
		end
	elseif kind == "ring" then
		if not isFinite(shape.inner) or (shape.inner :: number) < 0 then
			table.insert(problems, "anneau au rayon intérieur invalide")
		elseif not isFinite(shape.outer) or (shape.outer :: number) <= (shape.inner :: number) then
			table.insert(problems, "anneau dont le rayon extérieur ne dépasse pas l'intérieur")
		end
	elseif kind == "cone" then
		if not isPositive(shape.radius) then
			table.insert(problems, "cône sans portée positive")
		end
		local angle = shape.angle
		if not isFinite(angle) or (angle :: number) <= 0 or (angle :: number) > 360 then
			table.insert(problems, "cône dont l'ouverture n'est pas dans ]0, 360]")
		end
		if norm(shape.dirX or 0, shape.dirZ or 0) < EPSILON then
			table.insert(problems, "cône sans direction")
		end
	elseif kind == "line" then
		if not isPositive(shape.length) then
			table.insert(problems, "ligne sans longueur positive")
		end
		if not isPositive(shape.width) then
			table.insert(problems, "ligne sans largeur positive")
		end
		if norm(shape.dirX or 0, shape.dirZ or 0) < EPSILON then
			table.insert(problems, "ligne sans direction")
		end
	end
	return problems
end

-- Construit une zone d'alerte. `params` contient les champs de la forme (sans `kind`).
-- `options` (facultatif) : startedAt (instant du début, 0 par défaut), danger ("jaune", "orange",
-- "rouge"). Lève une erreur si la forme ou la durée sont invalides : c'est une donnée à corriger.
function Telegraph.make(
	kind: Kind,
	params: { [string]: any },
	windupSeconds: number,
	options: { startedAt: number?, danger: string? }?
): Telegraph
	assert(isPositive(windupSeconds), "durée d'annonce invalide : " .. tostring(windupSeconds))
	local shape = table.clone(params) :: any
	shape.kind = kind
	local problems = Telegraph.shapeProblems(shape :: Shape)
	assert(#problems == 0, problems[1])

	local danger = (options and options.danger) or DEFAULT_DANGER
	local level = DANGERS[danger]
	assert(level ~= nil, "niveau de danger inconnu : " .. tostring(danger))
	local startedAt = (options and options.startedAt) or 0
	assert(isFinite(startedAt), "instant de début non fini")

	return {
		shape = shape :: Shape,
		windup = windupSeconds,
		startedAt = startedAt,
		danger = danger,
		color = table.clone(level.color),
		pattern = level.pattern,
	}
end

-- Avancement de l'annonce, de 0 (début) à 1 (l'attaque frappe). Borné : jamais hors de [0, 1].
function Telegraph.progress(telegraph: Telegraph, now: number): number
	if not isFinite(now) then
		return 0
	end
	return math.clamp((now - telegraph.startedAt) / telegraph.windup, 0, 1)
end

-- Vrai si le point est dans la forme, bords compris. Les positions sont celles du plan (x, z).
function Telegraph.contains(shape: Shape, point: Point): boolean
	local vx = point.x - shape.x
	local vz = point.z - shape.z
	local kind = shape.kind

	if kind == "circle" then
		return norm(vx, vz) <= (shape.radius :: number) + EPSILON
	elseif kind == "ring" then
		local distance = norm(vx, vz)
		return distance >= (shape.inner :: number) - EPSILON
			and distance <= (shape.outer :: number) + EPSILON
	elseif kind == "cone" then
		local distance = norm(vx, vz)
		if distance > (shape.radius :: number) + EPSILON then
			return false
		end
		-- Le centre du cône est toujours dedans ; sinon on compare l'angle à la demi-ouverture.
		if distance < EPSILON then
			return true
		end
		local dirLength = norm(shape.dirX or 0, shape.dirZ or 0)
		local cosine = (vx * (shape.dirX or 0) + vz * (shape.dirZ or 0)) / (distance * dirLength)
		local halfAngle = math.rad((shape.angle :: number) / 2)
		return cosine >= math.cos(halfAngle) - EPSILON
	end

	-- Ligne : un rectangle qui part de l'origine dans la direction, centré sur son axe.
	local dirLength = norm(shape.dirX or 0, shape.dirZ or 0)
	local ux = (shape.dirX or 0) / dirLength
	local uz = (shape.dirZ or 0) / dirLength
	local along = vx * ux + vz * uz
	local lateral = -vx * uz + vz * ux
	return along >= -EPSILON
		and along <= (shape.length :: number) + EPSILON
		and math.abs(lateral) <= (shape.width :: number) / 2 + EPSILON
end

-- Liste des défauts d'une attaque : catégorie connue, annonce suffisante sur le type d'appareil,
-- et formes correctes. Une liste vide signifie que l'attaque est jouable équitablement.
function Telegraph.validate(attackDef: AttackDef, isTouch: boolean): { string }
	local problems: { string } = {}
	if MIN_WINDUP[attackDef.kind] == nil then
		table.insert(problems, "catégorie d'attaque inconnue : " .. tostring(attackDef.kind))
	end
	if not isPositive(attackDef.windup) then
		table.insert(problems, "durée d'annonce absente ou non positive")
	elseif MIN_WINDUP[attackDef.kind] ~= nil then
		local minimum = Telegraph.minWindup(attackDef.kind, isTouch)
		if attackDef.windup < minimum - EPSILON then
			local device = if isTouch then "tactile" else "clavier"
			table.insert(
				problems,
				`annonce de {attackDef.windup} s trop courte, minimum {minimum} s sur {device}`
			)
		end
	end
	if #attackDef.shapes == 0 then
		table.insert(problems, "aucune forme de zone")
	end
	for index, shape in attackDef.shapes do
		for _, problem in Telegraph.shapeProblems(shape) do
			table.insert(problems, `forme {index} : {problem}`)
		end
	end
	return problems
end

return Telegraph
