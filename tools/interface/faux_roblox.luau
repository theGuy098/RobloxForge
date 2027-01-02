--!nocheck
-- Un Roblox de poche pour Lune : assez d'instances, de services et de temps pour lancer les VRAIS modules de
-- src/client et lire où ils posent leurs éléments. Aucune position n'est recopiée ici : tout vient du code du jeu.
-- `Faux.monde({ width, height, insets, touch, langue })` renvoie un monde ; voir scenes.luau.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")

local Layout = require("./mise_en_page")

local Faux = {}
-- Largeur prise à gauche de la barre du haut par les boutons de Roblox (menu, discussion, micro).
Faux.TOPBAR_LEFT = 164

local D = {} -- clé secrète des données d'une instance
local NIL = {}
local Enum, UDim2, Vector2, Vector3, CFrame =
	roblox.Enum, roblox.UDim2, roblox.Vector2, roblox.Vector3, roblox.CFrame

-- Classes et valeurs par défaut : base de réflexion de Lune, complétée ici.
local prototypes, defaults, supers = {}, {}, {}
local function prototype(class)
	local found = prototypes[class]
	if found == nil then
		local ok, made = pcall(roblox.Instance.new, class)
		found = if ok then made else false
		prototypes[class] = found
	end
	return found
end
local FIXES = {
	["*"] = {
		ClipToDeviceSafeArea = true,
		LineHeight = 1,
		RichText = false,
		MaxVisibleGraphemes = -1,
		TextDirection = Enum.TextDirection.Auto,
	},
	Humanoid = {
		Health = 100,
		MaxHealth = 100,
		WalkSpeed = 16,
		FloorMaterial = Enum.Material.Grass,
		Sit = false,
		Jump = false,
		PlatformStand = false,
	},
	TextLabel = { Font = Enum.Font.SourceSans, Text = "Label" },
	TextButton = { Font = Enum.Font.SourceSans, Text = "Button" },
	TextBox = { Font = Enum.Font.SourceSans, Text = "TextBox", PlaceholderText = "" },
	ScreenGui = { ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets, IgnoreGuiInset = false },
	Sound = { IsPlaying = false, IsLoaded = true, TimeLength = 1, TimePosition = 0 },
	Player = { DisplayName = "", UserId = 0, LocaleId = "fr-fr" },
}
local NILABLE = {}
for name in
	string.gmatch(
		[[Parent Adornee Character PrimaryPart SelectedObject UIButton CurrentCamera CameraSubject SoundGroup Part0 Part1
	Attachment0 Attachment1 NextSelectionUp NextSelectionDown NextSelectionLeft NextSelectionRight Team
	SelectionImageObject Value]],
		"%S+"
	)
do
	NILABLE[name] = true
end

local function defaultOf(class, key)
	local byClass = defaults[class] or {}
	defaults[class] = byClass
	local hit = byClass[key]
	if hit == nil then
		local value = if FIXES[class] then FIXES[class][key] else nil
		local proto = prototype(class)
		if value == nil and proto then
			local ok, got = pcall(function()
				return proto[key]
			end)
			local kind = typeof(got)
			if ok and kind ~= "function" and kind ~= "Instance" and kind ~= "RBXScriptSignal" then
				value = got
			end
		end
		if value == nil then
			value = FIXES["*"][key]
		end
		hit = if value == nil then NIL else value
		byClass[key] = hit
	end
	if hit == NIL then
		return false, nil
	end
	return true, hit
end

local EVENTS = {}
for name in
	string.gmatch(
		[[Activated MouseButton1Click MouseButton2Click MouseButton1Down MouseButton1Up MouseEnter MouseLeave MouseMoved
	SelectionGained SelectionLost TouchTap TouchLongPress TouchPan InputBegan InputEnded InputChanged FocusLost Focused
	ChildAdded ChildRemoved DescendantAdded DescendantRemoving Changed Destroying AncestryChanged AttributeChanged
	CharacterAdded CharacterRemoving CharacterAppearanceLoaded RenderStepped Heartbeat Stepped PreRender PreAnimation
	PreSimulation PostSimulation OnClientEvent Event Completed LastInputTypeChanged TextBoxFocused TextBoxFocusReleased
	MenuOpened MenuClosed PromptTriggered PromptShown PromptHidden PromptButtonHoldBegan PromptButtonHoldEnded PlayerAdded
	PlayerRemoving Died HealthChanged StateChanged Running Jumping Touched TouchEnded Triggered WindowFocused
	WindowFocusReleased TouchPinch TouchRotate TouchStarted TouchMoved TouchEndedOnScreen JumpRequest GamepadConnected GamepadDisconnected Ended Loaded Played Stopped AnimationPlayed
	Pressed Released Chatted MessageReceived MessageOut ErrorDetailed Error ServiceAdded]],
		"%S+"
	)
do
	EVENTS[name] = true
end
local GEOMETRY = {
	AbsoluteSize = true,
	AbsolutePosition = true,
	AbsoluteContentSize = true,
	TextBounds = true,
	TextFits = true,
	AbsoluteWindowSize = true,
	AbsoluteCanvasSize = true,
	AbsoluteRotation = true,
}

local sources, folders = {}, {}
local function listDir(path)
	if folders[path] == nil then
		folders[path] = fs.readDir(path)
		table.sort(folders[path])
	end
	return folders[path]
end
-- Les lectures de Lune attendent le disque : interdites dans les fils du monde simulé. Tout est lu au montage.
local texts = {}
local function preload(path)
	if texts[path] == nil then
		texts[path] = fs.readFile(path)
	end
end
local function bytecode(path)
	if sources[path] == nil then
		sources[path] = luau.compile(texts[path], { optimizationLevel = 1, debugLevel = 1 })
	end
	return sources[path]
end

local function realType(value)
	if type(value) == "table" then
		local meta = getmetatable(value)
		if type(meta) == "table" and meta.__type then
			return meta.__type
		end
		return rawget(value, "__type") or "table"
	end
	return typeof(value)
end

function Faux.monde(options)
	local insets = options.insets
	local touch = options.touch == true
	local world = {
		options = options,
		errors = {},
		avertissements = {},
		horloge = 100,
		dirty = true,
		envois = {},
		reponses = {},
		rendus = {},
		retouches = {},
	}

	-- Temps -----------------------------------------------------------------------------------------------------
	local queue, known = {}, {}
	local function resume(thread, ...)
		if coroutine.status(thread) ~= "suspended" then
			return
		end
		local ok, message = coroutine.resume(thread, ...)
		if not ok then
			local key = tostring(message)
			if not known[key] then
				known[key] = true
				table.insert(world.errors, key .. "\n" .. debug.traceback(thread))
			end
		end
	end
	local task = { synchronize = function() end, desynchronize = function() end }
	function task.spawn(f, ...)
		local thread = if type(f) == "thread" then f else coroutine.create(f)
		resume(thread, ...)
		return thread
	end
	function task.delay(seconds, f, ...)
		local thread = if type(f) == "thread" then f else coroutine.create(f)
		table.insert(
			queue,
			{ at = world.horloge + (seconds or 0), thread = thread, args = table.pack(...) }
		)
		return thread
	end
	function task.defer(f, ...)
		return task.delay(0, f, ...)
	end
	function task.wait(seconds)
		local start = world.horloge
		task.delay(math.max(seconds or 0, 0.001), coroutine.running())
		coroutine.yield()
		return world.horloge - start
	end
	function task.cancel(thread)
		for index = #queue, 1, -1 do
			if queue[index].thread == thread then
				table.remove(queue, index)
			end
		end
	end

	-- Signaux ---------------------------------------------------------------------------------------------------
	local function newSignal()
		local signal, list = { __type = "RBXScriptSignal" }, {}
		function signal:Connect(callback)
			local connection = { Connected = true, __type = "RBXScriptConnection" }
			local entry = { callback = callback, connection = connection }
			function connection:Disconnect()
				connection.Connected = false
				local at = table.find(list, entry)
				if at then
					table.remove(list, at)
				end
			end
			table.insert(list, entry)
			return connection
		end
		function signal:Once(callback)
			local connection
			connection = signal:Connect(function(...)
				connection:Disconnect()
				callback(...)
			end)
			return connection
		end
		function signal:Wait()
			local thread = coroutine.running()
			signal:Once(function(...)
				task.defer(thread, ...)
			end)
			return coroutine.yield()
		end
		function signal:Fire(...)
			for _, entry in table.clone(list) do
				if entry.connection.Connected then
					task.spawn(entry.callback, ...)
				end
			end
		end
		return signal
	end

	-- Instances -------------------------------------------------------------------------------------------------
	local Meta, methods, geometryWatch = {}, {}, {}
	local function data(inst)
		return rawget(inst, D)
	end
	local function new(class)
		return setmetatable({
			[D] = {
				class = class,
				props = { Name = class },
				children = {},
				signals = {},
				watched = {},
				attributes = {},
				tags = {},
			},
		}, Meta)
	end
	local function fire(inst, name, ...)
		local signal = data(inst).signals[name]
		if signal then
			signal:Fire(...)
		end
	end
	local function changed(inst, key)
		local d = data(inst)
		if d.watched[key] then
			d.watched[key]:Fire()
		end
		if d.signals.Changed then
			d.signals.Changed:Fire(key)
		end
	end
	local function eachDescendant(inst, visit)
		for _, child in table.clone(data(inst).children) do
			visit(child)
			eachDescendant(child, visit)
		end
	end
	-- Marque l'écran (ScreenGui) qui contient cet objet : lui seul sera recalculé.
	local function touchGui(inst)
		local up = inst
		while up do
			local d = data(up)
			if d.class == "ScreenGui" then
				d.dirty = true
				world.dirty = true
				return
			end
			up = d.parent
		end
	end
	local function setParent(inst, parent)
		local d = data(inst)
		local old = d.parent
		if old == parent then
			return
		end
		if d.destroyed and parent ~= nil then
			error("The Parent property of " .. d.props.Name .. " is locked", 3)
		end
		if old then
			local list = data(old).children
			table.remove(list, table.find(list, inst))
		end
		touchGui(inst)
		d.parent = parent
		if parent then
			table.insert(data(parent).children, inst)
		end
		touchGui(inst)
		if d.class == "ScreenGui" then
			world.dirty = true
		end
		if old then
			fire(old, "ChildRemoved", inst)
		end
		local up = parent
		if parent then
			fire(parent, "ChildAdded", inst)
		end
		while up do
			if data(up).signals.DescendantAdded then
				fire(up, "DescendantAdded", inst)
				local at = up
				eachDescendant(inst, function(child)
					fire(at, "DescendantAdded", child)
				end)
			end
			up = data(up).parent
		end
		fire(inst, "AncestryChanged", inst, parent)
	end

	local function areaOfKind(kind)
		local w, h = options.width, options.height
		if kind == "None" then
			return { x0 = 0, y0 = 0, x1 = w, y1 = h }
		elseif kind == "DeviceSafeInsets" then
			return { x0 = insets.left, y0 = 0, x1 = w - insets.right, y1 = h - insets.bottom }
		elseif kind == "TopbarSafeInsets" then
			return {
				x0 = insets.left + Faux.TOPBAR_LEFT,
				y0 = 0,
				x1 = w - insets.right,
				y1 = insets.top,
			}
		end
		return { x0 = insets.left, y0 = insets.top, x1 = w - insets.right, y1 = h - insets.bottom }
	end

	-- Recalcule tous les écrans, rangés dans l'ordre du dessin (DisplayOrder, puis arrivée).
	local function layout()
		if not world.dirty then
			return
		end
		world.dirty = false
		world.ecrans = {}
		for index, gui in data(world.playerGui).children do
			local d = data(gui)
			if d.class == "ScreenGui" then
				-- Un écran éteint n'est calculé qu'une fois : personne ne le voit.
				if d.shown == nil or (d.dirty and gui.Enabled) then
					d.dirty = false
					local area = areaOfKind(gui.ScreenInsets.Name)
					local items, map = Layout.compute(gui, area)
					map[gui] = { rect = area }
					d.shown = { gui = gui, items = items, area = area, map = map }
				end
				d.shown.index = index
				table.insert(world.ecrans, d.shown)
			end
		end
		table.sort(world.ecrans, function(a, b)
			local p, q = a.gui.DisplayOrder, b.gui.DisplayOrder
			return if p ~= q then p < q else a.index < b.index
		end)
	end
	world.layout = layout

	local function found(inst)
		local up = inst
		while up and data(up).class ~= "ScreenGui" do
			up = data(up).parent
		end
		local seen = up and data(up).shown
		return if seen then seen.map[inst] else nil
	end
	local function geometryOf(inst, key)
		if key == "AbsoluteRotation" then
			return 0
		end
		layout()
		local class, parent = data(inst).class, data(inst).parent
		if class == "UIListLayout" or class == "UIGridLayout" then
			local host = parent and found(parent)
			local content = host and host.content
			local s = if host then host.scale or 1 else 1
			return if content then Vector2.new(content.w * s, content.h * s) else Vector2.zero
		end
		local item = found(inst)
		if item == nil then
			-- Caché : taille déduite des seules propriétés.
			if key == "AbsoluteSize" and Layout.GUI[class] then
				local size, host = inst.Size, Vector2.zero
				if
					parent and (Layout.GUI[data(parent).class] or data(parent).class == "ScreenGui")
				then
					host = geometryOf(parent, "AbsoluteSize")
				end
				return Vector2.new(
					size.X.Scale * host.X + size.X.Offset,
					size.Y.Scale * host.Y + size.Y.Offset
				)
			elseif key == "TextBounds" then
				return Vector2.new(
					Layout.wrap(inst.Text, inst.Font.Name, inst.TextSize, math.huge),
					inst.TextSize
				)
			end
			return if key == "TextFits" then true else Vector2.zero
		end
		local rect = item.rect
		if key == "AbsolutePosition" then
			return Vector2.new(rect.x0, rect.y0 - insets.top)
		elseif key == "TextBounds" then
			return Vector2.new(item.text.w, item.text.h)
		elseif key == "TextFits" then
			return item.text.h <= item.text.ih
		elseif key == "AbsoluteCanvasSize" then
			return Vector2.new(item.canvas.w, item.canvas.h)
		end
		return Vector2.new(rect.x1 - rect.x0, rect.y1 - rect.y0)
	end

	function Meta.__index(inst, key)
		local d = rawget(inst, D)
		local value = d.props[key]
		if value ~= nil then
			return if value == NIL then nil else value
		elseif key == "Parent" then
			return d.parent
		elseif key == "ClassName" then
			return d.class
		elseif methods[key] then
			return methods[key]
		elseif
			GEOMETRY[key]
			and (Layout.GUI[d.class] or d.class == "ScreenGui" or string.find(d.class, "^UI"))
		then
			return geometryOf(inst, key)
		elseif EVENTS[key] then
			d.signals[key] = d.signals[key] or newSignal()
			return d.signals[key]
		end
		local known, default = defaultOf(d.class, key)
		if known then
			return default
		end
		for _, child in d.children do
			if data(child).props.Name == key then
				return child
			end
		end
		if NILABLE[key] then
			return nil
		elseif d.souple then
			-- Service sans incidence sur l'interface : ses fonctions ne font rien.
			return function() end
		end
		error(`{tostring(key)} is not a valid member of {d.class} "{d.props.Name}"`, 2)
	end
	function Meta.__newindex(inst, key, value)
		local d = rawget(inst, D)
		if key == "Parent" then
			setParent(inst, value)
			return
		end
		if d.props[key] == value and value ~= nil then
			return
		end
		if key == "IgnoreGuiInset" then
			d.props.ScreenInsets = if value
				then Enum.ScreenInsets.DeviceSafeInsets
				else Enum.ScreenInsets.CoreUISafeInsets
		end
		if Layout.GUI[d.class] and key ~= "Name" and value ~= nil then
			local known, default = defaultOf(d.class, key)
			if known and typeof(default) ~= typeof(value) then
				error(`{d.class}.{key} : {typeof(default)} attendu, {typeof(value)} reçu`, 2)
			end
		end
		d.props[key] = if value == nil then NIL else value
		if key ~= "Name" then
			touchGui(inst)
		end
		changed(inst, key)
	end
	function Meta.__tostring(inst)
		return data(inst).props.Name
	end
	Meta.__type = "Instance"

	function methods:GetChildren()
		return table.clone(data(self).children)
	end
	function methods:GetDescendants()
		local out = {}
		eachDescendant(self, function(child)
			table.insert(out, child)
		end)
		return out
	end
	function methods:IsA(class)
		local own = data(self).class
		if own == class or class == "Instance" then
			return true
		end
		local key = own .. ">" .. class
		if supers[key] == nil then
			local ok, is = pcall(function()
				return prototype(own):IsA(class)
			end)
			supers[key] = ok and is
		end
		return supers[key]
	end
	local function search(inst, recursive, test)
		for _, child in data(inst).children do
			if test(child) then
				return child
			end
			local deep = recursive and search(child, true, test)
			if deep then
				return deep
			end
		end
		return nil
	end
	function methods:FindFirstChild(name, recursive)
		return search(self, recursive, function(child)
			return data(child).props.Name == name
		end)
	end
	function methods:FindFirstChildOfClass(class)
		return search(self, false, function(child)
			return data(child).class == class
		end)
	end
	function methods:FindFirstChildWhichIsA(class, recursive)
		return search(self, recursive, function(child)
			return child:IsA(class)
		end)
	end
	local function above(inst, test)
		local up = data(inst).parent
		while up and not test(up) do
			up = data(up).parent
		end
		return up
	end
	function methods:FindFirstAncestorOfClass(class)
		return above(self, function(up)
			return data(up).class == class
		end)
	end
	function methods:FindFirstAncestorWhichIsA(class)
		return above(self, function(up)
			return up:IsA(class)
		end)
	end
	function methods:FindFirstAncestor(name)
		return above(self, function(up)
			return data(up).props.Name == name
		end)
	end
	function methods:IsDescendantOf(other)
		return above(self, function(up)
			return up == other
		end) ~= nil
	end
	function methods:WaitForChild(name, timeout)
		local limit = world.horloge + (timeout or 1e9)
		while true do
			local found = self:FindFirstChild(name)
			if found or world.horloge >= limit then
				return found
			end
			task.wait(0.05)
		end
	end
	function methods:GetFullName()
		local parts, up = {}, self
		while up and data(up).class ~= "DataModel" do
			table.insert(parts, 1, data(up).props.Name)
			up = data(up).parent
		end
		return table.concat(parts, ".")
	end
	function methods:Destroy()
		local d = data(self)
		if d.destroyed then
			return
		end
		fire(self, "Destroying")
		self:ClearAllChildren()
		setParent(self, nil)
		d.destroyed = true
	end
	function methods:ClearAllChildren()
		for _, child in table.clone(data(self).children) do
			child:Destroy()
		end
	end
	function methods:SetTextureOffset() end -- Beam
	function methods:Clone()
		local d, copy = data(self), new(data(self).class)
		local c = data(copy)
		c.props, c.attributes, c.tags =
			table.clone(d.props), table.clone(d.attributes), table.clone(d.tags)
		for _, child in d.children do
			setParent(child:Clone(), copy)
		end
		return copy
	end
	function methods:GetAttribute(name)
		return data(self).attributes[name]
	end
	function methods:GetAttributes()
		return table.clone(data(self).attributes)
	end
	function methods:SetAttribute(name, value)
		local d = data(self)
		if d.attributes[name] ~= value then
			d.attributes[name] = value
			if d.watched["@" .. name] then
				d.watched["@" .. name]:Fire()
			end
			fire(self, "AttributeChanged", name)
		end
	end
	function methods:GetAttributeChangedSignal(name)
		local watched = data(self).watched
		watched["@" .. name] = watched["@" .. name] or newSignal()
		return watched["@" .. name]
	end
	function methods:GetPropertyChangedSignal(name)
		local watched = data(self).watched
		watched[name] = watched[name] or newSignal()
		if GEOMETRY[name] then
			table.insert(geometryWatch, { inst = self, key = name })
		end
		return watched[name]
	end
	function methods:HasTag(tag)
		return data(self).tags[tag] == true
	end
	function methods:AddTag(tag)
		data(self).tags[tag] = true
	end
	function methods:FireServer(...)
		table.insert(world.envois, { data(self).props.Name, ... })
	end
	function methods:InvokeServer(...)
		local answer = world.reponses[data(self).props.Name]
		return if type(answer) == "function" then answer(...) else answer
	end
	function methods:SetControlPoints(points)
		data(self).points = points
	end
	function methods:GetControlPoints()
		return data(self).points or {}
	end
	function methods:GetPivot()
		return CFrame.new(0, 5, 0)
	end
	function methods:GetExtentsSize()
		return Vector3.new(4, 6, 4)
	end
	function methods:GetBoundingBox()
		return CFrame.new(0, 5, 0), Vector3.new(4, 6, 4)
	end
	function methods:GetState()
		return Enum.HumanoidStateType.Running
	end
	function methods:LoadAnimation()
		return new("AnimationTrack")
	end
	function methods:GetPlayingAnimationTracks()
		return {}
	end
	function methods:WorldToViewportPoint()
		return Vector3.new(options.width / 2, options.height / 2, 10), true
	end
	methods.WorldToScreenPoint = methods.WorldToViewportPoint
	function methods:ViewportPointToRay()
		return roblox.Ray.new(Vector3.zero, Vector3.new(0, 0, -1))
	end
	function methods:Raycast()
		return nil
	end
	for name in
		string.gmatch(
			[[Play Stop Pause Resume Emit Clear Move SetStateEnabled ChangeState AdjustSpeed AdjustWeight PivotTo ScaleTo
		CaptureFocus ReleaseFocus]],
			"%S+"
		)
	do
		methods[name] = function() end
	end

	-- Services --------------------------------------------------------------------------------------------------
	local game = new("DataModel")
	data(game).props.PlaceId = 1
	data(game).props.IsLoaded = function()
		return true
	end
	local services = {}
	local function service(class, props, strict)
		local s = new(class)
		for key, value in props or {} do
			data(s).props[key] = value
		end
		data(s).souple = strict ~= true
		services[class] = s
		setParent(s, game)
		return s
	end
	function methods:GetService(class)
		return services[class] or service(class)
	end
	local function always(value)
		return function()
			return value
		end
	end

	local workspace = service("Workspace")
	data(game).props.Workspace = workspace
	local camera = new("Camera")
	data(camera).props.ViewportSize = Vector2.new(options.width, options.height)
	data(camera).props.CFrame = CFrame.new(0, 10, 0)
	setParent(camera, workspace)
	data(workspace).props.CurrentCamera = camera
	local terrain = new("Folder")
	data(terrain).souple = true
	terrain.Name = "Terrain"
	for _, name in { "WaterColor", "WaterTransparency" } do
		data(terrain).props[name] = if name == "WaterColor"
			then roblox.Color3.new(0, 0.3, 0.5)
			else 0.3
	end
	setParent(terrain, workspace)

	service("RunService", {
		IsStudio = always(false),
		IsClient = always(true),
		IsServer = always(false),
		IsRunning = always(true),
		BindToRenderStep = function(_, name, _priority, f)
			world.rendus[name] = f
		end,
		UnbindFromRenderStep = function(_, name)
			world.rendus[name] = nil
		end,
	})
	world.input = service("UserInputService", {
		TouchEnabled = touch,
		KeyboardEnabled = not touch,
		MouseEnabled = not touch,
		GamepadEnabled = false,
		PreferredInput = if touch
			then Enum.PreferredInput.Touch
			else Enum.PreferredInput.KeyboardAndMouse,
		GetMouseLocation = always(Vector2.new(options.width / 2, options.height / 2)),
		GetLastInputType = always(
			if touch then Enum.UserInputType.Touch else Enum.UserInputType.MouseMovement
		),
		GetStringForKeyCode = function(_, key)
			return if #key.Name == 1 then key.Name else ""
		end,
		IsKeyDown = always(false),
		GetConnectedGamepads = always({}),
	})
	service("GuiService", {
		ReducedMotionEnabled = false,
		PreferredTransparency = 1,
		MenuIsOpen = false,
		TopbarInset = roblox.Rect.new(
			insets.left + Faux.TOPBAR_LEFT,
			0,
			options.width - insets.right,
			insets.top
		),
		GetGuiInset = function()
			return Vector2.new(0, insets.top), Vector2.zero
		end,
		GetInsetArea = function(_, kind)
			local area = areaOfKind(kind.Name)
			return roblox.Rect.new(area.x0, area.y0, area.x1, area.y1)
		end,
		IsTenFootInterface = always(false),
	})
	service("TextService", {
		GetTextSize = function(_, text, size, font, frame)
			local w, lines =
				Layout.wrap(text, font.Name, size, if frame.X <= 0 then math.huge else frame.X)
			return Vector2.new(w, lines * size)
		end,
	})
	service("TweenService", {
		-- Pas d'images intermédiaires : le but est atteint à la fin de la durée.
		Create = function(_, object, info, goal)
			local t, run = new("Tween"), 0
			local props = data(t).props
			props.PlaybackState = Enum.PlaybackState.Begin
			function props.Play()
				run += 1
				local mine = run
				if info.RepeatCount < 0 then
					return
				end
				task.delay(info.Time + info.DelayTime, function()
					if mine ~= run then
						return
					end
					if not info.Reverses then
						for key, value in goal do
							object[key] = value
						end
					end
					props.PlaybackState = Enum.PlaybackState.Completed
					fire(t, "Completed", Enum.PlaybackState.Completed)
				end)
			end
			function props.Cancel()
				run += 1
				fire(t, "Completed", Enum.PlaybackState.Cancelled)
			end
			props.Pause = props.Cancel
			return t
		end,
		GetValue = function(_, alpha)
			return alpha
		end,
	})
	service("CollectionService", {
		GetTagged = always({}),
		GetInstanceAddedSignal = newSignal,
		GetInstanceRemovedSignal = newSignal,
		HasTag = function(_, inst, tag)
			return inst:HasTag(tag)
		end,
	})
	service("HttpService", { JSONEncode = always("{}"), GenerateGUID = always("0") })
	service("Lighting", { ClockTime = 14 })
	service("AssetService", {
		CreateEditableImage = function()
			error("pas d'image modifiable hors de Roblox", 0)
		end,
	})

	-- Joueur ----------------------------------------------------------------------------------------------------
	local players = service("Players", { MaxPlayers = 30, GetPlayerFromCharacter = always(nil) })
	function world.ajouteJoueur(name, id)
		local player = new("Player")
		local props = data(player).props
		props.Name, props.DisplayName, props.UserId = name, name, id
		setParent(player, players)
		return player
	end
	local player = world.ajouteJoueur("Testeur", 1)
	data(players).props.LocalPlayer = player
	data(players).props.GetPlayers = function()
		return players:GetChildren()
	end
	data(players).props.GetPlayerByUserId = function(_, id)
		return search(players, false, function(child)
			return child.UserId == id
		end)
	end
	data(players).props.GetUserThumbnailAsync = function()
		return "", true
	end
	local function folder(class, parent)
		local f = new("Folder")
		data(f).class = class
		f.Name = class
		setParent(f, parent)
		return f
	end
	world.playerGui = folder("PlayerGui", player)
	local scripts = folder("PlayerScripts", player)
	local character = new("Model")
	character.Name = "Testeur"
	for _, name in { "HumanoidRootPart", "Head", "UpperTorso", "RightHand", "LeftHand" } do
		local part = new("Part")
		part.Name = name
		data(part).props.CFrame = CFrame.new(0, 5, 0)
		data(part).props.Position = Vector3.new(0, 5, 0)
		data(part).props.AssemblyLinearVelocity = Vector3.zero
		setParent(part, character)
	end
	data(character).props.PrimaryPart = character:FindFirstChild("HumanoidRootPart")
	local humanoid = new("Humanoid")
	data(humanoid).props.MoveDirection = Vector3.zero
	setParent(new("Animator"), humanoid)
	setParent(humanoid, character)
	setParent(character, workspace)
	data(player).props.Character = character
	world.player, world.character, world.humanoid = player, character, humanoid

	-- Modules : l'arbre de Rojo, lu dans src/.
	local paths, byPath = {}, {}
	local function mount(path, name, parent)
		local isDir = fs.isDir(path)
		local init = isDir
			and (
				(fs.isFile(path .. "/init.lua") and path .. "/init.lua")
				or (fs.isFile(path .. "/init.client.lua") and path .. "/init.client.lua")
			)
		local inst = new(if isDir and not init then "Folder" else "ModuleScript")
		inst.Name = name
		local source = if isDir then init else path
		if source then
			paths[inst], byPath[source] = source, inst
			preload(source)
		end
		setParent(inst, parent)
		if isDir then
			for _, entry in listDir(path) do
				if not string.find(entry, "^init%.") then
					mount(path .. "/" .. entry, string.match(entry, "^(.-)%.luau?$") or entry, inst)
				end
			end
		end
	end
	local replicated = service("ReplicatedStorage", nil, true)
	mount("src/shared", "Shared", replicated)
	mount("src/client", "Client", scripts)

	-- Exécution -------------------------------------------------------------------------------------------------
	local env
	local loaded = {}
	local function requireModule(target, from)
		if type(target) == "string" then
			local base = string.split(string.match(from, "^(.*)/[^/]*$"), "/")
			-- Le module d'un dossier (init) se compte à la place de ce dossier.
			if string.find(from, "/init%.") then
				table.remove(base)
			end
			for _, piece in string.split(target, "/") do
				if piece == ".." then
					table.remove(base)
				elseif piece ~= "." then
					table.insert(base, piece)
				end
			end
			local path = table.concat(base, "/")
			target = byPath[path .. ".lua"]
				or byPath[path .. "/init.lua"]
				or error("module introuvable : " .. path, 2)
		end
		if loaded[target] == nil then
			local path = paths[target] or error("require : pas un module : " .. tostring(target), 2)
			local own = setmetatable({
				script = target,
				require = function(other)
					return requireModule(other, path)
				end,
			}, { __index = env })
			local chunk = luau.load(
				bytecode(path),
				{ debugName = path, environment = own, injectGlobals = false }
			)
			loaded[target] = chunk()
			if world.retouches[path] then
				world.retouches[path](loaded[target])
			end
		end
		return loaded[target]
	end

	local Random = {}
	function Random.new(seed)
		local state = math.floor(tonumber(seed) or 42) % 2147483647
		local r = { __type = "Random" }
		local function draw()
			state = (state * 48271 + 11) % 2147483647
			return state / 2147483647
		end
		function r:NextNumber(a, b)
			return if a then a + draw() * (b - a) else draw()
		end
		function r:NextInteger(a, b)
			return a + math.floor(draw() * (b - a + 1))
		end
		function r:NextUnitVector()
			return Vector3.new(0, 1, 0)
		end
		return r
	end
	local function clock()
		return world.horloge
	end
	local function blank()
		return { FilterDescendantsInstances = {}, AddToFilter = function() end }
	end
	env = {
		game = game,
		workspace = workspace,
		task = task,
		typeof = realType,
		Random = Random,
		os = setmetatable({
			clock = clock,
			time = function(t)
				return if t then os.time(t) else 1798000000 + math.floor(world.horloge)
			end,
		}, { __index = os }),
		Instance = {
			new = function(class, parent)
				if not prototype(class) then
					error("Unable to create an Instance of type " .. tostring(class), 2)
				end
				local inst = new(class)
				if parent then
					setParent(inst, parent)
				end
				return inst
			end,
		},
		TweenInfo = {
			new = function(time, _, _, count, reverses, delay)
				return {
					__type = "TweenInfo",
					Time = time or 1,
					RepeatCount = count or 0,
					Reverses = reverses or false,
					DelayTime = delay or 0,
				}
			end,
		},
		Path2DControlPoint = {
			new = function(position, left, right)
				return {
					__type = "Path2DControlPoint",
					Position = position,
					LeftTangent = left or UDim2.new(),
					RightTangent = right or UDim2.new(),
				}
			end,
		},
		RaycastParams = { new = blank },
		OverlapParams = { new = blank },
		print = function() end,
		warn = function(...)
			local parts = {}
			for _, v in { ... } do
				table.insert(parts, tostring(v))
			end
			table.insert(world.avertissements, table.concat(parts, " "))
		end,
		time = clock,
		tick = clock,
		_G = {},
		shared = {},
		UserSettings = function()
			return {
				GameSettings = {},
				GetService = always({ SavedQualityLevel = Enum.SavedQualitySetting.Automatic }),
			}
		end,
		debug = setmetatable({
			profilebegin = function() end,
			profileend = function() end,
			setmemorycategory = function() end,
		}, { __index = debug }),
		math = math,
		string = string,
		table = table,
		coroutine = coroutine,
		bit32 = bit32,
		utf8 = utf8,
		buffer = buffer,
		vector = vector,
		pairs = pairs,
		ipairs = ipairs,
		next = next,
		select = select,
		type = type,
		tostring = tostring,
		tonumber = tonumber,
		assert = assert,
		error = error,
		pcall = pcall,
		xpcall = xpcall,
		setmetatable = setmetatable,
		getmetatable = getmetatable,
		rawget = rawget,
		rawset = rawset,
		rawequal = rawequal,
		rawlen = rawlen,
		unpack = table.unpack,
	}
	for name in
		string.gmatch(
			[[CFrame UDim2 UDim Vector3 Vector2 Color3 Enum NumberSequence NumberSequenceKeypoint ColorSequence
		ColorSequenceKeypoint NumberRange Rect Ray Region3 BrickColor PhysicalProperties Font Content]],
			"%S+"
		)
	do
		env[name] = roblox[name]
	end

	-- KeyCode.Unknown manque à la base de Lune.
	local keyCodes = setmetatable(
		{ Unknown = { Name = "Unknown", Value = 0, __type = "EnumItem" } },
		{
			__index = function(_, name)
				return Enum.KeyCode[name]
			end,
		}
	)
	env.Enum = setmetatable({ KeyCode = keyCodes }, {
		__index = function(_, name)
			return Enum[name]
		end,
	})

	world.env = env
	-- Charge un module par son chemin de fichier (« src/client/ui/Hud.lua »).
	function world.module(path)
		return requireModule(byPath[path] or error("module introuvable : " .. path, 2), path)
	end
	-- Chemins de tous les modules chargés jusqu'ici, triés (liste d'envoi d'une version réduite).
	function world.charges()
		local list = {}
		for inst in loaded do
			table.insert(list, paths[inst])
		end
		table.sort(list)
		return list
	end
	-- Exécute une fonction dans un fil du monde ; les attentes avancent l'horloge.
	function world.fait(f)
		local done, result = false, nil
		local before = #world.errors
		task.spawn(function()
			result = f()
			done = true
		end)
		local limit = world.horloge + 40
		while not done and world.horloge < limit and #world.errors == before do
			world.avance(0.05)
		end
		if not done and #world.errors == before then
			table.insert(world.errors, "action jamais terminée " .. debug.traceback())
		end
		return result
	end

	local STEP = 1 / 20
	function world.avance(seconds, pas)
		local STEP = pas or STEP
		local target = world.horloge + seconds - 1e-6
		while world.horloge < target do
			world.horloge += STEP
			local due, rest = {}, {}
			for _, entry in queue do
				table.insert(if entry.at <= world.horloge then due else rest, entry)
			end
			queue = rest
			for _, entry in due do
				resume(entry.thread, table.unpack(entry.args, 1, entry.args.n))
			end
			for _, f in world.rendus do
				task.spawn(f, STEP)
			end
			for _, name in
				{ "PreRender", "RenderStepped", "PreSimulation", "Heartbeat", "PostSimulation" }
			do
				fire(services.RunService, name, STEP)
			end
			for _, watch in geometryWatch do
				if data(watch.inst).parent then
					local now = tostring(geometryOf(watch.inst, watch.key))
					if watch.last ~= now then
						watch.last = now
						data(watch.inst).watched[watch.key]:Fire()
					end
				end
			end
		end
	end

	-- Remotes : créés à la demande ; WiringStatic.spec vérifie déjà que chaque nom existe côté serveur.
	local remotes = new("Folder")
	remotes.Name = "Remotes"
	setParent(remotes, replicated)
	local function remote(name)
		local found = search(remotes, false, function(child)
			return child.Name == name
		end)
		if found == nil then
			found = new("RemoteEvent")
			found.Name = name
			data(found).props.IsA = always(true)
			setParent(found, remotes)
		end
		return found
	end
	data(remotes).props.FindFirstChild = function(_, name)
		return remote(name)
	end
	data(remotes).props.WaitForChild = data(remotes).props.FindFirstChild
	function world.envoie(name, ...)
		fire(remote(name), "OnClientEvent", ...)
	end
	world.fire = fire
	return world
end

return Faux
