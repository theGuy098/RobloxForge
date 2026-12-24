--!nocheck
-- Calcule les rectangles d'une interface Roblox hors de Roblox : tailles UDim2, ancres, listes, grilles, marges,
-- échelles, tailles automatiques, zones défilantes, et texte mesuré avec les vraies largeurs des polices.
-- `Layout.compute(gui, area)` renvoie la liste des éléments affichés, dans l'ordre du dessin.
-- Les objets reçus sont ceux de faux_roblox.luau (mêmes noms de propriétés que Roblox).
local fs = require("@lune/fs")
local serde = require("@lune/serde")

local Layout = {}

local FONTS = serde.decode("json", fs.readFile("tools/interface/polices.json"))
local widthCache = {}
for name, font in FONTS do
	local byCode = {}
	for code, width in font.widths do
		byCode[tonumber(code)] = width / 1000
	end
	widthCache[name] = { byCode = byCode, missing = font.missing / 1000 }
end
Layout.missingFonts = {}

local function fontOf(name)
	local font = widthCache[name]
	if font == nil then
		Layout.missingFonts[name] = true
		font = widthCache.GothamBold
	end
	return font
end

function Layout.textWidth(text, fontName, size)
	local font = fontOf(fontName)
	local total = 0
	for _, code in utf8.codes(text) do
		total += (font.byCode[code] or font.missing)
	end
	return total * size
end

-- Lignes d'un texte dans une largeur donnée. `broken` : un mot plus long que la ligne a été coupé au milieu.
function Layout.wrap(text, fontName, size, width)
	local lines, broken, widest = 0, false, 0
	for _, paragraph in string.split(text, "\n") do
		local current = 0
		lines += 1
		local space = Layout.textWidth(" ", fontName, size)
		local first = true
		for word in string.gmatch(paragraph, "%S+") do
			local w = Layout.textWidth(word, fontName, size)
			if w > width + 0.5 then
				broken = true
			end
			if first then
				current = w
			elseif current + space + w > width + 0.01 then
				widest = math.max(widest, current)
				lines += 1
				current = w
			else
				current += space + w
			end
			first = false
			while current > width + 0.5 and width > 0 do
				lines += 1
				current -= width
				widest = math.max(widest, width)
			end
		end
		widest = math.max(widest, current)
	end
	return math.ceil(widest), lines, broken
end

function Layout.plain(node)
	local text = node.Text
	if text == "" and node.ClassName == "TextBox" then
		text = node.PlaceholderText
	end
	if node.RichText then
		text = string.gsub(string.gsub(text, "<br%s*/>", "\n"), "<[^>]->", "")
		text = string.gsub(string.gsub(string.gsub(text, "&lt;", "<"), "&gt;", ">"), "&amp;", "&")
	end
	return text
end

local TEXT = { TextLabel = true, TextButton = true, TextBox = true }

-- Taille du texte (largeur, hauteur, corps, mot cassé) dans une boîte donnée.
function Layout.measureText(node, info, width, height)
	local text = Layout.plain(node)
	local font = node.Font.Name
	local size = node.TextSize
	local limit = info.textLimit
	if text == "" then
		return 0, 0, size, false
	end
	local lineHeight = node.LineHeight
	local function at(corps)
		local w, lines, broken
		if node.TextWrapped or node.TextScaled then
			w, lines, broken = Layout.wrap(text, font, corps, width)
		else
			w, lines = Layout.wrap(text, font, corps, math.huge)
			broken = false
		end
		return w, lines * corps * lineHeight, broken
	end
	if node.TextScaled then
		local top =
			math.floor(math.min(if limit then limit.MaxTextSize else 100, math.max(height, 1)))
		local bottom = if limit then limit.MinTextSize else 1
		for corps = math.max(top, bottom), bottom, -1 do
			local w, h, broken = at(corps)
			if (w <= width + 0.5 and h <= height + 0.5 and not broken) or corps == bottom then
				return w, h, corps, broken
			end
		end
	end
	if limit then
		size = math.clamp(size, limit.MinTextSize, limit.MaxTextSize)
	end
	local w, h, broken = at(size)
	return w, h, size, broken
end

local GUI = {
	Frame = true,
	TextLabel = true,
	TextButton = true,
	TextBox = true,
	ImageLabel = true,
	ImageButton = true,
	ScrollingFrame = true,
	CanvasGroup = true,
	ViewportFrame = true,
	VideoFrame = true,
}
Layout.GUI = GUI

local function ref(udim, whole)
	return udim.Scale * whole + udim.Offset
end

local memo, infos

local function infoOf(node)
	local found = infos[node]
	if found then
		return found
	end
	local info = { children = {}, scale = 1, texte = TEXT[node.ClassName] == true }
	for _, child in node:GetChildren() do
		local class = child.ClassName
		if GUI[class] then
			if child.Visible then
				table.insert(info.children, child)
			end
		elseif class == "UIListLayout" or class == "UIGridLayout" then
			info.layout = child
		elseif class == "UIPadding" then
			info.padding = child
		elseif class == "UISizeConstraint" then
			info.limits = child
		elseif class == "UIAspectRatioConstraint" then
			info.aspect = child
		elseif class == "UITextSizeConstraint" then
			info.textLimit = child
		elseif class == "UIScale" then
			info.scale = child.Scale
		elseif class == "UIPageLayout" or class == "UITableLayout" or class == "UIFlexItem" then
			error("mise en page non simulée : " .. class)
		end
	end
	if info.layout then
		local order = {}
		for index, child in info.children do
			order[child] = index
		end
		local byName = info.layout.SortOrder.Name == "Name"
		table.sort(info.children, function(a, b)
			if byName then
				if a.Name ~= b.Name then
					return a.Name < b.Name
				end
			elseif a.LayoutOrder ~= b.LayoutOrder then
				return a.LayoutOrder < b.LayoutOrder
			end
			return order[a] < order[b]
		end)
	end
	infos[node] = info
	return info
end

local function pads(info, w, h)
	local p = info.padding
	if p == nil then
		return 0, 0, 0, 0
	end
	return ref(p.PaddingLeft, w),
		ref(p.PaddingRight, w),
		ref(p.PaddingTop, h),
		ref(p.PaddingBottom, h)
end

local arrange

local function clampSize(info, w, h)
	local limits = info.limits
	if limits then
		local min, max = limits.MinSize, limits.MaxSize
		w = math.max(min.X, math.min(w, max.X))
		h = math.max(min.Y, math.min(h, max.Y))
	end
	local aspect = info.aspect
	if aspect then
		local r = aspect.AspectRatio
		if aspect.DominantAxis.Name == "Width" then
			if aspect.AspectType.Name == "ScaleWithParentSize" or w / r <= h then
				h = w / r
			else
				w = h * r
			end
		elseif aspect.AspectType.Name == "ScaleWithParentSize" or h * r <= w then
			w = h * r
		else
			h = w / r
		end
	end
	return math.max(w, 0), math.max(h, 0)
end

local function solve(node, pw, ph)
	local cache = memo[node]
	if cache == nil then
		cache = {}
		memo[node] = cache
	end
	local key = pw * 65536 + ph
	local hit = cache[key]
	if hit then
		return hit[1], hit[2]
	end
	local info = infoOf(node)
	local size = node.Size
	local mode = node.SizeConstraint.Name
	local rw = if mode == "RelativeYY" then ph else pw
	local rh = if mode == "RelativeXX" then pw else ph
	local w, h = clampSize(info, ref(size.X, rw), ref(size.Y, rh))
	local auto = node.AutomaticSize.Name
	if auto ~= "None" then
		local autoX = auto == "X" or auto == "XY"
		local autoY = auto == "Y" or auto == "XY"
		local maxW = if info.limits then info.limits.MaxSize.X else math.huge
		local l, r, t, b = pads(info, w, h)
		local function content(cw, ch)
			local ew, eh = 0, 0
			if info.texte then
				local tw, th = Layout.measureText(node, info, cw, ch)
				ew, eh = tw, th
			end
			if #info.children > 0 then
				local x, y = arrange(node, info, math.min(cw, 1e5), ch)
				ew, eh = math.max(ew, x), math.max(eh, y)
			end
			return ew, eh
		end
		if autoX then
			local ew = content(if info.texte then maxW - l - r else w - l - r, h - t - b)
			w = math.clamp(ew + l + r, w, math.max(w, maxW))
		end
		if autoY then
			local _, eh = content(w - l - r, h - t - b)
			h = math.max(h, eh + t + b)
		end
		w, h = clampSize(info, w, h)
	end
	cache[key] = { w, h }
	return w, h
end

local ALIGN = { Left = 0, Center = 0.5, Right = 1, Top = 0, Bottom = 1 }

-- Place les enfants dans une boîte intérieure ; renvoie l'étendue occupée et la liste des places.
arrange = function(node, info, iw, ih)
	local places = {}
	local layout = info.layout
	local ew, eh = 0, 0
	if layout and layout.ClassName == "UIListLayout" then
		local horizontal = layout.FillDirection.Name == "Horizontal"
		local gap = ref(layout.Padding, if horizontal then iw else ih)
		local lines = { { size = 0, thick = 0, items = {} } }
		for _, child in info.children do
			local w, h = solve(child, iw, ih)
			local s = infoOf(child).scale
			local along = (if horizontal then w else h) * s
			local across = (if horizontal then h else w) * s
			local line = lines[#lines]
			if
				layout.Wraps
				and #line.items > 0
				and line.size + gap + along > (if horizontal then iw else ih) + 0.5
			then
				line = { size = 0, thick = 0, items = {} }
				table.insert(lines, line)
			end
			line.size += along + (if #line.items > 0 then gap else 0)
			line.thick = math.max(line.thick, across)
			table.insert(
				line.items,
				{ node = child, w = w, h = h, s = s, along = along, across = across }
			)
		end
		local ax, ay = ALIGN[layout.HorizontalAlignment.Name], ALIGN[layout.VerticalAlignment.Name]
		local total = 0
		for index, line in lines do
			total += line.thick + (if index > 1 then gap else 0)
			if horizontal then
				ew = math.max(ew, line.size)
			else
				eh = math.max(eh, line.size)
			end
		end
		if horizontal then
			eh = total
		else
			ew = total
		end
		local cross = (if horizontal then ay * (ih - total) else ax * (iw - total))
		for _, line in lines do
			local at = if horizontal then ax * (iw - line.size) else ay * (ih - line.size)
			for _, item in line.items do
				local free = (if #lines == 1 then (if horizontal then ih else iw) else line.thick)
					- item.across
				local base = if #lines == 1 then 0 else cross
				local off = base + (if horizontal then ay else ax) * free
				table.insert(places, {
					node = item.node,
					w = item.w,
					h = item.h,
					s = item.s,
					x = if horizontal then at else off,
					y = if horizontal then off else at,
				})
				at += item.along + gap
			end
			cross += line.thick + gap
		end
	elseif layout then
		local cw, ch = ref(layout.CellSize.X, iw), ref(layout.CellSize.Y, ih)
		local gx, gy = ref(layout.CellPadding.X, iw), ref(layout.CellPadding.Y, ih)
		local per = math.max(1, math.floor((iw + gx + 0.01) / math.max(cw + gx, 1)))
		if layout.FillDirectionMaxCells > 0 then
			per = math.min(per, layout.FillDirectionMaxCells)
		end
		local count = #info.children
		local rows = math.ceil(count / per)
		ew = math.min(count, per) * (cw + gx) - gx
		eh = math.max(rows * (ch + gy) - gy, 0)
		local ox = ALIGN[layout.HorizontalAlignment.Name] * (iw - ew)
		local oy = ALIGN[layout.VerticalAlignment.Name] * (ih - eh)
		for index, child in info.children do
			local column, row = (index - 1) % per, (index - 1) // per
			local w, h = clampSize(infoOf(child), cw, ch)
			table.insert(places, {
				node = child,
				w = w,
				h = h,
				s = infoOf(child).scale,
				x = ox + column * (cw + gx) + (cw - w) / 2,
				y = oy + row * (ch + gy) + (ch - h) / 2,
			})
		end
	else
		for _, child in info.children do
			local w, h = solve(child, iw, ih)
			local s = infoOf(child).scale
			local position, anchor = child.Position, child.AnchorPoint
			local x = ref(position.X, iw) - anchor.X * w * s
			local y = ref(position.Y, ih) - anchor.Y * h * s
			ew, eh = math.max(ew, x + w * s), math.max(eh, y + h * s)
			table.insert(places, { node = child, w = w, h = h, s = s, x = x, y = y })
		end
	end
	return ew, eh, places
end

local function intersect(a, b)
	return {
		x0 = math.max(a.x0, b.x0),
		y0 = math.max(a.y0, b.y0),
		x1 = math.min(a.x1, b.x1),
		y1 = math.min(a.y1, b.y1),
	}
end
Layout.intersect = intersect

-- `area` : rectangle du ScreenGui à l'écran. Renvoie { {node, rect, clip, text, scale, alpha, ...} }, dans l'ordre du dessin,
-- et écrit pour chaque objet son rectangle dans `out[node]`.
function Layout.compute(gui, area)
	memo, infos = {}, {}
	local items, out = {}, {}
	local function visit(place, ox, oy, scale, clip, alpha, depth)
		local node = place.node
		local info = infoOf(node)
		local inner = scale * place.s
		local rect = { x0 = ox + place.x * scale, y0 = oy + place.y * scale }
		rect.x1, rect.y1 = rect.x0 + place.w * inner, rect.y0 + place.h * inner
		local item =
			{ node = node, rect = rect, clip = clip, scale = inner, alpha = alpha, depth = depth }
		out[node] = item
		local l, r, t, b = pads(info, place.w, place.h)
		local iw, ih = place.w - l - r, place.h - t - b
		if info.texte then
			local tw, th, corps, broken = Layout.measureText(node, info, iw, ih)
			local fx = ALIGN[node.TextXAlignment.Name] or 0
			local fy = ALIGN[node.TextYAlignment.Name] or 0
			local x0 = rect.x0 + (l + fx * (iw - tw)) * inner
			local y0 = rect.y0 + (t + fy * (ih - th)) * inner
			item.text = {
				content = Layout.plain(node),
				w = tw,
				h = th,
				size = corps * inner,
				broken = broken,
				iw = iw,
				ih = ih,
				rect = { x0 = x0, y0 = y0, x1 = x0 + tw * inner, y1 = y0 + th * inner },
			}
		end
		table.insert(items, item)
		local class = node.ClassName
		local childClip = if node.ClipsDescendants
				or class == "ScrollingFrame"
				or class == "CanvasGroup"
			then intersect(clip, rect)
			else clip
		local childAlpha = if class == "CanvasGroup"
			then alpha * (1 - node.GroupTransparency)
			else alpha
		local sx, sy = 0, 0
		if class == "ScrollingFrame" then
			local canvas = node.CanvasSize
			local cw, ch =
				math.max(place.w, ref(canvas.X, place.w)), math.max(place.h, ref(canvas.Y, place.h))
			local auto = node.AutomaticCanvasSize.Name
			if auto ~= "None" then
				local ew, eh = arrange(node, info, iw, ih)
				if auto == "X" or auto == "XY" then
					cw = math.max(cw, ew + l + r)
				end
				if auto == "Y" or auto == "XY" then
					ch = math.max(ch, eh + t + b)
				end
			end
			item.canvas = { w = cw, h = ch }
			local at = node.CanvasPosition
			sx = math.clamp(at.X, 0, math.max(0, cw - place.w))
			sy = math.clamp(at.Y, 0, math.max(0, ch - place.h))
			iw, ih = cw - l - r, ch - t - b
		end
		if #info.children > 0 then
			local ew, eh, places = arrange(node, info, iw, ih)
			item.content = { w = ew, h = eh }
			for index, child in places do
				child.index = index
			end
			table.sort(places, function(p, q)
				local a, c = p.node.ZIndex, q.node.ZIndex
				return if a ~= c then a < c else p.index < q.index
			end)
			for _, child in places do
				visit(
					child,
					rect.x0 + (l - sx) * inner,
					rect.y0 + (t - sy) * inner,
					inner,
					childClip,
					childAlpha,
					depth + 1
				)
			end
		end
	end
	local root = infoOf(gui)
	local s = root.scale
	local w, h = (area.x1 - area.x0) / s, (area.y1 - area.y0) / s
	local l, r, t, b = pads(root, w, h)
	local _, _, places = arrange(gui, root, w - l - r, h - t - b)
	for index, child in places do
		child.index = index
	end
	table.sort(places, function(p, q)
		local a, c = p.node.ZIndex, q.node.ZIndex
		return if a ~= c then a < c else p.index < q.index
	end)
	local clip = if gui.ClipToDeviceSafeArea == false
		then { x0 = -1e6, y0 = -1e6, x1 = 1e6, y1 = 1e6 }
		else { x0 = -1e6, y0 = -1e6, x1 = 1e6, y1 = 1e6 }
	for _, child in places do
		visit(child, area.x0 + l * s, area.y0 + t * s, s, clip, 1, 1)
	end
	if gui.ZIndexBehavior.Name == "Global" then
		for index, item in items do
			item.index = index
		end
		table.sort(items, function(p, q)
			local a, c = p.node.ZIndex, q.node.ZIndex
			return if a ~= c then a < c else p.index < q.index
		end)
	end
	return items, out
end

return Layout
