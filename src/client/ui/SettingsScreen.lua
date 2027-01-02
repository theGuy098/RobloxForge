--!strict
-- Panneau des réglages : accessibilité (taille du texte, mouvement réduit, daltonisme), volumes par
-- groupe, qualité graphique (auto, bas, moyen, haut) et langue (fr, en).
--
-- Ouverture : SettingsScreen.toggle(). Aucun bouton n'est ajouté ailleurs ; le point d'entrée est décidé
-- par l'intégration (voir docs/ecrans_integration.md).
--
-- Source de vérité : SettingsModel. Chaque changement passe par le modèle (une valeur invalide est
-- refusée), puis est appliqué aux contrôleurs existants et gardé en attributs du joueur pour la session.
-- Avec le drapeau « reglagesSauves », `start` reprend les réglages du profil et renvoie les changements au
-- serveur (ReglagesService). Sans lui, aucune écriture serveur.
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
local ServerConfig = require(Shared.data.ServerConfig)
local SettingsModel = require(Shared.logic.SettingsModel)
local Strings = require(Shared.data.Strings)
local AudioMixController = require(script.Parent.Parent.controllers.AudioMixController)
local LanguageController = require(script.Parent.Parent.controllers.LanguageController)
local RemoteClient = require(script.Parent.Parent.controllers.RemoteClient)
local QualityController = require(script.Parent.Parent.controllers.QualityController)
local PageManager = require(script.Parent.PageManager)
local Theme = require(script.Parent.Theme)

local SettingsScreen = {}

local CAPTURE = "settings"

-- Attributs du joueur gardant le choix de qualité et la langue pendant la session.
local QUALITY_ATTRIBUTE = "QualiteChoix"
local LANGUAGE_ATTRIBUTE = "Language"
-- Anciens curseurs (menu d'arrivée) : pour ces deux groupes, ils portent la dernière valeur choisie.
local LEGACY_VOLUMES: { [string]: string } = { music = "VolumeMusique", effects = "VolumeEffets" }

-- Sauvegarde : envoi après ce calme (secondes), et redemande tant que le profil n'est pas chargé.
local SEND_DELAY = 2
local LOAD_RETRY_SECONDS = 3
local LOAD_TRIES = 20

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

local syncStarted = false
-- Réglages connus du serveur ; nil tant que le profil n'a pas répondu (on n'envoie alors rien).
local known: any = nil
local sendToken = 0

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
		local legacy = LEGACY_VOLUMES[group]
		if syncStarted and legacy ~= nil and player:GetAttribute(legacy) ~= nil then
			raw.volumes[group] = player:GetAttribute(legacy)
		end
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

-- Envoie les réglages s'ils diffèrent de ceux du serveur.
local function send()
	if known == nil then
		return
	end
	local now = readModel()
	if SettingsModel.equals(now, known) then
		return
	end
	if RemoteClient.fire("ReglagesEnvoyer", SettingsModel.serialize(now)) then
		known = now
	end
end

local function sendLater()
	sendToken += 1
	local mine = sendToken
	task.delay(SEND_DELAY, function()
		if mine == sendToken then
			send()
		end
	end)
end

-- Pose les réglages du profil, sauf ceux que le joueur a changés depuis `baseline`.
local function applySaved(baseline: any, saved: any)
	local current = readModel()
	local merged = SettingsModel.merge(current, baseline, saved)
	model = current
	for option, value in merged.accessibility do
		if value ~= current.accessibility[option] then
			setAccessibility(option, value)
		end
	end
	for group, value in merged.volumes do
		if value ~= current.volumes[group] then
			safely("volume " .. group, function()
				AudioMixController.setVolume(group, value)
			end)
		end
	end
	if merged.quality ~= current.quality then
		setQuality(merged.quality)
	end
	if merged.language ~= current.language then
		setLanguage(merged.language)
	end
	model = readModel()
	if isOpen then
		render()
	end
end

local function load(baseline: any)
	for _ = 1, LOAD_TRIES do
		local ok, reply = RemoteClient.invoke("ReglagesLire")
		if ok and type(reply) == "table" and reply.pret == true then
			if reply.saved == true then
				local saved = SettingsModel.deserialize(reply.settings)
				applySaved(baseline, saved)
				known = saved
			else
				known = baseline
			end
			send()
			return
		end
		task.wait(LOAD_RETRY_SECONDS)
	end
end

-- Appelé au démarrage du client. Sans effet sans le drapeau « reglagesSauves ».
function SettingsScreen.start()
	if syncStarted or (ServerConfig.features :: any).reglagesSauves ~= true then
		return
	end
	syncStarted = true
	local player = Players.LocalPlayer
	-- Valeurs d'un nouvel arrivant : ce qui s'en écarte a été choisi par le joueur pendant le chargement.
	local baseline =
		SettingsModel.setLanguage(SettingsModel.defaults(), LanguageController.getLanguage())

	-- Les réglages changent aussi hors de ce panneau (menu, page unique) : on suit les attributs.
	local watched = { QUALITY_ATTRIBUTE, LANGUAGE_ATTRIBUTE }
	for option in AccessibilityData.defaults do
		table.insert(watched, Accessibility.attributeName(option) :: string)
	end
	for _, group in AudioMix.groups do
		table.insert(watched, AudioMix.attributeName(group) :: string)
	end
	for _, legacy in LEGACY_VOLUMES do
		table.insert(watched, legacy)
	end
	for _, name in watched do
		player:GetAttributeChangedSignal(name):Connect(sendLater)
	end

	task.spawn(load, baseline)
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
	send()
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
