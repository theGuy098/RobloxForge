--!strict
-- Menu en rond autour de la main (plan directeur, §20.4 et §20.5) : placement des entrées, sélection à la souris, au
-- pouce, à la manette et au clavier, et déroulé d'ouverture (appui bref ou maintenu).
-- Logique pure : aucun service Roblox, le temps est passé en paramètre. L'affichage est dans client/ui/RadialMenuView.
--
-- Repère : pixels de l'écran, x vers la droite, y vers le bas. Angle 0 en haut, puis dans le sens des aiguilles d'une
-- montre, en degrés. La première entrée est toujours en haut.

local RadialMenu = {}

export type Insets = { top: number, bottom: number, left: number, right: number }
export type Screen = { width: number, height: number, insets: Insets }
export type Rect = { x: number, y: number, w: number, h: number }

export type Item = {
	index: number,
	x: number, -- centre
	y: number,
	size: number, -- diamètre
	angle: number,
	ring: number, -- 1 : anneau intérieur, 2 : anneau extérieur
	caption: Rect?, -- place du nom, si l'écran est assez grand
	align: string, -- "left" | "right" | "center" : côté du nom collé à l'entrée
}

export type Layout = {
	x: number, -- centre du menu
	y: number,
	items: { Item },
	radii: { number },
	itemSize: number,
	core: number, -- rayon libre au centre : nom de l'entrée visée, et zone d'annulation
	outer: number, -- rayon de tout le menu, entrées comprises
	captions: boolean,
}

export type Options = {
	itemSize: number?, -- diamètre souhaité ; réduit si l'écran est petit, jamais sous MIN_TARGET
	radius: number?, -- rayon souhaité du premier anneau
	captions: boolean?, -- noms autour des entrées (sinon : seulement au centre)
}

-- Cible minimale d'un doigt (plan directeur, §20.5).
RadialMenu.MIN_TARGET = 44
RadialMenu.MAX_ITEMS = 16
-- Écart minimal entre deux entrées, et marge avec le bord sûr de l'écran.
RadialMenu.GAP = 8
RadialMenu.MARGIN = 8
RadialMenu.CAPTION_WIDTH = 116
RadialMenu.CAPTION_HEIGHT = 20
-- Appui maintenu au-delà de cette durée (s) : relâcher choisit l'entrée visée. En deçà, le menu reste ouvert.
RadialMenu.HOLD = 0.25
-- Souris : le menu ignore le pointeur tant qu'il n'a pas bougé d'autant (pixels), car il s'ouvre n'importe où.
RadialMenu.WAKE = 10
-- Mouvement (pixels) qui vise une entrée quand la touche ou le doigt reste posé.
RadialMenu.FLICK = 26
-- Manette : inclinaison minimale du stick, et avance (degrés) qu'une voisine doit prendre pour être choisie.
RadialMenu.STICK_DEAD = 0.35
RadialMenu.STICK_STICKY = 5

local DEFAULT_SIZE, DEFAULT_RADIUS = 64, 128
local SIZE_STEP = 4
local CAPTION_GAP = 8
-- Place minimale du nom au centre, en rayon (pixels).
local MIN_CORE = 34
-- Part du centre où rien n'est visé.
local CORE_SHARE = 0.72

local function ringRadius(count: number, size: number, wanted: number): number
	local least = MIN_CORE + size / 2
	if count >= 2 then
		least = math.max(least, (size + RadialMenu.GAP) / (2 * math.sin(math.pi / count)))
	end
	return math.max(least, wanted)
end

local function polar(angle: number, radius: number): (number, number)
	local a = math.rad(angle)
	return math.sin(a) * radius, -math.cos(a) * radius
end

local function overlap(a: Rect, b: Rect): boolean
	return a.x < b.x + b.w and b.x < a.x + a.w and a.y < b.y + b.h and b.y < a.y + a.h
end

local function box(item: Item): Rect
	return { x = item.x - item.size / 2, y = item.y - item.size / 2, w = item.size, h = item.size }
end

-- Nom d'une entrée : vers l'extérieur de l'anneau, pour ne jamais couvrir une voisine.
local function captionFor(item: Item, cx: number, cy: number): (Rect, string)
	local w, h, half = RadialMenu.CAPTION_WIDTH, RadialMenu.CAPTION_HEIGHT, item.size / 2
	local dx, dy = item.x - cx, item.y - cy
	if math.abs(dx) < half * 0.6 then
		local y = if dy < 0 then item.y - half - h - 4 else item.y + half + 4
		return { x = item.x - w / 2, y = y, w = w, h = h }, "center"
	elseif dx > 0 then
		return { x = item.x + half + CAPTION_GAP, y = item.y - h / 2, w = w, h = h }, "left"
	end
	return { x = item.x - half - CAPTION_GAP - w, y = item.y - h / 2, w = w, h = h }, "right"
end

-- Vrai si aucun nom ne touche une entrée, un autre nom, ni le bord sûr.
local function captionsFit(items: { Item }, safe: Rect): boolean
	for i, item in items do
		local caption = item.caption
		if caption == nil then
			return false
		end
		if
			caption.x < safe.x
			or caption.y < safe.y
			or caption.x + caption.w > safe.x + safe.w
			or caption.y + caption.h > safe.y + safe.h
		then
			return false
		end
		for j, other in items do
			if j ~= i then
				if overlap(caption, box(other)) then
					return false
				end
				if j > i and other.caption ~= nil and overlap(caption, other.caption) then
					return false
				end
			end
		end
	end
	return true
end

-- Zone où l'on peut toucher sans gêner l'encoche ni les bords arrondis.
function RadialMenu.safeArea(screen: Screen): Rect
	local insets, m = screen.insets, RadialMenu.MARGIN
	return {
		x = insets.left + m,
		y = insets.top + m,
		w = math.max(0, screen.width - insets.left - insets.right - 2 * m),
		h = math.max(0, screen.height - insets.top - insets.bottom - 2 * m),
	}
end

-- Ordinateur : la roue s'ouvre sous le pointeur, mais reste au-dessus des barres de compétences du bas.
RadialMenu.DESKTOP_BAR_RESERVE = 190
-- Hauteur que la réserve ne prend jamais à la roue (petite fenêtre).
RadialMenu.MIN_HEIGHT = 400

-- Même écran avec `reserve` pixels interdits en bas, tant qu'il reste assez de haut pour le menu.
function RadialMenu.reserveBelow(screen: Screen, reserve: number): Screen
	local insets = screen.insets
	local most = screen.height - insets.top - RadialMenu.MIN_HEIGHT
	return {
		width = screen.width,
		height = screen.height,
		insets = {
			top = insets.top,
			left = insets.left,
			right = insets.right,
			bottom = math.max(insets.bottom, math.min(reserve, most)),
		},
	}
end

-- Place `count` entrées autour du point (x, y), en le déplaçant juste assez pour que tout reste à l'écran.
-- Ordre des sacrifices quand la place manque : rayon, taille des entrées, puis un deuxième anneau.
function RadialMenu.layout(
	count: number,
	screen: Screen,
	x: number,
	y: number,
	options: Options?
): Layout
	local wish: Options = options or {}
	count = math.clamp(math.floor(count), 0, RadialMenu.MAX_ITEMS)
	local safe = RadialMenu.safeArea(screen)
	local room = math.min(safe.w, safe.h) / 2
	local wantedSize = math.max(RadialMenu.MIN_TARGET, math.floor(wish.itemSize or DEFAULT_SIZE))
	local wantedRadius = wish.radius or DEFAULT_RADIUS

	local size = wantedSize
	local counts = { count }
	local radii = { ringRadius(count, size, 0) }
	while true do
		counts, radii = { count }, { ringRadius(count, size, 0) }
		if radii[1] + size / 2 <= room then
			break
		end
		if size > RadialMenu.MIN_TARGET then
			size = math.max(RadialMenu.MIN_TARGET, size - SIZE_STEP)
			continue
		end
		-- Deux anneaux : l'intérieur prend ce qu'il peut, l'extérieur le reste.
		local best, bestExtent = nil, math.huge
		for inside = 3, count - 3 do
			local first = ringRadius(inside, size, 0)
			local second =
				math.max(ringRadius(count - inside, size, 0), first + size + RadialMenu.GAP)
			if second < bestExtent then
				best, bestExtent = { inside, first, second }, second
			end
		end
		if best ~= nil and bestExtent < radii[1] then
			counts, radii = { best[1], count - best[1] }, { best[2], best[3] }
		end
		break
	end
	if #radii == 1 then
		-- Un peu d'air quand l'écran le permet.
		radii[1] = math.max(radii[1], math.min(wantedRadius, room - size / 2))
	end

	local outer = radii[#radii] + size / 2
	local function build(withCaptions: boolean): Layout
		-- Débordement des noms, pour garder tout le menu dans la zone sûre.
		local padX = if withCaptions then CAPTION_GAP + RadialMenu.CAPTION_WIDTH else 0
		local padY = if withCaptions then RadialMenu.CAPTION_HEIGHT + 4 else 0
		local function fit(value: number, low: number, length: number, extent: number): number
			if length < extent * 2 then
				return low + length / 2
			end
			return math.clamp(value, low + extent, low + length - extent)
		end
		local cx = fit(x, safe.x, safe.w, outer + padX)
		local cy = fit(y, safe.y, safe.h, outer + padY)
		local items: { Item } = {}
		for ring, inRing in counts do
			for i = 1, inRing do
				-- Le deuxième anneau est décalé d'un demi-pas : ses entrées tombent dans les creux du premier.
				local angle = (i - 1) * 360 / inRing + (if ring == 2 then 180 / inRing else 0)
				local dx, dy = polar(angle, radii[ring])
				local item: Item = {
					index = #items + 1,
					x = cx + dx,
					y = cy + dy,
					size = size,
					angle = angle,
					ring = ring,
					caption = nil,
					align = "center",
				}
				if withCaptions then
					item.caption, item.align = captionFor(item, cx, cy)
				end
				table.insert(items, item)
			end
		end
		return {
			x = cx,
			y = cy,
			items = items,
			radii = radii,
			itemSize = size,
			core = math.max(0, radii[1] - size / 2 - 4),
			outer = outer,
			captions = withCaptions,
		}
	end

	if wish.captions ~= false and #radii == 1 and count > 0 then
		local captioned = build(true)
		if captionsFit(captioned.items, safe) then
			return captioned
		end
	end
	return build(false)
end

-- Entrée visée par un pointeur (souris ou doigt), ou nil au centre (annuler). Viser plus loin que l'anneau compte :
-- un geste vif dans la bonne direction suffit.
function RadialMenu.pick(layout: Layout, x: number, y: number): number?
	local dx, dy = x - layout.x, y - layout.y
	local distance = math.sqrt(dx * dx + dy * dy)
	-- Doit rester vrai sous l'entrée elle-même : le centre s'arrête au bord intérieur du premier anneau.
	if distance < layout.core * CORE_SHARE or #layout.items == 0 then
		return nil
	end
	local reach = layout.radii[#layout.radii]
	if distance > reach then
		dx, dy = dx * reach / distance, dy * reach / distance
	end
	local best, bestGap = nil, math.huge
	for index, item in layout.items do
		local gx, gy = item.x - layout.x - dx, item.y - layout.y - dy
		local gap = gx * gx + gy * gy
		if gap < bestGap then
			best, bestGap = index, gap
		end
	end
	return best
end

-- Entrée réellement sous le doigt (dans son disque), ou nil. Sert aux appuis simples.
function RadialMenu.touchAt(layout: Layout, x: number, y: number): number?
	for index, item in layout.items do
		local dx, dy = x - item.x, y - item.y
		if dx * dx + dy * dy <= (item.size / 2 + RadialMenu.GAP / 2) ^ 2 then
			return index
		end
	end
	return nil
end

-- Entrée visée par un pointeur qui a commencé en (startX, startY), souvent loin du menu : la souris est au milieu de
-- l'écran, le pouce sur la marque. Posé sur une entrée, il la choisit. Touche ou doigt maintenu, seul le mouvement
-- compte : un petit geste vers la droite vise l'entrée de droite.
function RadialMenu.aim(
	layout: Layout,
	startX: number,
	startY: number,
	x: number,
	y: number,
	holding: boolean
): number?
	local under = RadialMenu.touchAt(layout, x, y)
	if under ~= nil then
		return under
	end
	if not holding then
		return RadialMenu.pick(layout, x, y)
	end
	-- FLICK pixels de mouvement suffisent à sortir du centre.
	local gain = math.max(1, layout.core * CORE_SHARE / RadialMenu.FLICK)
	return RadialMenu.pick(layout, layout.x + (x - startX) * gain, layout.y + (y - startY) * gain)
end

-- Vrai si le point est franchement hors du menu : un appui là le ferme.
function RadialMenu.isOutside(layout: Layout, x: number, y: number): boolean
	local dx, dy = x - layout.x, y - layout.y
	local limit = layout.outer + layout.itemSize * 0.75
	return dx * dx + dy * dy > limit * limit
end

-- Stick de manette (x à droite, y en haut, de -1 à 1). Au repos, l'entrée choisie est gardée ; entre deux voisines,
-- l'ancienne a l'avantage : la sélection ne tremble pas.
function RadialMenu.pickStick(layout: Layout, x: number, y: number, previous: number?): number?
	local strength = math.sqrt(x * x + y * y)
	if strength < RadialMenu.STICK_DEAD or #layout.items == 0 then
		return previous
	end
	local angle = math.deg(math.atan2(x, y)) % 360
	local rings = #layout.radii
	-- Deux anneaux : à fond vers l'extérieur, à moitié vers l'intérieur.
	local ring = if rings == 1 then 1 elseif strength > 0.82 then 2 else 1
	local best, bestGap = previous, math.huge
	for index, item in layout.items do
		if item.ring == ring then
			local gap = math.abs((angle - item.angle + 180) % 360 - 180)
			if index == previous then
				gap -= RadialMenu.STICK_STICKY
			end
			if gap < bestGap then
				best, bestGap = index, gap
			end
		end
	end
	return best
end

-- Clavier et croix de manette : entrée suivante (+1) ou précédente (-1), en bouclant.
function RadialMenu.step(layout: Layout, previous: number?, direction: number): number?
	local count = #layout.items
	if count == 0 then
		return nil
	end
	if previous == nil then
		return if direction >= 0 then 1 else count
	end
	return (previous - 1 + (if direction >= 0 then 1 else -1)) % count + 1
end

---------------------------------------------------------------------------------------------------
-- Déroulé d'ouverture. Un appui bref laisse le menu ouvert ; un appui maintenu choisit en relâchant.

export type State = { open: boolean, pressedAt: number?, selected: number? }
export type Result = { state: State, activate: number?, closed: boolean, opened: boolean }

function RadialMenu.closed(): State
	return { open = false, pressedAt = nil, selected = nil }
end

local function result(state: State, activate: number?, opened: boolean, closed: boolean): Result
	return { state = state, activate = activate, opened = opened, closed = closed }
end

-- Appui sur la touche ou sur la marque : ouvre ; si le menu était déjà ouvert, referme.
function RadialMenu.press(state: State, now: number): Result
	if state.open then
		return result(RadialMenu.closed(), nil, false, true)
	end
	return result({ open = true, pressedAt = now, selected = nil }, nil, true, false)
end

function RadialMenu.select(state: State, index: number?): State
	if not state.open then
		return state
	end
	return { open = true, pressedAt = state.pressedAt, selected = index }
end

-- Relâchement de la même touche. Appui bref : le menu reste ouvert (la souris bougeait peut-être pour la caméra, on ne
-- choisit donc rien). Appui long, ou doigt qui a franchement glissé (`dragged`) : l'entrée visée est choisie, ou le
-- menu se referme si rien n'est visé.
function RadialMenu.release(state: State, now: number, dragged: boolean?): Result
	local pressedAt = state.pressedAt
	if not state.open or pressedAt == nil then
		return result(state, nil, false, false)
	end
	local held = now - pressedAt >= RadialMenu.HOLD
	if held or (dragged and state.selected ~= nil) then
		return result(RadialMenu.closed(), state.selected, false, true)
	end
	return result({ open = true, pressedAt = nil, selected = state.selected }, nil, false, false)
end

-- Validation franche (clic, doigt posé, bouton A) : choisit l'entrée donnée, ou ferme si rien n'est visé.
function RadialMenu.confirm(state: State, index: number?): Result
	if not state.open then
		return result(state, nil, false, false)
	end
	return result(RadialMenu.closed(), index, false, true)
end

---------------------------------------------------------------------------------------------------
-- Animation : chaque entrée part de la paume, l'une après l'autre, et dépasse un peu avant de se poser.

RadialMenu.OPEN_TIME = 0.26
RadialMenu.STAGGER = 0.018
RadialMenu.CLOSE_TIME = 0.12

-- Avancement (0 à 1, avec un léger dépassement) de l'entrée `index` à l'instant `t` après l'ouverture.
function RadialMenu.reveal(index: number, t: number, reduced: boolean?): number
	if reduced then
		return if t >= 0 then 1 else 0
	end
	local a = math.clamp((t - (index - 1) * RadialMenu.STAGGER) / RadialMenu.OPEN_TIME, 0, 1)
	if a <= 0 or a >= 1 then
		return a
	end
	local b = a - 1
	return 1 + 2.2 * b * b * b + 1.2 * b * b
end

return RadialMenu
