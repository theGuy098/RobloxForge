--!strict
-- Barre des 4 compétences (touches 1 à 4 ou boutons tactiles) avec énergie et recharge visibles.
-- Le client tient une copie de l'énergie pour l'affichage ; le serveur décide et la corrige.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local SkillData = require(Shared.data.SkillData)
local Skills = require(Shared.logic.Skills)
local Strings = require(Shared.data.Strings)
local RemoteClient = require(script.Parent.Parent.controllers.RemoteClient)
local State = require(script.Parent.Parent.controllers.State)
local CombatPulse = require(script.Parent.CombatPulse)
local HudFade = require(script.Parent.HudFade)
local Theme = require(script.Parent.Theme)

local SLOTS = 4
local KEYS = { Enum.KeyCode.One, Enum.KeyCode.Two, Enum.KeyCode.Three, Enum.KeyCode.Four }
local KEYPAD = {
	Enum.KeyCode.KeypadOne,
	Enum.KeyCode.KeypadTwo,
	Enum.KeyCode.KeypadThree,
	Enum.KeyCode.KeypadFour,
}

local skills = Skills.new(SkillData)

local SkillBar = {}

type Slot = {
	button: TextButton,
	name: TextLabel,
	shade: Frame,
	timer: TextLabel,
	stroke: UIStroke,
	skill: any,
}

local function skillList(): { any }
	local classes = State.classes
	return skills.forClass(if classes then classes.classId else nil)
end

local function playerLevel(): number
	return if State.player then State.player.level else 0
end

function SkillBar.start()
	local touch = UserInputService.TouchEnabled
	local side = if touch then 50 else 66
	local caster = skills.newCaster(os.clock())
	local busy = false
	local messageId = 0

	local gui = Instance.new("ScreenGui")
	gui.Name = "SkillBar"
	gui.ResetOnSpawn = false
	-- Sous les pages et les dialogues du HUD.
	gui.DisplayOrder = -1
	-- Même repère que la barre d'état : sinon elles se chevauchent sur un téléphone à encoche.
	gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	local width = side * SLOTS + 8 * (SLOTS - 1)
	-- Au milieu, au-dessus de la barre d'état ; visible en combat seulement (HudFade).
	local holder = HudFade.group(
		gui,
		"skills",
		UDim2.fromOffset(width, side + 22),
		UDim2.new(0.5, 0, 1, -88),
		Vector2.new(0.5, 1)
	)
	local shown = false

	local message = Theme.label(holder, "", 14, Theme.night.warn)
	message.TextXAlignment = Enum.TextXAlignment.Center
	message.Position = UDim2.fromOffset(0, side + 3)
	message.TextStrokeTransparency = 0.4

	local energyBack, setEnergy = Theme.bar(holder, Theme.gauge.energy, 14)
	-- L'énergie s'affiche dans la barre d'état (StatusBar) ; cette barre-ci reste cachée.
	energyBack.Visible = false
	energyBack.Position = UDim2.fromOffset(0, side + 8)
	local energyText = Theme.label(energyBack, "", 11)
	energyText.Size = UDim2.fromScale(1, 1)
	energyText.AutomaticSize = Enum.AutomaticSize.None
	energyText.TextXAlignment = Enum.TextXAlignment.Center
	energyText.TextStrokeTransparency = 0.5
	energyText.ZIndex = 3

	local function say(text: string)
		messageId += 1
		local id = messageId
		message.Text = text
		task.delay(1.6, function()
			if id == messageId then
				message.Text = ""
			end
		end)
	end

	local function refuse(reason: any)
		local key = "skill_err_" .. tostring(reason)
		local text = Strings.get(key)
		say(if text == key then Strings.get("skill_err_other") else text)
	end

	local slots: { Slot } = {}

	local function use(index: number)
		local skill = slots[index].skill
		local classes = State.classes
		if skill == nil or classes == nil or busy then
			return
		end
		-- Appeler une compétence fait apparaître la barre, même hors combat.
		CombatPulse.beat()
		local now = os.clock()
		skills.regen(caster, now)
		-- Distance nulle : seul le serveur connaît les cibles.
		local ok, reason = skills.canUse(caster, {
			classId = classes.classId,
			level = playerLevel(),
			skillId = skill.id,
			now = now,
			distance = 0,
		})
		if not ok then
			refuse(reason)
			return
		end
		busy = true
		local sent, result = RemoteClient.invoke("UseSkill", skill.id)
		busy = false
		if not sent or type(result) ~= "table" then
			return
		end
		local after = os.clock()
		if type(result.resource) == "number" then
			caster.resource = result.resource
			caster.updatedAt = after
		end
		if result.ok then
			caster.readyAt[skill.id] = after + (result.cooldown or skill.cooldown)
			say(skill.name)
		else
			refuse(result.reason)
		end
	end

	for index = 1, SLOTS do
		local button = Theme.button(holder, "", Theme.colors.panelAlt, UDim2.fromOffset(side, side))
		button.Position = UDim2.fromOffset((index - 1) * (side + 8), 0)
		button.ClipsDescendants = true
		Theme.corner(button, 12)
		local stroke = Instance.new("UIStroke")
		stroke.Thickness = 2
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		stroke.Parent = button

		local name = Theme.label(button, "", 11)
		name.Size = UDim2.new(1, -6, 1, -6)
		name.Position = UDim2.fromOffset(3, 3)
		name.AutomaticSize = Enum.AutomaticSize.None
		name.TextXAlignment = Enum.TextXAlignment.Center
		name.TextYAlignment = Enum.TextYAlignment.Center
		name.TextStrokeTransparency = 0.5

		local shade = Theme.frame(button, Theme.night.shade, UDim2.fromScale(1, 0))
		shade.AnchorPoint = Vector2.new(0, 1)
		shade.Position = UDim2.fromScale(0, 1)
		shade.BackgroundTransparency = 0.35
		shade.ZIndex = 2

		local timer = Theme.label(button, "", 20)
		timer.Font = Theme.fonts.title
		timer.Size = UDim2.fromScale(1, 1)
		timer.AutomaticSize = Enum.AutomaticSize.None
		timer.TextXAlignment = Enum.TextXAlignment.Center
		timer.TextStrokeTransparency = 0.2
		timer.ZIndex = 3

		if not touch then
			local key = Theme.label(button, tostring(index), 11, Theme.colors.warn)
			key.Position = UDim2.fromOffset(5, 2)
			key.ZIndex = 4
		end

		button.Activated:Connect(function()
			use(index)
		end)
		slots[index] = {
			button = button,
			name = name,
			shade = shade,
			timer = timer,
			stroke = stroke,
			skill = nil,
		}
	end

	local function rebuild()
		local list = skillList()
		shown = #list > 0
		holder.Visible = shown
		HudFade.setArmed("class", shown)
		for index, slot in slots do
			local skill = list[index]
			slot.skill = skill
			slot.button.Visible = skill ~= nil
			if skill then
				local color = skill.animation.color
				local tint = Theme.rgb(color)
				slot.stroke.Color = tint
				slot.name.Text = skill.name
			end
		end
	end

	UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
		if processed then
			return
		end
		for index = 1, SLOTS do
			if input.KeyCode == KEYS[index] or input.KeyCode == KEYPAD[index] then
				task.spawn(use, index)
			end
		end
	end)

	RunService.RenderStepped:Connect(function()
		if not shown then
			return
		end
		local now = os.clock()
		skills.regen(caster, now)
		local maximum = SkillData.resource.max
		setEnergy(caster.resource / maximum)
		Players.LocalPlayer:SetAttribute("EnergyRatio", caster.resource / maximum)
		energyText.Text = Strings.get("skill_energy", math.floor(caster.resource), maximum)
		local level = playerLevel()
		for _, slot in slots do
			local skill = slot.skill
			if skill == nil then
				continue
			end
			if level < skill.level then
				slot.shade.Size = UDim2.fromScale(1, 1)
				slot.timer.Text = Strings.get("skill_locked", skill.level)
				slot.name.TextTransparency = 0.6
				continue
			end
			slot.name.TextTransparency = 0
			local remaining = skills.cooldownRemaining(caster, skill.id, now)
			if remaining > 0 then
				slot.shade.Size = UDim2.fromScale(1, math.min(1, remaining / skill.cooldown))
				slot.timer.Text = tostring(math.ceil(remaining))
				slot.name.TextTransparency = 0.7
			else
				slot.timer.Text = ""
				-- Voile complet mais léger : pas assez d'énergie.
				slot.shade.Size = UDim2.fromScale(1, if caster.resource < skill.cost then 1 else 0)
			end
		end
	end)

	State.onChange(rebuild)
	rebuild()
end

return SkillBar
