--!strict
-- Écran de jeu presque vide en exploration (plan §20.5). Lit l'état du joueur dix fois par seconde, laisse
-- logic/HudPresence décider, et prévient les panneaux (vie, compétences, objectif) seulement quand quelque
-- chose change. Combat : le serveur range l'arme (« Sheathed ») quand il est fini.
-- Démarré par Hud.start ; publie « HudMark » et « HudMinimap » sur le joueur pour le menu et la carte.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local HudPresence = require(Shared.logic.HudPresence)
local ZoneHint = require(Shared.logic.ZoneHint)
local QuestController = require(script.Parent.QuestController)
local State = require(script.Parent.State)

local HudPresenceController = {}

local PERIOD = 0.1 -- s : une réaction sous le dixième de seconde se lit comme immédiate

local started = false
local covers: { () -> boolean } = {}
local listeners: { (view: HudPresence.View) -> () } = {}
local current: HudPresence.View = {
	vitals = false,
	purse = false,
	attack = false,
	skills = false,
	objective = false,
	minimap = false,
	mark = false,
}

-- S'abonne ; l'abonné reçoit tout de suite l'état courant.
function HudPresenceController.onChange(callback: (view: HudPresence.View) -> ())
	table.insert(listeners, callback)
	callback(current)
end

function HudPresenceController.view(): HudPresence.View
	return current
end

-- Écran qui cache l'interface de jeu tant que `test` répond vrai (page, carte, dialogue, cinématique).
function HudPresenceController.addCover(test: () -> boolean)
	table.insert(covers, test)
end

function HudPresenceController.helpEnabled(): boolean
	return Players.LocalPlayer:GetAttribute(ZoneHint.HELP_ATTRIBUTE) == true
end

function HudPresenceController.inCombat(): boolean
	local character = Players.LocalPlayer.Character
	return character ~= nil
		and type(character:GetAttribute("WeaponCategory")) == "string"
		and character:GetAttribute("Sheathed") == false
end

local function read(): HudPresence.Input
	local player = Players.LocalPlayer
	local character = player.Character
	local humanoid = if character ~= nil then character:FindFirstChildOfClass("Humanoid") else nil
	local covered = false
	for _, test in covers do
		covered = covered or test()
	end
	local state = State.player
	local quest = QuestController.getState()
	local guide = if type(quest) == "table" then quest.guide else nil
	local energy = player:GetAttribute("EnergyRatio")
	return {
		now = os.clock(),
		inCombat = HudPresenceController.inCombat(),
		armed = character ~= nil and type(character:GetAttribute("WeaponCategory")) == "string",
		help = HudPresenceController.helpEnabled(),
		covered = covered,
		life = if humanoid ~= nil then humanoid.Health / math.max(1, humanoid.MaxHealth) else nil,
		energy = if type(energy) == "number" then energy else nil,
		purse = if type(state) == "table" then `{state.level}:{state.xp}:{state.ecus}` else nil,
		objective = if type(guide) == "table" then tostring(guide.label or guide.title) else nil,
	}
end

function HudPresenceController.start()
	if started then
		return
	end
	started = true
	local memory = HudPresence.memory()
	task.spawn(function()
		while started do
			local view = HudPresence.step(memory, read())
			local changed = false
			for key, value in view :: any do
				changed = changed or (current :: any)[key] ~= value
			end
			if changed then
				current = view
				local player = Players.LocalPlayer
				player:SetAttribute("HudMark", view.mark)
				player:SetAttribute("HudMinimap", view.minimap)
				for _, callback in listeners do
					task.spawn(callback, view)
				end
			end
			task.wait(PERIOD)
		end
	end)
end

return HudPresenceController
