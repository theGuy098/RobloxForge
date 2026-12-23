--!strict
-- Géométrie du menu en rond de la marque (plan §20.4, R98) : où poser chaque bouton autour de la main.
-- Logique pure. Sur téléphone, le rond est posé près du pouce droit, jamais au milieu de l'écran ; sur
-- ordinateur, il est centré sur la main du personnage. Les noms sont écrits à l'extérieur du rond, à gauche
-- pour la moitié gauche et à droite pour la moitié droite : ils ne se touchent pas.

export type Slot = {
	-- Centre du bouton, dans le repère de la zone (px).
	x: number,
	y: number,
	-- -1 : nom à gauche du bouton ; 1 : nom à droite.
	side: number,
	-- Angle depuis le haut, dans le sens des aiguilles (degrés) : sert à l'ordre d'apparition.
	angle: number,
}
export type Layout = { cx: number, cy: number, radius: number, button: number, slots: { Slot } }

local RadialMenu = {}

RadialMenu.MIN_TARGET = 44
RadialMenu.LABEL_WIDTH = 98 -- px : « Personnage » en 16 px
RadialMenu.LABEL_HEIGHT = 24
RadialMenu.LABEL_GAP = 6
RadialMenu.MARGIN = 6

local BUTTON_TOUCH = 50
local BUTTON_MOUSE = 58
local RADIUS_MAX_TOUCH = 104
local RADIUS_MAX_MOUSE = 156
local BUTTON_GAP = 6
-- Au-delà, le pouce posé dans le coin bas droit n'atteint plus le bouton (px, ~65 mm sur un téléphone de
-- 844 px de large).
RadialMenu.THUMB_REACH = 390

-- Rayon minimal pour que `count` boutons ne se touchent pas (moitié à droite, moitié à gauche).
local function radiusFor(count: number, button: number): number
	local side = math.max(1, math.ceil(count / 2))
	-- Écart d'angle entre deux voisins d'un même côté, et entre les deux boutons du haut (un de chaque côté).
	local step = math.rad(180 / side)
	return (button + BUTTON_GAP) / (2 * math.sin(math.min(step, math.pi) / 2))
end

-- Place `count` boutons dans une zone de `width` x `height`. `anchorX`, `anchorY` : centre souhaité (la main
-- à l'écran), utilisé sur ordinateur seulement.
function RadialMenu.layout(
	count: number,
	width: number,
	height: number,
	touch: boolean,
	anchorX: number?,
	anchorY: number?
): Layout
	local button = if touch then BUTTON_TOUCH else BUTTON_MOUSE
	local limit = if touch then RADIUS_MAX_TOUCH else RADIUS_MAX_MOUSE
	local room = height / 2 - button / 2 - RadialMenu.MARGIN
	local radius = math.min(room, math.max(limit, radiusFor(count, button)))
	-- Écran trop bas pour le nombre de boutons : ils rétrécissent, jamais sous 44 px.
	while button > RadialMenu.MIN_TARGET and radiusFor(count, button) > radius do
		button -= 1
		room = height / 2 - button / 2 - RadialMenu.MARGIN
		radius = math.min(room, math.max(limit, radiusFor(count, button)))
	end

	-- Place totale d'un côté : rayon, demi-bouton, nom.
	local reach = radius
		+ button / 2
		+ RadialMenu.LABEL_GAP
		+ RadialMenu.LABEL_WIDTH
		+ RadialMenu.MARGIN
	local half = radius + button / 2 + RadialMenu.MARGIN
	local cx = if touch then width - reach else (anchorX or width / 2)
	-- Téléphone : au plus bas, le haut du rond reste ainsi à portée du pouce.
	local cy = if touch then height else (anchorY or height / 2)
	cx = math.clamp(cx, math.min(reach, width / 2), math.max(width - reach, width / 2))
	cy = math.clamp(cy, math.min(half, height / 2), math.max(height - half, height / 2))

	local right = math.ceil(count / 2)
	local slots: { Slot } = {}
	for index = 1, count do
		local onRight = index <= right
		local sideCount = if onRight then right else count - right
		-- À droite de haut en bas, puis à gauche de bas en haut : l'ordre suit les aiguilles d'une montre.
		local position = if onRight then index else index - right
		local angle = (position - 0.5) * 180 / sideCount + (if onRight then 0 else 180)
		local radians = math.rad(angle)
		table.insert(slots, {
			x = cx + math.sin(radians) * radius,
			y = cy - math.cos(radians) * radius,
			side = if onRight then 1 else -1,
			angle = angle,
		})
	end
	return { cx = cx, cy = cy, radius = radius, button = button, slots = slots }
end

-- Rectangle du nom d'un bouton : x0, y0, x1, y1.
function RadialMenu.labelRect(layout: Layout, slot: Slot): (number, number, number, number)
	local inner = slot.x + slot.side * (layout.button / 2 + RadialMenu.LABEL_GAP)
	local outer = inner + slot.side * RadialMenu.LABEL_WIDTH
	local top = slot.y - RadialMenu.LABEL_HEIGHT / 2
	return math.min(inner, outer), top, math.max(inner, outer), top + RadialMenu.LABEL_HEIGHT
end

-- Retard d'apparition d'un bouton (s) : le rond s'ouvre depuis le bas, vite. `total` borne l'ensemble.
function RadialMenu.delay(index: number, count: number, total: number): number
	if count <= 1 then
		return 0
	end
	return (index - 1) / (count - 1) * total
end

return RadialMenu
