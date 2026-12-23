--!strict
-- Quête suivie sur la carte : une zone entourée, pas un point (plan §18.2, logic/ZoneHint). Le losange, posé au
-- centre de la zone, ne sert qu'à la petite carte ronde (option d'aide) : hors de la fenêtre, il reste collé au
-- bord pour donner la direction. La position vient du serveur (QuestState.guide).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local QuestController = require(script.Parent.Parent.controllers.QuestController)

local ZoneHint = require(ReplicatedStorage:WaitForChild("Shared").logic.ZoneHint)
local Theme = require(script.Parent.Theme)

local QuestMarker = {}

local COPPER = Theme.colors.warn
local OUTLINE = Theme.colors.cream

-- Point visé (x, z), ou nil si la quête liée n'a pas de lieu.
function QuestMarker.target(): { x: number, z: number }?
	local state = QuestController.getState()
	local guide = if type(state) == "table" then state.guide else nil
	local target = if type(guide) == "table" then guide.target else nil
	if type(target) == "table" and type(target.x) == "number" and type(target.z) == "number" then
		return target
	end
	return nil
end

-- Zone à entourer, ou nil. Gardée tant que la cible ne change pas.
local cachedKey, cachedCircle = "", nil :: ZoneHint.Circle?
function QuestMarker.circle(): ZoneHint.Circle?
	local target = QuestMarker.target()
	if target == nil then
		return nil
	end
	local key = `{target.x}:{target.z}`
	if key ~= cachedKey then
		cachedKey, cachedCircle = key, ZoneHint.circle(target)
	end
	return cachedCircle
end

-- Cercle tracé à la main sur la carte : un trait de cuivre et un voile très léger.
function QuestMarker.zone(parent: Instance, zIndex: number): Frame
	local frame = Instance.new("Frame")
	frame.Name = "QuestZone"
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.BackgroundColor3 = COPPER
	frame.BackgroundTransparency = 0.86
	frame.BorderSizePixel = 0
	frame.Visible = false
	frame.ZIndex = zIndex
	frame.Parent = parent
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = frame
	Theme.stroke(frame, COPPER, 2.5)
	return frame
end

-- Losange de cuivre cerclé de crème : lisible sur l'herbe, le sable et l'eau.
function QuestMarker.icon(parent: Instance, size: number, zIndex: number): Frame
	local frame = Instance.new("Frame")
	frame.Name = "QuestMarker"
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Size = UDim2.fromOffset(size, size)
	frame.Rotation = 45
	frame.BackgroundColor3 = COPPER
	frame.BorderSizePixel = 0
	frame.Visible = false
	frame.ZIndex = zIndex
	frame.Parent = parent
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.2, 0)
	corner.Parent = frame
	local stroke = Instance.new("UIStroke")
	stroke.Color = OUTLINE
	stroke.Thickness = math.max(2, size / 9)
	stroke.Parent = frame
	return frame
end

-- Place le repère dans une fenêtre ronde centrée sur le joueur. `radius` : rayon utile en pixels.
function QuestMarker.placeRound(
	icon: Frame,
	px: number,
	pz: number,
	pxPerStud: number,
	radius: number
)
	local target = QuestMarker.circle()
	icon.Visible = target ~= nil
	if target == nil then
		return
	end
	local dx, dy = (target.x - px) * pxPerStud, (target.z - pz) * pxPerStud
	local length = math.sqrt(dx * dx + dy * dy)
	if length > radius then
		dx, dy = dx / length * radius, dy / length * radius
	end
	icon.Position = UDim2.new(0.5, dx, 0.5, dy)
end

return QuestMarker
