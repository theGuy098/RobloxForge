--!strict
-- Contrôleur tactile : affiche les boutons (TouchButtons), recalcule leur disposition à chaque
-- changement de taille d'écran et relie chaque bouton à l'action que le clavier déclenche déjà.
-- N'agit que sur un appareil tactile sans clavier (TouchLayout.isTouchPrimary).
-- Les actions passent par les fonctions publiques de CombatController. Une action absente ne
-- provoque jamais d'erreur : elle journalise un avertissement.
--
-- ÉCARTÉ, NON BRANCHÉ : décision du pilote (22 décembre). Rien ne le charge (init.client.lua ne le requiert pas) et on
-- ne le branche pas. Les boutons tactiles de combat vivent dans CombatHud, qui lit leurs emplacements dans HudLayout
-- (source unique, vérifiée sans chevauchement par tests/HudLayout.spec.lua). Ce fichier fait double emploi avec eux :
-- le brancher recréerait une seconde série de boutons au même endroit. Il reste pour mémoire ; ne pas l'étendre.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Strings = require(Shared.data.Strings)
local TouchLayout = require(Shared.logic.TouchLayout)
local PageManager = require(script.Parent.Parent.ui.PageManager)
local TouchButtons = require(script.Parent.Parent.ui.TouchButtons)

local TouchController = {}

-- Gestionnaire d'un bouton : `true` à la pression, `false` au relâchement. Pour l'attaque, il est
-- rappelé avec `true` à chaque image tant que le doigt reste posé, comme le bouton clavier.
export type Handler = (pressed: boolean) -> ()

-- Trois compétences : les deux premières sont « skill1 » et « skill2 », la troisième est l'ultime.
local SKILL_COUNT = 3
local SKILL_SLOTS: { [string]: string } =
	{ skill1 = "skill1", skill2 = "skill2", skill3 = "ultimate" }
-- Voile de recharge : identifiant du bouton → clé de recharge du CombatController.
local COOLDOWN_SLOTS: { [string]: string } = {
	dodge = "dodge",
	skill1 = "skill1",
	skill2 = "skill2",
	skill3 = "ultimate",
}

-- Préférences de l'utilisateur. Pas encore reliées à un réglage : les valeurs par défaut suffisent.
local scale = 1
local leftHanded = false

local combat: any = nil
local handle: TouchButtons.Handle? = nil
local viewportConnection: RBXScriptConnection? = nil
local started = false
local warned: { [string]: boolean } = {}
local held: { [string]: boolean } = {}

local function warnOnce(id: string, reason: string)
	if warned[id] then
		return
	end
	warned[id] = true
	warn(`[TouchController] action « {id} » indisponible : {reason}`)
end

-- Appelle une fonction publique de CombatController. Si elle manque, on journalise et on continue.
local function callCombat(id: string, method: string, ...: any)
	local fn = if combat ~= nil then combat[method] else nil
	if type(fn) ~= "function" then
		warnOnce(id, `fonction {method} absente de CombatController`)
		return
	end
	local ok, err = pcall(fn, ...)
	if not ok then
		warn(`[TouchController] {id} : {tostring(err)}`)
	end
end

-- Mêmes actions que le clavier (voir CombatController.bindings).
local handlers: { [string]: Handler? } = {
	attack = function(pressed: boolean)
		if pressed then
			callCombat("attack", "attack")
		end
	end,
	dodge = function(pressed: boolean)
		if pressed then
			callCombat("dodge", "dodge", false)
		end
	end,
	skill1 = function(pressed: boolean)
		if pressed then
			callCombat("skill1", "use", SKILL_SLOTS.skill1)
		end
	end,
	skill2 = function(pressed: boolean)
		if pressed then
			callCombat("skill2", "use", SKILL_SLOTS.skill2)
		end
	end,
	skill3 = function(pressed: boolean)
		if pressed then
			callCombat("skill3", "use", SKILL_SLOTS.skill3)
		end
	end,
}

local function runHandler(id: string, pressed: boolean)
	local handler = handlers[id]
	if handler == nil then
		if pressed then
			warnOnce(id, "aucune action branchée")
		end
		return
	end
	-- Le gestionnaire ne renvoie rien ; le cast laisse pcall rendre son statut et son erreur.
	local ok, err = pcall(handler :: any, pressed)
	if not ok then
		warn(`[TouchController] {id} : {tostring(err)}`)
	end
end

local function onInput(id: string, pressed: boolean)
	held[id] = pressed
	runHandler(id, pressed)
end

-- Place les boutons selon la taille réelle de la zone d'affichage.
local function relayout()
	local current = handle
	local camera = Workspace.CurrentCamera
	if current == nil or camera == nil then
		return
	end
	-- La zone du ScreenGui peut différer de la caméra (encoche) : on prend celle de l'interface.
	local size = current.gui.AbsoluteSize
	if size.X <= 0 or size.Y <= 0 then
		size = camera.ViewportSize
	end
	-- Barre supérieure de Roblox : la zone sûre commence sous elle.
	local inset = GuiService:GetGuiInset()
	local computed = TouchLayout.compute({
		width = size.X,
		height = size.Y,
		insets = { top = inset.Y, bottom = 0, left = 0, right = 0 },
	}, SKILL_COUNT, scale, leftHanded)
	-- Copie explicite : TouchButtons ne lit que la géométrie, pas le genre de bouton.
	local placements: { TouchButtons.Placement } = {}
	for _, button in computed do
		-- La marque du menu a son propre bouton (ui/MarkMenu), visible même quand le combat est caché.
		if button.kind == "menu" then
			continue
		end
		table.insert(placements, {
			id = button.id,
			anchorX = button.anchorX,
			anchorY = button.anchorY,
			sizePx = button.sizePx,
			offsetX = button.offsetX,
			offsetY = button.offsetY,
		})
	end
	TouchButtons.apply(current, placements)
end

local function watchViewport()
	if viewportConnection ~= nil then
		viewportConnection:Disconnect()
		viewportConnection = nil
	end
	local camera = Workspace.CurrentCamera
	if camera ~= nil then
		viewportConnection = camera:GetPropertyChangedSignal("ViewportSize"):Connect(relayout)
	end
	relayout()
end

-- Les boutons se cachent avec les pages et le menu principal, comme la barre de combat.
local function interfaceOpen(): boolean
	if PageManager.current() ~= nil then
		return true
	end
	local playerGui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local menu = if playerGui then playerGui:FindFirstChild("MainMenu") else nil
	return menu ~= nil and menu:IsA("ScreenGui") and menu.Enabled
end

local function update()
	local current = handle
	if current == nil then
		return
	end
	local hidden = interfaceOpen()
	current.gui.Enabled = not hidden
	if hidden then
		TouchButtons.releaseAll(current)
		return
	end
	-- Attaque maintenue : le clavier répète l'action à chaque image, on fait pareil.
	if held.attack then
		runHandler("attack", true)
	end
	for id, slot in COOLDOWN_SLOTS do
		if combat ~= nil then
			local remaining, duration = combat.cooldown(slot)
			TouchButtons.setCooldown(current, id, remaining, duration)
		end
	end
end

-- Charge CombatController ; s'il manque, les boutons restent affichés mais ne font rien.
local function loadCombat(): any?
	local ok, module = pcall(function()
		return require(script.Parent.combat.CombatController)
	end)
	if ok then
		return module
	end
	warn(`[TouchController] CombatController introuvable : {tostring(module)}`)
	return nil
end

-- Remplace l'action d'un bouton (`nil` la retire). Le gestionnaire reçoit `true` au press et
-- `false` au relâchement.
function TouchController.setActionHandler(id: string, fn: Handler?)
	handlers[id] = fn
end

-- Préférence de taille : bornée par TouchLayout (SCALE_MIN à SCALE_MAX).
function TouchController.setScale(value: number)
	scale = value
	relayout()
end

-- Miroir de la disposition pour un joueur gaucher.
function TouchController.setLeftHanded(value: boolean)
	leftHanded = value
	relayout()
end

-- Démarre l'interface tactile. Sans écran tactile ou avec clavier, ne fait rien.
function TouchController.start()
	if started then
		return
	end
	if
		not TouchLayout.isTouchPrimary(
			UserInputService.TouchEnabled,
			UserInputService.KeyboardEnabled,
			UserInputService.MouseEnabled
		)
	then
		return
	end
	started = true
	combat = loadCombat()

	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	local created = TouchButtons.create(playerGui, onInput)
	handle = created
	TouchButtons.setCaption(created, "attack", Strings.get("interfaces_combat_attaque"))

	created.gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(relayout)
	Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(watchViewport)
	watchViewport()
	RunService.Heartbeat:Connect(update)
end

return TouchController
