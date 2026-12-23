--!strict
-- Disposition des boutons tactiles en paysage (logique pure, sans service Roblox).
-- Le pouce droit tient le gros bouton d'attaque dans le coin bas-droit ; esquive, compétences et
-- interaction forment des arcs concentriques autour de lui. Le mode gaucher miroite toute la
-- disposition. Chaque bouton est donné par une ancre (bord gauche ou droit, haut ou bas de l'écran)
-- et un décalage en pixels depuis ce bord : l'interface reste juste quelle que soit la taille réelle
-- de l'écran.

local TouchLayout = {}

export type Kind = "attack" | "skill" | "dodge" | "interact" | "menu"

export type Insets = { top: number, bottom: number, left: number, right: number }

export type Screen = { width: number, height: number, insets: Insets }

export type Button = {
	id: string,
	kind: Kind,
	-- 0 : ancré au bord gauche de l'écran, 1 : ancré au bord droit.
	anchorX: number,
	-- 0 : ancré au bord haut de l'écran, 1 : ancré au bord bas.
	anchorY: number,
	sizePx: number,
	-- Distance entre le bord d'ancrage de l'écran et le bord du bouton qui lui fait face.
	offsetX: number,
	offsetY: number,
}

-- Placement interne, dans le repère de la zone sûre et côté droit (le pouce est à droite).
type Placed = { id: string, kind: Kind, x: number, y: number, size: number }

-- Cible tactile minimale : 44 px. Le gros bouton vise 64 à 88 px.
TouchLayout.MIN_TARGET = 44
TouchLayout.ATTACK_MIN = 64
TouchLayout.ATTACK_MAX = 88
-- Nombre maximal de compétences affichées : la troisième est l'ultime.
TouchLayout.MAX_SKILLS = 3
-- Place gardée libre pour le bouton de saut de Roblox, dans le coin bas-droit. Estimation de la
-- réserve : à vérifier sur appareil. Elle ne concerne que le pouce droit.
TouchLayout.JUMP_RESERVE = 130
TouchLayout.SCALE_MIN = 0.8
TouchLayout.SCALE_MAX = 1.4

-- Le gros bouton suit la hauteur d'écran (environ un cinquième) pour rester proportionné au pouce.
local ATTACK_HEIGHT_SHARE = 0.2
-- Les autres boutons font 80 % de l'attaque, sans descendre sous la cible minimale.
local SECONDARY_RATIO = 0.8
-- Marge intérieure à la zone sûre : les boutons ne collent jamais aux bords.
local MARGIN = 24
-- Espace minimal entre deux boutons voisins : sans lui, deux pouces se trompent de cible.
local GAP = 10
local MENU_SIZE = 48
-- Arc de l'horizontale (à gauche du pouce) à la verticale (au-dessus du pouce).
local ARC_SPAN = math.pi / 2
local EPSILON = 1e-6

-- Une valeur absente ou non finie (NaN, infini) prend la valeur de repli.
local function finiteOr(value: number, fallback: number): number
	if value ~= value or value == math.huge or value == -math.huge then
		return fallback
	end
	return value
end

-- Interface tactile seulement si l'écran est tactile et qu'il n'y a pas de clavier (téléphone ou
-- tablette). La souris est ignorée à dessein : une tablette avec trackpad reste en mode tactile.
function TouchLayout.isTouchPrimary(
	touchEnabled: boolean,
	keyboardEnabled: boolean,
	_mouseEnabled: boolean
): boolean
	return touchEnabled and not keyboardEnabled
end

-- Nombre de boutons qu'un arc de ce rayon accueille sans que deux voisins se touchent.
local function ringCapacity(radius: number, spacing: number): number
	local count = 1
	while count < 16 do
		-- Écart angulaire entre deux voisins si l'on passe à count + 1 boutons sur l'arc.
		local step = ARC_SPAN / count
		if 2 * radius * math.sin(step / 2) < spacing then
			break
		end
		count += 1
	end
	return count
end

-- Angle du n-ième bouton d'un arc qui en compte `count`, répartis également et centrés si seul.
local function arcAngle(index: number, count: number): number
	if count == 1 then
		return ARC_SPAN / 2
	end
	return (index - 1) * ARC_SPAN / (count - 1)
end

-- Vrai si tous les boutons restent dans la zone et si aucun ne chevauche un autre (boutons ronds).
local function fits(list: { Placed }, width: number, height: number): boolean
	for index, item in list do
		if
			item.x < -EPSILON
			or item.y < -EPSILON
			or item.x + item.size > width + EPSILON
			or item.y + item.size > height + EPSILON
		then
			return false
		end
		local centerX = item.x + item.size / 2
		local centerY = item.y + item.size / 2
		for other = index + 1, #list do
			local neighbour = list[other]
			local dx = centerX - (neighbour.x + neighbour.size / 2)
			local dy = centerY - (neighbour.y + neighbour.size / 2)
			if math.sqrt(dx * dx + dy * dy) + EPSILON < (item.size + neighbour.size) / 2 then
				return false
			end
		end
	end
	return true
end

-- Place tous les boutons pour une taille d'attaque donnée, côté droit de la zone sûre.
local function place(
	attack: number,
	skills: number,
	width: number,
	height: number
): ({ Placed }, boolean)
	local secondary = math.max(TouchLayout.MIN_TARGET, math.round(attack * SECONDARY_RATIO))
	local spacing = secondary + GAP
	-- Centre du gros bouton : dans le coin bas-droit de la zone sûre, marge comprise.
	local centerX = width - MARGIN - attack / 2
	local centerY = height - MARGIN - attack / 2
	local list: { Placed } = {
		{
			id = "attack",
			kind = "attack",
			x = centerX - attack / 2,
			y = centerY - attack / 2,
			size = attack,
		},
	}
	-- Ordre stable : esquive, compétences, puis interaction. Les premiers prennent l'arc le plus proche.
	local order: { { id: string, kind: Kind } } = { { id = "dodge", kind = "dodge" } }
	for index = 1, skills do
		table.insert(order, { id = `skill{index}`, kind = "skill" })
	end
	table.insert(order, { id = "interact", kind = "interact" })

	-- Arcs concentriques : chaque anneau reçoit ce qu'il peut accueillir, le reste part sur le suivant.
	local radius = attack / 2 + GAP + secondary / 2
	local done = 0
	while done < #order do
		local count = math.min(ringCapacity(radius, spacing), #order - done)
		for slot = 1, count do
			local item = order[done + slot]
			local angle = arcAngle(slot, count)
			local x = centerX - radius * math.cos(angle)
			local y = centerY - radius * math.sin(angle)
			table.insert(list, {
				id = item.id,
				kind = item.kind,
				x = x - secondary / 2,
				y = y - secondary / 2,
				size = secondary,
			})
		end
		done += count
		radius += spacing
	end

	-- Menu : petit bouton dans le coin haut opposé au pouce. Il ne doit jamais rejoindre l'arc, qui
	-- peut monter haut sur les petits écrans.
	table.insert(list, {
		id = "menu",
		kind = "menu",
		x = MARGIN,
		y = MARGIN,
		size = MENU_SIZE,
	})
	return list, fits(list, width, height)
end

-- Calcule les boutons en pixels pour une zone donnée.
-- `skillCount` : nombre de compétences (0 à MAX_SKILLS). `scale` : préférence utilisateur
-- (bornée entre SCALE_MIN et SCALE_MAX). `leftHanded` : miroir de la disposition.
-- Renvoie une liste vide si la zone est inutilisable (dimensions absentes ou nulles).
function TouchLayout.compute(
	screen: Screen,
	skillCount: number,
	scale: number,
	leftHanded: boolean
): { Button }
	local width = finiteOr(screen.width, 0)
	local height = finiteOr(screen.height, 0)
	if width <= 0 or height <= 0 then
		return {}
	end

	local insets = screen.insets
	local top = math.max(0, finiteOr(insets.top, 0))
	local left = math.max(0, finiteOr(insets.left, 0))
	local right = math.max(0, finiteOr(insets.right, 0))
	-- La réserve du saut ne vaut que pour le pouce droit : le côté gauche n'a pas de bouton fixe.
	local bottom = math.max(0, finiteOr(insets.bottom, 0))
		+ (if leftHanded then 0 else TouchLayout.JUMP_RESERVE)

	local safeWidth = width - left - right
	local safeHeight = height - top - bottom
	if safeWidth <= 0 or safeHeight <= 0 then
		return {}
	end

	local skills = math.clamp(math.floor(finiteOr(skillCount, 0)), 0, TouchLayout.MAX_SKILLS)
	local factor = math.clamp(finiteOr(scale, 1), TouchLayout.SCALE_MIN, TouchLayout.SCALE_MAX)
	local attack = math.clamp(
		math.round(height * ATTACK_HEIGHT_SHARE * factor),
		TouchLayout.ATTACK_MIN,
		TouchLayout.ATTACK_MAX
	)

	-- Si la disposition déborde (petit écran, réserve du saut), on réduit l'attaque par pas de 2 px.
	-- Les autres boutons suivent, si bien que les proportions et les écarts restent cohérents.
	local placed, ok = place(attack, skills, safeWidth, safeHeight)
	while not ok and attack > TouchLayout.MIN_TARGET do
		attack = math.max(TouchLayout.MIN_TARGET, attack - 2)
		placed, ok = place(attack, skills, safeWidth, safeHeight)
	end
	if not ok then
		return {}
	end

	local anchorX = if leftHanded then 0 else 1
	local sideInset = if leftHanded then left else right
	local buttons: { Button } = {}
	for _, item in placed do
		-- Distance entre le bord du côté du pouce et le bouton, dans le repère de la zone sûre.
		local fromSide = safeWidth - (item.x + item.size)
		local fromBottom = safeHeight - (item.y + item.size)
		local button: Button = {
			id = item.id,
			kind = item.kind,
			anchorX = anchorX,
			anchorY = 1,
			sizePx = item.size,
			offsetX = math.round(sideInset + fromSide),
			offsetY = math.round(bottom + fromBottom),
		}
		if item.kind == "menu" then
			-- Le menu s'ancre au haut de l'écran, pas au bas.
			button.anchorY = 0
			button.offsetY = math.round(top + item.y)
		end
		table.insert(buttons, button)
	end
	return buttons
end

-- La marque : bouton du menu en rond, toujours au même endroit (coin haut opposé au pouce qui attaque), même quand
-- les boutons de combat sont cachés. Centre et diamètre en pixels de l'écran entier.
TouchLayout.MARK_SIZE = 56
function TouchLayout.mark(
	screen: Screen,
	leftHanded: boolean
): { x: number, y: number, size: number }
	local insets = screen.insets
	local size = TouchLayout.MARK_SIZE
	local fromSide = math.max(0, finiteOr(if leftHanded then insets.right else insets.left, 0))
	local x = fromSide + MARGIN / 2 + size / 2
	return {
		x = if leftHanded then finiteOr(screen.width, 0) - x else x,
		y = math.max(0, finiteOr(insets.top, 0)) + MARGIN / 2 + size / 2,
		size = size,
	}
end

return TouchLayout
