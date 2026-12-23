--!strict
-- L'objet devient l'écran : un panneau (ancré au centre) grandit depuis la place exacte de l'objet tenu.
-- Calcul dans logic/GestureTimeline.cover ; PageManager fait de même pour les pages.

local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local GestureTimeline = require(Shared.logic.GestureTimeline)

local Morph = {}

-- `origin` : rectangle de l'écran entier. `done` est appelé une fois le panneau à sa place, même sans animation.
function Morph.grow(panel: GuiObject, origin: GestureTimeline.Rect?, still: boolean, done: () -> ())
	local scale = panel:FindFirstChild("MorphScale") :: UIScale?
	if scale == nil then
		local created = Instance.new("UIScale")
		created.Name = "MorphScale"
		created.Parent = panel
		scale = created
	end
	local parent = panel.Parent :: GuiObject
	local rest = panel:GetAttribute("MorphRest") :: UDim2?
	if rest == nil then
		rest = panel.Position
		panel:SetAttribute("MorphRest", rest)
	end
	(scale :: UIScale).Scale = 1
	panel.Position = rest :: UDim2
	if origin == nil or still then
		done()
		return
	end
	local size = panel.AbsoluteSize
	local at = GestureTimeline.cover(
		{ w = math.max(1, size.X), h = math.max(1, size.Y) },
		origin,
		parent.AbsolutePosition.X,
		parent.AbsolutePosition.Y + GuiService:GetGuiInset().Y
	);
	(scale :: UIScale).Scale = at.scale
	panel.Position = UDim2.fromOffset(at.x, at.y)
	local info =
		TweenInfo.new(GestureTimeline.MORPH, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(scale :: UIScale, info, { Scale = 1 }):Play()
	local slide = TweenService:Create(panel, info, { Position = rest })
	slide.Completed:Once(function()
		done()
	end)
	slide:Play()
end

return Morph
