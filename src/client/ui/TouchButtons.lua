--!strict
-- Boutons tactiles (ScreenGui « TouchControls ») : création, placement selon TouchLayout, retour
-- visuel à la pression et voile de recharge. Ce module n'exécute aucune action : il signale les
-- pressions et relâchements à celui qui l'a créé (TouchController), qui décide de ce qui se passe.

local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Theme = require(script.Parent.Theme)
local Strings = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").data.Strings)

local TouchButtons = {}

-- Placement d'un bouton, tel que le renvoie TouchLayout.compute.
export type Placement = {
	id: string,
	anchorX: number,
	anchorY: number,
	sizePx: number,
	offsetX: number,
	offsetY: number,
}

export type Handle = {
	gui: ScreenGui,
	onInput: (id: string, pressed: boolean) -> (),
	buttons: { [string]: TextButton? },
	scales: { [string]: UIScale? },
	shades: { [string]: Frame? },
	timers: { [string]: TextLabel? },
	captions: { [string]: TextLabel? },
	-- Entrée tactile qui a pressé chaque bouton : son relâchement se reconnaît même si le doigt
	-- a quitté le bouton avant de se lever.
	activeInputs: { [InputObject]: string },
	connection: RBXScriptConnection,
}

local PANEL_TRANSPARENCY = 0.4
local PRESSED_TRANSPARENCY = 0.15
-- Un bouton enfoncé rétrécit un peu : le pouce sent la pression sans cacher la case.
local PRESS_SCALE = 0.92
local PRESS_TWEEN = TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

-- Libellés par défaut ; l'appelant peut les remplacer avec setCaption.
local function captionOf(id: string): string
	if id == "attack" then
		return Strings.get("interfaces_combat_attaque")
	elseif id == "dodge" then
		return Strings.get("interfaces_combat_esquive")
	elseif id == "skill1" then
		return Strings.get("interfaces_capacite", 1)
	elseif id == "skill2" then
		return Strings.get("interfaces_capacite", 2)
	elseif id == "skill3" then
		return Strings.get("interfaces_combat_ultime")
	elseif id == "interact" then
		return Strings.get("interfaces_interagir")
	elseif id == "menu" then
		return Strings.get("interfaces_menu_bouton")
	end
	return id
end

local function label(parent: Instance, text: string, size: number, font: Enum.Font): TextLabel
	local object = Instance.new("TextLabel")
	object.BackgroundTransparency = 1
	object.Font = font
	object.Text = text
	object.TextSize = size
	object.TextColor3 = Theme.colors.cream
	object.TextStrokeTransparency = 0.4
	object.TextWrapped = true
	object.Size = UDim2.fromScale(1, 1)
	object.Parent = parent
	return object
end

local function isPressInput(input: InputObject): boolean
	return input.UserInputType == Enum.UserInputType.Touch
		or input.UserInputType == Enum.UserInputType.MouseButton1
end

-- Fin d'une pression : libère le bouton et signale le relâchement une seule fois.
local function endPress(handle: Handle, input: InputObject)
	local id = handle.activeInputs[input]
	if id == nil then
		return
	end
	handle.activeInputs[input] = nil
	TouchButtons.setPressed(handle, id, false)
	handle.onInput(id, false)
end

local function createButton(handle: Handle, id: string): TextButton
	local button = Instance.new("TextButton")
	button.Name = id
	button.Text = ""
	button.AutoButtonColor = false
	button.BackgroundColor3 = Theme.night.panel
	button.BackgroundTransparency = PANEL_TRANSPARENCY
	button.BorderSizePixel = 0
	button.ClipsDescendants = true
	-- Pas de clic sonore générique : le son de l'action vient du contrôleur de combat.
	button:SetAttribute("Silent", true)
	button.Parent = handle.gui

	-- Coins à 50 % : le bouton reste rond quelle que soit sa taille, même après un recalcul.
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = button

	local stroke = Instance.new("UIStroke")
	stroke.Color = Theme.colors.cream
	stroke.Thickness = 1.5
	stroke.Transparency = 0.4
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = button

	local scale = Instance.new("UIScale")
	scale.Parent = button

	local caption = label(button, captionOf(id), 13, Theme.fonts.body)
	caption.Size = UDim2.new(1, -8, 1, -16)
	caption.Position = UDim2.fromOffset(4, 10)

	-- Voile de recharge : il descend de haut en bas et s'efface quand la compétence est prête.
	local shade = Instance.new("Frame")
	shade.BackgroundColor3 = Theme.night.shade
	shade.BackgroundTransparency = 0.35
	shade.BorderSizePixel = 0
	shade.AnchorPoint = Vector2.new(0, 1)
	shade.Position = UDim2.fromScale(0, 1)
	shade.Size = UDim2.fromScale(1, 0)
	shade.ZIndex = 2
	shade.Parent = button

	local timer = label(button, "", 22, Theme.fonts.title)
	timer.ZIndex = 3

	handle.buttons[id] = button
	handle.scales[id] = scale
	handle.shades[id] = shade
	handle.timers[id] = timer
	handle.captions[id] = caption

	button.InputBegan:Connect(function(input: InputObject)
		if not isPressInput(input) or handle.activeInputs[input] ~= nil then
			return
		end
		handle.activeInputs[input] = id
		TouchButtons.setPressed(handle, id, true)
		handle.onInput(id, true)
	end)
	button.InputEnded:Connect(function(input: InputObject)
		endPress(handle, input)
	end)
	return button
end

-- Crée le ScreenGui des boutons, vide. `onInput(id, pressed)` reçoit chaque pression et relâchement.
function TouchButtons.create(
	parent: Instance,
	onInput: (id: string, pressed: boolean) -> ()
): Handle
	local gui = Instance.new("ScreenGui")
	gui.Name = "TouchControls"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	-- Sous les pages et les dialogues, comme la barre de compétences.
	gui.DisplayOrder = -1
	-- Reste dans la zone sûre de l'écran (encoche, bords arrondis) quand Roblox le permet.
	gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	gui.Parent = parent

	local handle: Handle = {
		gui = gui,
		onInput = onInput,
		buttons = {},
		scales = {},
		shades = {},
		timers = {},
		captions = {},
		activeInputs = {},
		connection = nil :: any,
	}
	-- Le doigt peut quitter le bouton avant de se lever : le relâchement est repéré partout.
	handle.connection = UserInputService.InputEnded:Connect(function(input: InputObject)
		endPress(handle, input)
	end)
	return handle
end

-- Place les boutons selon la disposition calculée ; crée ceux qui manquent, cache les autres.
function TouchButtons.apply(handle: Handle, placements: { Placement })
	local present: { [string]: boolean } = {}
	for _, placement in placements do
		present[placement.id] = true
		local button = handle.buttons[placement.id] or createButton(handle, placement.id)
		button.Visible = true
		button.Size = UDim2.fromOffset(placement.sizePx, placement.sizePx)
		button.AnchorPoint = Vector2.new(placement.anchorX, placement.anchorY)
		-- L'ancre est un bord de l'écran (0 ou 1) : le décalage se compte vers l'intérieur.
		button.Position = UDim2.new(
			placement.anchorX,
			if placement.anchorX == 1 then -placement.offsetX else placement.offsetX,
			placement.anchorY,
			if placement.anchorY == 1 then -placement.offsetY else placement.offsetY
		)
	end
	for id, button in handle.buttons do
		if not present[id] and button ~= nil then
			button.Visible = false
		end
	end
end

-- Enfonce ou relâche visuellement un bouton (la logique reste du côté de l'appelant).
function TouchButtons.setPressed(handle: Handle, id: string, pressed: boolean)
	local button = handle.buttons[id]
	local scale = handle.scales[id]
	if button == nil or scale == nil then
		return
	end
	TweenService:Create(scale, PRESS_TWEEN, { Scale = if pressed then PRESS_SCALE else 1 }):Play()
	button.BackgroundTransparency = if pressed then PRESSED_TRANSPARENCY else PANEL_TRANSPARENCY
end

-- Voile et compteur de recharge : `remaining` secondes restantes sur `duration`.
function TouchButtons.setCooldown(handle: Handle, id: string, remaining: number, duration: number)
	local shade = handle.shades[id]
	local timer = handle.timers[id]
	if shade == nil or timer == nil then
		return
	end
	if remaining > 0 and duration > 0 then
		shade.Size = UDim2.fromScale(1, math.clamp(remaining / duration, 0, 1))
		-- Sous la seconde, un décimal suffit pour sentir le temps qui reste.
		timer.Text = if remaining >= 1
			then tostring(math.ceil(remaining))
			else string.format("%.1f", remaining)
	else
		shade.Size = UDim2.fromScale(1, 0)
		timer.Text = ""
	end
end

function TouchButtons.setCaption(handle: Handle, id: string, text: string)
	local caption = handle.captions[id]
	if caption ~= nil then
		caption.Text = text
	end
end

-- Relâche tous les boutons enfoncés (interface ouverte, réinitialisation) sans perdre d'appui.
function TouchButtons.releaseAll(handle: Handle)
	for input in handle.activeInputs do
		endPress(handle, input)
	end
end

function TouchButtons.destroy(handle: Handle)
	handle.connection:Disconnect()
	handle.gui:Destroy()
end

return TouchButtons
