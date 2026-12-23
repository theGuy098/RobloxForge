--!strict
-- Fenêtre de la récompense quotidienne. Elle s'ouvre une fois par état « réclamable » reçu du serveur
-- (DailyRewardState), et montre uniquement l'aperçu que le serveur a envoyé : le client n'invente aucun
-- montant. Le bouton « Réclamer » envoie l'intention seule (RewardController.claimDaily, sans argument).
-- Après une réclamation, la fenêtre reste ouverte pour confirmer, avec le délai avant la prochaine.
--
-- Déclenchement : DailyRewardPopup.start() à l'ouverture du client (voir docs/ui_quetes_integration.md).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local QuestViewModel = require(Shared.logic.QuestViewModel)
local Strings = require(Shared.data.Strings)
local ItemIcon = require(script.Parent.ItemIcon)
local RewardController = require(script.Parent.Parent.controllers.RewardController)
local PageManager = require(script.Parent.PageManager)
local Theme = require(script.Parent.Theme)

local DailyRewardPopup = {}

local CARD_WIDTH = 340
local CAPTURE = "dailyReward"
local CARD_MIN_HEIGHT = 240
-- Mobile : hauteur maximale (px) du détail de la récompense, pour que la carte tienne dans 375 px de haut.
-- Mesuré dans Studio : un UISizeConstraint ne plafonne pas un ScrollingFrame en AutomaticSize.Y (il garde
-- la hauteur de son contenu et déborde sur le bouton), donc la hauteur est calculée à la main.
local DETAIL_MAX_HEIGHT = 140

local gui: ScreenGui? = nil
local body: GuiObject? = nil
local claimButton: TextButton? = nil
local started = false
-- Vrai entre l'envoi de la réclamation et l'arrivée du nouvel état : évite un double envoi.
local awaitingClaim = false
-- Clé de l'état « réclamable » déjà proposé pendant cette session. Une réclamation change la clé ; une
-- fermeture sans réclamer ne rouvre donc pas la fenêtre tant que l'état ne change pas.
local shownKey: string? = nil
local open = false
local lastState: any = nil

-- Nom affiché d'un matériau. En cas d'échec, l'identifiant reste lisible plutôt qu'une erreur.
local function materialName(id: string): string
	local ok, name = pcall(ItemIcon.materialName, id)
	if ok and type(name) == "string" and name ~= "" then
		return name
	end
	return id
end

local function line(
	parent: Instance,
	order: number,
	text: string,
	size: number,
	color: Color3
): TextLabel
	local label = Theme.label(parent, text, size, color)
	label.LayoutOrder = order
	return label
end

-- Contenu de la fenêtre, reconstruit à chaque état reçu. Rien n'est affiché sans aperçu du serveur.
local function render()
	local target = body
	if target == nil then
		return
	end
	Theme.clear(target)
	local view = QuestViewModel.daily(lastState, materialName, Strings.get)
	if view == nil then
		line(target, 1, Strings.get("ui_recompense_indisponible"), 15, Theme.colors.text)
		if claimButton ~= nil then
			claimButton.Visible = false
		end
		return
	end

	line(target, 1, view.streakText, 15, Theme.colors.text)
	if view.canClaim then
		line(target, 2, Strings.get("ui_recompense_du_jour"), 18, Theme.colors.text).Font =
			Theme.fonts.title
		for index, text in view.rewardLines do
			line(target, 2 + index, text, 17, Theme.colors.text)
		end
	else
		line(target, 2, Strings.get("ui_recompense_recue"), 18, Theme.colors.text).Font =
			Theme.fonts.title
		if view.countdownText ~= nil then
			line(target, 3, view.countdownText, 15, Theme.colors.text)
		end
	end

	if claimButton ~= nil then
		claimButton.Visible = view.canClaim
		claimButton.Text = if awaitingClaim
			then Strings.get("ui_recompense_reclamation_cours")
			else Strings.get("ui_recompense_reclamer")
		claimButton.AutoButtonColor = false
		-- Réclamation en cours : le bouton ne réagit plus (pas de double envoi).
		PageManager.setInactive(claimButton, awaitingClaim)
	end
end

local function close()
	open = false
	awaitingClaim = false
	PageManager.release(CAPTURE)
	if gui ~= nil then
		gui.Enabled = false
	end
end

local function show()
	-- Jamais par-dessus une autre fenêtre : elle attend que l'écran soit libre.
	PageManager.whenFree(function()
		PageManager.capture(CAPTURE, close)
		open = true
		if gui ~= nil then
			gui.Enabled = true
		end
		render()
	end)
end

-- Construit la fenêtre une seule fois. Les cibles font au moins Theme.touchSize de haut.
local function build()
	local screen = Instance.new("ScreenGui")
	screen.Name = "DailyRewardPopup"
	screen.ResetOnSpawn = false
	screen.DisplayOrder = 6
	screen.Enabled = false
	screen.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	gui = screen

	-- Carte centrée, sans fond d'assombrissement : elle se ferme seulement par « Plus tard », jamais par un
	-- clic involontaire sur le jeu.
	local touch = UserInputService.TouchEnabled
	local panel =
		Theme.parchment(screen, UDim2.fromOffset(CARD_WIDTH, if touch then 0 else CARD_MIN_HEIGHT))
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.AutomaticSize = Enum.AutomaticSize.Y
	Theme.padding(panel, if touch then 12 else 16)

	local content = Theme.frame(panel, Theme.colors.panel, UDim2.fromScale(1, 0))
	content.BackgroundTransparency = 1
	content.AutomaticSize = Enum.AutomaticSize.Y
	Theme.listLayout(content, 8)

	local heading = Theme.title(content, Strings.get("ui_recompense_titre"))
	heading.LayoutOrder = 0

	local inner: GuiObject
	if touch then
		-- Mobile : le détail défile s'il dépasse DETAIL_MAX_HEIGHT.
		local scroller = Instance.new("ScrollingFrame")
		scroller.BackgroundTransparency = 1
		scroller.BorderSizePixel = 0
		scroller.Size = UDim2.fromScale(1, 0)
		scroller.CanvasSize = UDim2.new()
		scroller.AutomaticCanvasSize = Enum.AutomaticSize.Y
		scroller.ScrollBarThickness = 4
		scroller.Parent = content
		inner = scroller
		inner.LayoutOrder = 1
		local layout = Theme.listLayout(inner, 6)
		local function fit()
			scroller.Size =
				UDim2.new(1, 0, 0, math.min(layout.AbsoluteContentSize.Y, DETAIL_MAX_HEIGHT))
		end
		layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(fit)
		fit()
	else
		inner = Theme.frame(content, Theme.colors.panel, UDim2.fromScale(1, 0))
		inner.BackgroundTransparency = 1
		inner.AutomaticSize = Enum.AutomaticSize.Y
		inner.LayoutOrder = 1
		Theme.listLayout(inner, 6)
	end
	body = inner

	local claim = Theme.button(
		content,
		Strings.get("ui_recompense_reclamer"),
		Theme.colors.good,
		UDim2.new(1, 0, 0, Theme.touchSize + 4)
	)
	claim.LayoutOrder = 2
	claim.Activated:Connect(function()
		if awaitingClaim then
			return
		end
		awaitingClaim = true
		render()
		local sent = RewardController.claimDaily()
		if not sent then
			-- Remote absent : rien ne reviendra du serveur, on rend la main tout de suite.
			awaitingClaim = false
			render()
		end
	end)
	claimButton = claim
	PageManager.addPressFeedback(claim)

	local later = Theme.button(
		content,
		Strings.get("ui_recompense_plus_tard"),
		Theme.colors.accent,
		UDim2.new(1, 0, 0, Theme.touchSize)
	)
	later.LayoutOrder = 3
	later.Activated:Connect(close)
	PageManager.addPressFeedback(later)
end

-- Reçoit chaque nouvel état. Ouvre la fenêtre seulement si la récompense est réclamable et nouvelle.
local function onState(payload: any)
	lastState = payload
	awaitingClaim = false
	local view = QuestViewModel.daily(payload)
	if view == nil then
		return
	end
	if view.canClaim then
		local key = `{payload.lastClaimDay}:{payload.streak}`
		if shownKey ~= key then
			shownKey = key
			show()
			return
		end
	end
	-- Après une réclamation, la fenêtre ouverte passe à la confirmation.
	if open then
		render()
	end
end

-- Prépare la fenêtre et s'abonne. Idempotent. Un état déjà reçu avant le démarrage est pris en compte.
function DailyRewardPopup.start()
	if started then
		return
	end
	started = true
	local ok, err = pcall(function()
		build()
		RewardController.onDailyState(function(payload)
			local stateOk, stateErr = pcall(function()
				onState(payload)
			end)
			if not stateOk then
				warn("[RobloxForge] DailyRewardPopup : état ignoré : " .. tostring(stateErr))
			end
		end)
		local current = RewardController.getDailyState()
		if current ~= nil then
			onState(current)
		end
	end)
	if not ok then
		warn("[RobloxForge] DailyRewardPopup : démarrage impossible : " .. tostring(err))
	end
end

-- Ferme la fenêtre sans toucher à la récompense (utile pour un autre écran qui prend la place).
function DailyRewardPopup.hide()
	close()
end

return DailyRewardPopup
