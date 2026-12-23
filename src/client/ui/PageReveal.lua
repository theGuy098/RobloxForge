--!strict
-- Ouverture d'une page à la place de l'objet (plan §20.4). La page est déjà bâtie à sa place finale : une
-- fenêtre de découpe grandit autour d'elle depuis l'endroit de l'objet, donc les boutons déjà découverts
-- répondent pendant l'ouverture. Un accessoire dessiné suit le bord : les deux baguettes du rouleau, le rabat
-- du sac, la page qui tourne. Réutilisable par n'importe quel écran : voir `PageReveal.wrap`.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UiPalette = require(ReplicatedStorage:WaitForChild("Shared").logic.UiPalette)
local Theme = require(script.Parent.Theme)

local PageReveal = {}

-- Taille de départ quand l'objet n'est pas visible à l'écran (px).
local DEFAULT_WIDTH, DEFAULT_HEIGHT = 120, 90
local ROD = 16 -- px : épaisseur d'une baguette, du rabat
local KNOB = 8 -- px : bout de baguette qui dépasse

-- Baguette du rouleau : bois sombre arrondi, bouts d'or mat. `vertical` : dressée le long d'un bord.
local function rod(parent: GuiObject, vertical: boolean, color: Color3, knobs: boolean): Frame
	local bar = Theme.frame(parent, color, UDim2.new())
	bar.Name = "Baguette"
	bar.ZIndex = 50
	bar.Visible = false
	Theme.corner(bar, ROD // 2)
	local shade = Instance.new("UIGradient")
	shade.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Theme.darken(Theme.scene.light, 0.45)),
		ColorSequenceKeypoint.new(0.4, Theme.scene.light),
		ColorSequenceKeypoint.new(1, Theme.darken(Theme.scene.light, 0.55)),
	})
	shade.Rotation = if vertical then 0 else 90
	shade.Parent = bar
	if knobs then
		for side = 0, 1 do
			local knob = Theme.frame(bar, Theme.colors.stroke, UDim2.fromOffset(ROD - 4, KNOB + 6))
			knob.AnchorPoint = Vector2.new(0.5, side)
			knob.Position = UDim2.new(0.5, 0, 1 - side, if side == 1 then 6 else -6)
			knob.ZIndex = 49
			Theme.corner(knob, 4)
		end
	end
	return bar
end

export type Host = {
	clip: Frame,
	holder: Frame,
	-- Place la découpe pour l'avancement `a` (0 à 1), depuis `origin` (centre de l'objet, repère du parent).
	set: (a: number, kind: string, origin: Vector2?) -> (),
	-- État de repos : aucune découpe, aucun accessoire.
	rest: () -> (),
}

-- Enveloppe : `holder` reçoit la fenêtre à sa place finale, `clip` la découvre.
function PageReveal.wrap(parent: GuiObject, name: string): Host
	local clip = Instance.new("Frame")
	clip.Name = name .. "Decoupe"
	clip.BackgroundTransparency = 1
	clip.Size = UDim2.fromScale(1, 1)
	clip.Parent = parent
	local holder = Instance.new("Frame")
	holder.Name = name .. "Place"
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromScale(1, 1)
	holder.Parent = clip

	-- Accessoires dans leur propre cadre : SfxController joue un son quand un enfant direct du voile paraît.
	local props = Instance.new("Frame")
	props.Name = "Accessoires"
	props.BackgroundTransparency = 1
	props.Size = UDim2.fromScale(1, 1)
	props.ZIndex = 50
	props.Parent = parent
	local wood = Theme.rgb(UiPalette.day.soft)
	local left = rod(props, true, wood, true)
	local right = rod(props, true, wood, true)
	local flap = rod(props, false, wood, false)
	local leaf = rod(props, true, Theme.colors.panelLight, false)

	local function hideProps()
		left.Visible, right.Visible, flap.Visible, leaf.Visible = false, false, false, false
	end

	local function rest()
		clip.ClipsDescendants = false
		clip.Position = UDim2.new()
		clip.Size = UDim2.fromScale(1, 1)
		holder.Position = UDim2.new()
		holder.Size = UDim2.fromScale(1, 1)
		hideProps()
	end

	local function set(a: number, kind: string, origin: Vector2?)
		if a >= 1 or kind == "none" then
			rest()
			return
		end
		-- Zone finale : la fenêtre elle-même, pas tout l'écran.
		local total = parent.AbsoluteSize
		local window = holder:FindFirstChildWhichIsA("GuiObject")
		local final = Rect.new(0, 0, total.X, total.Y)
		if window ~= nil then
			local corner = window.AbsolutePosition - holder.AbsolutePosition
			local size = window.AbsoluteSize
			final = Rect.new(corner.X, corner.Y, corner.X + size.X, corner.Y + size.Y)
		end
		local center = origin
			or Vector2.new(final.Min.X + final.Width / 2, final.Min.Y + final.Height / 2)
		center = Vector2.new(
			math.clamp(center.X, final.Min.X, final.Max.X),
			math.clamp(center.Y, final.Min.Y, final.Max.Y)
		)
		local x0, x1 = final.Min.X, final.Max.X
		local y0, y1 = final.Min.Y, final.Max.Y
		local function mix(from: number, to: number, share: number): number
			return from + (to - from) * share
		end
		hideProps()
		if kind == "unroll" then
			-- La hauteur se pose vite, puis le parchemin s'écarte entre ses deux baguettes.
			local tall = math.min(1, a * 2.2)
			y0 = mix(center.Y - DEFAULT_HEIGHT / 2, y0, tall)
			y1 = mix(center.Y + DEFAULT_HEIGHT / 2, y1, tall)
			x0 = mix(center.X - ROD, x0, a)
			x1 = mix(center.X + ROD, x1, a)
			for index, bar in { left, right } do
				bar.Visible = true
				bar.AnchorPoint = Vector2.new(0.5, 0)
				bar.Position = UDim2.fromOffset(if index == 1 then x0 else x1, y0 - 2)
				bar.Size = UDim2.fromOffset(ROD, y1 - y0 + 4)
			end
		elseif kind == "lift" then
			-- Le rabat se soulève : la page paraît de bas en haut.
			local wide = math.min(1, a * 2.2)
			x0 = mix(center.X - DEFAULT_WIDTH / 2, x0, wide)
			x1 = mix(center.X + DEFAULT_WIDTH / 2, x1, wide)
			y0 = mix(math.min(center.Y + DEFAULT_HEIGHT / 2, y1 - ROD), y0, a)
			y1 = mix(math.min(center.Y + DEFAULT_HEIGHT / 2, y1), y1, wide)
			flap.Visible = true
			flap.Position = UDim2.fromOffset(x0, y0 - ROD / 2)
			flap.Size = UDim2.fromOffset(x1 - x0, ROD)
		elseif kind == "turn" then
			-- La page tourne depuis la tranche, à gauche.
			x1 = mix(x0 + ROD, x1, a)
			leaf.Visible = true
			leaf.AnchorPoint = Vector2.new(0.5, 0)
			leaf.Position = UDim2.fromOffset(x1, y0)
			leaf.Size = UDim2.fromOffset(ROD * (1.4 - a), y1 - y0)
		else
			x0, x1 = mix(center.X, x0, a), mix(center.X, x1, a)
			y0, y1 = mix(center.Y, y0, a), mix(center.Y, y1, a)
		end
		clip.ClipsDescendants = true
		clip.Position = UDim2.fromOffset(x0, y0)
		clip.Size = UDim2.fromOffset(math.max(0, x1 - x0), math.max(0, y1 - y0))
		holder.Position = UDim2.fromOffset(-x0, -y0)
		holder.Size = UDim2.fromOffset(total.X, total.Y)
	end

	return { clip = clip, holder = holder, set = set, rest = rest }
end

return PageReveal
