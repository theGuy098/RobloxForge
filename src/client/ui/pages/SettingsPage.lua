--!strict
-- Page Réglages : volumes par groupe, options d'accessibilité et touches du clavier. Les volumes passent
-- par AudioMixController ; les options sont gardées en attributs du joueur (« Acces_<option> ») et les
-- touches en « Touche_<action> ». Toutes les cibles font au moins Theme.touchSize pixels (tactile).
--
-- Enregistrement : PageManager.register(gui, SettingsPage.id, <clé de titre>, SettingsPage.build).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Accessibility = require(Shared.logic.Accessibility)
local AccessibilityData = require(Shared.data.AccessibilityData)
local Strings = require(Shared.data.Strings)
local AudioMixController = require(script.Parent.Parent.Parent.controllers.AudioMixController)
local PageManager = require(script.Parent.Parent.PageManager)
local Theme = require(script.Parent.Parent.Theme)

local SettingsPage = {}

SettingsPage.id = "settings"

local BINDING_PREFIX = "Touche_"
local VOLUME_KEYS: { [string]: string } = {
	master = "ui_reglages_volume_general",
	music = "ui_reglages_volume_musique",
	effects = "ui_reglages_volume_effets",
	voices = "ui_reglages_volume_voix",
	ambience = "ui_reglages_volume_ambiance",
	ui = "ui_reglages_volume_interface",
}
local VOLUME_ORDER = { "master", "music", "effects", "voices", "ambience", "ui" }
-- Un clic sur « - » ou « + » change le volume de 10 %.
local VOLUME_STEP = 0.1
-- Volumes arrondis au 5 % près : évite les valeurs de flottants du type 0,30000000004 dans l'affichage.
local VOLUME_GRID = 20
local CONTROL_GAP = 6
local VALUE_WIDTH = 96
local CHOICE_WIDTH = 170

-- Action en attente d'une touche, écouteur associé et message affiché en haut de la page.
local listening: string? = nil
local listener: RBXScriptConnection? = nil
local message = ""
local hooked = false

local function labelOf(action: string): string
	return AccessibilityData.actionLabels[action] or action
end

local function percent(volume: number): string
	return string.format("%d %%", math.floor(volume * 100 + 0.5))
end

local function yesNo(value: boolean): string
	return Strings.get(if value then "ui_reglages_oui" else "ui_reglages_non")
end

-- Lit les options d'accessibilité : valeurs absentes ou invalides deviennent les valeurs par défaut.
local function readOptions(): any
	local raw: { [string]: any } = {}
	local player = Players.LocalPlayer
	local defaults: { [string]: any } = AccessibilityData.defaults
	for option in defaults do
		local attribute = Accessibility.attributeName(option)
		if attribute ~= nil then
			raw[option] = player:GetAttribute(attribute)
		end
	end
	return Accessibility.sanitize(raw)
end

local function setOption(option: string, value: any)
	local attribute = Accessibility.attributeName(option)
	if attribute ~= nil then
		Players.LocalPlayer:SetAttribute(attribute, value)
	end
end

local function readBindings(): { [string]: string }
	local raw: { [string]: any } = {}
	for _, action in AccessibilityData.actionOrder do
		raw[action] = Players.LocalPlayer:GetAttribute(BINDING_PREFIX .. action)
	end
	return Accessibility.bindings(raw)
end

local function saveBindings(map: { [string]: string })
	for action, key in map do
		Players.LocalPlayer:SetAttribute(BINDING_PREFIX .. action, key)
	end
end

local function stopListening()
	if listener ~= nil then
		listener:Disconnect()
		listener = nil
	end
	listening = nil
end

-- Attend la prochaine touche clavier pour l'action donnée. Échap annule ; un conflit reste en attente.
local function startListening(action: string)
	stopListening()
	listening = action
	message = ""
	listener = UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
		local current = listening
		if processed or current == nil then
			return
		end
		if input.UserInputType ~= Enum.UserInputType.Keyboard then
			return
		end
		if input.KeyCode == Enum.KeyCode.Escape then
			stopListening()
			message = Strings.get("interfaces_touche_annulee")
		elseif input.KeyCode.Name == "Unknown" then
			message = Strings.get("interfaces_touche_interdite")
		else
			local map, conflict = Accessibility.rebind(readBindings(), current, input.KeyCode.Name)
			if map ~= nil then
				saveBindings(map)
				stopListening()
				message =
					Strings.get("interfaces_touche_choisie", labelOf(current), input.KeyCode.Name)
			elseif conflict ~= nil then
				message = Strings.get("interfaces_touche_prise", labelOf(conflict))
			else
				message = Strings.get("interfaces_touche_interdite")
			end
		end
		PageManager.refresh()
	end)
	PageManager.refresh()
end

-- Ligne de volume : nom, « - », valeur en pourcentage, « + ».
local function volumeRow(content: ScrollingFrame, order: number, group: string)
	local frame =
		Theme.frame(content, Theme.colors.panelAlt, UDim2.new(1, 0, 0, Theme.touchSize + 12))
	frame.LayoutOrder = order
	Theme.corner(frame)

	local name = Theme.label(frame, Strings.get(VOLUME_KEYS[group]), 16, Theme.colors.text)
	name.Position = UDim2.fromOffset(12, 0)
	name.Size = UDim2.new(0.5, -12, 1, 0)
	name.AutomaticSize = Enum.AutomaticSize.None
	name.TextYAlignment = Enum.TextYAlignment.Center

	local box = Instance.new("Frame")
	box.BackgroundTransparency = 1
	box.AnchorPoint = Vector2.new(1, 0.5)
	box.Position = UDim2.new(1, -8, 0.5, 0)
	box.Size =
		UDim2.fromOffset(Theme.touchSize * 2 + VALUE_WIDTH + CONTROL_GAP * 2, Theme.touchSize)
	box.Parent = frame
	Theme.listLayout(box, CONTROL_GAP, true)

	local function set(volume: number)
		local grid = math.round(math.clamp(volume, 0, 1) * VOLUME_GRID) / VOLUME_GRID
		AudioMixController.setVolume(group, grid)
		PageManager.refresh()
	end

	local minus =
		Theme.button(box, "-", Theme.colors.bad, UDim2.fromOffset(Theme.touchSize, Theme.touchSize))
	minus.LayoutOrder = 1
	minus.Activated:Connect(function()
		set(AudioMixController.getVolume(group) - VOLUME_STEP)
	end)

	local value =
		Theme.label(box, percent(AudioMixController.getVolume(group)), 16, Theme.colors.text)
	value.LayoutOrder = 2
	value.Size = UDim2.fromOffset(VALUE_WIDTH, Theme.touchSize)
	value.AutomaticSize = Enum.AutomaticSize.None
	value.TextXAlignment = Enum.TextXAlignment.Center
	value.TextYAlignment = Enum.TextYAlignment.Center

	local plus = Theme.button(
		box,
		"+",
		Theme.colors.good,
		UDim2.fromOffset(Theme.touchSize, Theme.touchSize)
	)
	plus.LayoutOrder = 3
	plus.Activated:Connect(function()
		set(AudioMixController.getVolume(group) + VOLUME_STEP)
	end)
end

-- Ligne avec un libellé à gauche et un bouton à droite (choix, bascule ou touche).
local function choiceRow(
	content: ScrollingFrame,
	order: number,
	text: string,
	caption: string,
	onPress: () -> ()
)
	local frame =
		Theme.frame(content, Theme.colors.panelAlt, UDim2.new(1, 0, 0, Theme.touchSize + 12))
	frame.LayoutOrder = order
	Theme.corner(frame)

	local name = Theme.label(frame, text, 16, Theme.colors.text)
	name.Position = UDim2.fromOffset(12, 0)
	name.Size = UDim2.new(0.5, -12, 1, 0)
	name.AutomaticSize = Enum.AutomaticSize.None
	name.TextYAlignment = Enum.TextYAlignment.Center

	local button = Theme.button(
		frame,
		caption,
		Theme.colors.accent,
		UDim2.fromOffset(CHOICE_WIDTH, Theme.touchSize)
	)
	button.AnchorPoint = Vector2.new(1, 0.5)
	button.Position = UDim2.new(1, -8, 0.5, 0)
	button.Activated:Connect(onPress)
end

local function heading(content: ScrollingFrame, order: number, text: string)
	local title = Theme.title(content, text)
	title.LayoutOrder = order
end

local function note(content: ScrollingFrame, order: number, text: string, color: Color3?)
	local label = Theme.label(content, text, 14, color or Theme.colors.muted)
	label.LayoutOrder = order
end

function SettingsPage.build(content: ScrollingFrame)
	if not hooked then
		hooked = true
		-- Quitter la page arrête l'écoute d'une touche : sinon elle capterait la frappe suivante.
		PageManager.onChange(function(id: string?)
			if id ~= SettingsPage.id then
				stopListening()
			end
		end)
	end

	local order = 0
	local function nextOrder(): number
		order += 1
		return order
	end

	heading(content, nextOrder(), Strings.get("ui_reglages_titre"))
	if message ~= "" then
		note(content, nextOrder(), message, Theme.colors.warn)
	end

	heading(content, nextOrder(), Strings.get("ui_reglages_volumes"))
	for _, group in VOLUME_ORDER do
		volumeRow(content, nextOrder(), group)
	end

	local options = readOptions()
	heading(content, nextOrder(), Strings.get("ui_reglages_accessibilite"))
	choiceRow(
		content,
		nextOrder(),
		Strings.get("ui_reglages_daltonisme"),
		AccessibilityData.modeLabels[options.colorblind],
		function()
			setOption("colorblind", Accessibility.nextMode(options.colorblind))
			PageManager.refresh()
		end
	)
	choiceRow(
		content,
		nextOrder(),
		Strings.get("ui_reglages_taille_texte"),
		percent(options.textScale),
		function()
			setOption("textScale", Accessibility.nextTextScale(options.textScale))
			PageManager.refresh()
		end
	)
	choiceRow(
		content,
		nextOrder(),
		Strings.get("ui_reglages_reduire_mouvements"),
		yesNo(options.reduceMotion),
		function()
			local reduced = not options.reduceMotion
			setOption("reduceMotion", reduced)
			-- Coupe l'animation d'ouverture des pages, comme le réglage système de mouvement réduit.
			PageManager.animationsEnabled = not reduced
			PageManager.refresh()
		end
	)
	choiceRow(
		content,
		nextOrder(),
		Strings.get("interfaces_sous_titres"),
		yesNo(options.subtitles),
		function()
			setOption("subtitles", not options.subtitles)
			PageManager.refresh()
		end
	)
	choiceRow(
		content,
		nextOrder(),
		Strings.get("interfaces_contraste"),
		yesNo(options.highContrast),
		function()
			setOption("highContrast", not options.highContrast)
			PageManager.refresh()
		end
	)

	-- Les touches ne se règlent qu'au clavier : sur tactile, la section n'apparaît pas.
	if UserInputService.KeyboardEnabled then
		local bindings = readBindings()
		heading(content, nextOrder(), Strings.get("interfaces_touches"))
		for _, action in AccessibilityData.actionOrder do
			local caption = if listening == action
				then Strings.get("interfaces_touche_appuie")
				else bindings[action]
			choiceRow(content, nextOrder(), labelOf(action), caption, function()
				startListening(action)
			end)
		end
		choiceRow(
			content,
			nextOrder(),
			Strings.get("interfaces_touches_defaut"),
			Strings.get("interfaces_touches_retablir"),
			function()
				stopListening()
				saveBindings(Accessibility.defaultBindings())
				message = Strings.get("interfaces_touches_retablies")
				PageManager.refresh()
			end
		)
	end
end

return SettingsPage
