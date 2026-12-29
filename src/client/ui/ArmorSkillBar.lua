--!strict
-- Trois boutons de capacité d'armure (casque, plastron, bottes) : touches Z, X et Y, à gauche de la barre
-- de compétences. Le serveur vérifie la pièce portée, la recharge et les cibles.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Noms = require(Shared.data.textes.Noms)
local ArmorData = require(Shared.data.ArmorData)
local RemoteClient = require(script.Parent.Parent.controllers.RemoteClient)
local State = require(script.Parent.Parent.controllers.State)
local HudLayout = require(Shared.logic.HudLayout)
local HudCurtain = require(script.Parent.HudCurtain)
local CombatPulse = require(script.Parent.CombatPulse)
local HudFade = require(script.Parent.HudFade)
local Theme = require(script.Parent.Theme)
local TouchMode = require(script.Parent.TouchMode)

local ArmorSkillBar = {}

local SLOTS = { "casque", "plastron", "bottes" }
local KEYS = { Enum.KeyCode.Z, Enum.KeyCode.X, Enum.KeyCode.Y }
local TINTS = Theme.armorSkill

function ArmorSkillBar.start()
	local touch = TouchMode.isTouch()
	local style = HudLayout.style
	local side = if touch then HudLayout.ARMOR_SIDE else 56
	local width = if touch then HudLayout.ARMOR_WIDTH else 72
	local gui = Instance.new("ScreenGui")
	gui.Name = "ArmorSkillBar"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = -1
	-- Même repère que la barre d'état : sinon elles se chevauchent sur un téléphone à encoche.
	gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	HudCurtain.add(gui)

	-- Visible en combat seulement (HudFade). Tactile : rangée centrée au-dessus des compétences de classe, position lue
	-- dans HudLayout ; l'ancien coin bas gauche recouvrait le joystick.
	local position, anchor = UDim2.new(0, 24, 1, -78), Vector2.new(0, 1)
	if touch then
		position, anchor = TouchMode.spot("armorbar")
	end
	local holder = HudFade.group(
		gui,
		"skills",
		UDim2.fromOffset(width * 3 + HudLayout.SKILL_GAP * 2, side),
		position,
		anchor
	)

	local readyAt: { [string]: number } = {}
	local cooldowns: { [string]: number } = {}
	local pieces: { [string]: any } = {}
	local buttons: {
		[string]: {
			button: TextButton,
			name: TextLabel,
			shade: Frame,
			timer: TextLabel,
			stroke: UIStroke,
		},
	} =
		{}
	local busy = false

	local function use(slot: string)
		local piece = pieces[slot]
		if piece == nil or busy then
			return
		end
		if (readyAt[piece.skillId] or 0) > os.clock() then
			return
		end
		busy = true
		CombatPulse.beat()
		local sent, result = RemoteClient.invoke("UseArmorSkill", slot)
		busy = false
		if sent and type(result) == "table" and result.ok then
			local cooldown = result.cooldown or 8
			readyAt[piece.skillId] = os.clock() + cooldown
			cooldowns[piece.skillId] = cooldown
		end
	end

	for index, slot in SLOTS do
		local button =
			Theme.button(holder, "", Theme.colors.panelAlt, UDim2.fromOffset(width, side))
		button.Position = UDim2.fromOffset((index - 1) * (width + HudLayout.SKILL_GAP), 0)
		button.ClipsDescendants = true
		Theme.corner(button, 10)
		local stroke = Instance.new("UIStroke")
		stroke.Thickness = 2
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		stroke.Parent = button
		TouchMode.bindPress(button, stroke, Theme.colors.panel)
		local name = Theme.label(button, "", 10)
		name.Name = "Name"
		name.Size = UDim2.new(1, -4, 1, -4)
		name.Position = UDim2.fromOffset(2, 2)
		name.AutomaticSize = Enum.AutomaticSize.None
		name.TextXAlignment = Enum.TextXAlignment.Center
		name.TextYAlignment = Enum.TextYAlignment.Center
		if touch then
			-- Boutons de 48 px : le nom se réduit pour tenir, sans passer sous 12 px.
			name.TextScaled = true
			local limit = Instance.new("UITextSizeConstraint")
			limit.MinTextSize = 12
			limit.MaxTextSize = 15
			limit.Parent = name
		end
		local shade = Theme.frame(button, Theme.night.shade, UDim2.fromScale(1, 0))
		shade.AnchorPoint = Vector2.new(0, 1)
		shade.Position = UDim2.fromScale(0, 1)
		shade.BackgroundTransparency = 0.35
		shade.ZIndex = 2
		local timer = Theme.label(button, "", 18)
		timer.Font = Theme.fonts.title
		timer.Size = UDim2.fromScale(1, 1)
		timer.AutomaticSize = Enum.AutomaticSize.None
		timer.TextXAlignment = Enum.TextXAlignment.Center
		timer.ZIndex = 3
		if not touch then
			-- Bureau : la touche en haut à gauche, le nom dessous.
			name.Position = UDim2.fromOffset(2, 15)
			name.Size = UDim2.new(1, -4, 1, -17)
			local key = Theme.label(button, KEYS[index].Name, 10, Theme.colors.warn)
			key.Position = UDim2.fromOffset(4, 1)
			key.ZIndex = 4
		end
		button.Activated:Connect(function()
			use(slot)
		end)
		buttons[slot] =
			{ button = button, name = name, shade = shade, timer = timer, stroke = stroke }
	end

	-- Pièces portées, relues sur l'état de la forge (équipement et objets).
	local function refresh()
		local forge = State.forge
		local anyWorn = false
		local items: { [string]: any } = {}
		if forge and forge.items then
			for _, item in forge.items do
				items[item.id] = item
			end
		end
		for _, slot in SLOTS do
			local uid = if forge and forge.equipment then forge.equipment[slot] else nil
			local item = if uid then items[uid] else nil
			local piece = if item then ArmorData.piece(item.defId) else nil
			pieces[slot] = piece
			local entry = buttons[slot]
			entry.button.Visible = piece ~= nil
			if piece then
				anyWorn = true
				entry.stroke.Color = TINTS[piece.material] or Theme.night.text
				local label = entry.button:FindFirstChild("Name") :: TextLabel
				label.Text = Noms.dire(piece.skillName)
			end
		end
		holder.Visible = anyWorn
		HudFade.setArmed("armor", anyWorn)
	end

	-- Dernier état affiché par case : prêt ou en recharge (écriture seulement au changement).
	local cooling: { [string]: boolean } = {}

	local lastRefresh = 0
	RunService.RenderStepped:Connect(function()
		local now = os.clock()
		if now - lastRefresh > 0.5 then
			lastRefresh = now
			refresh()
		end
		for _, slot in SLOTS do
			local piece = pieces[slot]
			local entry = buttons[slot]
			if piece == nil then
				continue
			end
			local remaining = (readyAt[piece.skillId] or 0) - now
			if remaining > 0 then
				entry.shade.Size =
					UDim2.fromScale(1, math.min(1, remaining / (cooldowns[piece.skillId] or 8)))
				entry.timer.Text = tostring(math.ceil(remaining))
				if not cooling[slot] then
					cooling[slot] = true
					entry.name.Visible = false
					entry.shade.BackgroundTransparency = style.shadeTransparency
					entry.stroke.Transparency = 0.45
				end
			else
				entry.shade.Size = UDim2.fromScale(1, 0)
				entry.timer.Text = ""
				if cooling[slot] then
					cooling[slot] = false
					entry.name.Visible = true
					entry.stroke.Transparency = 0
				end
			end
		end
	end)

	UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
		if processed then
			return
		end
		for index, slot in SLOTS do
			if input.KeyCode == KEYS[index] then
				task.spawn(use, slot)
			end
		end
	end)
end

return ArmorSkillBar
