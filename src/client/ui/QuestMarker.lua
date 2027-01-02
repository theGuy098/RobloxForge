--!strict
-- Repère doré de la quête liée sur la minimap et la carte. La position vient du serveur (QuestState.guide) ; hors
-- de la fenêtre, le repère reste collé au bord pour donner la direction.

local QuestController = require(script.Parent.Parent.controllers.QuestController)
local Theme = require(script.Parent.Theme)

local QuestMarker = {}

local GOLD = Theme.night.trim
local OUTLINE = Theme.night.panel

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

-- Losange doré cerclé de sombre : lisible sur l'herbe, le sable et l'eau.
function QuestMarker.icon(parent: Instance, size: number, zIndex: number): Frame
	local frame = Instance.new("Frame")
	frame.Name = "QuestMarker"
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Size = UDim2.fromOffset(size, size)
	frame.Rotation = 45
	frame.BackgroundColor3 = GOLD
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

-- Boss de monde annoncé (drapeau bossDeMonde) : un second point, posé par le bandeau d'annonce.
local evenement: { x: number, z: number }? = nil

function QuestMarker.poserEvenement(point: { x: number, z: number }?)
	evenement = point
end

function QuestMarker.evenement(): { x: number, z: number }?
	return evenement
end

-- Le même losange, en rouge : distinct de la quête.
function QuestMarker.iconeEvenement(parent: Instance, size: number, zIndex: number): Frame
	local frame = QuestMarker.icon(parent, size, zIndex)
	frame.Name = "EventMarker"
	frame.BackgroundColor3 = Color3.fromRGB(220, 70, 60)
	return frame
end

-- Place le repère dans une fenêtre ronde centrée sur le joueur. `radius` : rayon utile en pixels.
function QuestMarker.placeRound(
	icon: Frame,
	px: number,
	pz: number,
	pxPerStud: number,
	radius: number,
	point: { x: number, z: number }?
)
	local target = point or QuestMarker.target()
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
