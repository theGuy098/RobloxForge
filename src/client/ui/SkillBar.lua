--!strict
-- Barre des 4 compétences (touches 1 à 4 ou boutons tactiles) avec énergie et recharge visibles.
-- Le client tient une copie de l'énergie pour l'affichage ; le serveur décide et la corrige.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ArbreTechniques = require(Shared.logic.ArbreTechniques)
local SkillData = require(Shared.data.SkillData)
local Skills = require(Shared.logic.Skills)
local Strings = require(Shared.data.Strings)
local Noms = require(Shared.data.textes.Noms)
local RemoteClient = require(script.Parent.Parent.controllers.RemoteClient)
local State = require(script.Parent.Parent.controllers.State)
local HudLayout = require(Shared.logic.HudLayout)
local ServerConfig = require(Shared.data.ServerConfig)
local HudCurtain = require(script.Parent.HudCurtain)
local CombatPulse = require(script.Parent.CombatPulse)
local HudFade = require(script.Parent.HudFade)
local Theme = require(script.Parent.Theme)
local TouchMode = require(script.Parent.TouchMode)

local SLOTS = 4
local TIMER_TEXT_SIZE = 20 -- px : décompte de recharge, centré sur la case
local LOCKED_TEXT_SIZE = 12 -- px : « Niv. N » d'une capacité verrouillée, sous le nom
local LOCKED_NAME_SHARE = 0.55 -- part de la hauteur gardée au nom quand la case est verrouillée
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
	key: TextLabel?,
	shade: Frame,
	timer: TextLabel,
	stroke: UIStroke,
	skill: any,
	-- Dernier état affiché : les propriétés ne sont réécrites qu'au changement.
	state: string,
}

local function skillList(): { any }
	local classes = State.classes
	local classId = if classes then classes.classId else nil
	local list = skills.forClass(classId)
	if (ServerConfig.features :: any).arbreMarque ~= true then
		return list
	end
	return ArbreTechniques.barreDe(Players.LocalPlayer, list, classId)
end

local function playerLevel(): number
	return if State.player then State.player.level else 0
end

function SkillBar.start()
	local touch = TouchMode.isTouch()
	-- Tactile : taille et position lues dans HudLayout (4 x 56 + 3 x 8 = 248 px, centré) ; le test
	-- HudLayout.spec garantit qu'aucun bouton de combat ne la recouvre.
	local side = if touch then HudLayout.SKILL_SIDE else 66
	local style = HudLayout.style
	local retours = (ServerConfig.features :: any).retoursCombat == true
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
	HudCurtain.add(gui)

	local width = side * SLOTS + 8 * (SLOTS - 1)
	-- Au milieu, au-dessus de la barre d'état ; visible en combat seulement (HudFade). Tactile : la rangée d'armure
	-- (ArmorSkillBar) est juste au-dessus.
	local position, anchor = UDim2.new(0.5, 0, 1, -88), Vector2.new(0.5, 1)
	if touch then
		position, anchor = TouchMode.spot("skillbar")
	end
	local holder = HudFade.group(
		gui,
		"skills",
		UDim2.fromOffset(width, if touch then side else side + 22),
		position,
		anchor
	)
	local shown = false

	-- Message d'erreur sur la scène : encre de nuit à contour sombre (l'ambre sur fond clair ne dépasse pas 2,4:1).
	-- Tactile : hors du fondu, qui coupe ce qui dépasse, au-dessus de la rangée d'armure.
	local message = Theme.label(if touch then gui else holder, "", 16, Theme.night.text)
	message.TextXAlignment = Enum.TextXAlignment.Center
	if touch then
		local armor = HudLayout.get("armorbar")
		message.AnchorPoint = Vector2.new(0.5, 1)
		message.Position = UDim2.new(0.5, 0, 1, -(armor.y + armor.h + 6))
		message.Size = UDim2.fromOffset(width, 0)
	else
		message.Position = UDim2.fromOffset(0, side + 3)
	end
	message.TextStrokeTransparency = 0.15
	message.TextStrokeColor3 = Theme.night.panel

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
		if skill == nil or (classes == nil and not skill.arbre) or busy then
			return
		end
		-- Appeler une compétence fait apparaître la barre, même hors combat.
		CombatPulse.beat()
		local now = os.clock()
		skills.regen(caster, now)
		-- Distance nulle : seul le serveur connaît les cibles.
		local rules = if skill.arbre then ArbreTechniques.moteur(skill) else skills
		local ok, reason = rules.canUse(caster, {
			classId = if skill.arbre then skill.classId else classes.classId,
			level = if skill.arbre then 1 else playerLevel(),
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
			say(Noms.dire(skill.name))
		else
			refuse(result.reason)
		end
	end

	for index = 1, SLOTS do
		local button = Theme.button(holder, "", Theme.colors.panelAlt, UDim2.fromOffset(side, side))
		button.Position = UDim2.fromOffset((index - 1) * (side + HudLayout.SKILL_GAP), 0)
		button.ClipsDescendants = true
		Theme.corner(button, 12)
		local stroke = Instance.new("UIStroke")
		stroke.Thickness = 2
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		stroke.Parent = button
		-- Appui : le bouton rétrécit et son contour passe à l'or (tactile et souris).
		TouchMode.bindPress(button, stroke, Theme.colors.panel)

		local name = Theme.label(button, "", 11)
		name.Size = UDim2.new(1, -6, 1, -6)
		name.Position = UDim2.fromOffset(3, 3)
		name.AutomaticSize = Enum.AutomaticSize.None
		name.TextXAlignment = Enum.TextXAlignment.Center
		name.TextYAlignment = Enum.TextYAlignment.Center
		name.TextStrokeTransparency = 0.5
		if touch then
			-- Boutons de 56 px : le nom se réduit pour tenir, sans passer sous 12 px.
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

		local timer = Theme.label(button, "", TIMER_TEXT_SIZE)
		timer.Font = Theme.fonts.title
		timer.Size = UDim2.fromScale(1, 1)
		timer.AutomaticSize = Enum.AutomaticSize.None
		timer.TextXAlignment = Enum.TextXAlignment.Center
		timer.TextStrokeTransparency = 0.2
		timer.ZIndex = 3

		local key: TextLabel? = nil
		if not touch then
			local shortcut = Theme.label(button, tostring(index), 11, Theme.colors.warn)
			shortcut.Position = UDim2.fromOffset(5, 2)
			shortcut.ZIndex = 4
			key = shortcut
		end

		button.Activated:Connect(function()
			use(index)
		end)
		slots[index] = {
			button = button,
			name = name,
			key = key,
			shade = shade,
			timer = timer,
			stroke = stroke,
			skill = nil,
			state = "",
		}
	end

	-- États d'un bouton : prêt, en recharge, énergie insuffisante, verrouillé (niveau). Les propriétés ne
	-- sont écrites qu'au changement d'état ; les valeurs viennent de HudLayout.style.
	local function setState(slot: Slot, state: string)
		if slot.state == state then
			return
		end
		local before = slot.state
		slot.state = state
		if retours then
			CombatPulse.darken(slot.button, state == "cooling")
			slot.timer.TextColor3 = if state == "cooling"
				then Theme.night.bad
				else Theme.colors.text
			if before == "cooling" then
				CombatPulse.flashReady(slot.button)
			end
		end
		local unavailable = state == "energy" or state == "locked"
		slot.shade.BackgroundTransparency = if unavailable
			then style.unavailableTransparency
			else style.shadeTransparency
		slot.name.TextColor3 = if unavailable
			then TouchMode.color(style.unavailableCaption)
			else Theme.colors.text
		-- En recharge, le compteur seul : le nom écrit dessous rendait les deux illisibles.
		slot.name.Visible = state ~= "cooling"
		slot.name.TextStrokeTransparency = if unavailable then 0.2 else 0.5
		slot.stroke.Transparency = if unavailable then 0.45 else 0
		-- Verrouillé : le nom reste lisible en haut et « Niv. N » se range dessous en 12 px. Écrits l'un sur
		-- l'autre (nom + « Niv. 5 » en 20 px), ils devenaient illisibles (mesuré à l'essai complet sur 666 x 374).
		local locked = state == "locked"
		-- La touche d'une capacité verrouillée ne sert pas encore : la place revient au nom.
		if slot.key ~= nil then
			slot.key.Visible = not locked
		end
		slot.name.Size = if locked
			then UDim2.new(1, -6, LOCKED_NAME_SHARE, -3)
			else UDim2.new(1, -6, 1, -6)
		slot.timer.Size = if locked
			then UDim2.fromScale(1, 1 - LOCKED_NAME_SHARE)
			else UDim2.fromScale(1, 1)
		slot.timer.Position = if locked
			then UDim2.fromScale(0, LOCKED_NAME_SHARE)
			else UDim2.fromScale(0, 0)
		slot.timer.TextSize = if locked then LOCKED_TEXT_SIZE else TIMER_TEXT_SIZE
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
				slot.name.Text = Noms.dire(skill.name)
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
				setState(slot, "locked")
				slot.shade.Size = UDim2.fromScale(1, 1)
				slot.timer.Text = Strings.get("skill_locked", skill.level)
				continue
			end
			local remaining = skills.cooldownRemaining(caster, skill.id, now)
			if remaining > 0 then
				setState(slot, "cooling")
				slot.shade.Size = UDim2.fromScale(1, math.min(1, remaining / skill.cooldown))
				slot.timer.Text = tostring(math.ceil(remaining))
			elseif caster.resource < skill.cost then
				-- Pas assez d'énergie : voile entier plus léger, nom grisé, contour atténué.
				setState(slot, "energy")
				slot.shade.Size = UDim2.fromScale(1, 1)
				slot.timer.Text = ""
			else
				setState(slot, "ready")
				slot.shade.Size = UDim2.fromScale(1, 0)
				slot.timer.Text = ""
			end
		end
	end)

	State.onChange(rebuild)
	-- Arbre de la marque : un nœud pris ou une compétence choisie change la barre tout de suite.
	for _, attribut in { "ArbreTechniques", "ArbreBarre" } do
		Players.LocalPlayer:GetAttributeChangedSignal(attribut):Connect(rebuild)
	end
	rebuild()
end

return SkillBar
