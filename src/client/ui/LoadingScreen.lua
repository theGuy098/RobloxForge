--!strict
-- Écran de chargement : fond sombre, titre du jeu, astuce qui change en fondu, barre de progression.
-- Usage : LoadingScreen.show(), puis LoadingScreen.setProgress(0..1) au fil du chargement, puis
-- LoadingScreen.hide(). Le module ne s'affiche pas tout seul : c'est au démarrage du client de
-- décider quand. Il n'utilise pas ReplicatedFirst.

local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LoadingTips = require(Shared.logic.LoadingTips)
local Theme = require(script.Parent.Theme)

local LoadingScreen = {}

-- Même titre que le menu d'arrivée (MenuView).
local GAME_TITLE = "ORREVANE"
-- Durée pendant laquelle une astuce reste affichée avant de passer à la suivante.
local TIP_INTERVAL_SECONDS = 6
local FADE_SECONDS = 0.6
local TIP_FADE_SECONDS = 0.4

local gui: ScreenGui? = nil
local content: CanvasGroup? = nil
local tipLabel: TextLabel? = nil
local setBar: ((ratio: number) -> ())? = nil
-- Change à chaque show/hide : une boucle d'astuces ou un fondu obsolète s'arrête dès qu'il le voit.
local session = 0
local tipCounter = 0
local lastTipIndex: number? = nil

local function isTouchDevice(): boolean
	-- Même critère que SfxController : tactile sans clavier.
	return UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
end

-- Crée l'interface une seule fois, à la première demande.
local function ensureGui(): ScreenGui
	local existing = gui
	if existing ~= nil then
		return existing
	end

	local screen = Instance.new("ScreenGui")
	screen.Name = "LoadingScreen"
	screen.ResetOnSpawn = false
	screen.IgnoreGuiInset = true
	-- Fond plein écran : sans cela, le fond reste dans la zone sûre et laisse voir le monde de chaque côté de
	-- l'encoche (constaté sur 814 x 380 simulé, capture 1228). Titre, astuce et barre sont centrés : rien ne bouge.
	screen.ScreenInsets = Enum.ScreenInsets.None
	-- Au-dessus du HUD et des menus, pour que rien ne se voie pendant le chargement.
	screen.DisplayOrder = 100
	screen.Enabled = false
	screen.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	-- Un CanvasGroup permet de fondre tout l'écran d'un seul coup (GroupTransparency).
	local root = Instance.new("CanvasGroup")
	root.Name = "Content"
	root.BackgroundColor3 = Theme.colors.backdrop
	root.BorderSizePixel = 0
	root.Size = UDim2.fromScale(1, 1)
	root.GroupTransparency = 1
	root.Parent = screen

	local title = Theme.title(root, GAME_TITLE)
	title.AutomaticSize = Enum.AutomaticSize.None
	title.Size = UDim2.new(1, 0, 0, 70)
	-- Mobile (375 px de haut) : le bloc titre / astuce / barre remonte pour ne pas se chevaucher.
	local compact = isTouchDevice()
	title.Position = UDim2.fromScale(0, if compact then 0.2 else 0.36)
	title.TextXAlignment = Enum.TextXAlignment.Center
	title.TextSize = 56
	title.TextColor3 = Theme.colors.cream

	local tip = Theme.label(root, "", 20, Theme.colors.cream)
	tip.AutomaticSize = Enum.AutomaticSize.None
	tip.Size = if compact then UDim2.new(0.8, 0, 0, 84) else UDim2.new(0.7, 0, 0, 64)
	tip.AnchorPoint = Vector2.new(0.5, 0)
	tip.Position = UDim2.fromScale(0.5, if compact then 0.46 else 0.5)
	tip.TextXAlignment = Enum.TextXAlignment.Center
	tip.TextYAlignment = Enum.TextYAlignment.Top

	-- Barre fine et centrée ; le conteneur donne sa largeur, la barre suit sa hauteur.
	local track = Theme.frame(root, Theme.colors.backdrop, UDim2.new(0.4, 0, 0, 12))
	track.BackgroundTransparency = 1
	track.AnchorPoint = Vector2.new(0.5, 0)
	track.Position = UDim2.fromScale(0.5, if compact then 0.78 else 0.66)
	local _, updateBar = Theme.bar(track, Theme.colors.warn, 12)

	gui = screen
	content = root
	tipLabel = tip
	setBar = updateBar
	return screen
end

-- Choisit une astuce différente de la précédente et l'affiche (texte seul, sans fondu).
local function nextTipText(): string
	tipCounter += 1
	-- La graine mélange le compteur et l'horloge, pour que deux écrans successifs ne tombent pas sur la même série.
	local seed = tipCounter + math.floor(os.clock() * 1000)
	local index, text = LoadingTips.pick(seed, lastTipIndex, isTouchDevice())
	lastTipIndex = index
	return text
end

-- Boucle qui change d'astuce toutes les TIP_INTERVAL_SECONDS, en fondu, tant que la session est la même.
local function runTipLoop(mySession: number)
	local label = tipLabel
	if label == nil then
		return
	end
	label.Text = nextTipText()
	label.TextTransparency = 0
	while session == mySession do
		task.wait(TIP_INTERVAL_SECONDS)
		if session ~= mySession then
			return
		end
		TweenService:Create(label, TweenInfo.new(TIP_FADE_SECONDS), { TextTransparency = 1 }):Play()
		task.wait(TIP_FADE_SECONDS)
		if session ~= mySession then
			return
		end
		label.Text = nextTipText()
		TweenService:Create(label, TweenInfo.new(TIP_FADE_SECONDS), { TextTransparency = 0 }):Play()
	end
end

-- Affiche l'écran en fondu. Sans effet si déjà affiché.
function LoadingScreen.show()
	local screen = ensureGui()
	local root = content
	if root == nil then
		return
	end
	session += 1
	local mySession = session
	screen.Enabled = true
	-- Chaque affichage repart de zéro, même si le précédent a été interrompu.
	local update = setBar
	if update ~= nil then
		update(0)
	end
	TweenService:Create(root, TweenInfo.new(FADE_SECONDS), { GroupTransparency = 0 }):Play()
	task.spawn(runTipLoop, mySession)
end

-- Masque l'écran en fondu, puis le désactive pour libérer le rendu.
function LoadingScreen.hide()
	local screen = gui
	local root = content
	if screen == nil or root == nil then
		return
	end
	session += 1
	local mySession = session
	local fade = TweenService:Create(root, TweenInfo.new(FADE_SECONDS), { GroupTransparency = 1 })
	fade.Completed:Connect(function()
		-- Si un nouvel show() a été appelé entre-temps, on ne masque pas l'écran.
		if session == mySession then
			screen.Enabled = false
		end
	end)
	fade:Play()
end

-- Avancement du chargement, de 0 à 1. Les valeurs hors bornes sont ramenées dans l'intervalle ;
-- NaN est ignoré pour ne pas figer la barre sur une valeur absurde.
function LoadingScreen.setProgress(ratio: number)
	if ratio ~= ratio then
		return
	end
	local update = setBar
	if update ~= nil then
		update(math.clamp(ratio, 0, 1))
	end
end

-- Précharge des instances (sons, images…) sans bloquer l'appelant. Une erreur de préchargement
-- n'empêche pas le jeu de continuer : le joueur verra simplement un chargement à la première utilisation.
function LoadingScreen.preload(instances: { Instance })
	if #instances == 0 then
		return
	end
	task.spawn(function()
		pcall(function()
			ContentProvider:PreloadAsync(instances)
		end)
	end)
end

return LoadingScreen
