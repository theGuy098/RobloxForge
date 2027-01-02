--!strict
-- Affichage du menu en rond : disques de nuit cerclés d'or mat, entrée visée en ivoire, fêlure d'or vivant qui court
-- de la paume jusqu'à elle. Placement et sélection : logic/RadialMenu. Entrées et touches : MarkMenu.
-- Le ScreenGui couvre tout l'écran (ScreenInsets None) : ses pixels sont ceux de la caméra.

local RunService = game:GetService("RunService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local RadialMenu = require(Shared.logic.RadialMenu)
local Fissure = require(script.Parent.Fissure)
local Glyphs = require(script.Parent.Glyphs)
local GlyphView = require(script.Parent.GlyphView)
local LivingGold = require(script.Parent.LivingGold)
local Theme = require(script.Parent.Theme)

export type Entry = {
	id: string,
	caption: string,
	hint: string?, -- touche affichée sous le nom, au centre
	shapes: { Glyphs.Shape },
}

export type View = {
	layout: RadialMenu.Layout,
	select: (index: number?) -> (),
	close: () -> (),
	destroy: () -> (),
}

local RadialMenuView = {}

local VEIL = 0.62 -- transparence du voile : le monde reste lisible derrière
local DISC = 0.12
local GLYPH_SHARE = 0.52 -- pictogramme, en part du diamètre
-- Rayon du disque central, en part du vide : l'anneau qui reste laisse voir courir la fêlure.
local CORE_DISC = 0.7
local PULSE = 1.12 -- taille de l'entrée visée
local CENTRE_WIDTH = 132

type Piece = {
	disc: Frame,
	stroke: UIStroke,
	glyph: GlyphView.View,
	caption: TextLabel?,
	scale: UIScale,
	gold: UIStroke,
	crack: Frame?,
}

local function round(parent: Instance)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = parent
end

local function shadowed(label: TextLabel)
	label.TextStrokeColor3 = Theme.night.panel
	label.TextStrokeTransparency = 0.25
end

-- `gui` : ScreenGui plein écran ; `empty` : texte du centre quand rien n'est visé ; `depart` : point d'où sort la roue
-- (la marque sur l'avant-bras), son centre par défaut.
function RadialMenuView.open(
	gui: ScreenGui,
	layout: RadialMenu.Layout,
	entries: { Entry },
	empty: string,
	reduced: boolean,
	depart: { x: number, y: number }?
): View
	local fromX = if depart then depart.x else layout.x
	local fromY = if depart then depart.y else layout.y
	local veil = Instance.new("Frame")
	veil.Name = "Veil"
	veil.BackgroundColor3 = Theme.night.shade
	veil.BackgroundTransparency = if reduced then VEIL else 1
	veil.BorderSizePixel = 0
	veil.Size = UDim2.fromScale(1, 1)
	veil.ZIndex = 1
	veil.Parent = gui

	local wheel = Instance.new("Frame")
	wheel.Name = "Wheel"
	wheel.BackgroundTransparency = 1
	wheel.Size = UDim2.fromScale(1, 1)
	wheel.ZIndex = 2
	wheel.Parent = gui

	-- Centre : nom de l'entrée visée. Le disque reste plus petit que le vide laissé par l'anneau.
	local core = Instance.new("Frame")
	core.Name = "Core"
	core.AnchorPoint = Vector2.new(0.5, 0.5)
	core.BackgroundColor3 = Theme.night.panel
	core.BackgroundTransparency = 0.28
	core.BorderSizePixel = 0
	core.Position = UDim2.fromOffset(layout.x, layout.y)
	core.Size = UDim2.fromOffset(layout.core * CORE_DISC * 2, layout.core * CORE_DISC * 2)
	core.ZIndex = 4
	core.Parent = wheel
	round(core)
	local coreStroke = Instance.new("UIStroke")
	coreStroke.Color = Theme.gold.mask
	coreStroke.Thickness = 1.5
	coreStroke.Parent = core
	LivingGold.apply(coreStroke, 90)
	local coreScale = Instance.new("UIScale")
	coreScale.Parent = core

	local width = math.min(CENTRE_WIDTH, layout.core * 1.25)
	local name = Theme.label(core, empty, 16, Theme.night.muted)
	name.Font = Theme.fonts.title
	name.AnchorPoint = Vector2.new(0.5, 0.5)
	name.AutomaticSize = Enum.AutomaticSize.None
	name.TextXAlignment = Enum.TextXAlignment.Center
	name.TextYAlignment = Enum.TextYAlignment.Center
	name.Position = UDim2.fromScale(0.5, 0.5)
	name.Size = UDim2.fromOffset(width, layout.core * 0.8)
	name.ZIndex = 6
	local fit = Instance.new("UITextSizeConstraint")
	fit.MinTextSize = 11
	fit.MaxTextSize = if layout.core > 60 then 20 else 14
	fit.Parent = name
	name.TextScaled = true
	local hint = Theme.label(core, "", 15, Theme.night.muted)
	hint.AnchorPoint = Vector2.new(0.5, 1)
	hint.AutomaticSize = Enum.AutomaticSize.None
	hint.TextXAlignment = Enum.TextXAlignment.Center
	hint.Position = UDim2.fromScale(0.5, 0.88)
	hint.Size = UDim2.fromOffset(width, 16)
	hint.ZIndex = 6
	hint.Visible = layout.core > 60

	local pieces: { Piece } = {}
	for index, item in layout.items do
		local entry = entries[index]
		local disc = Instance.new("Frame")
		disc.Name = entry.id
		disc.AnchorPoint = Vector2.new(0.5, 0.5)
		disc.BackgroundColor3 = Theme.night.panel
		disc.BackgroundTransparency = DISC
		disc.BorderSizePixel = 0
		disc.Position = UDim2.fromOffset(layout.x, layout.y)
		disc.Size = UDim2.fromOffset(item.size, item.size)
		disc.ZIndex = 5
		disc.Parent = wheel
		round(disc)
		local stroke = Instance.new("UIStroke")
		stroke.Color = Theme.night.trim
		stroke.Thickness = 1.5
		stroke.Parent = disc
		-- Second contour, d'or vivant : posé sur un anneau à part, car un cadre n'a qu'un seul contour.
		local halo = Instance.new("Frame")
		halo.AnchorPoint = Vector2.new(0.5, 0.5)
		halo.BackgroundTransparency = 1
		halo.Position = UDim2.fromScale(0.5, 0.5)
		halo.Size = UDim2.new(1, 5, 1, 5)
		halo.ZIndex = 5
		halo.Parent = disc
		round(halo)
		local gold = Instance.new("UIStroke")
		gold.Color = Theme.gold.mask
		gold.Thickness = 2.5
		gold.Enabled = false
		gold.Parent = halo
		LivingGold.apply(gold)
		local scale = Instance.new("UIScale")
		scale.Scale = if reduced then 1 else 0
		scale.Parent = disc
		local glyph = GlyphView.create(
			disc,
			entry.shapes,
			math.floor(item.size * GLYPH_SHARE),
			Theme.night.text,
			7
		)

		local caption: TextLabel? = nil
		local place = item.caption
		if place ~= nil then
			local label = Theme.label(wheel, entry.caption, 15, Theme.night.text)
			label.AutomaticSize = Enum.AutomaticSize.None
			label.Position = UDim2.fromOffset(place.x, place.y)
			label.Size = UDim2.fromOffset(place.w, place.h)
			label.TextTruncate = Enum.TextTruncate.AtEnd
			label.TextWrapped = false
			label.TextTransparency = if reduced then 0 else 1
			label.TextXAlignment = if item.align == "left"
				then Enum.TextXAlignment.Left
				elseif item.align == "right" then Enum.TextXAlignment.Right
				else Enum.TextXAlignment.Center
			label.ZIndex = 6
			shadowed(label)
			caption = label
		end
		pieces[index] = {
			disc = disc,
			stroke = stroke,
			glyph = glyph,
			caption = caption,
			scale = scale,
			gold = gold,
			crack = nil,
		}
	end

	local selected: number? = nil
	local startedAt = os.clock()
	local closingAt: number? = nil
	local connection: RBXScriptConnection? = nil

	local function destroy()
		if connection ~= nil then
			connection:Disconnect()
			connection = nil
		end
		veil:Destroy()
		wheel:Destroy()
	end

	-- Taille affichée : ouverture, ou retour vers la paume, fois le gonflement de l'entrée visée.
	local function draw()
		local now = os.clock()
		local t = now - startedAt
		local closing = if closingAt ~= nil
			then math.clamp((now - closingAt) / RadialMenu.CLOSE_TIME, 0, 1)
			else 0
		local settled = true
		for index, piece in pieces do
			local item = layout.items[index]
			local a = RadialMenu.reveal(index, t, reduced) * (1 - closing)
			if a ~= 1 then
				settled = false
			end
			piece.disc.Position =
				UDim2.fromOffset(fromX + (item.x - fromX) * a, fromY + (item.y - fromY) * a)
			local goal = math.max(0, a) * (if index == selected then PULSE else 1)
			local scale = piece.scale.Scale
			-- Rattrapage doux du gonflement ; l'ouverture, elle, suit sa courbe.
			local value = if a == 1 and not reduced then scale + (goal - scale) * 0.35 else goal
			if math.abs(goal - value) > 0.002 then
				settled = false
			else
				value = goal
			end
			piece.scale.Scale = value
			if piece.caption ~= nil then
				local shown = math.clamp(a * 2 - 1, 0, 1)
				piece.caption.TextTransparency = 1 - shown
				piece.caption.TextStrokeTransparency = 1 - shown * 0.75
			end
		end
		local whole = math.clamp(t / 0.16, 0, 1) * (1 - closing)
		if reduced then
			whole = 1 - closing
		end
		veil.BackgroundTransparency = 1 - (1 - VEIL) * whole
		coreScale.Scale = whole
		if depart ~= nil then
			core.Position = UDim2.fromOffset(
				fromX + (layout.x - fromX) * whole,
				fromY + (layout.y - fromY) * whole
			)
		end
		if closing >= 1 then
			destroy()
		elseif settled and closingAt == nil and whole >= 1 and connection ~= nil then
			connection:Disconnect()
			connection = nil
		end
	end

	local function wake()
		if connection == nil then
			connection = RunService.RenderStepped:Connect(draw)
		end
	end
	draw()
	wake()

	local function paint(index: number, on: boolean)
		local piece = pieces[index]
		piece.disc.BackgroundColor3 = if on then Theme.colors.panel else Theme.night.panel
		piece.disc.BackgroundTransparency = if on then 0 else DISC
		piece.stroke.Color = if on then Theme.colors.trim else Theme.night.trim
		piece.gold.Enabled = on
		piece.glyph.tint(if on then Theme.colors.text else Theme.night.text)
		if piece.caption ~= nil then
			piece.caption.TextColor3 = if on then Theme.gold.light else Theme.night.text
		end
		if on and piece.crack == nil then
			-- La fêlure part du bord du centre et s'arrête au bord de l'entrée.
			local item = layout.items[index]
			local dx, dy = item.x - layout.x, item.y - layout.y
			local length = math.max(1, math.sqrt(dx * dx + dy * dy))
			local from = layout.core * CORE_DISC + 2
			local to = length - item.size / 2 * PULSE + 2
			if to - from > 4 then
				piece.crack = LivingGold.crack(
					wheel,
					Fissure.build(
						layout.x + dx / length * from,
						layout.y + dy / length * from,
						layout.x + dx / length * to,
						layout.y + dy / length * to,
						{ seed = index * 7 + 3, steps = 5, branches = 2, width = 3 }
					),
					Theme.gold.core,
					3
				)
			end
		end
		if piece.crack ~= nil then
			piece.crack.Visible = on
		end
	end

	return {
		layout = layout,
		select = function(index: number?)
			if index == selected or closingAt ~= nil then
				return
			end
			if selected ~= nil then
				paint(selected, false)
			end
			selected = index
			if index ~= nil then
				paint(index, true)
			end
			local entry = if index then entries[index] else nil
			name.Text = if entry then entry.caption else empty
			name.TextColor3 = if entry then Theme.night.text else Theme.night.muted
			hint.Text = if entry and entry.hint then entry.hint else ""
			wake()
		end,
		close = function()
			if closingAt ~= nil then
				return
			end
			if reduced then
				destroy()
				return
			end
			for _, piece in pieces do
				if piece.crack ~= nil then
					piece.crack.Visible = false
				end
			end
			closingAt = os.clock()
			wake()
		end,
		destroy = destroy,
	}
end

return RadialMenuView
