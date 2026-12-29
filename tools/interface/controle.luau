--!nocheck
-- Règles de docs/refonte/INTERFACE_MOBILE.md appliquées aux rectangles réels d'un écran. Chaque faute nomme les
-- éléments en cause. Aucune exception par nom d'élément : une exception se justifie par une règle générale.
local Layout = require("./mise_en_page")

local Controle = {}

local TARGET = 44 -- cible tactile minimale
local GAP = 8 -- écart minimal entre deux cibles
local TEXT_MIN = 12
local EPS = 0.6 -- arrondi toléré (pixels)
local OPAQUE = 0.35 -- transparence sous laquelle un cadre cache ce qu'il recouvre

local intersect = Layout.intersect
local function area(r)
	return math.max(0, r.x1 - r.x0) * math.max(0, r.y1 - r.y0)
end
local function overlap(a, b)
	local i = intersect(a, b)
	return i.x1 - i.x0 > EPS * 2 and i.y1 - i.y0 > EPS * 2
end
-- Vrai si deux rectangles se recouvrent, ou si moins de `gap` pixels les séparent (en ligne droite).
local function close(a, b, gap)
	local dx = math.max(a.x0 - b.x1, b.x0 - a.x1, 0)
	local dy = math.max(a.y0 - b.y1, b.y0 - a.y1, 0)
	return if gap > 0 then dx * dx + dy * dy < gap * gap else dx == 0 and dy == 0
end
local function inside(a, b, margin)
	local m = margin or EPS
	return a.x0 >= b.x0 - m and a.y0 >= b.y0 - m and a.x1 <= b.x1 + m and a.y1 <= b.y1 + m
end
local function shape(r)
	return string.format("[%d,%d %dx%d]", r.x0, r.y0, r.x1 - r.x0, r.y1 - r.y0)
end

-- Nom lisible : écran, nom de l'objet (ou de ses parents), début du texte.
local function label(item)
	local node = item.node
	local parts, up = {}, node
	while up and up.ClassName ~= "ScreenGui" do
		if up.Name ~= up.ClassName then
			table.insert(parts, 1, up.Name)
		end
		up = up.Parent
	end
	table.insert(parts, 1, if up then up.Name else "?")
	local name = table.concat(parts, "/")
	if #parts < 2 or node.Name == node.ClassName then
		name ..= "/" .. node.ClassName
	end
	local text = if item.text then item.text.content else ""
	if text == "" and node:IsA("GuiButton") then
		for _, child in node:GetDescendants() do
			if child.ClassName == "TextLabel" and child.Text ~= "" and text == "" then
				text = child.Text
			end
		end
	end
	if text ~= "" then
		name ..= " « " .. string.gsub(
			if #text > 34 then string.sub(text, 1, 34) .. "..." else text,
			"\n",
			" "
		) .. " »"
	end
	return name
end

local function scroller(item)
	local up = item.node.Parent
	while up and up.ClassName ~= "ScreenGui" do
		if up.ClassName == "ScrollingFrame" then
			return up
		end
		up = up.Parent
	end
	return nil
end

-- Éléments réellement affichés d'un monde : { item, rect visible, genre }.
local function shown(world)
	world.layout()
	local all, byNode = {}, {}
	for _, entry in world.ecrans do
		if entry.gui.Enabled then
			for _, item in entry.items do
				item.gui = entry.gui
				item.seen = intersect(item.rect, item.clip)
				table.insert(all, item)
				item.order = #all
				byNode[item.node] = item
			end
		end
	end
	local width, height = world.options.width, world.options.height
	local screen = { x0 = 0, y0 = 0, x1 = width, y1 = height }
	-- Cadres qui cachent tout ce qui est dessous.
	local covers = {}
	for _, item in all do
		local node = item.node
		if item.alpha > 0.9 and node.BackgroundTransparency < OPAQUE and area(item.seen) > 2000 then
			table.insert(covers, item)
		end
	end
	local list = {}
	for _, item in all do
		local node = item.node
		local hasText = item.text ~= nil
			and item.text.content ~= ""
			and node.TextTransparency < 0.95
		local button = node:IsA("GuiButton") and node.Active ~= false and node.Interactable ~= false
			or node.ClassName == "TextBox"
		local solid = node.BackgroundTransparency < 0.95
		local image = (node.ClassName == "ImageLabel" or node.ClassName == "ImageButton")
			and node.Image ~= ""
			and node.ImageTransparency < 0.95
		if
			item.alpha > 0.05
			and area(intersect(item.seen, screen)) > 1
			and (hasText or button or solid or image)
		then
			local hidden = false
			for _, cover in covers do
				if
					cover.order > item.order
					and not cover.node:IsDescendantOf(item.node)
					and inside(
						if hasText and not solid
							then intersect(item.text.rect, item.clip)
							else item.seen,
						cover.seen
					)
				then
					hidden = true
					break
				end
			end
			if not hidden then
				table.insert(list, {
					item = item,
					node = node,
					rect = item.seen,
					text = hasText,
					button = button,
					solid = solid,
					image = image,
				})
			end
		end
	end
	return list, screen, covers
end
Controle.affiches = shown

local function related(a, b)
	return a:IsDescendantOf(b) or b:IsDescendantOf(a)
end

-- Calque voulu : un décor (jamais un bouton) posé exprès sous ou sur les éléments de son propre parent, comme l'image
-- et le cadre du disque de la minicarte ou les images de la carte. Il se déclare dans le code de l'écran par
-- l'attribut « CalqueVoulu » ; rien hors de ce parent, ni deux éléments ordinaires, n'en profite.
local function underlay(a, b)
	if a.button then
		return false
	end
	local node = a.node
	while node and node.ClassName ~= "ScreenGui" do
		if node:GetAttribute("CalqueVoulu") then
			return b.node:IsDescendantOf(node.Parent) and not b.node:IsDescendantOf(node)
		end
		node = node.Parent
	end
	return false
end

-- Place réellement occupée par un élément : l'encre d'un texte nu, sinon son cadre.
local function footprint(e)
	if e.text and not e.solid and not e.button then
		return intersect(e.item.text.rect, e.item.clip)
	end
	return e.rect
end

-- Commandes de Roblox à ne jamais recouvrir (positions relevées sur le téléphone du créateur).
local function robloxZones(world, HudLayout, Faux)
	local o = world.options
	local zones = {
		{
			name = "boutons de Roblox (menu, discussion)",
			rect = {
				x0 = o.insets.left,
				y0 = 0,
				x1 = o.insets.left + Faux.TOPBAR_LEFT,
				y1 = o.insets.top,
			},
			toujours = true,
		},
	}
	if o.touch then
		for _, id in { "jump", "joystick" } do
			table.insert(zones, {
				name = if id == "jump" then "bouton de saut" else "joystick",
				rect = HudLayout.rect(
					{ name = "", width = o.width, height = o.height, insets = o.insets },
					HudLayout.get(id)
				),
			})
		end
	end
	return zones
end

-- Fait descendre d'une vue toutes les zones défilantes visibles ; renvoie faux quand tout est au bout.
function Controle.defile(world)
	local moved = false
	for _, e in shown(world) do
		for _, node in { e.node, scroller(e.item) } do
			if node.ClassName == "ScrollingFrame" and not node:GetAttribute("audit") then
				node:SetAttribute("audit", true)
				local window, canvas, at =
					node.AbsoluteSize, node.AbsoluteCanvasSize, node.CanvasPosition
				local x = math.min(at.X + window.X * 0.7, math.max(0, canvas.X - window.X))
				local y = math.min(at.Y + window.Y * 0.7, math.max(0, canvas.Y - window.Y))
				if x > at.X + 1 or y > at.Y + 1 then
					node.CanvasPosition = world.env.Vector2.new(x, y)
					moved = true
				end
			end
		end
	end
	for _, node in world.playerGui:GetDescendants() do
		if node.ClassName == "ScrollingFrame" then
			node:SetAttribute("audit", nil)
		end
	end
	return moved
end

-- Renvoie la liste des fautes de la scène affichée.
function Controle.fautes(world, scene, Faux)
	local faults, seen = {}, {}
	local function fault(kind, message)
		if not seen[message] then
			seen[message] = true
			table.insert(faults, kind .. " : " .. message)
		end
	end
	local list, screen = shown(world)
	local o = world.options
	local safe = {
		x0 = o.insets.left,
		y0 = 0,
		x1 = o.width - o.insets.right,
		y1 = o.height - o.insets.bottom,
	}
	local HudLayout = world.module("src/shared/logic/HudLayout.lua")

	for _, e in list do
		local item, node = e.item, e.node
		-- 1. Débordement. Un fond sans texte ni bouton peut couvrir tout l'écran ; dans une zone défilante, seul le
		-- débordement en travers du défilement compte.
		-- Un décor coupé par son cadre (monde de la carte) ne déborde pas : seule sa partie visible compte.
		local foot = if e.text
				and not e.solid
				and not e.button
			then item.text.rect
			elseif e.text or e.button then item.rect
			else e.rect
		local host = scroller(item)
		if host then
			local frame = host.AbsolutePosition
			local size = host.AbsoluteSize
			local window = { x0 = frame.X, x1 = frame.X + size.X, y0 = frame.Y + o.insets.top }
			window.y1 = window.y0 + size.Y
			local direction = host.ScrollingDirection.Name
			local canvas = host.AbsoluteCanvasSize
			local freeX = direction ~= "Y" and canvas.X > size.X + 1
			local freeY = direction ~= "X" and canvas.Y > size.Y + 1
			if e.text or e.button then
				if not freeX and (foot.x0 < window.x0 - EPS or foot.x1 > window.x1 + EPS) then
					fault(
						"débordement",
						label(item)
							.. " "
							.. shape(foot)
							.. " sort en largeur de "
							.. label({ node = host })
							.. " "
							.. shape(window)
					)
				end
				if not freeY and (foot.y0 < window.y0 - EPS or foot.y1 > window.y1 + EPS) then
					fault(
						"débordement",
						label(item)
							.. " "
							.. shape(foot)
							.. " sort en hauteur de "
							.. label({ node = host })
							.. " "
							.. shape(window)
					)
				end
			end
		elseif e.text or e.button or e.image or (e.solid and not inside(screen, item.rect, 40)) then
			local full = e.button and not e.text and inside(safe, item.rect, 1)
			local stripe = e.solid
				and not e.button
				and not e.text
				and (
					item.rect.x1 - item.rect.x0 >= o.width - 1
					or item.rect.y1 - item.rect.y0 >= o.height - 1
				)
			if not full and not stripe then
				if not inside(foot, safe) then
					fault(
						"débordement",
						label(item)
							.. " "
							.. shape(foot)
							.. " sort de la zone sûre "
							.. shape(safe)
					)
				end
				if (e.text or e.button) and not inside(foot, item.clip) then
					fault(
						"texte coupé",
						label(item)
							.. " "
							.. shape(foot)
							.. " dépasse du cadre qui le coupe "
							.. shape(item.clip)
					)
				end
			end
		end
		-- 2. Texte.
		if e.text then
			local t = item.text
			if t.size < TEXT_MIN - 0.01 then
				fault("texte trop petit", `{label(item)} : {string.format("%.1f", t.size)} points`)
			end
			if t.broken then
				fault(
					"texte coupé",
					`{label(item)} : un mot ne tient pas dans {math.floor(t.iw)} pixels`
				)
			elseif t.w > t.iw + 1.5 or t.h > t.ih + 1.5 then
				local truncated = node.TextTruncate.Name ~= "None"
				-- Un texte nu qui dépasse de sa boîte reste lisible : il ne compte que s'il est raccourci ou s'il sort de son fond.
				local up, back = node, nil
				while up and up.ClassName ~= "ScreenGui" do
					local u = up
					if u.BackgroundTransparency < 0.95 or u:IsA("GuiButton") then
						back = u
						break
					end
					up = up.Parent
				end
				local frame = if back
					then {
						x0 = back.AbsolutePosition.X,
						y0 = back.AbsolutePosition.Y + o.insets.top,
					}
					else nil
				if frame then
					frame.x1, frame.y1 =
						frame.x0 + back.AbsoluteSize.X, frame.y0 + back.AbsoluteSize.Y
				end
				if truncated or (frame and not inside(t.rect, frame, 1)) then
					fault(
						"texte coupé",
						`{label(item)} : il faut {t.w}x{math.ceil(t.h)}, il y a {math.floor(t.iw)}x{math.floor(
							t.ih
						)}`
					)
				end
			end
		end
		-- 3. Cibles tactiles.
		if
			e.button
			and o.touch
			and not (inside(safe, item.rect, 60) or area(item.rect) > 0.5 * area(screen))
		then
			local w, h = item.rect.x1 - item.rect.x0, item.rect.y1 - item.rect.y0
			if w < TARGET - EPS or h < TARGET - EPS then
				fault("cible trop petite", `{label(item)} : {math.floor(w)}x{math.floor(h)}`)
			end
		end
	end

	-- 4. Chevauchements : textes, boutons et images entre eux, et panneaux de deux écrans différents.
	local pairs_ = {}
	local function bloc(e)
		local up = e.node
		while up.Parent and up.Parent.ClassName ~= "ScreenGui" do
			up = up.Parent
		end
		return tostring(up.AbsolutePosition)
	end
	for i = 1, #list do
		local a = list[i]
		local ra = footprint(a)
		local ia = a.text or a.button or a.image
		for j = i + 1, #list do
			local b = list[j]
			local ib = b.text or b.button or b.image
			local gap = if a.button and b.button and o.touch then GAP - EPS else 0
			local rb = footprint(b)
			if
				close(ra, rb, gap)
				and not related(a.node, b.node)
				and ((ia and ib) or (a.item.gui ~= b.item.gui and (ia or ib)))
			then
				-- Un fond plein écran qui prend les appuis (voile d'une fenêtre) n'est pas un voisin.
				local veil = area(a.rect) > 0.8 * area(screen) and not a.text
					or area(b.rect) > 0.8 * area(screen) and not b.text
				-- Une zone tactile transparente posée exprès sur un panneau en couvre les textes : c'est le panneau qui répond.
				local touchArea = (a.button and not a.solid and not a.text and inside(rb, a.rect))
					or (b.button and not b.solid and not b.text and inside(ra, b.rect))
				local sameParent = a.node.Parent == b.node.Parent
					or a.node:IsDescendantOf(b.node.Parent)
					or b.node:IsDescendantOf(a.node.Parent)
				-- Deux écrans différents : une seule faute par couple de blocs, avec le premier couple d'éléments.
				local pair = if a.item.gui ~= b.item.gui
					then a.item.gui.Name .. bloc(a) .. "|" .. b.item.gui.Name .. bloc(b)
					else nil
				-- L'ombre portée d'un titre : même texte, même corps, décalé de quelques pixels.
				local shadow = a.text
					and b.text
					and a.item.text.content == b.item.text.content
					and math.abs(ra.x0 - rb.x0) < a.item.text.size * 0.1
					and math.abs(ra.y0 - rb.y0) < a.item.text.size * 0.1
				if
					not veil
					and not shadow
					and not (touchArea and sameParent)
					and not underlay(a, b)
					and not underlay(b, a)
					and not (pair and pairs_[pair])
				then
					if pair then
						pairs_[pair] = true
					end
					if overlap(ra, rb) then
						fault(
							"chevauchement",
							`{label(a.item)} {shape(ra)} et {label(b.item)} {shape(rb)}`
						)
					elseif gap > 0 then
						fault(
							"cibles trop proches",
							`{label(a.item)} {shape(ra)} et {label(b.item)} {shape(rb)}`
						)
					end
				end
			end
		end
	end

	-- 5. Commandes de Roblox. Une fenêtre ouverte peut recouvrir le joystick et le saut, jamais le menu de Roblox.
	for _, zone in robloxZones(world, HudLayout, Faux) do
		if zone.toujours or not (scene.fenetre or scene.menu) then
			for _, e in list do
				local foot = footprint(e)
				if
					(e.text or e.button or e.image)
					and overlap(foot, zone.rect)
					and not inside(screen, e.rect, 60)
				then
					fault(
						"chevauchement",
						`{label(e.item)} {shape(foot)} et {zone.name} {shape(zone.rect)}`
					)
				end
			end
		end
	end

	-- 6. Une seule fenêtre : une page ouverte masque l'écran de jeu.
	if scene.fenetre and o.touch then
		local guis = {}
		for _, e in list do
			if (e.text or e.button) and not (e.button and area(e.rect) > 0.8 * area(screen)) then
				guis[e.item.gui.Name] = guis[e.item.gui.Name] or e
			end
		end
		local names = {}
		for name in guis do
			table.insert(names, name)
		end
		table.sort(names)
		if #names > 1 then
			local parts = {}
			for _, name in names do
				table.insert(parts, label(guis[name].item))
			end
			fault("écran de jeu visible sous une fenêtre", table.concat(parts, " ; "))
		elseif #names == 0 then
			fault("scène vide", scene.name .. " n'affiche rien")
		end
	end

	-- 7. Exploration presque vide : moins de 12 % de l'écran, rien au centre.
	if scene.vide and o.touch then
		local used = 0
		local centre =
			{ x0 = o.width * 0.35, y0 = o.height * 0.3, x1 = o.width * 0.65, y1 = o.height * 0.8 }
		for _, e in list do
			if e.item.depth == 1 or e.item.gui.Name == "CombatHud" then
				used += area(e.rect)
			end
			if overlap(footprint(e), centre) then
				fault("exploration encombrée", label(e.item) .. " occupe le centre")
			end
		end
		if used > 0.12 * area(screen) then
			fault(
				"exploration encombrée",
				string.format("%.0f %% de l'écran", used / area(screen) * 100)
			)
		end
	end
	return faults
end

return Controle
