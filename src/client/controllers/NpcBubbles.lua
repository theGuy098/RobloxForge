--!strict
-- Bulles de conversation des scènes à deux : de courtes répliques au-dessus des têtes, l'une puis l'autre, quand le
-- joueur est à moins de NpcConversations.timing.range. Le choix de la scène et de la réplique vient de
-- shared/logic/npc/Conversations (pur) ; ici on ne fait que dessiner la bulle de la réplique en cours. Aucun effet de
-- jeu, rien n'est écrit vers le serveur. Une seule bulle existe à la fois.

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local NpcConversations = require(Shared.data.NpcConversations)
local Strings = require(Shared.data.Strings)
local Conversations = require(Shared.logic.npc.Conversations)

local NpcBubbles = {}

export type Pair = { first: Model?, second: Model? }

-- Taille en pixels d'écran (BillboardGui à taille fixe), pensée pour un téléphone tenu en paysage.
local BUBBLE_SIZE = UDim2.fromOffset(270, 58)
local BUBBLE_TEXT_SIZE = 15
-- Hauteur au-dessus de la racine du PNJ (studs) : au-dessus de l'étiquette de nom (3,6) et du repère (5,6).
local BUBBLE_HEIGHT = 7.4
-- La bulle disparaît un peu au-delà de la portée de la conversation (studs).
local BUBBLE_RANGE_MARGIN = 10
local BUBBLE_FILL = Color3.fromRGB(245, 236, 214)
local BUBBLE_INK = Color3.fromRGB(40, 34, 28)
local BUBBLE_TRANSPARENCY = 0.08
local BUBBLE_CORNER = 10 -- pixels
local BUBBLE_PADDING = 8 -- pixels
local FADE_SECONDS = 0.25

local state = Conversations.new()
local current: { key: string, exchange: number, line: number, gui: BillboardGui }? = nil

local function clear()
	if current ~= nil then
		current.gui:Destroy()
		current = nil
	end
end

local function build(root: BasePart, text: string): BillboardGui
	local gui = Instance.new("BillboardGui")
	gui.Name = "NpcBubble"
	gui.Size = BUBBLE_SIZE
	gui.StudsOffset = Vector3.new(0, BUBBLE_HEIGHT, 0)
	gui.MaxDistance = NpcConversations.timing.range + BUBBLE_RANGE_MARGIN
	gui.LightInfluence = 0
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundColor3 = BUBBLE_FILL
	label.BackgroundTransparency = BUBBLE_TRANSPARENCY
	label.TextColor3 = BUBBLE_INK
	label.Font = Enum.Font.Merriweather
	label.TextSize = BUBBLE_TEXT_SIZE
	label.TextWrapped = true
	label.Text = text
	label.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, BUBBLE_CORNER)
	corner.Parent = label
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, BUBBLE_PADDING)
	padding.PaddingRight = UDim.new(0, BUBBLE_PADDING)
	padding.Parent = label
	if not GuiService.ReducedMotionEnabled then
		-- Apparition en fondu ; sous « réduire les animations », la bulle est posée d'un coup.
		label.BackgroundTransparency = 1
		label.TextTransparency = 1
		TweenService:Create(label, TweenInfo.new(FADE_SECONDS), {
			BackgroundTransparency = BUBBLE_TRANSPARENCY,
			TextTransparency = 0,
		}):Play()
	end
	gui.Parent = root
	return gui
end

-- À appeler quelques fois par seconde. `scenePairs` : membres de chaque scène présents (clé « lieu:scène »), `at` :
-- position du joueur local (nil sans personnage), `now` : horloge locale (secondes).
function NpcBubbles.update(scenePairs: { [string]: Pair }, at: Vector3?, now: number)
	local scenes: { Conversations.Scene } = {}
	if at ~= nil then
		for key, pair in scenePairs do
			local place, scene = string.match(key, "^([^:]+):(.+)$")
			local exchanges = if place ~= nil and scene ~= nil
				then (NpcConversations.scenes[place] or {})[scene]
				else nil
			if exchanges ~= nil and pair.first ~= nil and pair.second ~= nil then
				local middle = (pair.first:GetPivot().Position + pair.second:GetPivot().Position)
					/ 2
				table.insert(scenes, {
					id = key,
					distance = (middle - at).Magnitude,
					exchanges = exchanges,
					ready = true,
				})
			end
		end
	end
	local line = Conversations.step(state, now, scenes, NpcConversations.timing)
	if line == nil then
		clear()
		return
	end
	if
		current ~= nil
		and current.key == line.scene
		and current.exchange == line.exchange
		and current.line == line.line
	then
		return
	end
	clear()
	local pair = scenePairs[line.scene]
	local place, scene = string.match(line.scene, "^([^:]+):(.+)$")
	local speaker = if pair == nil then nil elseif line.speaker == 1 then pair.first else pair.second
	local root = if speaker ~= nil then speaker:FindFirstChild("HumanoidRootPart") else nil
	if root == nil or not root:IsA("BasePart") or place == nil or scene == nil then
		return
	end
	local text = Strings.get(NpcConversations.key(place, scene, line.exchange, line.line))
	current =
		{ key = line.scene, exchange = line.exchange, line = line.line, gui = build(root, text) }
end

-- Retire la bulle (fin du jeu, ou PNJ détruits).
function NpcBubbles.stop()
	clear()
end

return NpcBubbles
