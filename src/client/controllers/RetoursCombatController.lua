--!strict
-- Retours de combat (drapeau `retoursCombat`, éteint) : ce que CombatController et VfxPlayer ne font pas
-- encore. L'animation, le son, l'impact, les chiffres, l'arrêt sur image et la secousse restent chez eux.
--  * l'expérience et le butin volent en ruban vers la marque (avant-bras gauche), 6 icônes au plus ;
--  * « +12 expérience » en ligne groupée (LootToast) ;
--  * gros impact sur un critique fort ou un arc de boss brisé ;
--  * un son quand une compétence est refusée parce qu'elle recharge.
-- Aucune particule : le budget mobile des effets n'est pas touché.

local Players = game:GetService("Players")
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local RetoursCombat = require(Shared.logic.RetoursCombat)
local ServerConfig = require(Shared.data.ServerConfig)
local CombatController = require(script.Parent.combat.CombatController)
local RemoteClient = require(script.Parent.RemoteClient)
local SfxController = require(script.Parent.SfxController)
local State = require(script.Parent.State)
local VfxPlayer = require(script.Parent.VfxPlayer)
local LootToast = require(script.Parent.Parent.ui.LootToast)

local RetoursCombatController = {}

local ICON_SIZE = 11 -- px
local ARRIVAL_SIZE = 34 -- px : halo à l'arrivée sur la marque
local RIBBON_FOLLOW = 0.18 -- part rattrapée par la queue du ruban à chaque image
local HIT_MEMORY = 4 -- s : après ce délai, le gain ne part plus du dernier coup
local XP_COLOR = Color3.fromRGB(255, 206, 92)
local LOOT_COLOR = Color3.fromRGB(244, 236, 214)

type Flight = {
	icon: Frame,
	ribbon: Frame,
	start: number,
	from: Vector2,
	side: number,
	last: Vector2,
	active: boolean,
}

local player = Players.LocalPlayer
local flights: { Flight } = {}
local gui: ScreenGui? = nil
local lastHit: Vector3? = nil
local lastHitAt = 0
local random = Random.new()

local function reducedMotion(): boolean
	return GuiService.ReducedMotionEnabled or player:GetAttribute("ReducedMotion") == true
end

local function screenGui(): ScreenGui
	local current = gui
	if current and current.Parent then
		return current
	end
	local created = Instance.new("ScreenGui")
	created.Name = "RetoursCombat"
	created.ResetOnSpawn = false
	created.IgnoreGuiInset = true -- mêmes coordonnées que WorldToViewportPoint
	created.DisplayOrder = 15
	created.Parent = player:WaitForChild("PlayerGui")
	gui = created
	return created
end

local function project(position: Vector3): Vector2?
	local camera = Workspace.CurrentCamera
	if not camera then
		return nil
	end
	local point, visible = camera:WorldToViewportPoint(position)
	return if visible then Vector2.new(point.X, point.Y) else nil
end

-- La marque : l'avant-bras gauche. Hors champ, un point en bas à gauche.
local function markPoint(): Vector2
	local character = player.Character
	local arm = character
		and (
			character:FindFirstChild("LeftLowerArm")
			or character:FindFirstChild("Left Arm")
			or character:FindFirstChild("HumanoidRootPart")
		)
	if arm and arm:IsA("BasePart") then
		local at = project(arm.Position)
		if at then
			return at
		end
	end
	local camera = Workspace.CurrentCamera
	local size = if camera then camera.ViewportSize else Vector2.new(800, 400)
	return Vector2.new(size.X * 0.4, size.Y * 0.7)
end

local function arrival(at: Vector2, color: Color3)
	local halo = Instance.new("Frame")
	halo.AnchorPoint = Vector2.new(0.5, 0.5)
	halo.Position = UDim2.fromOffset(at.X, at.Y)
	halo.Size = UDim2.fromOffset(ARRIVAL_SIZE, ARRIVAL_SIZE)
	halo.BackgroundColor3 = color
	halo.BackgroundTransparency = 0.45
	halo.BorderSizePixel = 0
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = halo
	halo.Parent = screenGui()
	local started = os.clock()
	local connection: RBXScriptConnection
	connection = RunService.RenderStepped:Connect(function()
		local alpha = (os.clock() - started) / 0.25
		if alpha >= 1 then
			connection:Disconnect()
			halo:Destroy()
			return
		end
		halo.BackgroundTransparency = 0.45 + 0.55 * alpha
	end)
end

local function createFlight(): Flight
	local ribbon = Instance.new("Frame")
	ribbon.AnchorPoint = Vector2.new(0.5, 0.5)
	ribbon.BorderSizePixel = 0
	ribbon.Visible = false
	local gradient = Instance.new("UIGradient")
	gradient.Transparency = NumberSequence.new(1, 0.15) -- la queue du ruban s'efface
	gradient.Parent = ribbon
	ribbon.Parent = screenGui()

	local icon = Instance.new("Frame")
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.Size = UDim2.fromOffset(ICON_SIZE, ICON_SIZE)
	icon.Rotation = 45
	icon.BorderSizePixel = 0
	icon.Visible = false
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 1.5
	stroke.Color = Color3.fromRGB(30, 22, 14)
	stroke.Parent = icon
	icon.Parent = screenGui()

	local flight: Flight = {
		icon = icon,
		ribbon = ribbon,
		start = 0,
		from = Vector2.zero,
		side = 0,
		last = Vector2.zero,
		active = false,
	}
	table.insert(flights, flight)
	return flight
end

local function flying(): number
	local count = 0
	for _, flight in flights do
		if flight.active then
			count += 1
		end
	end
	return count
end

local function freeFlight(): Flight?
	for _, flight in flights do
		if not flight.active then
			return flight
		end
	end
	return if #flights < RetoursCombat.MAX_ICONS then createFlight() else nil
end

local function launch(amount: number, color: Color3)
	local count = RetoursCombat.iconCount(amount, flying())
	if count == 0 then
		return
	end
	if reducedMotion() then
		arrival(markPoint(), color)
		return
	end
	local source = if lastHit and os.clock() - lastHitAt < HIT_MEMORY then project(lastHit) else nil
	local camera = Workspace.CurrentCamera
	local from = source or (if camera then camera.ViewportSize * 0.5 else Vector2.new(400, 200))
	for index = 1, count do
		local flight = freeFlight()
		if not flight then
			return
		end
		flight.active = true
		flight.start = os.clock() + (index - 1) * RetoursCombat.STAGGER_SECONDS
		flight.from = from
		flight.side = random:NextNumber(-1, 1)
		flight.last = from
		flight.icon.BackgroundColor3 = color
		flight.ribbon.BackgroundColor3 = color
	end
end

local function update()
	local now = os.clock()
	local target: Vector2? = nil
	for _, flight in flights do
		if not flight.active or now < flight.start then
			continue
		end
		local goal = target or markPoint()
		target = goal
		local alpha = (now - flight.start) / RetoursCombat.FLIGHT_SECONDS
		if alpha >= 1 then
			flight.active = false
			flight.icon.Visible = false
			flight.ribbon.Visible = false
			arrival(goal, flight.icon.BackgroundColor3)
			continue
		end
		local x, y =
			RetoursCombat.flight(alpha, flight.from.X, flight.from.Y, goal.X, goal.Y, flight.side)
		local here = Vector2.new(x, y)
		-- Ruban : de la position d'il y a un instant à la position actuelle.
		local tail = flight.last:Lerp(here, RIBBON_FOLLOW)
		flight.last = tail
		local delta = here - tail
		local middle = tail + delta / 2
		flight.ribbon.Position = UDim2.fromOffset(middle.X, middle.Y)
		flight.ribbon.Size = UDim2.fromOffset(delta.Magnitude, ICON_SIZE * 0.45)
		flight.ribbon.Rotation = math.deg(math.atan2(delta.Y, delta.X))
		flight.ribbon.Visible = true
		flight.icon.Position = UDim2.fromOffset(x, y)
		flight.icon.Visible = true
	end
end

-- Vie maximale de la cible la plus proche du coup (les monstres sont des Parts de `Greybox`).
local function maxHealthAt(position: Vector3): number?
	local folder = Workspace:FindFirstChild("Greybox")
	if not folder then
		return nil
	end
	local best: number? = nil
	local gap = 8 -- studs
	for _, item in folder:GetChildren() do
		local maximum = item:GetAttribute("MaxHealth")
		if item:IsA("BasePart") and type(maximum) == "number" then
			local distance = (item.Position - position).Magnitude - item.Size.X / 2
			if distance < gap then
				best, gap = maximum, distance
			end
		end
	end
	return best
end

-- À appeler quand un arc de barre de boss est brisé.
function RetoursCombatController.arcBroken()
	VfxPlayer.bigImpact()
end

local function onCombat(name: string, value: any)
	if name == "hit" then
		if typeof(value.position) ~= "Vector3" then
			return
		end
		lastHit, lastHitAt = value.position, os.clock()
		if
			value.critical
			and RetoursCombat.strongCritical(
				true,
				value.amount,
				maxHealthAt(value.position),
				value.finisher
			)
		then
			VfxPlayer.bigImpact()
		end
	elseif name == "refused" then
		SfxController.combat("reload", nil, true)
	end
end

local function watchExperience()
	local level: number? = nil
	local xp = 0
	local required: number? = nil
	local function check()
		local data = State.player
		if data == nil then
			return
		end
		if level ~= nil then
			local gain = RetoursCombat.xpGain(level, xp, required, data.level, data.xp)
			if gain > 0 then
				launch(gain, XP_COLOR)
				LootToast.group("experience", gain, "retours_experience")
				SfxController.combat("charge", nil, true)
			end
		end
		level, xp, required = data.level, data.xp, data.xpRequired
	end
	State.onChange(check)
	check()
end

function RetoursCombatController.start()
	if (ServerConfig.features :: any).retoursCombat ~= true then
		return
	end
	CombatController.onChange(onCombat)
	watchExperience()
	RunService.RenderStepped:Connect(update)
	task.spawn(function()
		RemoteClient.listen("LootReceived", function(payload: any)
			-- Les lignes de butin sont déjà écrites par LootToast : ici, seulement le vol vers la marque.
			launch(#payload.items + #payload.materials, LOOT_COLOR)
		end)
	end)
	task.spawn(function()
		-- Le changement de phase est aujourd'hui le seul « arc brisé » que le serveur annonce.
		RemoteClient.listen("BossPhaseChanged", RetoursCombatController.arcBroken)
	end)
end

return RetoursCombatController
