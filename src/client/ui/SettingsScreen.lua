--!strict
-- Panneau des réglages : accessibilité (taille du texte, mouvement réduit, daltonisme), volumes par
-- groupe, qualité graphique (auto, bas, moyen, haut) et langue (fr, en).
--
-- Ouverture : SettingsScreen.toggle(). Aucun bouton n'est ajouté ailleurs ; le point d'entrée est décidé
-- par l'intégration (voir docs/ecrans_integration.md).
--
-- Source de vérité : SettingsModel. Chaque changement passe par le modèle (une valeur invalide est
-- refusée), puis est appliqué aux contrôleurs existants et gardé en attributs du joueur pour la session.
-- Aucune écriture serveur : l'étape de sauvegarde « settings » du profil n'est pas encore appelée.
--
-- Toutes les cibles tactiles font au moins Theme.touchSize pixels. Chaque appel à un contrôleur est
-- protégé par pcall : un réglage qui échoue ne doit jamais fermer ni bloquer le panneau.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Accessibility = require(Shared.logic.Accessibility)
local AccessibilityData = require(Shared.data.AccessibilityData)
local AudioMix = require(Shared.logic.AudioMix)
local Locale = require(Shared.logic.Locale)
local SettingsModel = require(Shared.logic.SettingsModel)
local Strings = require(Shared.data.Strings)
local AudioMixController = require(script.Parent.Parent.controllers.AudioMixController)
local LanguageController = require(script.Parent.Parent.controllers.LanguageController)
local QualityController = require(script.Parent.Parent.controllers.QualityController)
local PageManager = require(script.Parent.PageManager)
local Theme = require(script.Parent.Theme)

local SettingsScreen = {}

local CAPTURE = "settings"

-- Attributs du joueur gardant le choix de qualité et la langue pendant la session.
local QUALITY_ATTRIBUTE = "QualiteChoix"
local LANGUAGE_ATTRIBUTE = "Language"

-- Clés de traduction des libellés (voir Strings.lua). Une valeur absente de la table garde son identifiant.
local VOLUME_KEYS: { [string]: string } = {
	master = "ui_reglages_volume_general",
	music = "ui_reglages_volume_musique",
	effects = "ui_reglages_volume_effets",
	voices = "ui_reglages_volume_voix",
	ambience = "ui_reglages_volume_ambiance",
	ui = "ui_reglages_volume_interface",
}
-- Un appui sur « - » ou « + » change le volume de 10 %.
local VOLUME_STEP = 0.1
-- Volumes arrondis au 5 % près : évite les flottants du type 0,30000000004 à l'affichage.
local VOLUME_GRID = 20

local QUALITY_KEYS: { [string]: string } = {
	auto = "ui_reglages_qualite_auto",
	bas = "ui_reglages_qualite_bas",
	moyen = "ui_reglages_qualite_moyen",
	haut = "ui_reglages_qualite_haut",
}
local LANGUAGE_LABELS: { [string]: string } = {
	fr = "Français",
	en = "English",
}
-- Libellés courts pour tenir dans un bouton sur petit écran.
local MODE_KEYS: { [string]: string } = {
	none = "ui_reglages_daltonisme_aucun",
	protanopia = "ui_reglages_daltonisme_protanopie",
	deuteranopia = "ui_reglages_daltonisme_deuteranopie",
	tritanopia = "ui_reglages_daltonisme_tritanopie",
}

-- Largeur du libellé et du bouton d'une ligne, en fraction de la largeur de la rangée.
local NAME_SCALE = 0.5
local CONTROL_SCALE = 0.45
local ROW_HEIGHT = Theme.touchSize + 12
local CONTROL_GAP = Theme.gap
local VALUE_WIDTH = 72
-- Taille maximale du panneau : au-delà, il reste lisible sur tablette et PC sans s'étirer.
local PANEL_MAX_SIZE = Vector2.new(560, 720)

local gui: ScreenGui? = nil
local content: ScrollingFrame? = nil
-- Modèle affiché (type volontairement large : SettingsModel est chargé par require).
local model: any = nil
local isOpen = false
-- Déclarée ici : les rangées appellent render après un changement, et render est défini plus bas.
local render: () -> () = function() end

-- Exécute une action en la protégeant : une erreur est signalée, sans interrompre le panneau.
local function safely(what: string, action: () -> ())
	-- Cast : une fonction sans retour fait lever à l'analyseur un écart de nombre de valeurs avec pcall.
	local ok, err = pcall(action :: any)
	if not ok then
		warn(`[RobloxForge] réglage ({what}) : {err}`)
	end
end

-- Libellé traduit d'une valeur, à partir de la table de clés. Une valeur inconnue s'affiche telle quelle.
local function labelOf(keys: { [string]: string }, value: string): string
	local key = keys[value]
	if key == nil then
		return value
	end
	return Strings.get(key)
end

local function percentOf(scale: number): string
	return string.format("%d %%", math.round(scale * 100))
end

local function yesNo(value: boolean): string
	return if value then Strings.get("ui_reglages_oui") else Strings.get("ui_reglages_non")
end

-- Relit les réglages depuis les attributs et les contrôleurs, pour que le panneau reflète l'état réel.
local function readModel(): any
	local player = Players.LocalPlayer
	local raw: { [string]: any } = { accessibility = {}, volumes = {} }
	for option in AccessibilityData.defaults do
		local attribute = Accessibility.attributeName(option)
		if attribute ~= nil then
			raw.accessibility[option] = player:GetAttribute(attribute)
		end
	end
	for _, group in AudioMix.groups do
		raw.volumes[group] = AudioMixController.getVolume(group)
	end
	raw.quality = player:GetAttribute(QUALITY_ATTRIBUTE)
	raw.language = LanguageController.getLanguage()
	return SettingsModel.deserialize(raw)
end

-- Crée le panneau une seule fois : fond assombri qui bloque les clics, cadre en parchemin, bouton de
-- fermeture et zone défilante pour les réglages.
local function ensureGui(): ScreenGui
	local existing = gui
	if existing ~= nil then
		return existing
	end

	local screen = Instance.new("ScreenGui")
	screen.Name = "SettingsScreen"
	screen.ResetOnSpawn = false
	screen.DisplayOrder = 40
	screen.Enabled = false
	screen.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	-- Un bouton (et non un cadre) absorbe les clics : rien derrière le panneau ne réagit pendant qu'il est ouvert.
	local dim = Instance.new("TextButton")
	dim.Text = ""
	dim.AutoButtonColor = false
	dim.BackgroundColor3 = Theme.colors.backdrop
	dim.BackgroundTransparency = 0.4
	dim.BorderSizePixel = 0
	dim.Size = UDim2.fromScale(1, 1)
	dim.Parent = screen

	local panel = Theme.parchment(dim, UDim2.fromScale(0.92, 0.9))
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	local sizeLimit = Instance.new("UISizeConstraint")
	sizeLimit.MaxSize = PANEL_MAX_SIZE
	sizeLimit.Parent = panel

	local header = Theme.title(panel, Strings.get("ui_reglages_titre"))
	header.AutomaticSize = Enum.AutomaticSize.None
	header.Position = UDim2.fromOffset(14, 0)
	header.Size = UDim2.new(1, -(Theme.touchSize + 28), 0, Theme.touchSize)
	header.TextYAlignment = Enum.TextYAlignment.Center

	local close = Theme.button(
		panel,
		"X",
		Theme.colors.bad,
		UDim2.fromOffset(Theme.touchSize, Theme.touchSize)
	)
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.new(1, -8, 0, 0)
	close.Activated:Connect(function()
		SettingsScreen.close()
	end)

	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "Content"
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.Position = UDim2.fromOffset(12, Theme.touchSize + 12)
	scroll.Size = UDim2.new(1, -24, 1, -(Theme.touchSize + 24))
	scroll.CanvasSize = UDim2.new()
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.ScrollBarThickness = 6
	scroll.Parent = panel
	Theme.listLayout(scroll, 8)

	gui = screen
	content = scroll
	return screen
end

-- Rangée de fond clair : libellé à gauche, commandes à droite (ajoutées par l'appelant).
local function row(parent: ScrollingFrame, order: number, text: string): Frame
	local frame = Theme.frame(parent, Theme.colors.panelAlt, UDim2.new(1, -4, 0, ROW_HEIGHT))
	frame.LayoutOrder = order
	Theme.corner(frame)

	local name = Theme.label(frame, text, 16, Theme.colors.text)
	name.Position = UDim2.fromOffset(12, 0)
	name.Size = UDim2.new(NAME_SCALE, -12, 1, 0)
	name.AutomaticSize = Enum.AutomaticSize.None
	name.TextYAlignment = Enum.TextYAlignment.Center
	return frame
end

-- Bouton à droite d'une rangée. Le texte se réduit au besoin pour rester dans le bouton.
local function rowButton(frame: Frame, caption: string, color: Color3, onPress: () -> ())
	local button =
		Theme.button(frame, caption, color, UDim2.new(CONTROL_SCALE, 0, 0, Theme.touchSize))
	button.AnchorPoint = Vector2.new(1, 0.5)
	button.Position = UDim2.new(1, -8, 0.5, 0)
	button.TextScaled = true
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = 17
	limit.MinTextSize = 12
	limit.Parent = button
	button.Activated:Connect(onPress)
end

-- Applique un réglage d'accessibilité : le modèle le valide, puis l'attribut et le mouvement réduit suivent.
local function setAccessibility(option: string, value: any)
	model = SettingsModel.setAccessibility(model, option, value)
	local stored = model.accessibility[option]
	local attribute = Accessibility.attributeName(option)
	safely("accessibilité " .. option, function()
		if attribute ~= nil then
			Players.LocalPlayer:SetAttribute(attribute, stored)
		end
		-- Même effet que dans SettingsPage : le mouvement réduit coupe les fondus de pages.
		if option == "reduceMotion" then
			PageManager.animationsEnabled = not stored
		end
	end)
end

-- Modifie le volume d'un groupe de VOLUME_STEP, arrondi à la grille de 5 %.
local function changeVolume(group: string, direction: number)
	local current: number = model.volumes[group]
	local target = math.round(math.clamp(current + direction * VOLUME_STEP, 0, 1) * VOLUME_GRID)
		/ VOLUME_GRID
	model = SettingsModel.setVolume(model, group, target)
	local stored = model.volumes[group]
	safely("volume " .. group, function()
		AudioMixController.setVolume(group, stored)
	end)
end

local function setQuality(choice: string)
	model = SettingsModel.setQuality(model, choice)
	local stored = model.quality
	safely("qualité", function()
		QualityController.setUserChoice(stored)
		Players.LocalPlayer:SetAttribute(QUALITY_ATTRIBUTE, stored)
	end)
end

local function setLanguage(code: string)
	model = SettingsModel.setLanguage(model, code)
	local stored = model.language
	safely("langue", function()
		LanguageController.setLanguage(stored)
		Players.LocalPlayer:SetAttribute(LANGUAGE_ATTRIBUTE, stored)
	end)
end

-- Ligne de volume : nom, « - », pourcentage, « + ».
local function volumeRow(target: ScrollingFrame, order: number, group: string)
	local frame = row(target, order, labelOf(VOLUME_KEYS, group))

	local box = Instance.new("Frame")
	box.BackgroundTransparency = 1
	box.AnchorPoint = Vector2.new(1, 0.5)
	box.Position = UDim2.new(1, -8, 0.5, 0)
	box.Size =
		UDim2.fromOffset(Theme.touchSize * 2 + VALUE_WIDTH + CONTROL_GAP * 2, Theme.touchSize)
	box.Parent = frame
	Theme.listLayout(box, CONTROL_GAP, true)

	local minus =
		Theme.button(box, "-", Theme.colors.bad, UDim2.fromOffset(Theme.touchSize, Theme.touchSize))
	minus.LayoutOrder = 1
	minus.Activated:Connect(function()
		changeVolume(group, -1)
		render()
	end)

	local value = Theme.label(box, percentOf(model.volumes[group]), 16, Theme.colors.text)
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
		changeVolume(group, 1)
		render()
	end)
end

-- Choix parmi plusieurs valeurs, sur une rangée de boutons qui se partagent la largeur.
-- `options` : liste de { value, label } ; la valeur choisie est en vert.
local function segmentedRow(
	target: ScrollingFrame,
	order: number,
	options: { { value: string, label: string } },
	current: string,
	onPick: (string) -> ()
)
	local frame = Theme.frame(target, Theme.colors.panelAlt, UDim2.new(1, -4, 0, ROW_HEIGHT))
	frame.LayoutOrder = order
	Theme.corner(frame)

	local box = Instance.new("Frame")
	box.BackgroundTransparency = 1
	box.AnchorPoint = Vector2.new(0.5, 0.5)
	box.Position = UDim2.fromScale(0.5, 0.5)
	box.Size = UDim2.new(1, -16, 0, Theme.touchSize)
	box.Parent = frame
	Theme.listLayout(box, CONTROL_GAP, true)

	local share = 1 / #options
	for index, option in options do
		local selected = option.value == current
		local button = Theme.button(
			box,
			option.label,
			if selected then Theme.colors.good else Theme.colors.muted,
			UDim2.new(share, -CONTROL_GAP, 0, Theme.touchSize)
		)
		button.LayoutOrder = index
		button.TextScaled = true
		local limit = Instance.new("UITextSizeConstraint")
		limit.MaxTextSize = 17
		limit.MinTextSize = 12
		limit.Parent = button
		button.Activated:Connect(function()
			onPick(option.value)
			render()
		end)
	end
end

local function heading(target: ScrollingFrame, order: number, text: string)
	local title = Theme.title(target, text)
	title.LayoutOrder = order
end

-- Reconstruit la liste des réglages à partir du modèle courant.
function render()
	local target = content
	if target == nil or model == nil then
		return
	end
	Theme.clear(target)

	local order = 0
	local function nextOrder(): number
		order += 1
		return order
	end
	local current = model

	heading(target, nextOrder(), Strings.get("ui_reglages_accessibilite"))
	do
		local frame = row(target, nextOrder(), Strings.get("ui_reglages_taille_texte"))
		rowButton(frame, percentOf(current.accessibility.textScale), Theme.colors.accent, function()
			setAccessibility(
				"textScale",
				Accessibility.nextTextScale(model.accessibility.textScale)
			)
			render()
		end)
	end
	do
		local frame = row(target, nextOrder(), Strings.get("ui_reglages_daltonisme"))
		local mode: string = current.accessibility.colorblind
		rowButton(frame, labelOf(MODE_KEYS, mode), Theme.colors.accent, function()
			setAccessibility("colorblind", Accessibility.nextMode(model.accessibility.colorblind))
			render()
		end)
	end
	do
		local frame = row(target, nextOrder(), Strings.get("ui_reglages_reduire_mouvements"))
		rowButton(frame, yesNo(current.accessibility.reduceMotion), Theme.colors.accent, function()
			setAccessibility("reduceMotion", not model.accessibility.reduceMotion)
			render()
		end)
	end

	heading(target, nextOrder(), Strings.get("ui_reglages_volumes"))
	for _, group in AudioMix.groups do
		volumeRow(target, nextOrder(), group)
	end

	heading(target, nextOrder(), Strings.get("ui_reglages_qualite"))
	local qualityOptions = {}
	for _, choice in SettingsModel.QUALITY_CHOICES do
		table.insert(qualityOptions, { value = choice, label = labelOf(QUALITY_KEYS, choice) })
	end
	segmentedRow(target, nextOrder(), qualityOptions, current.quality, setQuality)

	heading(target, nextOrder(), Strings.get("ui_reglages_langue"))
	local languageOptions = {}
	for _, code in Locale.SUPPORTED do
		table.insert(languageOptions, { value = code, label = LANGUAGE_LABELS[code] or code })
	end
	segmentedRow(target, nextOrder(), languageOptions, current.language, setLanguage)
end

-- Ouvre le panneau avec les réglages actuels. Sans effet si déjà ouvert.
function SettingsScreen.open()
	if isOpen then
		return
	end
	safely("ouverture", function()
		local screen = ensureGui()
		model = readModel()
		-- Une seule fenêtre à la fois ; l'écran de jeu s'efface.
		PageManager.dismiss()
		PageManager.capture(CAPTURE, SettingsScreen.close)
		isOpen = true
		screen.Enabled = true
		render()
	end)
end

function SettingsScreen.close()
	isOpen = false
	PageManager.release(CAPTURE)
	local screen = gui
	if screen ~= nil then
		screen.Enabled = false
	end
end

-- Ouvre le panneau s'il est fermé, le ferme sinon.
function SettingsScreen.toggle()
	if isOpen then
		SettingsScreen.close()
	else
		SettingsScreen.open()
	end
end

-- Vrai quand le panneau est affiché.
function SettingsScreen.isOpen(): boolean
	return isOpen
end

return SettingsScreen
