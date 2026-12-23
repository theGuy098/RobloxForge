--!strict
-- Panneau de discussion avec les PNJ, dans le style du premier slime : parchemin, bordure de cuir,
-- onglet avec le nom du PNJ. Deux pages sans défilement : page 1 = texte du PNJ,
-- page 2 = boutons de réponse et actions. Le serveur décide de tout ; le panneau n'envoie que des intentions.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")
local UserInputService = game:GetService("UserInputService")

local Strings = require(ReplicatedStorage:WaitForChild("Shared").data.Strings)
local DialogueController = require(script.Parent.Parent.controllers.DialogueController)
local RemoteClient = require(script.Parent.Parent.controllers.RemoteClient)
local PageManager = require(script.Parent.PageManager)
local ShopPage = require(script.Parent.pages.ShopPage)
local Texte = require(script.Parent.Texte)
local Theme = require(script.Parent.Theme)

-- Au-delà de cette distance du PNJ (studs), le panneau se ferme tout seul.
local CLOSE_DISTANCE = 22
local NOTICE_SECONDS = 4

local PARCHMENT = Theme.colors.panel
local INK = Theme.colors.text
local LEATHER = Theme.colors.accent
local DEEP_LEATHER = Theme.colors.accentDeep
local CREAM = Theme.colors.cream
local MUTED = Theme.colors.muted
local RED = Theme.colors.bad
local GREEN = Theme.colors.good
-- Hauteur utile de la page 2 (pixels) : on réduit la taille des boutons pour tout afficher sans défilement.
local REPLY_BUDGET = 150
-- Conversation à embranchements : réplique et réponses sur une seule page. Hauteurs en pixels.
local TREE_CHROME = 78 -- onglet, marges
local TREE_TEXT = 84 -- 160 caractères au plus, soit trois lignes
local TREE_REPLY = 40
local TREE_REPLY_MIN = 30
local TREE_GAP = Theme.gap
-- Onglet du nom, posé au-dessus de la boîte (px).
local TAB = 36
-- Part de la hauteur de l'écran que la boîte peut prendre.
local TREE_SCREEN_SHARE = 0.82

-- Au doigt : boîte plus large et plus haute, pages défilantes, boutons de 44 px (Theme.touchSize).
local TOUCH = UserInputService.TouchEnabled
local TOUCH_MAX_HEIGHT = 340
local PLAIN_SIZE = if TOUCH then UDim2.fromScale(0.8, 0.76) else UDim2.new(0.6, 0, 0, 250)
-- Haut du texte dans la boîte (sous la croix), et place prise par le pied.
local BODY_TOP = if TOUCH then 62 else 46
local FOOTER_ROOM = if TOUCH then 70 else 56
local TREE_MARGIN = 18

local DialoguePanel = {}

-- Réserve l'écran pendant la conversation : l'écran de jeu s'efface (HudCurtain) et la souris est libre.
local CAPTURE = "dialogue"

local window: Frame
local windowLimits: UISizeConstraint
local body: Frame
local footer: Frame
local nameTab: Frame
local nameLabel: TextLabel
local pageText: GuiObject
local pageReplies: GuiObject
local footerBack: TextButton
local footerNext: TextButton
local footerClose: TextButton
local toast: TextLabel
local current: any = nil
local page = 1
local replyCount = 0
local message = ""
local noticeId = 0

local render: () -> ()
-- Vrai tant que la boîte montre une conversation à embranchements (DialogueController).
local inTree = false

-- Dimensions de la boîte : ordinaire (deux pages, pied) ou conversation (une page, sans pied).
-- `height` : hauteur voulue pour une conversation (sans effet sur la boîte ordinaire).
local function layoutFor(tree: boolean, height: number)
	inTree = tree
	footer.Visible = not tree
	body.Size = UDim2.new(1, -36, 1, -(BODY_TOP + (if tree then TREE_MARGIN else FOOTER_ROOM)))
	local limit = if TOUCH then TOUCH_MAX_HEIGHT else 300
	windowLimits.MaxSize = Vector2.new(640, if tree then math.max(limit, height) else limit)
	window.Size = if tree then UDim2.new(PLAIN_SIZE.X.Scale, 0, 0, height) else PLAIN_SIZE
end

-- Titre dans la langue du joueur quand le serveur envoie la clé et qu'elle existe ; sinon le texte brut.
local function questTitle(quest: any): string
	if type(quest.titleKey) == "string" and Strings.has(quest.titleKey) then
		return Strings.get(quest.titleKey)
	end
	return quest.title
end

function DialoguePanel.close()
	local wasTree = inTree
	current = nil
	PageManager.release(CAPTURE)
	page = 1
	window.Visible = false
	if wasTree then
		layoutFor(false, 0)
		DialogueController.forget()
	end
end

local function line(parent: Instance, value: string, size: number, color: Color3?)
	local label = Theme.label(parent, value, size, color or INK)
	label.Font = Theme.fonts.body
	label.LayoutOrder = #parent:GetChildren()
end

local function setPage(value: number)
	page = value
	pageText.Visible = value == 1
	pageReplies.Visible = value == 2
	footerBack.Visible = value == 2
	footerNext.Visible = value == 1 and replyCount > 0
	footerClose.Visible = value == 1 and replyCount == 0
end

-- Envoie une intention et affiche la réponse du serveur.
local function request(remote: string, ...: any)
	local ok, result = RemoteClient.invoke(remote, ...)
	if not ok or current == nil then
		return
	end
	if not result.ok then
		message = Strings.get("npc_err_" .. tostring(result.reason))
		if result.view then
			current = result.view
		end
		render()
		return
	end
	if result.view then
		current = result.view
		message = result.message or ""
		page = 1
		render()
	end
end

local function questAction(npcId: string, quest: any, action: string): () -> ()
	return function()
		request("NpcQuest", npcId, quest.id, action)
	end
end

local function show(view: any, note: string?)
	-- Une conversation à embranchements encore ouverte laisse la place : une seule boîte à la fois.
	DialoguePanel.close()
	current = view
	message = note or ""
	page = 1
	window.Visible = true
	PageManager.capture(CAPTURE, DialoguePanel.close)
	render()
end

local function setSpeaker(value: string)
	nameLabel.Text = value
	nameTab.Size = UDim2.fromOffset(
		TextService:GetTextSize(value, 16, Theme.fonts.title, Vector2.new(600, 30)).X + 28,
		30
	)
end

-- Affiche une réplique et ses réponses. Appelé à chaque nœud reçu ; nil = conversation finie.
local function showNode(view: DialogueController.View?)
	if view == nil then
		if inTree then
			DialoguePanel.close()
		end
		return
	end
	if not inTree then
		PageManager.close()
	end
	local count = #view.options
	local camera = workspace.CurrentCamera
	local room = if camera ~= nil then camera.ViewportSize.Y * TREE_SCREEN_SHARE else 400
	if TOUCH then
		-- Au doigt : la hauteur sous la barre de Roblox, moins l'onglet du nom et une marge en bas.
		room = (window.Parent :: ScreenGui).AbsoluteSize.Y - TAB - TREE_GAP
	end
	-- Au doigt, 44 px par réponse : la page défile si tout ne tient pas dans l'écran.
	local height = if TOUCH
		then Theme.touchSize
		else math.clamp(
			math.floor((room - TREE_CHROME - TREE_TEXT) / count) - TREE_GAP,
			TREE_REPLY_MIN,
			TREE_REPLY
		)
	local wanted = TREE_CHROME + TREE_TEXT + count * (height + TREE_GAP)
	layoutFor(true, if TOUCH then math.min(wanted, math.floor(room)) else wanted)
	current = { position = view.position }
	window.Visible = true
	PageManager.capture(CAPTURE, DialoguePanel.close)
	setSpeaker(view.speaker)
	Theme.clear(pageText)
	Theme.clear(pageReplies)
	pageText.Visible = true
	pageReplies.Visible = false
	line(pageText, view.text, 19)
	if DialogueController.lastReason() ~= nil then
		local key = "hist_refus_" .. tostring(DialogueController.lastReason())
		line(pageText, Strings.get(if Strings.has(key) then key else "hist_refus_autre"), 15, RED)
	end
	for _, option in view.options do
		local item = Theme.button(
			pageText,
			option.text,
			if option.exit then LEATHER else DEEP_LEATHER,
			UDim2.new(1, 0, 0, height)
		)
		item.TextWrapped = true
		item.TextSize = 16
		item.LayoutOrder = #pageText:GetChildren()
		item.Activated:Connect(function()
			DialogueController.choose(option.index)
		end)
		PageManager.addPressFeedback(item)
	end
end

render = function()
	local view = current
	if view == nil then
		return
	end
	setSpeaker(Strings.get("npc_title", view.name, view.place))
	Theme.clear(pageText)
	Theme.clear(pageReplies)

	-- Page 1 : ce que dit le PNJ, et ses quêtes en bref.
	if view.job then
		line(pageText, view.job, 14, MUTED)
	end
	-- Réplique dans la langue du joueur quand le serveur envoie la clé et qu'elle existe ; sinon le texte brut.
	local speech: string = view.text
	if type(view.textKey) == "string" and Strings.has(view.textKey) then
		speech = Strings.get(view.textKey)
	end
	line(pageText, speech, 19)
	-- Récit de la quête principale quand ce PNJ en est le donneur : titre et répliques, dans la langue du joueur.
	local story = view.story
	if type(story) == "table" and type(story.lines) == "table" then
		local title: string = story.title
		if type(story.titleKey) == "string" and Strings.has(story.titleKey) then
			title = Strings.get(story.titleKey)
		end
		line(pageText, title, 17, LEATHER)
		for index, text in story.lines do
			local key = if type(story.lineKeys) == "table" then story.lineKeys[index] else nil
			line(
				pageText,
				if type(key) == "string" and Strings.has(key) then Strings.get(key) else text,
				15,
				MUTED
			)
		end
	end
	for _, quest in view.quests do
		line(pageText, questTitle(quest), 17, LEATHER)
		line(pageText, quest.objective, 14, MUTED)
		if quest.status ~= "available" and quest.status ~= "ready" and quest.status ~= "active" then
			line(pageText, Strings.get("quest_locked", quest.level), 14, RED)
		end
	end
	if message ~= "" then
		line(pageText, message, 15, RED)
	end

	-- Page 2 : lignes d'information puis boutons (réponses, quêtes, marchand, passeur).
	local labels = 0
	if message ~= "" then
		line(pageReplies, message, 14, RED)
		labels += 1
	end
	local specs: { { caption: string, color: Color3, action: () -> () } } = {}
	for _, quest in view.quests do
		if quest.status == "available" then
			table.insert(specs, {
				caption = Strings.get("quest_accept") .. " : " .. questTitle(quest),
				color = LEATHER,
				action = questAction(view.npcId, quest, "accept"),
			})
		elseif quest.status == "ready" then
			table.insert(specs, {
				caption = Strings.get("quest_turnin") .. " : " .. questTitle(quest),
				color = GREEN,
				action = questAction(view.npcId, quest, "turnin"),
			})
		elseif quest.status == "active" then
			table.insert(specs, {
				caption = Strings.get("quest_abandon") .. " : " .. questTitle(quest),
				color = RED,
				action = questAction(view.npcId, quest, "abandon"),
			})
		end
		if quest.status ~= "locked" then
			line(pageReplies, Strings.get("quest_reward", quest.xp, quest.ecus), 14, MUTED)
			labels += 1
		end
	end

	-- Conversation à embranchements (drapeau `dialogue`) : le serveur dit si ce personnage en a une.
	if view.tree then
		table.insert(specs, {
			caption = Strings.get("hist_discuter"),
			color = DEEP_LEATHER,
			action = function()
				DialogueController.open(view.npcId)
			end,
		})
	end

	if view.forge then
		table.insert(specs, {
			caption = Texte.get("interfaces_ouvrir_forge"),
			color = LEATHER,
			action = function()
				DialoguePanel.close()
				PageManager.open("forge")
			end,
		})
	end

	if view.shop then
		table.insert(specs, {
			caption = Strings.get("npc_open_shop"),
			color = LEATHER,
			action = function()
				DialoguePanel.close()
				ShopPage.open(view.npcId)
			end,
		})
	end

	if view.destinations then
		line(pageReplies, Strings.get("travel_title", view.ecus), 14, MUTED)
		labels += 1
		if #view.destinations == 0 then
			line(pageReplies, Strings.get("travel_none"), 14, MUTED)
			labels += 1
		end
		for _, destination in view.destinations do
			table.insert(specs, {
				caption = Strings.get(
					"travel_line",
					destination.name,
					destination.km,
					destination.cost
				),
				color = LEATHER,
				action = function()
					local ok, result = RemoteClient.invoke("NpcTravel", view.npcId, destination.id)
					if not ok then
						return
					end
					if result.ok then
						DialoguePanel.close()
						DialoguePanel.notify(result.message)
					else
						message = Strings.get("npc_err_" .. tostring(result.reason))
						render()
					end
				end,
			})
		end
	end

	for _, choice in view.choices do
		table.insert(specs, {
			caption = choice.label,
			color = DEEP_LEATHER,
			action = function()
				if choice.next then
					request("NpcTalk", view.npcId, choice.next)
				else
					DialoguePanel.close()
				end
			end,
		})
	end

	-- Mobile : boutons de 44 px minimum, la page défile si besoin.
	local height = if TOUCH
		then Theme.touchSize
		else math.clamp(
			math.floor(
				(REPLY_BUDGET - labels * 22 - 6 * math.max(0, #specs - 1)) / math.max(1, #specs)
			),
			26,
			40
		)
	for _, spec in specs do
		local item = Theme.button(pageReplies, spec.caption, spec.color, UDim2.new(1, 0, 0, height))
		item.TextWrapped = true
		item.TextSize = 15
		item.LayoutOrder = #pageReplies:GetChildren()
		item.Activated:Connect(spec.action)
		PageManager.addPressFeedback(item)
	end

	replyCount = #specs
	setPage(page)
end

function DialoguePanel.isOpen(): boolean
	return current ~= nil
end

-- Annonce brève en haut de l'écran.
function DialoguePanel.notify(value: string)
	noticeId += 1
	local id = noticeId
	toast.Text = value
	toast.Visible = true
	task.delay(NOTICE_SECONDS, function()
		if noticeId == id then
			toast.Visible = false
		end
	end)
end

function DialoguePanel.start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "Dialogue"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 5
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	-- Boîte en parchemin avec bordure de cuir (même style que le cartouche du slime).
	local touch = TOUCH
	window = Theme.parchment(gui, PLAIN_SIZE)
	window.AnchorPoint = if touch then Vector2.new(0.5, 0.5) else Vector2.new(0.5, 1)
	window.Position = if touch then UDim2.new(0.5, 0, 0.5, (TAB - TREE_GAP) // 2)
		else UDim2.new(0.5, 0, 1, -80)
	window.Visible = false
	windowLimits = Instance.new("UISizeConstraint")
	windowLimits.MinSize = Vector2.new(340, 220)
	windowLimits.MaxSize = Vector2.new(640, if touch then TOUCH_MAX_HEIGHT else 300)
	windowLimits.Parent = window

	-- Onglet de cuir avec le nom du PNJ, posé sur le bord haut.
	nameTab = Theme.frame(window, LEATHER, UDim2.fromOffset(160, 30))
	nameTab.AnchorPoint = Vector2.new(0, 1)
	nameTab.Position = UDim2.new(0, 18, 0, -6)
	Theme.corner(nameTab, 8)
	Theme.stroke(nameTab, INK, 1.5)
	nameLabel = Theme.title(nameTab, "")
	nameLabel.Size = UDim2.fromScale(1, 1)
	nameLabel.AutomaticSize = Enum.AutomaticSize.None
	nameLabel.TextColor3 = CREAM
	nameLabel.TextSize = 16
	nameLabel.TextXAlignment = Enum.TextXAlignment.Center
	nameLabel.TextWrapped = false

	local closeSize = if touch then Theme.touchSize else 30
	local close =
		Theme.button(window, "X", Theme.colors.bad, UDim2.fromOffset(closeSize, closeSize))
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.new(1, -10, 0, 10)
	close.Activated:Connect(DialoguePanel.close)
	PageManager.addPressFeedback(close)

	body = Instance.new("Frame")
	body.BackgroundTransparency = 1
	body.Position = UDim2.fromOffset(18, BODY_TOP)
	body.Size = UDim2.new(1, -36, 1, -(BODY_TOP + FOOTER_ROOM))
	body.Parent = window

	-- Mobile : pages défilantes (texte long, plusieurs réponses) au lieu d'être coupées.
	local function newPage(): GuiObject
		if touch then
			local scroller = Instance.new("ScrollingFrame")
			scroller.BackgroundTransparency = 1
			scroller.BorderSizePixel = 0
			scroller.Size = UDim2.fromScale(1, 1)
			scroller.CanvasSize = UDim2.new()
			scroller.AutomaticCanvasSize = Enum.AutomaticSize.Y
			scroller.ScrollingDirection = Enum.ScrollingDirection.Y
			scroller.ScrollBarThickness = 4
			scroller.Parent = body
			return scroller
		end
		local frame = Theme.frame(body, PARCHMENT, UDim2.fromScale(1, 1))
		frame.BackgroundTransparency = 1
		frame.ClipsDescendants = true
		return frame
	end
	pageText = newPage()
	Theme.listLayout(pageText, TREE_GAP)
	pageReplies = newPage()
	pageReplies.Visible = false
	Theme.listLayout(pageReplies, TREE_GAP)

	footer = Instance.new("Frame")
	footer.BackgroundTransparency = 1
	footer.AnchorPoint = Vector2.new(0, 1)
	footer.Position = UDim2.new(0, 18, 1, if touch then -12 else -14)
	footer.Size = UDim2.new(1, -36, 0, if touch then 48 else 40)
	footer.Parent = window

	footerBack = Theme.button(footer, Texte.get("interfaces_retour"), LEATHER, UDim2.new(0.3, 0, 1, 0))
	footerBack.Visible = false
	footerNext = Theme.button(footer, Texte.get("interfaces_suite"), LEATHER, UDim2.new(0.3, 0, 1, 0))
	footerNext.AnchorPoint = Vector2.new(1, 0)
	footerNext.Position = UDim2.new(1, 0, 0, 0)
	footerNext.Visible = false
	footerClose = Theme.button(footer, Strings.get("npc_bye"), LEATHER, UDim2.new(0.3, 0, 1, 0))
	footerClose.AnchorPoint = Vector2.new(1, 0)
	footerClose.Position = UDim2.new(1, 0, 0, 0)
	footerClose.Visible = false

	footerNext.Activated:Connect(function()
		setPage(2)
	end)
	footerBack.Activated:Connect(function()
		setPage(1)
	end)
	footerClose.Activated:Connect(DialoguePanel.close)
	PageManager.addPressFeedback(footerBack)
	PageManager.addPressFeedback(footerNext)
	PageManager.addPressFeedback(footerClose)

	toast = Theme.label(gui, "", 16)
	toast.AnchorPoint = Vector2.new(0.5, 0)
	toast.Position = UDim2.new(0.5, 0, 0, 70)
	toast.Size = if touch then UDim2.fromScale(0.6, 0) else UDim2.fromOffset(320, 0)
	if touch then
		local toastLimit = Instance.new("UISizeConstraint")
		toastLimit.MaxSize = Vector2.new(320, math.huge)
		toastLimit.Parent = toast
	end
	toast.TextXAlignment = Enum.TextXAlignment.Center
	toast.BackgroundColor3 = PARCHMENT
	toast.BackgroundTransparency = 0.05
	toast.Visible = false
	Theme.corner(toast, 8)
	Theme.stroke(toast, LEATHER, 2)
	Theme.padding(toast, 8)

	RemoteClient.listen("NpcOpen", function(view: any)
		PageManager.close()
		show(view)
	end)
	DialogueController.onNode(showNode)
	DialogueController.onShop(function(npcId: string)
		DialoguePanel.close()
		ShopPage.open(npcId)
	end)
	RemoteClient.listen("NpcNotice", function(payload: any)
		DialoguePanel.notify(payload.text)
	end)
	PageManager.onChange(function(id: string?)
		if id ~= nil then
			DialoguePanel.close()
		end
	end)
	UserInputService.InputBegan:Connect(function(input: InputObject)
		if input.KeyCode == Enum.KeyCode.Escape and current ~= nil then
			DialoguePanel.close()
		end
	end)
	task.spawn(function()
		while true do
			task.wait(0.5)
			local character = Players.LocalPlayer.Character
			if
				current ~= nil
				and current.position ~= nil
				and character
				and (character:GetPivot().Position - current.position).Magnitude
					> CLOSE_DISTANCE
			then
				DialoguePanel.close()
			end
		end
	end)
end

return DialoguePanel
