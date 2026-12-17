--!strict
-- Mixage audio côté client : crée ou retrouve les SoundGroup (Master, Music, Effects, Voices, Ambience,
-- UI) sous SoundService, y applique les volumes calculés par logic/AudioMix, baisse la musique et les
-- ambiances pendant une réplique de PNJ, et coupe le son quand la fenêtre du jeu perd le focus.
--
-- Réglages : attributs « Mix_<groupe> » du joueur local (« Mix_music », etc.). Les curseurs historiques
-- « VolumeMusique » et « VolumeEffets » restent synchronisés avec « Mix_music » et « Mix_effects »,
-- pour que SfxController et le menu d'accueil continuent de fonctionner. La sauvegarde serveur n'est
-- pas encore branchée : les attributs ne sont pas persistés entre deux sessions.
--
-- Un son n'est affecté que s'il est routé avec routeSound ; sans cela, il garde son réglage actuel.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AudioMix = require(Shared.logic.AudioMix)

local AudioMixController = {}

-- Noms des SoundGroup : ce sont les noms visibles dans l'Explorateur, d'où l'anglais.
local GROUP_NAMES: { [string]: string } = {
	master = "Master",
	music = "Music",
	effects = "Effects",
	voices = "Voices",
	ambience = "Ambience",
	ui = "UI",
}

-- Période de rafraîchissement des volumes : assez courte pour que le fondu reste fluide.
local TICK = 0.1

local localPlayer = Players.LocalPlayer
-- Renseigné par ensureGroups() ; nil tant que start() ou routeSound() n'a pas été appelé.
local soundGroups: { [string]: SoundGroup? } = {}
local settings: AudioMix.Settings = AudioMix.sanitize(nil)
local duck = AudioMix.newDuck(os.clock())
local focus = AudioMix.newFocus(os.clock())
local started = false

-- Retrouve le SoundGroup nommé, ou le crée sous SoundService. Idempotent.
local function ensureGroups()
	for group, name in GROUP_NAMES do
		if soundGroups[group] ~= nil then
			continue
		end
		local existing = SoundService:FindFirstChild(name)
		if existing ~= nil and existing:IsA("SoundGroup") then
			soundGroups[group] = existing
		else
			local created = Instance.new("SoundGroup")
			created.Name = name
			created.Parent = SoundService
			soundGroups[group] = created
		end
	end
end

-- Lit les réglages du joueur ; les curseurs historiques servent de repli pour la musique et les effets.
local function readSettings(): AudioMix.Settings
	local raw: { [string]: any } = {}
	for _, group in AudioMix.groups do
		local attribute = AudioMix.attributeName(group)
		if attribute ~= nil then
			raw[group] = localPlayer:GetAttribute(attribute)
		end
	end
	if raw.music == nil then
		raw.music = localPlayer:GetAttribute("VolumeMusique")
	end
	if raw.effects == nil then
		raw.effects = localPlayer:GetAttribute("VolumeEffets")
	end
	return AudioMix.sanitize(raw)
end

-- Applique le volume final à chaque SoundGroup, en tenant compte du ducking et du focus à l'instant présent.
-- Les fonctions de AudioMix calculent le niveau sans modifier l'état : seul un événement le change.
local function apply()
	local now = os.clock()
	local duckFactor = AudioMix.duckFactor(duck, now)
	local focusLevel = AudioMix.focusLevel(focus, now)
	for group, soundGroup in soundGroups do
		if soundGroup ~= nil then
			soundGroup.Volume = AudioMix.effective(settings, group, duckFactor, focusLevel)
		end
	end
end

-- Change le focus sans perdre le niveau courant : le fondu part de là où il en est.
local function setFocus(gained: boolean)
	local now = os.clock()
	focus = if gained then AudioMix.focusGained(focus, now) else AudioMix.focusLost(focus, now)
	apply()
end

-- Volume (0 à 1) d'un groupe, réglage utilisateur sans ducking ni focus.
function AudioMixController.getVolume(group: string): number
	return AudioMix.getVolume(settings, group)
end

-- Règle le volume d'un groupe et le garde dans l'attribut du joueur. Groupe inconnu : sans effet.
function AudioMixController.setVolume(group: string, value: number)
	if not AudioMix.isGroup(group) then
		return
	end
	settings = AudioMix.setVolume(settings, group, value)
	local stored = AudioMix.getVolume(settings, group)
	local attribute = AudioMix.attributeName(group)
	if attribute ~= nil then
		localPlayer:SetAttribute(attribute, stored)
	end
	if group == "music" then
		localPlayer:SetAttribute("VolumeMusique", stored)
	elseif group == "effects" then
		localPlayer:SetAttribute("VolumeEffets", stored)
	end
	apply()
end

-- Annonce une réplique de PNJ : la musique et les ambiances baissent le temps de la réplique.
function AudioMixController.duckForVoice(duration: number)
	duck = AudioMix.duck(duck, { duration = duration }, os.clock())
	apply()
end

-- Assigne un son au groupe demandé (« music », « voices », etc.). Renvoie false si le groupe est inconnu.
function AudioMixController.routeSound(sound: Sound, group: string): boolean
	if not AudioMix.isGroup(group) then
		return false
	end
	ensureGroups()
	local target = soundGroups[group]
	if target == nil then
		return false
	end
	sound.SoundGroup = target
	return true
end

local function watchLegacy(name: string, group: string)
	localPlayer:GetAttributeChangedSignal(name):Connect(function()
		local value = localPlayer:GetAttribute(name)
		if type(value) == "number" and value ~= AudioMix.getVolume(settings, group) then
			AudioMixController.setVolume(group, value)
		end
	end)
end

function AudioMixController.start()
	if started then
		return
	end
	started = true
	ensureGroups()
	settings = readSettings()
	apply()

	-- Le focus n'est pas disponible partout : sans lui, le mixage fonctionne quand même.
	local ok, reason = pcall(function()
		UserInputService.WindowFocusReleased:Connect(function()
			setFocus(false)
		end)
		UserInputService.WindowFocused:Connect(function()
			setFocus(true)
		end)
	end)
	if not ok then
		warn("[AudioMix] suivi du focus indisponible : " .. tostring(reason))
	end

	watchLegacy("VolumeMusique", "music")
	watchLegacy("VolumeEffets", "effects")

	task.spawn(function()
		while true do
			task.wait(TICK)
			apply()
		end
	end)
end

return AudioMixController
