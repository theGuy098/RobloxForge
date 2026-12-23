-- Maquettes des pages (agent « pages ») : reconstruit, dans StarterGui._Test_pages, la mise en page des
-- écrans modifiés (boutique tactile, destin, récompense quotidienne, arsenal, cartes d'état) avec le vrai Theme.
-- Relançable sans doublon (détruit l'ancien ScreenGui). Active l'iPhone 7 (667x375) du simulateur d'appareil.
-- Fin d'essai : lancer tools/studio/pages_maquettes_fin.luau (StopSimulationAsync + destruction).
local SG = game:GetService("StarterGui")
local RS = game:GetService("ReplicatedStorage")
local Theme = require(game:GetService("StarterPlayer").StarterPlayerScripts.Client.ui.Theme)
local Lore = require(RS.Shared.data.ItemLore)
local Destiny = require(RS.Shared.data.DestinyData)
local svc = game:GetService("StudioDeviceSimulatorService")
pcall(function() svc:SetDeviceAsync("iphone_7") end)
task.wait(0.5)
local prev = SG:FindFirstChild("_Test_pages") if prev then prev:Destroy() end
local gui = Instance.new("ScreenGui") gui.Name = "_Test_pages" gui.Parent = SG
local out = { "vp=" .. tostring(workspace.CurrentCamera.ViewportSize) }
local scenes = {}
local function rc(r) local d = Lore.rarities[r] return Color3.fromRGB(d.color[1], d.color[2], d.color[3]) end
local function window(name, title)
	local w = Theme.frame(gui, Theme.colors.panel, UDim2.fromScale(1, 1)) w.Name = name w.Visible = false
	local h = Theme.frame(w, Theme.colors.panelAlt, UDim2.new(1, 0, 0, 46))
	local t = Theme.title(h, title) t.Position = UDim2.fromOffset(16, 0) t.Size = UDim2.new(1, -70, 1, 0) t.AutomaticSize = Enum.AutomaticSize.None t.TextYAlignment = Enum.TextYAlignment.Center
	local x = Theme.button(h, "X", Theme.colors.bad, UDim2.fromOffset(44, 44)) x.AnchorPoint = Vector2.new(1, 0.5) x.Position = UDim2.new(1, -8, 0.5, 0)
	local c = Instance.new("ScrollingFrame") c.Name = "Content" c.BackgroundTransparency = 1 c.BorderSizePixel = 0
	c.Position = UDim2.fromOffset(0, 54) c.Size = UDim2.new(1, 0, 1, -54) c.CanvasSize = UDim2.new() c.AutomaticCanvasSize = Enum.AutomaticSize.Y
	c.ScrollBarThickness = 8 c.Parent = w Theme.padding(c, 14) Theme.listLayout(c, 8)
	scenes[name] = w
	return w, c
end
local function band(host, r, gap)
	local b = Instance.new("Frame") b.BackgroundColor3 = rc(r) b.BorderSizePixel = 0 b.Position = UDim2.fromOffset(gap, gap) b.Size = UDim2.new(0, 6, 1, -gap * 2) b.Parent = host Theme.corner(b, 3)
end
local function icon(parent, r)
	local i = Theme.frame(parent, Theme.colors.cream, UDim2.fromOffset(60, 60)) Theme.corner(i, 8)
	local s = Instance.new("UIStroke") s.Color = rc(r) s.Thickness = 3 s.Parent = i
	return i
end
local OFFERS = {
	{ name = "Plastron de wyverne", sub = "Plastron en cuir de wyverne  ·  capacité : Rempart d'écailles prolongé  ·  niveau 24  ·  Épique", r = "epique", left = 2, limit = 3, price = 480, rot = true, five = false },
	{ name = "Potion de soin", sub = "Consommable  ·  niveau 3  ·  Commun", r = "commun", left = 9, limit = 12, price = 35, rot = false, five = true },
	{ name = "Lance du guetteur", sub = "Arme  ·  niveau 18  ·  Légendaire", r = "legendaire", left = 0, limit = 1, price = 1900, rot = false, five = false },
}
-- 1. Boutique AVANT (code de la passe précédente)
local _, c1 = window("shop_old", "Boutique (avant)")
for i, o in OFFERS do
	local card = Theme.frame(c1, Theme.colors.panel, UDim2.new(1, 0, 0, 98)) card.LayoutOrder = i Theme.corner(card, 8) Theme.stroke(card, Theme.colors.accent, 1.5)
	icon(card, o.r).Position = UDim2.fromOffset(10, 9)
	local t = Theme.label(card, o.name, 17) t.Font = Theme.fonts.title t.Position = UDim2.fromOffset(76, 8) t.Size = UDim2.new(1, -250, 0, 22) t.AutomaticSize = Enum.AutomaticSize.None
	local s = Theme.label(card, o.sub, 13, Theme.colors.muted) s.Position = UDim2.fromOffset(76, 31) s.Size = UDim2.new(1, -300, 0, 60) s.AutomaticSize = Enum.AutomaticSize.None s.TextYAlignment = Enum.TextYAlignment.Top
	s.Name = "Sub"
	local b = Theme.button(card, "Acheter (" .. o.price .. ")", Theme.colors.good, UDim2.fromOffset(110, 44)) b.AnchorPoint = Vector2.new(1, 1) b.Position = UDim2.new(1, -10, 1, -8)
end
-- 2. Boutique APRÈS
local _, c2 = window("shop_new", "Boutique (après)")
for i, o in OFFERS do
	local sold = o.left < 1
	local card = Theme.frame(c2, if sold then Theme.colors.panelAlt else Theme.colors.panel, UDim2.new(1, 0, 0, 98)) card.AutomaticSize = Enum.AutomaticSize.Y card.LayoutOrder = i Theme.corner(card, 8) Theme.stroke(card, Theme.colors.accent, 1.5)
	band(card, o.r, 10)
	local col = Theme.frame(card, Theme.colors.panel, UDim2.fromScale(1, 0)) col.BackgroundTransparency = 1 col.AutomaticSize = Enum.AutomaticSize.Y
	local p = Instance.new("UIPadding") p.PaddingTop = UDim.new(0, 10) p.PaddingBottom = UDim.new(0, 10) p.PaddingLeft = UDim.new(0, 20) p.PaddingRight = UDim.new(0, 10) p.Parent = col
	Theme.listLayout(col, 6)
	local top = Theme.frame(col, Theme.colors.panel, UDim2.new(1, 0, 0, 60)) top.BackgroundTransparency = 1 top.AutomaticSize = Enum.AutomaticSize.Y top.LayoutOrder = 1
	icon(top, o.r)
	local text = Theme.frame(top, Theme.colors.panel, UDim2.new(1, -72, 0, 0)) text.BackgroundTransparency = 1 text.AutomaticSize = Enum.AutomaticSize.Y text.Position = UDim2.fromOffset(72, 0) Theme.listLayout(text, 2)
	local nr = Theme.frame(text, Theme.colors.panel, UDim2.new(1, 0, 0, 24)) nr.BackgroundTransparency = 1 nr.LayoutOrder = 1
	local t = Theme.label(nr, o.name, 17) t.Font = Theme.fonts.title t.Size = UDim2.new(1, -130, 1, 0) t.AutomaticSize = Enum.AutomaticSize.None t.TextYAlignment = Enum.TextYAlignment.Center
	local l = Theme.label(nr, if sold then "Épuisé" else ("Restant : " .. o.left .. " / " .. o.limit), 15, if sold then Theme.colors.bad else Theme.colors.text)
	l.AnchorPoint = Vector2.new(1, 0) l.Position = UDim2.fromScale(1, 0) l.Size = UDim2.new(0, 130, 1, 0) l.AutomaticSize = Enum.AutomaticSize.None l.TextXAlignment = Enum.TextXAlignment.Right l.TextYAlignment = Enum.TextYAlignment.Center
	local s = Theme.label(text, o.sub, 15, Theme.colors.text) s.LayoutOrder = 2 s.Name = "Sub"
	local bottom = Theme.frame(col, Theme.colors.panel, UDim2.new(1, 0, 0, 44)) bottom.BackgroundTransparency = 1 bottom.LayoutOrder = 2
	if o.rot then
		local tag = Theme.label(bottom, "Offre du jour", 15, Theme.colors.text) tag.AutomaticSize = Enum.AutomaticSize.XY tag.Size = UDim2.new() tag.BackgroundTransparency = 0 tag.BackgroundColor3 = Theme.colors.warn
		tag.AnchorPoint = Vector2.new(0, 0.5) tag.Position = UDim2.fromScale(0, 0.5) Theme.corner(tag, 6) Theme.padding(tag, 6)
	end
	if not sold then
		local bs = Theme.frame(bottom, Theme.colors.panel, UDim2.fromScale(1, 1)) bs.BackgroundTransparency = 1
		local lay = Theme.listLayout(bs, 6, true) lay.HorizontalAlignment = Enum.HorizontalAlignment.Right lay.VerticalAlignment = Enum.VerticalAlignment.Center
		if o.five then Theme.button(bs, "×5", Theme.colors.accent, UDim2.fromOffset(76, 44)).LayoutOrder = 1 end
		Theme.button(bs, "Acheter (" .. o.price .. ")", Theme.colors.good, UDim2.fromOffset(120, 44)).LayoutOrder = 2
	end
end
-- 3. Destin (liste tactile)
local _, c3 = window("destin", "Destin")
local sel = "forge"
local SECT = { { 2, "Activités" }, { 1, "Équipement" }, { 3, "Maîtrise des armes" } }
local COL = { degats = Color3.fromRGB(196, 84, 56), defense = Color3.fromRGB(70, 120, 176), xp = Color3.fromRGB(96, 150, 84), ecus = Color3.fromRGB(206, 166, 64) }
local intro = Theme.label(c3, "Chaque action te spécialise : chasser, explorer, forger… Les niveaux de branche donnent des bonus permanents.", 15) intro.LayoutOrder = 1
local sum = Theme.frame(c3, Theme.colors.panelAlt, UDim2.fromScale(1, 0)) sum.AutomaticSize = Enum.AutomaticSize.Y sum.LayoutOrder = 2 Theme.corner(sum, 8) Theme.padding(sum, 10)
Theme.label(sum, "Bonus actuels : +4,0 % dégâts infligés  ·  +2,5 % expérience gagnée  ·  +1,0 % écus gagnés", 16)
local order, n = 2, 0
for _, sec in SECT do
	local h = Theme.label(c3, sec[2], 18) h.Font = Theme.fonts.title order += 1 h.LayoutOrder = order
	for _, tr in Destiny.tracks do
		if tr.ring == sec[1] then
			n += 1 order += 1
			local chosen = tr.id == sel
			local card = Instance.new("TextButton") card.Text = "" card.AutoButtonColor = false card.BackgroundColor3 = if chosen then Theme.colors.panelAlt else Theme.colors.cream card.BorderSizePixel = 0
			card.Size = UDim2.new(1, 0, 0, 56) card.AutomaticSize = Enum.AutomaticSize.Y card.LayoutOrder = order card.Parent = c3 Theme.corner(card, 8) Theme.stroke(card, if chosen then COL[tr.bonus] else Theme.colors.stroke, if chosen then 3 else 1)
			local bd = Theme.frame(card, COL[tr.bonus], UDim2.new(0, 6, 1, -16)) bd.Position = UDim2.fromOffset(8, 8) Theme.corner(bd, 3)
			local inner = Theme.frame(card, Theme.colors.panel, UDim2.fromScale(1, 0)) inner.BackgroundTransparency = 1 inner.AutomaticSize = Enum.AutomaticSize.Y
			local pd = Instance.new("UIPadding") pd.PaddingTop = UDim.new(0, 8) pd.PaddingBottom = UDim.new(0, 8) pd.PaddingLeft = UDim.new(0, 22) pd.PaddingRight = UDim.new(0, 8) pd.Parent = inner
			Theme.listLayout(inner, 4)
			local row = Theme.frame(inner, Theme.colors.panel, UDim2.new(1, 0, 0, 26)) row.BackgroundTransparency = 1 row.LayoutOrder = 1
			local nm = Theme.label(row, tr.id, 17) nm.Size = UDim2.new(1, -120, 1, 0) nm.AutomaticSize = Enum.AutomaticSize.None nm.TextYAlignment = Enum.TextYAlignment.Center
			local lv = Theme.label(row, "Niv. " .. (n * 3 % 11) .. " / 10", 16) lv.AnchorPoint = Vector2.new(1, 0) lv.Position = UDim2.fromScale(1, 0) lv.Size = UDim2.new(0, 120, 1, 0) lv.AutomaticSize = Enum.AutomaticSize.None lv.TextXAlignment = Enum.TextXAlignment.Right lv.TextYAlignment = Enum.TextYAlignment.Center
			local bar, set = Theme.bar(inner, COL[tr.bonus], 8) bar.LayoutOrder = 2 set((n * 37 % 100) / 100)
			if chosen then local d = Theme.label(inner, tr.id .. " — niveau 3 / 10\n+0,5 % dégâts infligés par niveau (actuellement +1,5 %)\nXP de branche : 120 / 400", 16) d.LayoutOrder = 3 end
		end
	end
end
-- 4. Récompense quotidienne : ancien code (auto + UISizeConstraint) et nouveau (hauteur calculée)
local pop = Theme.frame(gui, Theme.colors.backdrop, UDim2.fromScale(1, 1)) pop.Name = "daily" pop.Visible = false pop.BackgroundTransparency = 0.3 scenes.daily = pop
local function daily(x, fixed)
	local panel = Theme.parchment(pop, UDim2.fromOffset(300, 0)) panel.AnchorPoint = Vector2.new(0.5, 0.5) panel.Position = UDim2.new(x, 0, 0.5, 0) panel.AutomaticSize = Enum.AutomaticSize.Y Theme.padding(panel, 12)
	local content = Theme.frame(panel, Theme.colors.panel, UDim2.fromScale(1, 0)) content.BackgroundTransparency = 1 content.AutomaticSize = Enum.AutomaticSize.Y Theme.listLayout(content, 8)
	Theme.title(content, if fixed then "Après" else "Avant").LayoutOrder = 0
	local sc = Instance.new("ScrollingFrame") sc.BackgroundTransparency = 1 sc.BorderSizePixel = 0 sc.Size = UDim2.fromScale(1, 0) sc.CanvasSize = UDim2.new() sc.AutomaticCanvasSize = Enum.AutomaticSize.Y sc.ScrollBarThickness = 4 sc.LayoutOrder = 1 sc.Parent = content
	local lay = Theme.listLayout(sc, 6)
	if not fixed then sc.AutomaticSize = Enum.AutomaticSize.Y local cap = Instance.new("UISizeConstraint") cap.MaxSize = Vector2.new(math.huge, 140) cap.Parent = sc end
	for i = 1, 8 do Theme.label(sc, "Récompense " .. i .. " : +" .. i * 10 .. " écus", 17) end
	local btn = Theme.button(content, "Réclamer", Theme.colors.good, UDim2.new(1, 0, 0, 48)) btn.LayoutOrder = 2
	Theme.button(content, "Plus tard", Theme.colors.accent, UDim2.new(1, 0, 0, 44)).LayoutOrder = 3
	if fixed then local function fit() sc.Size = UDim2.new(1, 0, 0, math.min(lay.AbsoluteContentSize.Y, 140)) end lay:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(fit) fit() end
	return panel, sc
end
local pa, sa = daily(0.27, false)
local pb, sb = daily(0.73, true)
-- 5. Arsenal : corps avant (max 260) et après (ajusté à la page)
local function arsenal(name, bodyH, noScroll)
	local w, c = window(name, "Arsenal")
	c.ScrollingEnabled = not noScroll
	local hl = Theme.frame(c, Theme.colors.panel, UDim2.new(1, 0, 0, 44)) hl.BackgroundTransparency = 1 hl.LayoutOrder = 1
	Theme.label(hl, "Arme en main : Épée de la garde", 17).Size = UDim2.new(1, 0, 1, 0)
	local body = Theme.frame(c, Theme.colors.panel, UDim2.new(1, 0, 0, bodyH)) body.BackgroundTransparency = 1 body.LayoutOrder = 2
	local function sc(x, w)
		local s = Instance.new("ScrollingFrame") s.BackgroundTransparency = 1 s.BorderSizePixel = 0 s.Position = UDim2.fromScale(x, 0) s.Size = UDim2.new(w, -6, 1, 0) s.CanvasSize = UDim2.fromOffset(0, 900) s.ScrollBarThickness = 6 s.Parent = body Theme.listLayout(s, 6) return s
	end
	local cats = sc(0, 0.22) for i = 1, 8 do Theme.button(cats, "Catégorie " .. i, if i == 2 then Theme.colors.good else Theme.colors.accent, UDim2.new(1, -10, 0, 44)).LayoutOrder = i end
	local ws = sc(0.22, 0.42) for i = 1, 8 do
		local r = Instance.new("TextButton") r.Text = "" r.BackgroundColor3 = if i == 2 then Theme.colors.panelAlt else Theme.colors.cream r.Size = UDim2.new(1, -10, 0, 50) r.LayoutOrder = i r.Parent = ws Theme.corner(r, 8)
		local rar = ({ "commun", "rare", "epique", "legendaire" })[(i - 1) % 4 + 1]
		band(r, rar, 6)
		local nm = Theme.label(r, "Arme " .. i, 17) nm.Position = UDim2.fromOffset(20, 4) nm.Size = UDim2.new(1, -24, 0, 22) nm.AutomaticSize = Enum.AutomaticSize.None
		local inf = Theme.label(r, "Niveau " .. i * 3 .. "  ·  " .. rar, 15) inf.Position = UDim2.fromOffset(20, 26) inf.Size = UDim2.new(1, -24, 0, 18) inf.AutomaticSize = Enum.AutomaticSize.None
	end
	local det = Theme.frame(body, Theme.colors.panelAlt, UDim2.new(0.36, 0, 1, 0)) det.Position = UDim2.fromScale(0.64, 0) Theme.corner(det, 8)
	local nm = Theme.label(det, "Épée de la garde\nNiveau 6 · Rare", 17) nm.Position = UDim2.new(0, 0, 1, -102) nm.Size = UDim2.new(1, 0, 0, 58) nm.AutomaticSize = Enum.AutomaticSize.None nm.TextXAlignment = Enum.TextXAlignment.Center
	local eq = Theme.button(det, "Équiper", Theme.colors.accent, UDim2.new(1, -4, 0, 44)) eq.AnchorPoint = Vector2.new(0.5, 1) eq.Position = UDim2.new(0.5, 0, 1, -2)
	return c
end
local ao = arsenal("arsenal_old", 260, false)
local an = arsenal("arsenal_new", 241, true)
-- 6. Cartes d'état
local _, c6 = window("etats", "États des pages")
local function card(kind, title, hint, glyph)
	local k = Theme.frame(c6, Theme.colors.panelAlt, UDim2.fromScale(1, 0)) k.AutomaticSize = Enum.AutomaticSize.Y Theme.corner(k, 10) Theme.stroke(k, Theme.colors.stroke, 1.5) Theme.padding(k, 14)
	local lay = Theme.listLayout(k, 8) lay.HorizontalAlignment = Enum.HorizontalAlignment.Center
	local b = Theme.frame(k, if kind == "error" then Theme.colors.bad else Theme.colors.accent, UDim2.fromOffset(44, 44)) b.LayoutOrder = 1 Theme.corner(b, 22)
	local g = Theme.label(b, glyph, 26, Theme.colors.cream) g.Font = Theme.fonts.title g.Size = UDim2.fromScale(1, 1) g.AutomaticSize = Enum.AutomaticSize.None g.TextXAlignment = Enum.TextXAlignment.Center g.TextYAlignment = Enum.TextYAlignment.Center
	local h = Theme.label(k, title, 18) h.Font = Theme.fonts.title h.TextXAlignment = Enum.TextXAlignment.Center h.LayoutOrder = 2
	if hint then local d = Theme.label(k, hint, 15) d.TextXAlignment = Enum.TextXAlignment.Center d.LayoutOrder = 3 end
	return k
end
card("loading", "Chargement…", "Les informations arrivent. Si cela dure, ferme la page puis rouvre-la.", "…")
card("empty", "Aucune boutique ouverte", "Approche-toi d'un marchand et parle-lui pour voir son stock.", "–")
card("error", "Succès indisponibles pour le moment.", nil, "!")
task.wait(0.5)
-- Mesures
local function subInfo(name) local s = scenes[name].Content:FindFirstChild("Sub", true) return s end
local o1 = scenes.shop_old.Content:GetChildren()
for _, ch in scenes.shop_old.Content:GetChildren() do local s = ch:FindFirstChild("Sub") if s then table.insert(out, "shop_old sous-titre : texte " .. s.TextBounds.Y .. " px pour une zone de " .. s.AbsoluteSize.Y .. " px, carte " .. ch.AbsoluteSize.Y) end end
for _, ch in scenes.shop_new.Content:GetChildren() do if ch:IsA("Frame") then local s = ch:FindFirstChild("Sub", true) table.insert(out, "shop_new carte " .. ch.AbsoluteSize.Y .. " px, sous-titre " .. (s and s.TextBounds.Y or 0) .. " px") end end
table.insert(out, "daily AVANT : défilant " .. tostring(sa.AbsoluteSize) .. " carte " .. tostring(pa.AbsoluteSize) .. " | APRÈS : défilant " .. tostring(sb.AbsoluteSize) .. " carte " .. tostring(pb.AbsoluteSize))
table.insert(out, "arsenal AVANT : page " .. ao.AbsoluteSize.Y .. " canevas " .. ao.AbsoluteCanvasSize.Y .. " | APRÈS : page " .. an.AbsoluteSize.Y .. " canevas " .. an.AbsoluteCanvasSize.Y)
table.insert(out, "destin : canevas " .. scenes.destin.Content.AbsoluteCanvasSize.Y .. " pour " .. scenes.destin.Content.AbsoluteSize.Y)
return table.concat(out, "\n")
