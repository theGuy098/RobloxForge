--!strict
-- Or vivant : un reflet lent qui glisse sur les dégradés de la marque, de la voix et des légendaires. Une seule boucle
-- pour tout l'écran ; elle s'arrête quand aucun dégradé n'est affiché, et ne bouge pas en mouvements réduits.

local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")

local Fissure = require(script.Parent.Fissure)
local Theme = require(script.Parent.Theme)

local LivingGold = {}

-- Durée d'un passage du reflet (s) et cadence de mise à jour (s) : un reflet lent n'a pas besoin de 60 images.
local PERIOD = 4.5
local STEP = 1 / 20
local SWING = 0.55 -- course du reflet, en part de la largeur

local gradients: { [UIGradient]: number } = {}
local connection: RBXScriptConnection? = nil

local function update()
	local now = os.clock()
	local still = GuiService.ReducedMotionEnabled
	local any = false
	for gradient, phase in gradients do
		if gradient:IsDescendantOf(game) then
			any = true
			if not still then
				gradient.Offset =
					Vector2.new(math.sin((now / PERIOD + phase) * math.pi * 2) * SWING, 0)
			end
		elseif gradient.Parent == nil then
			gradients[gradient] = nil
		end
	end
	if not any and connection ~= nil then
		connection:Disconnect()
		connection = nil
	end
end

local function ensureLoop()
	if connection ~= nil then
		return
	end
	local waited = 0
	connection = RunService.Heartbeat:Connect(function(dt: number)
		waited += dt
		if waited >= STEP then
			waited = 0
			update()
		end
	end)
end

LivingGold.colors = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Theme.gold.deep),
	ColorSequenceKeypoint.new(0.32, Theme.gold.core),
	ColorSequenceKeypoint.new(0.5, Theme.gold.light),
	ColorSequenceKeypoint.new(0.68, Theme.gold.core),
	ColorSequenceKeypoint.new(1, Theme.gold.deep),
})

-- Couvre `parent` (cadre, contour ou texte, de couleur blanche) d'or vivant.
function LivingGold.apply(parent: Instance, rotation: number?): UIGradient
	local gradient = Instance.new("UIGradient")
	gradient.Color = LivingGold.colors
	gradient.Rotation = rotation or 35
	gradient.Parent = parent
	gradients[gradient] = (#parent.Name % 7) / 7
	gradient.Destroying:Once(function()
		gradients[gradient] = nil
	end)
	-- Le parent peut n'être posé dans l'interface qu'un instant plus tard.
	task.defer(ensureLoop)
	return gradient
end

-- Dessine une fêlure calculée par Fissure, segment par segment.
function LivingGold.crack(
	parent: GuiObject,
	segments: { Fissure.Segment },
	color: Color3,
	zindex: number
): Frame
	local holder = Instance.new("Frame")
	holder.Name = "Fissure"
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromScale(1, 1)
	holder.ZIndex = zindex
	holder.Parent = parent
	for _, segment in segments do
		local dx, dy = segment.x2 - segment.x1, segment.y2 - segment.y1
		local piece = Instance.new("Frame")
		piece.AnchorPoint = Vector2.new(0.5, 0.5)
		piece.BackgroundColor3 = color
		piece.BorderSizePixel = 0
		piece.Position =
			UDim2.fromOffset((segment.x1 + segment.x2) / 2, (segment.y1 + segment.y2) / 2)
		-- Un pixel de plus : deux segments voisins se rejoignent sans trou.
		piece.Size = UDim2.fromOffset(math.sqrt(dx * dx + dy * dy) + 1, segment.width)
		piece.Rotation = math.deg(math.atan2(dy, dx))
		piece.ZIndex = zindex
		piece.Parent = holder
	end
	return holder
end

return LivingGold
