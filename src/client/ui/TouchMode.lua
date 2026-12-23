--!strict
-- Détection unique du mode tactile et placement des éléments permanents d'après HudLayout.
-- Tous les modules d'interface appellent `TouchMode.isTouch()` : plus de mélange entre TouchEnabled et
-- PreferredInput. PreferredInput suit le périphérique réellement utilisé (une tablette avec clavier reste
-- en mode bureau) ; sans cette API, on retombe sur « écran tactile et pas de clavier ».

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local HudLayout = require(Shared.logic.HudLayout)
local TouchLayout = require(Shared.logic.TouchLayout)

local TouchMode = {}

local function isTouchNow(): boolean
	local ok, preferred = pcall(function()
		return UserInputService.PreferredInput
	end)
	if ok then
		return preferred == Enum.PreferredInput.Touch
	end
	return TouchLayout.isTouchPrimary(
		UserInputService.TouchEnabled,
		UserInputService.KeyboardEnabled,
		UserInputService.MouseEnabled
	)
end

-- Vrai si le joueur utilise principalement l'écran tactile.
function TouchMode.isTouch(): boolean
	return isTouchNow()
end

-- Position et ancre de l'élément `id` de HudLayout (pour HudFade.group, qui crée le cadre lui-même).
function TouchMode.spot(id: string): (UDim2, Vector2)
	local element = HudLayout.get(id)
	local anchorX, anchorY, scaleX, offsetX, scaleY, offsetY = HudLayout.placement(element)
	return UDim2.new(scaleX, offsetX, scaleY, offsetY), Vector2.new(anchorX, anchorY)
end

-- Pose l'ancre et la position d'un objet d'après l'élément `id` de HudLayout.
function TouchMode.place(object: GuiObject, id: string)
	object.Position, object.AnchorPoint = TouchMode.spot(id)
end

-- Taille en pixels de l'élément `id`.
function TouchMode.size(id: string): UDim2
	local element = HudLayout.get(id)
	return UDim2.fromOffset(element.w, element.h)
end

local function color(rgb: { number }): Color3
	return Color3.fromRGB(rgb[1], rgb[2], rgb[3])
end

TouchMode.color = color

-- Retour visuel d'un appui : le bouton rétrécit, son fond se réchauffe et son contour passe à l'or.
-- Renvoie la fonction qui retire les connexions. `stroke` : le contour à recolorer, s'il existe.
-- `face` : fond pendant l'appui (par défaut le fond chaud des boutons de combat ; un bouton en parchemin
-- passe un parchemin plus clair pour que son texte reste lisible).
function TouchMode.bindPress(button: GuiButton, stroke: UIStroke?, face: Color3?): () -> ()
	local style = HudLayout.style
	local pressedColor = face or color(style.pressedFace)
	local scale = button:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
	scale.Parent = button
	-- Valeurs de repos relevées à chaque début d'appui : le contour peut changer de teinte entre deux appuis.
	local restColor = button.BackgroundColor3
	local restTransparency = button.BackgroundTransparency
	local restStroke = if stroke then stroke.Color else color(style.caption)
	local restThickness = if stroke then stroke.Thickness else 0
	local pressedNow = false
	local down: { [InputObject]: boolean } = {}

	local function setPressed(pressed: boolean)
		if pressed == pressedNow then
			return
		end
		pressedNow = pressed
		if pressed then
			restColor = button.BackgroundColor3
			restTransparency = button.BackgroundTransparency
			if stroke ~= nil then
				restStroke = stroke.Color
				restThickness = stroke.Thickness
			end
		end
		scale.Scale = if pressed then style.pressedScale else 1
		button.BackgroundColor3 = if pressed then pressedColor else restColor
		button.BackgroundTransparency = if pressed
			then style.pressedTransparency
			else restTransparency
		if stroke ~= nil then
			stroke.Color = if pressed then color(style.pressedStroke) else restStroke
			stroke.Thickness = if pressed then restThickness + 1.5 else restThickness
		end
	end

	local began = button.InputBegan:Connect(function(input: InputObject)
		if
			input.UserInputType == Enum.UserInputType.Touch
			or input.UserInputType == Enum.UserInputType.MouseButton1
		then
			down[input] = true
			setPressed(true)
		end
	end)
	-- Le doigt peut quitter le bouton avant de se lever : le relâchement est suivi sur tout l'écran.
	local ended = UserInputService.InputEnded:Connect(function(input: InputObject)
		if down[input] then
			down[input] = nil
			if next(down) == nil then
				setPressed(false)
			end
		end
	end)
	return function()
		began:Disconnect()
		ended:Disconnect()
		setPressed(false)
	end
end

return TouchMode
