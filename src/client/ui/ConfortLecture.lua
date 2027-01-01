--!strict
-- Confort de lecture : applique « Daltonisme » et « Taille du texte » à tout ce qui est affiché, tout de suite et sans
-- relancer le jeu. Un seul endroit : on suit les objets d'interface (PlayerGui, panneaux flottants du monde), on
-- retient leur couleur et leur taille d'origine, et on les remplace. Avec les réglages par défaut, rien n'est suivi ni
-- modifié ; en y revenant, tout est rendu tel quel. Drapeau : ServerConfig.features.confortLecture.
-- Les textes « TextScaled » suivent leur boîte : leur taille n'est pas touchée.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ServerConfig = require(Shared.data.ServerConfig)
local Accessibility = require(Shared.logic.Accessibility)
local Logic = require(Shared.logic.ConfortLecture)
local Theme = require(script.Parent.Theme)

local COLOR_ATTRIBUTE = "Acces_colorblind"
local SCALE_ATTRIBUTE = "Acces_textScale"
local MARK_NAME = "MarqueChoisi"
-- RarityFrame.textColor assombrit par pas de 0,05 jusqu'à 0,8 : ces teintes sont aussi à remplacer.
local DARKEN_STEPS = 16

local ConfortLecture = {}

type Record = {
	original: { [string]: any },
	applied: { [string]: any },
	links: { RBXScriptConnection },
	checked: string?,
}

local mode = "none"
local scale = 1
local active = false
local started = false
local records: { [Instance]: Record } = {}
local roots: { RBXScriptConnection } = {}
local queue: { [Instance]: Record } = {}
local scheduled = false
local palettes: { [string]: { [string]: Color3 } } = {}

-- Couleur d'origine (en hexadécimal) vers couleur de remplacement, pour un mode.
local function paletteOf(wanted: string): { [string]: Color3 }
	local cached = palettes[wanted]
	if cached ~= nil then
		return cached
	end
	local map: { [string]: Color3 } = {}
	local entry = Logic.colors[wanted]
	if entry ~= nil then
		for id, triplet in entry.day.rarity do
			local base = Theme.colors.rarity[id]
			for step = 0, DARKEN_STEPS do
				local amount = step * 0.05
				map[base:Lerp(Theme.night.shade, amount):ToHex()] = Theme.rgb(triplet)
					:Lerp(Theme.night.shade, amount)
			end
		end
		for id, triplet in entry.night.rarity do
			map[Theme.night.rarity[id]:ToHex()] = Theme.rgb(triplet)
		end
		for id, triplet in entry.day.status do
			map[(Theme.colors :: any)[id]:ToHex()] = Theme.rgb(triplet)
		end
		for id, triplet in entry.night.status do
			map[(Theme.night :: any)[id]:ToHex()] = Theme.rgb(triplet)
		end
	end
	palettes[wanted] = map
	return map
end

local function isText(item: any): boolean
	return item:IsA("TextLabel") or item:IsA("TextButton") or item:IsA("TextBox")
end

local function colorProperties(item: any): { string }
	if item:IsA("UIStroke") then
		return { "Color" }
	elseif item:IsA("TextLabel") or item:IsA("TextButton") or item:IsA("TextBox") then
		return { "BackgroundColor3", "TextColor3", "TextStrokeColor3" }
	elseif item:IsA("ImageLabel") or item:IsA("ImageButton") then
		return { "BackgroundColor3", "ImageColor3" }
	end
	return { "BackgroundColor3" }
end

-- Valeur d'origine d'une propriété : celle que le jeu a écrite en dernier, jamais la nôtre.
local function originalOf(item: any, record: Record, property: string): any
	local current = item[property]
	if record.applied[property] == nil or current ~= record.applied[property] then
		record.original[property] = current
	end
	return record.original[property]
end

local function write(item: any, record: Record, property: string, value: any)
	record.applied[property] = value
	if item[property] ~= value then
		item[property] = value
	end
end

local function colorize(item: any, record: Record, property: string)
	local original = originalOf(item, record, property)
	write(item, record, property, paletteOf(mode)[original:ToHex()] or original)
end

-- Rectangle occupé par les lettres d'un texte, d'après sa boîte et son alignement.
local function inkOf(item: any): (number, number, number, number)
	local at, box, bounds = item.AbsolutePosition, item.AbsoluteSize, item.TextBounds
	local alignX, alignY = item.TextXAlignment.Name, item.TextYAlignment.Name
	local x = at.X
		+ (if alignX == "Left" then 0 elseif alignX == "Right" then 1 else 0.5)
			* (box.X - bounds.X)
	local y = at.Y
		+ (if alignY == "Top" then 0 elseif alignY == "Bottom" then 1 else 0.5)
			* (box.Y - bounds.Y)
	return x, y, x + bounds.X, y + bounds.Y
end

-- Vrai si les lettres touchent celles d'un texte voisin (touche d'une capacité posée sur son nom).
local function covers(item: any): boolean
	local parent = item.Parent
	if parent == nil or parent:FindFirstChildOfClass("UIListLayout") ~= nil then
		return false
	end
	local x0, y0, x1, y1 = inkOf(item)
	for _, sibling in parent:GetChildren() do
		if sibling ~= item and isText(sibling) then
			local other = sibling :: any
			if other.Visible and other.Text ~= "" then
				local a, b, c, d = inkOf(other)
				if x0 < c - 1 and a < x1 - 1 and y0 < d - 1 and b < y1 - 1 then
					return true
				end
			end
		end
	end
	return false
end

-- Vrai si aucun mot n'est coupé en deux.
local function wordsFit(item: any, width: number): boolean
	local plain = if item.RichText then (string.gsub(item.Text, "<[^>]->", "")) else item.Text
	local longest = ""
	for word in string.gmatch(plain, "%S+") do
		if #word > #longest then
			longest = word
		end
	end
	local far = Vector2.new(100000, 100000)
	return TextService:GetTextSize(longest, item.TextSize, item.Font, far).X <= width + 0.5
end

-- Vrai si le texte tient dans sa boîte. Boîte pas encore mesurée : on ne sait pas, on laisse la taille voulue.
local function fits(item: any): boolean
	local box = item.AbsoluteSize
	if box.X <= 0 or box.Y <= 0 then
		return true
	end
	local padX, padY = 0, 0
	local padding = item:FindFirstChildOfClass("UIPadding")
	if padding ~= nil then
		padX = padding.PaddingLeft.Offset + padding.PaddingRight.Offset
		padY = padding.PaddingTop.Offset + padding.PaddingBottom.Offset
	end
	local bounds = item.TextBounds
	return bounds.X <= box.X - padX + 1.5
		and bounds.Y <= box.Y - padY + 1.5
		and (not item.TextWrapped or wordsFit(item, box.X - padX))
		and not covers(item)
end

-- Écrit la taille voulue ; « flush » la reprend ensuite si la boîte est trop petite.
local function resize(item: any, record: Record)
	if item.TextScaled then
		return
	end
	local base = originalOf(item, record, "TextSize")
	write(item, record, "TextSize", Logic.textSize(base, scale))
end

-- Ce qui décide de la taille qui tient : le texte, la boîte et le réglage.
local function stateOf(item: any): string
	local box = item.AbsoluteSize
	return `{item.Text}|{box.X}|{box.Y}|{scale}`
end

-- Un choix signalé par le vert seul (onglet, filtre, réglage) reçoit aussi un trait sous le bouton choisi.
local function mark(item: any, record: Record)
	local chosen = false
	local good = Theme.colors.good
	if mode ~= "none" and record.original.BackgroundColor3 == good and item.Parent ~= nil then
		for _, sibling in item.Parent:GetChildren() do
			if sibling ~= item and sibling:IsA("TextButton") then
				local other = records[sibling]
				local color = if other and other.original.BackgroundColor3
					then other.original.BackgroundColor3
					else sibling.BackgroundColor3
				if color == Theme.colors.accent or color == Theme.colors.muted then
					chosen = true
					break
				end
			end
		end
	end
	local existing = item:FindFirstChild(MARK_NAME)
	if chosen and existing == nil then
		local bar = Instance.new("Frame")
		bar.Name = MARK_NAME
		bar.AnchorPoint = Vector2.new(0.5, 1)
		bar.Position = UDim2.new(0.5, 0, 1, -2)
		bar.Size = UDim2.new(0.6, 0, 0, 4)
		bar.BackgroundColor3 = Theme.colors.cream
		bar.BorderSizePixel = 0
		bar.ZIndex = item.ZIndex + 1
		bar.Parent = item
	elseif not chosen and existing ~= nil then
		existing:Destroy()
	end
end

local function refreshItem(item: any, record: Record)
	for _, property in colorProperties(item) do
		colorize(item, record, property)
	end
	if item:IsA("TextButton") then
		mark(item, record)
	end
	if isText(item) then
		resize(item, record)
	end
end

-- La boîte n'est mesurée qu'après la mise en page, et les boutons voisins n'existent pas encore : on revient une fois,
-- juste après, pour tous les objets en attente. Un texte agrandi est réduit, un point à la fois, jusqu'à tenir dans sa
-- boîte, jamais sous sa taille d'origine : rien de neuf n'est coupé. Les lectures sont groupées avant les écritures.
local function flush()
	scheduled = false
	local batch = queue
	queue = {}
	local texts: { [any]: Record } = {}
	for item, record in batch do
		local target = item :: any
		if records[item] == record then
			if target:IsA("TextButton") then
				mark(target, record)
			end
			if isText(target) and not target.TextScaled then
				resize(target, record)
				texts[target] = record
			end
		end
	end
	local pending = table.clone(texts)
	while next(pending) ~= nil do
		local tooBig: { [any]: Record } = {}
		for item, record in pending do
			if
				record.applied.TextSize > record.original.TextSize
				and item.Text ~= ""
				and not fits(item)
			then
				tooBig[item] = record
			end
		end
		for item, record in tooBig do
			write(item, record, "TextSize", record.applied.TextSize - 1)
		end
		pending = tooBig
	end
	for item, record in texts do
		record.checked = stateOf(item)
	end
end

local function later(item: any, record: Record)
	if scale <= 1 and mode == "none" then
		return
	end
	queue[item] = record
	if not scheduled then
		scheduled = true
		task.defer(flush)
	end
end

local function forget(item: Instance)
	local record = records[item]
	if record ~= nil then
		for _, link in record.links do
			link:Disconnect()
		end
		records[item] = nil
	end
end

local function track(item: any)
	if records[item] ~= nil or item.Name == MARK_NAME then
		return
	end
	if not (item:IsA("GuiObject") or item:IsA("UIStroke")) then
		return
	end
	local record: Record = { original = {}, applied = {}, links = {} }
	records[item] = record
	local function watch(property: string, action: () -> ())
		table.insert(record.links, item:GetPropertyChangedSignal(property):Connect(action))
	end
	for _, property in colorProperties(item) do
		watch(property, function()
			if item[property] ~= record.applied[property] then
				colorize(item, record, property)
				if item:IsA("TextButton") then
					mark(item, record)
				end
			end
		end)
	end
	if isText(item) then
		watch("TextSize", function()
			if item.TextSize ~= record.applied.TextSize then
				resize(item, record)
				later(item, record)
			end
		end)
		-- Nos propres réductions ne relancent rien : ni le texte, ni la boîte, ni le réglage n'ont changé.
		local function again()
			if record.checked ~= stateOf(item) then
				later(item, record)
			end
		end
		watch("Text", again)
		watch("AbsoluteSize", again)
	end
	table.insert(
		record.links,
		item.Destroying:Connect(function()
			forget(item)
		end)
	)
	refreshItem(item, record)
	if isText(item) then
		later(item, record)
	end
end

-- Dans le monde, seuls les panneaux flottants (chiffres, noms, barres) sont concernés, pas les enseignes.
local function trackWorld(item: Instance)
	if
		(item:IsA("GuiObject") or item:IsA("UIStroke"))
		and item:FindFirstAncestorOfClass("BillboardGui") ~= nil
	then
		track(item)
	end
end

local function stop()
	active = false
	for _, link in roots do
		link:Disconnect()
	end
	table.clear(roots)
	table.clear(queue)
	for item, record in records do
		local target = item :: any
		for property, value in record.original do
			if target[property] == record.applied[property] then
				target[property] = value
			end
		end
		local bar = target:FindFirstChild(MARK_NAME)
		if bar ~= nil then
			bar:Destroy()
		end
		forget(item)
	end
end

local function apply()
	local player = Players.LocalPlayer
	local wanted = player:GetAttribute(COLOR_ATTRIBUTE)
	mode = if Accessibility.isMode(wanted) then wanted :: string else "none"
	scale = Accessibility.textScale(player:GetAttribute(SCALE_ATTRIBUTE))
	if mode == "none" and scale == 1 then
		if active then
			stop()
		end
		return
	end
	if not active then
		active = true
		local gui = player:WaitForChild("PlayerGui")
		table.insert(roots, gui.DescendantAdded:Connect(track))
		table.insert(roots, Workspace.DescendantAdded:Connect(trackWorld))
		for _, item in gui:GetDescendants() do
			track(item)
		end
		for _, item in Workspace:GetDescendants() do
			trackWorld(item)
		end
	end
	for item, record in records do
		refreshItem(item, record)
		if isText(item) then
			later(item, record)
		end
	end
end

-- Appelé au démarrage du client. Sans effet sans le drapeau « confortLecture ».
function ConfortLecture.start()
	if started or (ServerConfig.features :: any).confortLecture ~= true then
		return
	end
	started = true
	local player = Players.LocalPlayer
	player:GetAttributeChangedSignal(COLOR_ATTRIBUTE):Connect(apply)
	player:GetAttributeChangedSignal(SCALE_ATTRIBUTE):Connect(apply)
	apply()
end

return ConfortLecture
