--!strict
-- Cinématique d'arrivée : le slime Gélatin accueille le joueur. Jouée une fois par joueur (indicateur
-- `introSeen` du profil), rejouable depuis le menu des quêtes. Gélatin présente le monde (data/IntroScript.lua) et
-- envoie le joueur vers la première quête. Toucher, clic ou espace : réplique suivante ; « Passer » : tout sauter.
-- Le slime (shared/logic/monstres/SlimeIntroModel.lua) respire et rebondit pendant la cinématique,
-- puis fait un saut d'adieu et s'efface côté client. S'il n'y a pas de cinématique (déjà vue, pas
-- de profil), dismissSlime() le retire dès l'arrivée : il ne reste jamais planté dans la ville.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Strings = require(Shared.data.Strings)
local IntroScript = require(Shared.data.IntroScript)
local SafeInsets = require(Shared.logic.SafeInsets)
local WorldPlaces = require(Shared.logic.WorldPlaces)
local SlimeIntroModel = require(Shared.logic.monstres.SlimeIntroModel)

local Cinematic = {}

local playing = false

-- Marge de confort (px) entre le bord de l'écran et le texte « passer », et espace laissé près de l'encoche.
local SKIP_MARGIN_TOUCH = 48
local SKIP_MARGIN_DESKTOP = 16
local NOTCH_GAP = 16

local SLIME_NAME = "IntroSlime"
local WAIT_SECONDS = 30
-- Bouton « Passer » : cible tactile de 44 px au moins, sous la barre du haut de Roblox.
local SKIP_WIDTH = 96
local SKIP_HEIGHT = 44
local SHOT_SECONDS = 7 -- durée du mouvement de caméra d'un plan
local GROUND_RAY = 600 -- hauteur de départ du lancer de rayon qui cherche le sol
local SLIME_WAIT_SECONDS = 5 -- attente du slime d'accueil sous streaming (s)

-- Slime retiré localement : gardé hors du Workspace pour que la page Test puisse rejouer la scène.
local stashed: BasePart? = nil
-- Vrai une fois le slime congédié : toute nouvelle copie répliquée est retirée aussitôt.
local dismissed = false
local watching = false
-- Vrai pendant le saut d'adieu : une relecture attend qu'il soit fini.
local leaving = false

local function stash(slime: BasePart)
	if stashed ~= nil and stashed ~= slime then
		stashed:Destroy()
	end
	slime.Parent = nil
	SlimeIntroModel.reset(slime)
	stashed = slime
end

local function watchGreybox(greybox: Instance)
	if watching then
		return
	end
	watching = true
	greybox.ChildAdded:Connect(function(child: Instance)
		if dismissed and not playing and child.Name == SLIME_NAME and child:IsA("BasePart") then
			task.defer(stash, child)
		end
	end)
end

-- Le slime à faire jouer : celui du Workspace, sinon celui mis de côté (remis dans Greybox).
local function findSlime(greybox: Instance?): BasePart?
	if greybox == nil then
		return nil
	end
	local found = greybox:FindFirstChild(SLIME_NAME)
	if found ~= nil and found:IsA("BasePart") then
		return found
	end
	local kept = stashed
	if kept ~= nil then
		stashed = nil
		SlimeIntroModel.reset(kept)
		kept.Parent = greybox
		return kept
	end
	return nil
end

-- Retire le slime sans cinématique (déjà vue, ou pas jouée) : attend sa réplication si besoin.
function Cinematic.dismissSlime()
	dismissed = true
	task.spawn(function()
		local greybox = workspace:WaitForChild("Greybox", WAIT_SECONDS)
		if greybox == nil then
			return
		end
		watchGreybox(greybox)
		local slime = greybox:WaitForChild(SLIME_NAME, WAIT_SECONDS)
		if slime ~= nil and slime:IsA("BasePart") and dismissed and not playing then
			stash(slime)
		end
	end)
end

type Driver = {
	squash: Vector3Value,
	lift: NumberValue,
	vanish: NumberValue,
	connection: RBXScriptConnection,
}

-- Anime le slime à chaque image : respiration douce × étirement × saut × fondu.
local function drive(slime: BasePart): Driver
	local squash = Instance.new("Vector3Value")
	squash.Value = Vector3.one
	local lift = Instance.new("NumberValue")
	local vanish = Instance.new("NumberValue")
	local started = os.clock()
	local connection = RunService.RenderStepped:Connect(function()
		local breath = math.sin((os.clock() - started) * 2.4) * 0.025
		local scale = squash.Value * Vector3.new(1 + breath, 1 - breath, 1 + breath)
		SlimeIntroModel.pose(slime, scale, lift.Value, vanish.Value)
	end)
	return { squash = squash, lift = lift, vanish = vanish, connection = connection }
end

local function tweenValue(
	value: Instance,
	seconds: number,
	goal: any,
	style: Enum.EasingStyle?,
	direction: Enum.EasingDirection?
)
	local info = TweenInfo.new(
		seconds,
		style or Enum.EasingStyle.Quad,
		direction or Enum.EasingDirection.Out
	)
	TweenService:Create(value, info, { Value = goal }):Play()
end

-- Adieu : tassement, saut joyeux, atterrissage, puis fondu en rétrécissant (~1,2 s) et retrait local.
local function farewell(slime: BasePart, driver: Driver)
	leaving = true
	task.spawn(function()
		-- Laisse le fondu au noir de sortie se dissiper pour que le joueur voie le saut.
		task.wait(0.4)
		tweenValue(driver.squash, 0.15, Vector3.new(1.15, 0.8, 1.15))
		task.wait(0.15)
		tweenValue(driver.squash, 0.28, Vector3.new(0.88, 1.18, 0.88))
		tweenValue(driver.lift, 0.28, 1.8)
		task.wait(0.28)
		tweenValue(driver.squash, 0.22, Vector3.one)
		tweenValue(driver.lift, 0.22, 0, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.wait(0.22)
		tweenValue(driver.squash, 0.1, Vector3.new(1.2, 0.78, 1.2))
		task.wait(0.12)
		tweenValue(driver.squash, 1.2, Vector3.one * 0.3, Enum.EasingStyle.Sine)
		tweenValue(driver.lift, 1.2, 0.6, Enum.EasingStyle.Sine)
		tweenValue(driver.vanish, 1.2, 1, Enum.EasingStyle.Sine)
		task.wait(1.25)
		driver.connection:Disconnect()
		for _, value in { driver.squash, driver.lift, driver.vanish } :: { Instance } do
			value:Destroy()
		end
		dismissed = true
		local greybox = slime.Parent
		if greybox ~= nil then
			watchGreybox(greybox)
		end
		stash(slime)
		leaving = false
	end)
end

local PARCHMENT = Color3.fromRGB(233, 220, 190)
local INK = Color3.fromRGB(70, 48, 30)
local LEATHER = Color3.fromRGB(110, 72, 44)

local function disableControls(disabled: boolean)
	pcall(function()
		local moduleScript = Players.LocalPlayer.PlayerScripts:FindFirstChild("PlayerModule")
		if moduleScript == nil then
			return
		end
		local module = (require :: any)(moduleScript)
		local controls = module:GetControls()
		if disabled then
			controls:Disable()
		else
			controls:Enable()
		end
	end)
end

-- Joue la cinématique ; `onDone` est appelé à la fin ou si le joueur la passe.
function Cinematic.play(onDone: (() -> ())?)
	if playing or leaving then
		return
	end
	local camera = workspace.CurrentCamera
	-- streaming-ok : findSlime accepte un dossier absent, et l'attente ci-dessous le teste aussi.
	local greybox = workspace:FindFirstChild("Greybox")
	local slime = if camera ~= nil then findSlime(greybox) else nil
	-- Sous streaming le slime peut arriver un instant après le dossier : on l'attend au lieu de sauter la scène.
	if slime == nil and camera ~= nil and greybox ~= nil then
		local late = greybox:WaitForChild(SLIME_NAME, SLIME_WAIT_SECONDS)
		slime = if late ~= nil and late:IsA("BasePart") then late else nil
	end
	if slime == nil or camera == nil then
		-- Pas de cinématique : si le slime arrive plus tard, il est retiré aussitôt.
		Cinematic.dismissSlime()
		if onDone then
			onDone()
		end
		return
	end
	playing = true
	local skipped = false
	-- Nombre d'appuis « continuer » : chaque réplique attend le suivant.
	local taps = 0
	local previousType = camera.CameraType
	disableControls(true)
	-- L'interface permanente est masquée pendant la cinématique.
	local hud = Players.LocalPlayer:WaitForChild("PlayerGui"):FindFirstChild("Hud")
	if hud ~= nil and hud:IsA("ScreenGui") then
		hud.Enabled = false
	end

	local gui = Instance.new("ScreenGui")
	gui.Name = "Cinematic"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 100
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	local black = Instance.new("Frame")
	black.BackgroundColor3 = Color3.new(0, 0, 0)
	black.BorderSizePixel = 0
	black.Size = UDim2.fromScale(1, 1)
	black.ZIndex = 5
	black.Parent = gui

	-- Bandes de cinéma.
	for _, top in { true, false } do
		local bar = Instance.new("Frame")
		bar.BackgroundColor3 = Color3.new(0, 0, 0)
		bar.BorderSizePixel = 0
		bar.Size = UDim2.fromScale(1, 0.1)
		bar.AnchorPoint = Vector2.new(0, if top then 0 else 1)
		bar.Position = UDim2.fromScale(0, if top then 0 else 1)
		bar.ZIndex = 3
		bar.Parent = gui
	end

	-- Mobile : textes plus lisibles, marge latérale pour l'encoche, boîte plus large et plus haute.
	local touch = UserInputService.TouchEnabled
	local skipLabel = Instance.new("TextButton")
	skipLabel.Name = "Skip"
	skipLabel.BackgroundColor3 = Color3.fromRGB(20, 14, 10)
	skipLabel.BackgroundTransparency = 0.35
	skipLabel.BorderSizePixel = 0
	skipLabel.Text = Strings.get("intro_skip")
	skipLabel.Font = Enum.Font.GothamMedium
	skipLabel.TextSize = 16
	skipLabel.TextColor3 = PARCHMENT
	skipLabel.AnchorPoint = Vector2.new(1, 0)
	skipLabel.Size = UDim2.fromOffset(SKIP_WIDTH, SKIP_HEIGHT)
	skipLabel.ZIndex = 8
	skipLabel.Parent = gui
	local skipCorner = Instance.new("UICorner")
	skipCorner.CornerRadius = UDim.new(0, 8)
	skipCorner.Parent = skipLabel
	skipLabel.Activated:Connect(function()
		skipped = true
	end)

	-- Zone sûre : l'écran entier est utilisé (IgnoreGuiInset), donc ni le texte « passer » ni la boîte de
	-- dialogue ne doivent passer sous l'encoche ou un coin arrondi.
	local insets =
		SafeInsets.read(GuiService, Enum.ScreenInsets.None, Enum.ScreenInsets.DeviceSafeInsets)
	local skipMargin = SafeInsets.margin(
		insets.right,
		if touch then SKIP_MARGIN_TOUCH else SKIP_MARGIN_DESKTOP,
		NOTCH_GAP
	)
	skipLabel.Position = UDim2.new(1, -skipMargin, 0, math.max(insets.top, 12) + 8)

	-- Boîte de dialogue : parchemin, onglet au nom du personnage.
	local box = Instance.new("Frame")
	box.BackgroundColor3 = PARCHMENT
	box.BorderSizePixel = 0
	box.AnchorPoint = Vector2.new(0.5, 1)
	box.Position = UDim2.fromScale(0.5, 0.88)
	box.Size = if touch then UDim2.new(0.84, 0, 0, 96) else UDim2.new(0.6, 0, 0, 78)
	box.Visible = false
	box.ZIndex = 4
	box.Parent = gui
	-- Largeur plafonnée à la zone sûre (écran moins l'encoche des deux côtés) quand l'écran est étroit.
	local boxLimit = Instance.new("UISizeConstraint")
	boxLimit.Parent = box
	local sideInset = math.max(insets.left, insets.right)
	local function fitBox()
		local width = gui.AbsoluteSize.X - (sideInset + NOTCH_GAP) * 2
		boxLimit.MaxSize = Vector2.new(if width > 0 then width else math.huge, math.huge)
	end
	fitBox()
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitBox)
	local boxCorner = Instance.new("UICorner")
	boxCorner.CornerRadius = UDim.new(0, 10)
	boxCorner.Parent = box
	local boxStroke = Instance.new("UIStroke")
	boxStroke.Color = LEATHER
	boxStroke.Thickness = 3
	boxStroke.Parent = box
	local tab = Instance.new("TextLabel")
	tab.BackgroundColor3 = LEATHER
	tab.Text = Strings.get("intro_speaker")
	tab.Font = Enum.Font.Fondamento
	tab.TextSize = if touch then 16 else 15
	tab.TextColor3 = PARCHMENT
	tab.Position = UDim2.fromOffset(20, -14)
	tab.Size = UDim2.fromOffset(120, 26)
	tab.ZIndex = 5
	tab.Parent = box
	local tabCorner = Instance.new("UICorner")
	tabCorner.CornerRadius = UDim.new(0, 6)
	tabCorner.Parent = tab
	local line = Instance.new("TextLabel")
	line.BackgroundTransparency = 1
	line.Font = Enum.Font.Fondamento
	line.TextSize = if touch then 20 else 22
	line.TextColor3 = INK
	line.TextWrapped = true
	line.Text = ""
	line.Position = UDim2.fromOffset(18, 16)
	line.Size = UDim2.new(1, -36, 1, -34)
	line.TextXAlignment = Enum.TextXAlignment.Left
	line.TextYAlignment = Enum.TextYAlignment.Center
	line.ZIndex = 5
	line.Parent = box
	local nextHint = Instance.new("TextLabel")
	nextHint.BackgroundTransparency = 1
	nextHint.Font = Enum.Font.Gotham
	nextHint.TextSize = 13
	nextHint.TextColor3 = LEATHER
	nextHint.Text = Strings.get("intro_next")
	nextHint.AnchorPoint = Vector2.new(1, 1)
	nextHint.Position = UDim2.new(1, -14, 1, -5)
	nextHint.Size = UDim2.fromOffset(260, 16)
	nextHint.TextXAlignment = Enum.TextXAlignment.Right
	nextHint.Visible = false
	nextHint.ZIndex = 5
	nextHint.Parent = box

	local title = Instance.new("TextLabel")
	title.BackgroundTransparency = 1
	title.Text = Strings.get("intro_title")
	title.Font = Enum.Font.Fondamento
	title.TextSize = 54
	title.TextColor3 = Color3.fromRGB(245, 240, 225)
	title.TextTransparency = 1
	title.AnchorPoint = Vector2.new(0.5, 0.5)
	title.Position = UDim2.fromScale(0.5, 0.42)
	title.Size = UDim2.fromOffset(600, 70)
	title.ZIndex = 4
	title.Parent = gui
	local subtitle = Instance.new("TextLabel")
	subtitle.BackgroundTransparency = 1
	subtitle.Text = Strings.get("intro_subtitle")
	subtitle.Font = Enum.Font.Fondamento
	subtitle.TextSize = 22
	subtitle.TextColor3 = Color3.fromRGB(220, 214, 196)
	subtitle.TextTransparency = 1
	subtitle.AnchorPoint = Vector2.new(0.5, 0.5)
	subtitle.Position = UDim2.fromScale(0.5, 0.52)
	subtitle.Size = UDim2.fromOffset(600, 30)
	subtitle.TextWrapped = true
	title.TextWrapped = true
	subtitle.ZIndex = 4
	subtitle.Parent = gui

	-- Un appui sur « Passer » ne compte pas comme « réplique suivante » (`processed` est vrai sur un bouton).
	local skipConnection = UserInputService.InputBegan:Connect(
		function(input: InputObject, processed: boolean)
			if processed then
				return
			end
			if
				input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.Touch
				or input.KeyCode == Enum.KeyCode.Space
			then
				taps += 1
			end
		end
	)

	-- Attente interrompue par le saut de la cinématique.
	local function wait(seconds: number)
		local untilTime = os.clock() + seconds
		while not skipped and os.clock() < untilTime do
			task.wait()
		end
	end
	local function fade(object: GuiObject, transparency: number, seconds: number)
		TweenService
			:Create(object, TweenInfo.new(seconds), { BackgroundTransparency = transparency })
			:Play()
	end
	-- Écrit une réplique lettre par lettre. Premier appui : toute la phrase ; second appui : la suivante.
	local function say(text: string)
		box.Visible = true
		nextHint.Visible = false
		line.Text = text
		line.MaxVisibleGraphemes = 0
		local length = utf8.len(text) or #text
		local tapsBefore = taps
		local started = os.clock()
		while not skipped and taps == tapsBefore do
			local shown = math.floor((os.clock() - started) * IntroScript.TYPE_SPEED)
			if shown >= length then
				break
			end
			line.MaxVisibleGraphemes = shown
			task.wait()
		end
		line.MaxVisibleGraphemes = -1
		nextHint.Visible = true
		local tapsAfter = taps
		local untilTime = os.clock() + IntroScript.READ_BASE + length * IntroScript.READ_PER_CHAR
		while not skipped and taps == tapsAfter and os.clock() < untilTime do
			task.wait()
		end
	end

	-- Point d'un plan : la hauteur part du sol trouvé sous (x, z). nil sans sol (décor pas encore arrivé).
	local groundOnly = RaycastParams.new()
	groundOnly.FilterType = Enum.RaycastFilterType.Include
	groundOnly.FilterDescendantsInstances = { workspace.Terrain }
	local function spotAt(spot: IntroScript.Spot): Vector3?
		local hit = workspace:Raycast(
			Vector3.new(spot.x, GROUND_RAY, spot.z),
			Vector3.new(0, -2 * GROUND_RAY, 0),
			groundOnly
		)
		return if hit ~= nil then hit.Position + Vector3.new(0, spot.up, 0) else nil
	end
	-- Les plans décrivent la place locale : sur le grand continent, Gélatin raconte face à la caméra.
	local localWorld = not WorldPlaces.isContinent(workspace:FindFirstChild("World"))
	local shotTween: Tween? = nil
	local function moveCamera(from: CFrame, to: CFrame, seconds: number)
		if shotTween ~= nil then
			shotTween:Cancel()
		end
		camera.CFrame = from
		local tween = TweenService:Create(
			camera,
			TweenInfo.new(seconds, Enum.EasingStyle.Sine),
			{ CFrame = to }
		)
		shotTween = tween
		tween:Play()
	end
	local function playShot(shot: IntroScript.Shot): boolean
		local from, to, look = spotAt(shot.from), spotAt(shot.to), spotAt(shot.look)
		if from == nil or to == nil or look == nil then
			return false
		end
		moveCamera(CFrame.lookAt(from, look), CFrame.lookAt(to, look), SHOT_SECONDS)
		return true
	end

	camera.CameraType = Enum.CameraType.Scriptable
	local home = slime.Position
	local driver = drive(slime)
	-- Plan 1 : large, derrière le joueur, légère avancée vers le slime.
	local start = CFrame.lookAt(home + Vector3.new(7, 6, -26), home + Vector3.new(0, 1, 0))
	local finish = CFrame.lookAt(home + Vector3.new(4, 4, -17), home + Vector3.new(0, 1.5, 0))
	fade(black, 1, 1.4)
	moveCamera(start, finish, 5)
	wait(2.2)

	-- Plan 2 : Gélatin raconte, entre son gros plan et des vues du monde (IntroScript).
	local onSlime = false
	local function closeUp()
		if onSlime then
			return
		end
		onSlime = true
		moveCamera(
			CFrame.lookAt(home + Vector3.new(2.6, 1.8, -12), home + Vector3.new(0, 0.9, 0)),
			CFrame.lookAt(home + Vector3.new(1.6, 1.5, -9.5), home + Vector3.new(0, 0.9, 0)),
			SHOT_SECONDS
		)
	end
	for _, step in IntroScript.lines do
		if skipped then
			break
		end
		if step.shot ~= nil and localWorld and playShot(step.shot) then
			onSlime = false
		else
			closeUp()
			-- Tout le slime (corps, yeux, détails) se tasse puis rebondit ensemble.
			tweenValue(driver.squash, 0.12, Vector3.new(1.08, 0.88, 1.08))
			task.delay(0.14, function()
				tweenValue(driver.squash, 0.18, Vector3.one, Enum.EasingStyle.Back)
			end)
		end
		say(Strings.get(step.key))
	end
	box.Visible = false
	if not skipped then
		onSlime = false
		closeUp()
	end

	-- Plan 3 : titre sur fond noir.
	if not skipped then
		fade(black, 0.35, 1)
		for _, label in { title, subtitle } do
			TweenService:Create(label, TweenInfo.new(1.2), { TextTransparency = 0 }):Play()
		end
		wait(3.2)
	end

	-- Retour au joueur.
	fade(black, 0, 0.4)
	wait(0.5)
	skipConnection:Disconnect()
	skipLabel:Destroy()
	if shotTween ~= nil then
		shotTween:Cancel()
	end
	camera.CameraType = previousType
	if previousType == Enum.CameraType.Scriptable then
		camera.CameraType = Enum.CameraType.Custom
	end
	disableControls(false)
	if hud ~= nil and hud:IsA("ScreenGui") then
		hud.Enabled = true
	end
	TweenService:Create(black, TweenInfo.new(0.8), { BackgroundTransparency = 1 }):Play()
	task.delay(0.9, function()
		gui:Destroy()
	end)
	-- Fin normale ou cinématique passée : le slime dit au revoir puis disparaît.
	farewell(slime, driver)
	playing = false
	if onDone then
		onDone()
	end
end

return Cinematic
