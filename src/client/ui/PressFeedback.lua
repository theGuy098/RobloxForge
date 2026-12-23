--!strict
-- Retour visuel au toucher et au clic sur un bouton : assombrissement immédiat, léger recul si le bouton est
-- libre. Règles (mesurées dans Studio) :
--   * un bouton rangé par un UIListLayout / UIGridLayout, ou dans un parent en AutomaticSize, ne change JAMAIS de
--     taille (un UIScale déplacerait ses voisins de 2,8 px à chaque appui) : assombrissement seul ;
--   * un bouton inactif (Active ou Interactable faux, ou attribut « Inactive ») ne réagit pas : il ne doit pas
--     donner le même signe qu'un bouton utilisable ;
--   * un appui qui devient un glissement (doigt déplacé de DRAG_CANCEL_PX ou plus, ou défilement du parent)
--     annule le retour : aucune ligne ne reste assombrie.
-- Les connexions appartiennent au bouton (ou à l'appui en cours) et sont coupées à la fin de l'appui.

local TweenService = game:GetService("TweenService")

local Theme = require(script.Parent.Theme)

local PressFeedback = {}

local PRESS_DARKEN = 0.2 -- part de noir mélangée à la couleur du bouton
local PRESS_SCALE_SMALL = 0.95 -- boutons libres étroits : le recul se voit bien
local PRESS_SCALE_WIDE = 0.985 -- boutons libres larges : 5 % de 600 px serait trop fort
local PRESS_WIDE_PX = 240
local PRESS_TIME = 0.08 -- secondes
local DRAG_CANCEL_PX = 8 -- déplacement du doigt (px) à partir duquel l'appui devient un glissement
local SCROLL_CANCEL_PX = 2 -- déplacement du défilement parent (px) qui annule aussi l'appui

-- Fourni par PageManager : faux si les animations d'interface sont coupées (mouvement réduit).
PressFeedback.canAnimate = function(): boolean
	return true
end

type Press = {
	restore: Color3,
	darkened: Color3,
	changedColor: boolean,
	scale: UIScale?,
	connections: { RBXScriptConnection },
	origin: Vector2?,
	scrollOrigin: Vector2?,
}

local presses: { [GuiButton]: Press } = {}

function PressFeedback.isInactive(button: GuiButton): boolean
	return button:GetAttribute("Inactive") == true or not button.Active or not button.Interactable
end

-- Vrai si la taille du bouton peut changer sans bouger autre chose : ni liste/grille, ni parent auto-dimensionné.
function PressFeedback.canScale(button: GuiButton): boolean
	local parent = button.Parent
	if parent == nil then
		return false
	end
	if parent:FindFirstChildWhichIsA("UIGridStyleLayout") ~= nil then
		return false
	end
	if parent:IsA("GuiObject") and parent.AutomaticSize ~= Enum.AutomaticSize.None then
		return false
	end
	return true
end

local function scrollingAncestor(button: GuiButton): ScrollingFrame?
	local node: Instance? = button.Parent
	while node ~= nil do
		if node:IsA("ScrollingFrame") then
			return node
		end
		node = node.Parent
	end
	return nil
end

local function tweenScale(scale: UIScale, goal: number)
	TweenService:Create(
		scale,
		TweenInfo.new(PRESS_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Scale = goal }
	):Play()
end

-- Fin de l'appui (relâché ou annulé) : couleur d'origine, échelle 1, connexions coupées.
function PressFeedback.release(button: GuiButton)
	local state = presses[button]
	if state == nil then
		return
	end
	presses[button] = nil
	for _, connection in state.connections do
		connection:Disconnect()
	end
	-- Une couleur changée entre-temps par la page (état « choisi ») ne doit pas être écrasée.
	if state.changedColor and button.BackgroundColor3 == state.darkened then
		button.BackgroundColor3 = state.restore
	end
	if state.scale ~= nil then
		tweenScale(state.scale, 1)
	end
end

-- Début d'appui. `origin` : position du doigt (pour détecter un glissement), facultative.
function PressFeedback.press(button: GuiButton, origin: Vector2?)
	if presses[button] ~= nil or PressFeedback.isInactive(button) then
		return
	end
	local state: Press = {
		restore = button.BackgroundColor3,
		darkened = button.BackgroundColor3,
		changedColor = false,
		scale = nil,
		connections = {},
		origin = origin,
		scrollOrigin = nil,
	}
	presses[button] = state
	if button.BackgroundTransparency < 1 then
		state.darkened = state.restore:Lerp(Theme.night.shade, PRESS_DARKEN)
		state.changedColor = true
		button.BackgroundColor3 = state.darkened
	end
	if PressFeedback.canAnimate() and PressFeedback.canScale(button) then
		local scale = Instance.new("UIScale")
		scale.Parent = button
		state.scale = scale
		tweenScale(
			scale,
			if button.AbsoluteSize.X >= PRESS_WIDE_PX then PRESS_SCALE_WIDE else PRESS_SCALE_SMALL
		)
	end
	local scroller = scrollingAncestor(button)
	if scroller ~= nil then
		state.scrollOrigin = scroller.CanvasPosition
		table.insert(
			state.connections,
			scroller:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
				local start = state.scrollOrigin
				if
					start ~= nil
					and (scroller.CanvasPosition - start).Magnitude >= SCROLL_CANCEL_PX
				then
					PressFeedback.release(button)
				end
			end)
		)
	end
end

-- Le doigt a bougé de `delta` pixels depuis le début de l'appui : au-delà du seuil, c'est un glissement.
function PressFeedback.drag(button: GuiButton, delta: number)
	if delta >= DRAG_CANCEL_PX then
		PressFeedback.release(button)
	end
end

-- Branche le retour visuel sur un bouton (une seule fois par bouton).
function PressFeedback.attach(button: GuiButton)
	if button:GetAttribute("PressFeedback") == true then
		return
	end
	button:SetAttribute("PressFeedback", true)
	button.InputBegan:Connect(function(input: InputObject)
		local kind = input.UserInputType
		if kind ~= Enum.UserInputType.Touch and kind ~= Enum.UserInputType.MouseButton1 then
			return
		end
		local origin = Vector2.new(input.Position.X, input.Position.Y)
		PressFeedback.press(button, origin)
		local state = presses[button]
		if state == nil then
			return
		end
		-- Le même objet d'entrée signale ses déplacements et sa fin, même si le défilement du parent prend la main.
		table.insert(
			state.connections,
			input.Changed:Connect(function()
				if
					input.UserInputState == Enum.UserInputState.End
					or input.UserInputState == Enum.UserInputState.Cancel
				then
					PressFeedback.release(button)
				else
					PressFeedback.drag(
						button,
						(Vector2.new(input.Position.X, input.Position.Y) - origin).Magnitude
					)
				end
			end)
		)
	end)
	button.InputEnded:Connect(function()
		PressFeedback.release(button)
	end)
end

return PressFeedback
