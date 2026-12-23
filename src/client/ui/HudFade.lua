--!strict
-- L'écran vide : fait apparaître et disparaître en douceur les barres du bas (règles dans logic/HudVisibility).
-- `HudFade.group` renvoie un cadre ordinaire : la barre y pose ses éléments comme avant, sans s'occuper du fondu.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local HudVisibility = require(Shared.logic.HudVisibility)
local State = require(script.Parent.Parent.controllers.State)
local CombatPulse = require(script.Parent.CombatPulse)
local PageManager = require(script.Parent.PageManager)
local TouchMode = require(script.Parent.TouchMode)

local HudFade = {}

-- Marge autour d'un groupe : un CanvasGroup coupe ce qui dépasse, donc les contours.
local MARGIN = 6

type Bound = { group: HudVisibility.Group, canvas: CanvasGroup }

local bound: { Bound } = {}
local state = HudVisibility.new()
local connection: RBXScriptConnection? = nil
local armed = false

-- Vrai si le joueur a au moins une compétence à montrer (barre de classe, d'armure ou arme).
local armedBy: { [string]: boolean } = {}
function HudFade.setArmed(source: string, value: boolean)
	armedBy[source] = value
	armed = false
	for _, on in armedBy do
		armed = armed or on
	end
end

local function step()
	local player = Players.LocalPlayer
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local data = State.player
	local energy = player:GetAttribute("EnergyRatio")
	HudVisibility.update(state, {
		now = os.clock(),
		health = if humanoid ~= nil and humanoid.MaxHealth > 0
			then humanoid.Health / humanoid.MaxHealth
			else 0 / 0, -- illisible : ignoré par la règle
		energy = if type(energy) == "number" then energy else 1,
		-- Tout gain ou perte change cette somme ; sa valeur n'a pas de sens.
		progress = if data then data.level * 1e6 + data.xp + data.ecus * 1.37 else 0 / 0,
		inCombat = CombatPulse.active(),
		menuOpen = PageManager.current() == "menu",
		armed = armed,
		compact = TouchMode.isTouch(),
	})
	for _, entry in bound do
		local alpha = HudVisibility.eased(state.alpha[entry.group])
		entry.canvas.GroupTransparency = 1 - alpha
		-- Invisible : ne prend ni les clics ni le temps de dessin.
		entry.canvas.Visible = alpha > 0.01
	end
end

-- Cadre de taille `size` placé comme demandé, dont tout le contenu suit le fondu de `group`.
function HudFade.group(
	parent: Instance,
	group: HudVisibility.Group,
	size: UDim2,
	position: UDim2,
	anchor: Vector2
): Frame
	local canvas = Instance.new("CanvasGroup")
	canvas.Name = "Fade_" .. group
	canvas.AnchorPoint = anchor
	canvas.BackgroundTransparency = 1
	canvas.GroupTransparency = 1
	canvas.Position = position
		+ UDim2.fromOffset(MARGIN * (2 * anchor.X - 1), MARGIN * (2 * anchor.Y - 1))
	canvas.Size = size + UDim2.fromOffset(MARGIN * 2, MARGIN * 2)
	canvas.Visible = false
	canvas.Parent = parent
	local inner = Instance.new("Frame")
	inner.Name = "Content"
	inner.BackgroundTransparency = 1
	inner.Position = UDim2.fromOffset(MARGIN, MARGIN)
	inner.Size = UDim2.new(1, -MARGIN * 2, 1, -MARGIN * 2)
	inner.Parent = canvas
	table.insert(bound, { group = group, canvas = canvas })
	if connection == nil then
		CombatPulse.start()
		connection = RunService.Heartbeat:Connect(step)
	end
	return inner
end

return HudFade
