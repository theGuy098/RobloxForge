--!strict
-- Interface de combat : capacités, ultime, esquive et garde avec leur recharge et leur touche
-- réelle (lue sur le clavier du joueur), compteur de coups et annonces. Au tactile, les mêmes
-- cases sont des boutons reliés aux actions (InputBinding.UIButton).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Categories = require(Shared.data.combat.Categories)
local Profiles = require(Shared.logic.combat.Profiles)
local CombatController = require(script.Parent.Parent.controllers.combat.CombatController)
local HudFade = require(script.Parent.HudFade)
local PageManager = require(script.Parent.PageManager)
local Theme = require(script.Parent.Theme)

local CombatHud = {}

type Slot = {
	name: string,
	button: TextButton,
	caption: TextLabel,
	key: TextLabel,
	shade: Frame,
	timer: TextLabel,
	stroke: UIStroke,
	wasCooling: boolean,
}

-- Fond sombre et translucide, pour rester discret sur l'écran de jeu.

-- Tactile : la zone de saut Roblox occupe le coin bas droit. On la réserve (estimation, à vérifier
-- sur appareil) : les boutons restent au-dessus, sans chevauchement.
local JUMP_RESERVE = 130
local TOUCH_HOLDER = 200
-- Position des boutons dans un carré de TOUCH_HOLDER px (coin haut gauche), taille en px.
-- Toutes les cibles font au moins 52 px (minimum tactile 44 px).
local TOUCH_LAYOUT: { [string]: { x: number, y: number, size: number } } = {
	attack = { x = 136, y = 136, size = 64 },
	dodge = { x = 70, y = 146, size = 52 },
	guard = { x = 8, y = 146, size = 52 },
	skill1 = { x = 74, y = 70, size = 52 },
	skill2 = { x = 140, y = 12, size = 52 },
	ultimate = { x = 8, y = 14, size = 60 },
}

local function label(parent: Instance, size: number, color: Color3, bold: boolean?): TextLabel
	local text = Instance.new("TextLabel")
	text.BackgroundTransparency = 1
	text.Font = if bold then Theme.fonts.title else Theme.fonts.body
	text.TextSize = size
	text.TextColor3 = color
	text.TextStrokeTransparency = 0.4
	text.Parent = parent
	return text
end

local function keyText(action: string): string
	local keys = CombatController.bindings[action]
	if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		for _, key in keys do
			if string.sub(key.Name, 1, 6) == "Button" then
				return string.sub(key.Name, 7)
			end
		end
	end
	local first = keys[1]
	if first == Enum.KeyCode.MouseLeftButton then
		return "Clic"
	end
	-- Sur AZERTY, KeyCode.Q s'affiche « A ».
	local shown = UserInputService:GetStringForKeyCode(first)
	return if shown ~= "" then string.upper(shown) else first.Name
end

local function createSlot(parent: Instance, action: string, size: number): Slot
	local button = Instance.new("TextButton")
	button.Name = action
	button.Text = ""
	button.AutoButtonColor = false
	button.BackgroundColor3 = Theme.night.panel
	button.BackgroundTransparency = 0.45
	button.Size = UDim2.fromOffset(size, size)
	button.ClipsDescendants = true
	button:SetAttribute("Silent", true)
	button.Parent = parent
	Theme.corner(button, size // 2)

	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 1.5
	stroke.Color = Theme.colors.cream
	stroke.Transparency = 0.4
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = button

	local caption = label(button, 12, Theme.colors.cream, true)
	caption.Size = UDim2.new(1, -8, 1, -16)
	caption.Position = UDim2.fromOffset(4, 10)
	caption.TextWrapped = true

	local shade = Instance.new("Frame")
	shade.BackgroundColor3 = Theme.night.shade
	shade.BackgroundTransparency = 0.35
	shade.BorderSizePixel = 0
	shade.AnchorPoint = Vector2.new(0, 1)
	shade.Position = UDim2.fromScale(0, 1)
	shade.Size = UDim2.fromScale(1, 0)
	shade.ZIndex = 2
	shade.Parent = button

	local timer = label(button, 22, Theme.colors.cream, true)
	timer.Size = UDim2.fromScale(1, 1)
	timer.Text = ""
	timer.ZIndex = 3

	local key = label(button, 11, Theme.night.warn)
	key.Size = UDim2.new(1, 0, 0, 13)
	key.Position = UDim2.fromOffset(0, 3)
	key.ZIndex = 4

	return {
		name = action,
		button = button,
		caption = caption,
		key = key,
		shade = shade,
		timer = timer,
		stroke = stroke,
		wasCooling = false,
	}
end

local function pulse(object: GuiObject, scale: number)
	local grow = object:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
	grow.Parent = object
	grow.Scale = scale
	TweenService:Create(
		grow,
		TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
		{ Scale = 1 }
	):Play()
end

function CombatHud.start()
	local player = Players.LocalPlayer
	local touch = UserInputService.PreferredInput == Enum.PreferredInput.Touch

	local gui = Instance.new("ScreenGui")
	gui.Name = "CombatHud"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = -1
	-- Reste dans la zone sûre de l'écran (encoche, bords arrondis).
	gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	gui.Parent = player:WaitForChild("PlayerGui")

	local holder = Instance.new("Frame")
	holder.BackgroundTransparency = 1
	holder.AnchorPoint = Vector2.new(1, 1)
	holder.Position = if touch
		then UDim2.new(1, -12, 1, -JUMP_RESERVE - 6)
		else UDim2.new(1, -18, 1, -18)
	holder.Size = if touch
		then UDim2.fromOffset(TOUCH_HOLDER, TOUCH_HOLDER)
		else UDim2.fromOffset(372, 80)
	holder.Parent = gui
	-- Les capacités ne se montrent qu'en combat ; au pouce, l'attaque et l'esquive restent, sinon rien ne commence.
	local fading =
		HudFade.group(holder, "skills", UDim2.fromScale(1, 1), UDim2.fromOffset(0, 0), Vector2.zero)

	local slots: { [string]: Slot } = {}
	if touch then
		-- Attaque au pouce (coin bas droit du carré), le reste en arc autour.
		for action, at in TOUCH_LAYOUT do
			local stays = action == "attack" or action == "dodge"
			local slot = createSlot(if stays then holder else fading, action, at.size)
			slot.button.Position = UDim2.fromOffset(at.x, at.y)
			slots[action] = slot
			local input = CombatController.actions[action]
			if input then
				local binding = Instance.new("InputBinding")
				binding.Name = "Touch"
				binding.UIButton = slot.button
				binding.Parent = input
			end
		end
		slots.attack.key.Visible = false
	else
		local order = { "guard", "dodge", "skill1", "skill2", "ultimate" }
		local x = 0
		for _, action in order do
			local size = if action == "ultimate" then 78 else 64
			local slot = createSlot(fading, action, size)
			slot.button.Position = UDim2.fromOffset(x, 80 - size)
			slots[action] = slot
			x += size + 10
			-- Cliquer une case déclenche l'action.
			slot.button.Activated:Connect(function()
				if action == "dodge" then
					CombatController.dodge(false)
				elseif action ~= "guard" then
					CombatController.use(action)
				end
			end)
		end
	end

	local combo = label(gui, 30, Theme.night.warn, true)
	-- Le compteur de coups reste à gauche sur tactile : à droite, il couvrirait les capacités.
	combo.AnchorPoint = if touch then Vector2.new(0, 0.5) else Vector2.new(1, 0.5)
	combo.Position = if touch then UDim2.new(0, 24, 0.42, 0) else UDim2.new(1, -40, 0.42, 0)
	combo.Size = UDim2.fromOffset(220, 40)
	combo.TextXAlignment = if touch then Enum.TextXAlignment.Left else Enum.TextXAlignment.Right
	combo.Text = ""

	local banner = label(gui, 30, Theme.colors.cream, true)
	banner.AnchorPoint = Vector2.new(0.5, 0.5)
	banner.Position = UDim2.fromScale(0.5, 0.22)
	banner.Size = UDim2.fromOffset(640, 46)
	banner.Text = ""

	local comboUntil, bannerUntil = 0, 0

	local function announce(text: string, color: Color3, seconds: number)
		banner.Text = text
		banner.TextColor3 = color
		bannerUntil = os.clock() + seconds
		pulse(banner, 1.35)
	end

	local function refresh()
		local character = player.Character
		local category = character and character:GetAttribute("WeaponCategory")
		local weaponId = character and character:GetAttribute("WeaponId")
		if type(category) ~= "string" then
			return
		end
		local data = Categories.get(category)
		local profile = Profiles.get(if type(weaponId) == "string" then weaponId else nil, data.id)
		local tint = Theme.rgb(profile.primary)
		local ranged = data.moveset.family == "bow" or data.moveset.family == "crossbow"
		local captions: { [string]: string } = {
			attack = "Attaque",
			guard = if ranged
				then "Roulade"
				elseif data.moveset.family == "staff" then "Barrière"
				else "Garde",
			dodge = "Esquive",
			skill1 = data.skills[1] and data.skills[1].name or "",
			skill2 = data.skills[2] and data.skills[2].name or "",
			ultimate = "Ultime",
		}
		for action, slot in slots do
			slot.caption.Text = captions[action] or action
			slot.key.Text = keyText(action)
			-- Teinte de l'arme adoucie vers le crème : pas de rouge vif sur l'écran de jeu.
			slot.stroke.Color = if action == "skill1"
					or action == "skill2"
					or action == "ultimate"
				then tint:Lerp(Theme.colors.cream, 0.45)
				else Theme.colors.cream
		end
	end

	local function watch(character: Model)
		character:GetAttributeChangedSignal("WeaponCategory"):Connect(refresh)
		character:GetAttributeChangedSignal("WeaponId"):Connect(refresh)
		task.defer(refresh)
	end
	player.CharacterAdded:Connect(watch)
	if player.Character then
		watch(player.Character)
	end
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(refresh)

	CombatController.onChange(function(name: string, value: any)
		if name == "combo" then
			if value >= 2 then
				combo.Text = `{value} coups`
				comboUntil = os.clock() + 2.2
				pulse(combo, 1.3)
			end
		elseif name == "ultimate" then
			announce(value, Theme.night.warn, 2)
		elseif name == "parry" then
			announce("Parade !", Theme.parry, 0.9)
		elseif name == "refused" and slots[value] then
			pulse(slots[value].button, 0.85)
		end
	end)

	RunService.RenderStepped:Connect(function()
		local character = player.Character
		local armed = character ~= nil
			and type(character:GetAttribute("WeaponCategory")) == "string"
		local menu = gui.Parent and gui.Parent:FindFirstChild("MainMenu")
		local hidden = PageManager.current() ~= nil
			or (menu ~= nil and menu:IsA("ScreenGui") and menu.Enabled)
		HudFade.setArmed("weapon", armed)
		gui.Enabled = armed and not hidden
		if not gui.Enabled then
			return
		end
		for action, slot in slots do
			local remaining, duration = CombatController.cooldown(action)
			if remaining > 0 and duration > 0 then
				slot.wasCooling = true
				slot.shade.Size = UDim2.fromScale(1, remaining / duration)
				slot.timer.Text = if remaining >= 1
					then tostring(math.ceil(remaining))
					else string.format("%.1f", remaining)
			elseif slot.wasCooling then
				slot.wasCooling = false
				slot.shade.Size = UDim2.fromScale(1, 0)
				slot.timer.Text = ""
				pulse(slot.button, 1.18)
			end
		end
		local now = os.clock()
		if now > comboUntil then
			combo.Text = ""
		end
		if now > bannerUntil then
			banner.Text = ""
		end
	end)
end

return CombatHud
