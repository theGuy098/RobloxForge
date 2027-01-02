--!strict
-- Bandeau d'indice du tutoriel : petit cadre en parchemin sous le titre de zone, avec l'indice de l'étape
-- en cours, un bouton « Fermer » et, quand TutorialPlan le propose, « Passer l'étape ». Ce module ne décide
-- rien : TutorialHintModel dit s'il faut l'afficher. Il lit l'état reçu par QuestController et ne valide
-- jamais une étape lui-même (c'est le serveur qui le fait).
--
-- Drapeau `premiersPas` : le même bandeau dit, une fois, à quoi sert un système la première fois qu'il sert
-- (shared/logic/PremiersPas, occasions dans PremiersPasSources). L'indice du tutoriel passe avant.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Strings = require(Shared.data.Strings)
local TutorialHintModel = require(Shared.logic.TutorialHintModel)
local PremiersPas = require(Shared.logic.PremiersPas)
local ServerConfig = require(Shared.data.ServerConfig)
local HudLayout = require(Shared.logic.HudLayout)
local CombatPulse = require(script.Parent.CombatPulse)
local HudCurtain = require(script.Parent.HudCurtain)
local Theme = require(script.Parent.Theme)
local TouchMode = require(script.Parent.TouchMode)
local PageManager = require(script.Parent.PageManager)
local DialoguePanel = require(script.Parent.DialoguePanel)
local QuestController = require(script.Parent.Parent.controllers.QuestController)
local RemoteClient = require(script.Parent.Parent.controllers.RemoteClient)
local PremiersPasSources = require(script.Parent.PremiersPasSources)

local TutorialHint = {}

-- Position verticale : sous le titre de zone et la ligne de la minimap, au-dessus des boutons tactiles
-- (le menu tactile se loge dans le coin haut, sous ce niveau le centre reste libre).
local TOP_OFFSET = 150
local MAX_WIDTH = 420
-- Vérifie l'état du tutoriel une fois par seconde : le délai d'indice et le refroidissement passent sans
-- qu'aucun événement réseau ne soit envoyé.
local REFRESH_SECONDS = 1
local ICON_SIZE = 28
local BUTTON_SIZE = 44
-- Tactile : bande centrale (196 px à gauche, 264 px à droite, comme BossBar), sous la barre Roblox, pour ne
-- recouvrir ni le guidage ni les boutons de combat. « Fermer » y reçoit 76 px de large pour tenir.
local TOUCH_CLOSE_WIDTH = 76

local started = false

-- Localizer.get renvoie la clé elle-même quand elle est inconnue : l'indice reprend alors le texte du serveur.
local function textOf(key: string, fallback: string): string
	local text = Strings.get(key)
	if text == key then
		return fallback
	end
	return text
end

local function build(gui: ScreenGui, touch: boolean)
	local banner = Theme.parchment(gui, UDim2.fromScale(0.92, 0))
	banner.AnchorPoint = Vector2.new(0.5, 0)
	banner.Position = UDim2.new(0.5, 0, 0, TOP_OFFSET)
	banner.AutomaticSize = Enum.AutomaticSize.Y
	banner.Visible = false
	local widthLimit = Instance.new("UISizeConstraint")
	widthLimit.MaxSize = Vector2.new(MAX_WIDTH, 10000)
	widthLimit.Parent = banner
	if touch then
		-- Bande du haut lue dans HudLayout ; le guide s'efface pendant l'affichage de l'indice.
		banner.AnchorPoint = Vector2.new(0, 0)
		banner.Position = UDim2.fromOffset(HudLayout.band.left, HudLayout.band.top)
		banner.Size = UDim2.fromOffset(HudLayout.band.width, 0)
	end
	Theme.padding(banner, if touch then 8 else 10)
	local layout = Theme.listLayout(banner, 8)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center

	-- En-tête : icône, titre et bouton de fermeture.
	local header = Theme.frame(banner, nil, UDim2.new(1, 0, 0, BUTTON_SIZE))
	header.BackgroundTransparency = 1
	header.LayoutOrder = 1

	local icon = Theme.frame(header, Theme.colors.accent, UDim2.fromOffset(ICON_SIZE, ICON_SIZE))
	icon.Position = UDim2.fromOffset(0, (BUTTON_SIZE - ICON_SIZE) // 2)
	Theme.corner(icon, ICON_SIZE)
	local mark = Theme.label(icon, "?", 16, Theme.colors.cream)
	mark.Size = UDim2.fromScale(1, 1)
	mark.TextXAlignment = Enum.TextXAlignment.Center
	mark.AutomaticSize = Enum.AutomaticSize.None

	local title = Theme.label(header, Strings.get("ui_tuto_titre"), 16, Theme.colors.text)
	title.Font = Theme.fonts.title
	title.AutomaticSize = Enum.AutomaticSize.None
	title.Position = UDim2.fromOffset(ICON_SIZE + 8, 0)
	local closeWidth = if touch then TOUCH_CLOSE_WIDTH else BUTTON_SIZE
	title.Size = UDim2.new(1, -(ICON_SIZE + 8 + closeWidth + 4), 1, 0)
	title.TextYAlignment = Enum.TextYAlignment.Center

	local close = Theme.button(
		header,
		Strings.get("ui_tuto_fermer"),
		Theme.colors.bad,
		UDim2.fromOffset(closeWidth, BUTTON_SIZE)
	)
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.fromScale(1, 0)
	close.TextSize = 15

	-- Corps : l'indice de l'étape, en encre sur papier (contraste suffisant, voir la bible UI).
	local hint = Theme.label(banner, "", 16, Theme.colors.text)
	hint.LayoutOrder = 2
	if touch then
		-- Bande étroite : 14 px garde l'indice sur peu de lignes.
		hint.TextSize = 14
	end

	-- « Passer l'étape » n'apparaît que lorsque TutorialPlan le propose (après le second délai).
	local skip = Theme.button(
		banner,
		Strings.get("ui_tuto_passer"),
		Theme.colors.accent,
		UDim2.new(1, 0, 0, BUTTON_SIZE)
	)
	skip.LayoutOrder = 3
	skip.Visible = false

	return {
		banner = banner,
		title = title,
		hint = hint,
		close = close,
		skip = skip,
	}
end

function TutorialHint.start()
	if started then
		return
	end
	started = true

	local gui = Instance.new("ScreenGui")
	gui.Name = "TutorialHint"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 1
	local touch = TouchMode.isTouch()
	-- Tactile : même origine que la minimap et le menu (sous la barre Roblox).
	gui.ScreenInsets = if touch
		then Enum.ScreenInsets.CoreUISafeInsets
		else Enum.ScreenInsets.DeviceSafeInsets
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	HudCurtain.add(gui)

	local parts = build(gui, touch)
	-- Modèle de décision : un seul par session. Il n'est pas sauvegardé ici (la persistance viendra
	-- avec le profil, voir docs/tuto_ui_integration.md).
	local model = TutorialHintModel.new(TutorialHintModel.DEFAULT_CONFIG, nil)
	local shownStepId: string? = nil
	local shownText = ""

	-- Premiers pas : la file, et la phrase à l'écran.
	local features = ServerConfig.features :: any
	local queue = if features.premiersPas == true then PremiersPas.new() else nil
	local tip: string? = nil

	local function markSeen(id: string?)
		if id ~= nil and not PremiersPas.SESSION_ONLY[id] then
			pcall(RemoteClient.fire, "TutorialSignal", id)
		end
	end

	local function hide()
		parts.banner.Visible = false
		Players.LocalPlayer:SetAttribute("TutorialHintVisible", false)
	end

	parts.close.Activated:Connect(function()
		if queue ~= nil and tip ~= nil then
			markSeen(PremiersPas.close(queue, os.clock()))
			tip = nil
		elseif shownStepId ~= nil then
			model:dismiss(shownStepId)
		end
		hide()
	end)

	parts.skip.Activated:Connect(function()
		-- Le serveur valide la demande (délai, étape) ; le bandeau disparaît en attendant son état.
		QuestController.skipTutorial("step")
		hide()
	end)

	-- Au doigt, un boss, un butin ou un évènement passe devant l'indice dans la bande du haut ; un combat aussi, car la
	-- bande touche les compétences.
	local function outranked(): boolean
		return touch
			and (
				CombatPulse.active()
				or HudLayout.outranked("TutorialHintVisible", function(name: string)
					return Players.LocalPlayer:GetAttribute(name) == true
				end)
			)
	end
	for _, name in HudLayout.BANNER_ATTRIBUTES do
		Players.LocalPlayer:GetAttributeChangedSignal(name):Connect(function()
			if outranked() then
				hide()
			end
		end)
	end

	-- Un autre avis, une page, un dialogue, une scène : la phrase attend.
	local function crowded(): boolean
		if
			PageManager.current() ~= nil
			or DialoguePanel.isOpen()
			or HudCurtain.covered()
			or Players.LocalPlayer:GetAttribute("MenuDrawerOpen") == true
		then
			return true
		end
		for _, name in HudLayout.BANNER_ATTRIBUTES do
			if name ~= "TutorialHintVisible" and Players.LocalPlayer:GetAttribute(name) == true then
				return true
			end
		end
		local playerGui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
		return playerGui == nil or playerGui:FindFirstChild("Cinematic") ~= nil
	end

	-- Montre la phrase des premiers pas quand le tutoriel ne dit rien. Vrai si le bandeau est pris.
	local function showTip(tutorialTalks: boolean): boolean
		if queue == nil then
			return false
		end
		local id, read =
			PremiersPas.step(queue, os.clock(), CombatPulse.active(), tutorialTalks or crowded())
		markSeen(read)
		if id == nil then
			if tip ~= nil then
				tip = nil
				hide()
			end
			return false
		end
		if tip ~= id then
			tip = id
			shownStepId = nil
			shownText = Strings.get("premiers_" .. id)
			parts.title.Text = Strings.get("premiers_titre")
			parts.close.Text = Strings.get("premiers_ok")
			parts.hint.Text = shownText
		end
		parts.skip.Visible = false
		parts.banner.Visible = true
		Players.LocalPlayer:SetAttribute("TutorialHintVisible", true)
		return true
	end

	local function refreshTutorial()
		local view = QuestController.getState()
		local tutorial = if typeof(view) == "table" then view.tutorial else nil
		if typeof(tutorial) ~= "table" then
			shownStepId = nil
			hide()
			return
		end
		local step = tutorial.step
		local stepId = if typeof(step) == "table" and typeof(step.id) == "string"
			then step.id
			else nil
		local decision = model:decide({
			stepId = stepId,
			hint = tutorial.hint,
			stage = if typeof(tutorial.stage) == "number" then tutorial.stage else 0,
			finished = tutorial.finished == true,
			skipped = tutorial.skipped == true,
			canSkipStep = tutorial.canSkipStep == true,
			uiBusy = PageManager.current() ~= nil
				or DialoguePanel.isOpen()
				or Players.LocalPlayer:GetAttribute("MenuDrawerOpen") == true
				or outranked(),
			now = os.clock(),
		})

		if not decision.visible or decision.stepId == nil then
			shownStepId = nil
			hide()
			return
		end
		shownStepId = decision.stepId
		-- Le texte de l'étape est recherché par clé ; le texte français du serveur sert de repli.
		local serverHint = if typeof(tutorial.hint) == "string" then tutorial.hint else ""
		local text = textOf("ui_tuto_etape_" .. decision.stepId, serverHint)
		if text ~= shownText or parts.hint.Text ~= text then
			shownText = text
			parts.hint.Text = text
		end
		parts.skip.Visible = decision.canSkipStep
		parts.banner.Visible = true
		Players.LocalPlayer:SetAttribute("TutorialHintVisible", true)
	end

	local function refresh()
		if queue == nil then
			refreshTutorial()
			return
		end
		-- L'indice du tutoriel n'existe qu'avec son drapeau ; il passe avant la phrase des premiers pas.
		local view = QuestController.getState()
		local tutorial = if typeof(view) == "table" then view.tutorial else nil
		local talks = features.tutorialHints == true
			and typeof(tutorial) == "table"
			and (tonumber(tutorial.stage) or 0) >= 1
			and shownStepId ~= nil
		if showTip(talks) then
			return
		end
		parts.title.Text = Strings.get("ui_tuto_titre")
		parts.close.Text = Strings.get("ui_tuto_fermer")
		if features.tutorialHints == true then
			refreshTutorial()
		end
	end

	if queue ~= nil then
		local function offer(id: string)
			PremiersPas.offer(queue, id, os.clock())
		end
		local function onState(view: any)
			local state = if typeof(view) == "table" then view.premiersPas else nil
			if typeof(state) ~= "table" then
				return
			end
			PremiersPas.load(queue, state.vu)
			if state.retour == true then
				offer("vu_retour")
			end
			if features.arbreMarque == true and (tonumber(state.niveau) or 1) >= 2 then
				offer("vu_marque")
			end
			if
				features.guildeJoueurs == true
				and (tonumber(state.niveau) or 1) >= PremiersPas.NIVEAU_GUILDE_JOUEURS
			then
				offer("vu_guilde_joueurs")
			end
		end
		QuestController.onChanged(onState)
		onState(QuestController.getState())
		PremiersPasSources.start(offer)
	end

	task.spawn(function()
		while true do
			-- Un incident d'affichage ne doit jamais arrêter la boucle ni le jeu.
			local ok, err = pcall(function()
				refresh()
			end)
			if not ok then
				warn("[RobloxForge] TutorialHint : " .. tostring(err))
			end
			task.wait(REFRESH_SECONDS)
		end
	end)
end

return TutorialHint
