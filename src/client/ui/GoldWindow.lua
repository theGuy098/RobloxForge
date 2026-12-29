--!strict
-- La fenêtre d'or (plan directeur, §20.3) : seulement quand la marque parle. Elle flotte, arrive d'elle-même, attend la
-- fin du combat, et doit rester rare : au-delà de trois dans une partie, un avertissement le rappelle au développeur.
--
--   GoldWindow.show({ text = "...", title = "...", choices = { { text = "Oui", choose = function() end } } })
--
-- Sans choix, elle ne prend ni la souris ni les clics et repart seule. Avec choix, elle attend une réponse.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local CombatPulse = require(script.Parent.CombatPulse)
local Fissure = require(script.Parent.Fissure)
local HudCurtain = require(script.Parent.HudCurtain)
local LivingGold = require(script.Parent.LivingGold)
local PageManager = require(script.Parent.PageManager)
local Theme = require(script.Parent.Theme)

export type Choice = { text: string, choose: (() -> ())? }
export type Message = {
	title: string?,
	text: string,
	seconds: number?, -- durée sans choix ; calculée sur la longueur du texte sinon
	choices: { Choice }?,
	urgent: boolean?, -- n'attend pas la fin du combat
	closed: (() -> ())?,
}

local GoldWindow = {}

local CAPTURE = "goldWindow"
local RARE = 3
local WIDTH, PADDING = 460, 24
-- Centre du message, en part de la hauteur : assez bas pour qu'un long texte ne sorte pas en haut d'un téléphone.
local HEIGHT_SHARE = 0.46
local OPEN_TIME, CLOSE_TIME = 0.7, 0.45
local FLOAT, FLOAT_PERIOD = 4, 5.5 -- pixels, secondes
-- Temps de lecture : une base, plus un temps par caractère.
local READ_BASE, READ_PER_CHARACTER = 2.5, 0.055

local queue: { Message } = {}
local running = false
local shown = 0

local function quiet(): boolean
	return PageManager.current() == nil and not CombatPulse.active()
end

local function present(message: Message)
	local still = GuiService.ReducedMotionEnabled or not PageManager.animationsEnabled
	local gui = Instance.new("ScreenGui")
	gui.Name = "GoldWindow"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 12
	-- Sous la barre de Roblox : ses boutons ne passent jamais sur le message.
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	HudCurtain.cover(CAPTURE, true)

	local canvas = Instance.new("CanvasGroup")
	canvas.AnchorPoint = Vector2.new(0.5, 0.5)
	canvas.AutomaticSize = Enum.AutomaticSize.Y
	canvas.BackgroundColor3 = Theme.night.panel
	canvas.BackgroundTransparency = 0.14
	canvas.GroupTransparency = 1
	canvas.Position = UDim2.fromScale(0.5, HEIGHT_SHARE)
	canvas.Size = UDim2.fromScale(0.88, 0)
	canvas.Parent = gui
	Theme.corner(canvas, 4)
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = Vector2.new(WIDTH, math.huge)
	limit.Parent = canvas

	local content = Instance.new("Frame")
	content.AutomaticSize = Enum.AutomaticSize.Y
	content.BackgroundTransparency = 1
	content.Size = UDim2.fromScale(1, 0)
	content.ZIndex = 3
	content.Parent = canvas
	Theme.padding(content, PADDING)
	local list = Theme.listLayout(content, 12)
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center

	if message.title ~= nil then
		local title = Theme.title(content, message.title)
		title.LayoutOrder = 1
		title.TextColor3 = Theme.gold.mask
		title.TextSize = 26
		title.TextXAlignment = Enum.TextXAlignment.Center
		LivingGold.apply(title, 20)
	end
	local body = Theme.label(content, message.text, 20, Theme.night.text)
	body.Font = Theme.fonts.title
	body.LayoutOrder = 2
	body.TextXAlignment = Enum.TextXAlignment.Center

	local answered = false
	local answer: Choice? = nil
	local choices = message.choices
	if choices ~= nil and #choices > 0 then
		local row = Instance.new("Frame")
		row.AutomaticSize = Enum.AutomaticSize.Y
		row.BackgroundTransparency = 1
		row.LayoutOrder = 3
		row.Size = UDim2.fromScale(1, 0)
		row.Parent = content
		local layout = Theme.listLayout(row, 12, true)
		layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
		layout.Wraps = true
		for index, choice in choices do
			local button = Theme.button(
				row,
				choice.text,
				Theme.colors.accentDeep,
				UDim2.fromOffset(170, Theme.touchSize)
			)
			button.LayoutOrder = index
			button.Activated:Connect(function()
				answer = choice
				answered = true
			end)
		end
		-- La souris doit être libre pour répondre ; fermer autrement vaut « sans réponse ».
		PageManager.capture(CAPTURE, function()
			answered = true
		end)
	end

	-- La taille n'est connue qu'après une image : le cadre fêlé se dessine ensuite, trait après trait.
	RunService.Heartbeat:Wait()
	local size = canvas.AbsoluteSize
	local border =
		LivingGold.crack(canvas, Fissure.border(size.X, size.Y, #message.text), Theme.gold.core, 2)
	local pieces = border:GetChildren()
	if not still then
		for _, piece in pieces do
			(piece :: Frame).BackgroundTransparency = 1
		end
	end
	TweenService:Create(
		canvas,
		TweenInfo.new(if still then 0.1 else OPEN_TIME * 0.6),
		{ GroupTransparency = 0 }
	):Play()

	local startedAt = os.clock()
	local letters: number = (utf8.len(message.text) :: any) or #message.text
	local seconds = message.seconds or READ_BASE + READ_PER_CHARACTER * letters
	while gui.Parent ~= nil do
		local t = os.clock() - startedAt
		if not still then
			local lit = math.floor(#pieces * math.clamp(t / OPEN_TIME, 0, 1))
			for index = 1, lit do
				(pieces[index] :: Frame).BackgroundTransparency = 0
			end
			canvas.Position =
				UDim2.new(0.5, 0, HEIGHT_SHARE, math.sin(t / FLOAT_PERIOD * math.pi * 2) * FLOAT)
		end
		if answered or (choices == nil or #choices == 0) and t >= seconds then
			break
		end
		RunService.Heartbeat:Wait()
	end
	PageManager.release(CAPTURE)
	HudCurtain.cover(CAPTURE, false)
	if gui.Parent ~= nil then
		TweenService:Create(canvas, TweenInfo.new(CLOSE_TIME), { GroupTransparency = 1 }):Play()
		task.wait(CLOSE_TIME)
		gui:Destroy()
	end
	if answer ~= nil and answer.choose ~= nil then
		task.spawn(answer.choose)
	end
	if message.closed ~= nil then
		task.spawn(message.closed)
	end
end

local function run()
	if running then
		return
	end
	running = true
	while #queue > 0 do
		local message = queue[1]
		if message.urgent == true or quiet() then
			table.remove(queue, 1)
			shown += 1
			if shown == RARE + 1 then
				warn(`[GoldWindow] {shown} fenêtres d'or dans cette partie : la marque parle trop`)
			end
			local ok: boolean, err: any = (pcall :: any)(present, message)
			if not ok then
				warn("[GoldWindow] " .. tostring(err))
				PageManager.release(CAPTURE)
				HudCurtain.cover(CAPTURE, false)
			end
		end
		task.wait(0.5)
	end
	running = false
end

-- Met un message en file ; il s'affiche dès que rien d'autre n'occupe le joueur.
function GoldWindow.show(message: Message)
	table.insert(queue, message)
	task.spawn(run)
end

return GoldWindow
