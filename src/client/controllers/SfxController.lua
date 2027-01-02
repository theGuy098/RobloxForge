--!strict
-- Joue les bruitages, les ambiances et la musique avec l'API audio (AudioPlayer, Wire, AudioEmitter).
-- Écoute les mêmes événements que VfxController, l'état du joueur et l'interface. Les sons et les
-- règles sont dans shared/data/SfxData.lua. Réglages : attributs « VolumeMusique » et
-- « VolumeEffets » du joueur local.

local ContentProvider = game:GetService("ContentProvider")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AudioAssets = require(Shared.data.AudioAssets)
local AudioEventsData = require(Shared.data.AudioEventsData)
local Bestiary = require(Shared.data.Bestiary)
local ServerConfig = require(Shared.data.ServerConfig)
local SfxData = require(Shared.data.SfxData)
local SfxCustom = require(Shared.data.SfxCustom)
local SkillData = require(Shared.data.SkillData)
local AudioEvents = require(Shared.logic.AudioEvents)
local WorldPlaces = require(Shared.logic.WorldPlaces)
local RemoteClient = require(script.Parent.RemoteClient)
local State = require(script.Parent.State)
local AmbianceRegions = require(Shared.logic.AmbianceRegions)
local AmbianceRegionsData = require(Shared.data.AmbianceRegionsData)
local AmbianceRegionsSense = require(script.Parent.AmbianceRegionsSense)
local SonMixage = require(script.Parent.SonMixage)
local SonVivant = require(Shared.logic.SonVivant)
local WorldMode = require(script.Parent.Parent.ui.WorldMode)

local TICK = 0.1
local SENSE_EVERY = 1
local MAX_LENGTH = 6
local REWARD_INTERVAL = 0.6

local SfxController = {}

local SCAN_BATCH = 200

local localPlayer = Players.LocalPlayer
local folder: Folder
local output: AudioDeviceOutput
local mobile = false
local active = 0
-- Sons brefs en cours, du plus ancien au plus récent (drapeau `sonVivant` : priorité et plafond).
local playing: { { priority: number, stop: () -> () } } = {}
local lastPlayed: { [string]: number } = {}
local fires: { [Fire]: boolean } = {}
-- Tant que c'est vrai, la boucle d'ambiance tourne ; stop() la termine et libère les connexions.
local running = false
local connections: { RBXScriptConnection } = {}

local function setting(name: "VolumeMusique" | "VolumeEffets"): number
	return SfxData.volume(localPlayer:GetAttribute(name), SfxData.defaults[name])
end

local function wire(source: Instance, target: Instance)
	local link = Instance.new("Wire")
	link.SourceInstance = source
	link.TargetInstance = target
	link.Parent = target
end

local function audioPlayer(soundKey: string): AudioPlayer
	local audio = Instance.new("AudioPlayer")
	audio.Name = soundKey
	audio.Asset = (SfxData.sounds[soundKey] or SfxCustom.sounds[soundKey]).asset
	return audio
end

local function actionsOn(): boolean
	return (ServerConfig.features :: any).sonsActions == true or SonMixage.enabled()
end

local function localRoot(): BasePart?
	local character = localPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

-- `position` nil : son à plat (joueur local, interface, ambiance).
local function playNow(
	part: SfxData.Part,
	position: Vector3?,
	own: boolean,
	scale: number,
	ambient: boolean?,
	priority: number?,
	category: string?
)
	local volume = part.volume * scale * setting("VolumeEffets")
	local living = SonMixage.enabled()
	local rank = priority
		or (
			if ambient
				then SonVivant.priority.ambient
				elseif own then SonVivant.priority.own
				else SonVivant.priority.other
		)
	if living then
		volume *= SonMixage.factor(if ambient then "ambience" else category or "effects")
		if rank < SonVivant.priority.danger then
			volume *= SonMixage.duck()
		end
	end
	if volume <= 0.001 then
		return
	end
	local camera = Workspace.CurrentCamera
	local distance = if position and camera
		then (camera.CFrame.Position - position).Magnitude
		else 0
	local danger = living and rank >= SonVivant.priority.danger
	if living then
		local limits = if mobile then SfxData.limits.mobile else SfxData.limits.pc
		if not own and not danger and distance > limits.maxDistance then
			return
		end
	elseif not SfxData.canPlay(mobile, distance, active, own, ambient and actionsOn()) then
		return
	end
	local now = os.clock()
	-- sonsActions : le son d'un autre ne fait pas taire le même son du joueur.
	local key = if own and actionsOn() then `{part.sound}!` else part.sound
	if now - (lastPlayed[key] or 0) < SfxData.limits.minInterval then
		return
	end
	if living then
		local ranks: { number } = {}
		for index, voice in playing do
			ranks[index] = voice.priority
		end
		local limit = SonVivant.shortLimit(mobile, SonMixage.busy())
		local accepted, victim = SonVivant.admit(ranks, rank, limit)
		if not accepted then
			return
		end
		if victim then
			playing[victim].stop()
		end
	end
	lastPlayed[key] = now
	active += 1

	-- `asset` : fichier envoyé (AudioAssets), hors de la table des sons.
	local extra = part :: any
	local audio: AudioPlayer
	if extra.asset then
		audio = Instance.new("AudioPlayer")
		audio.Name = part.sound
		audio.Asset = extra.asset
		if extra.region then
			audio.PlaybackRegion = NumberRange.new(extra.region.from, extra.region.to)
		end
	else
		audio = audioPlayer(part.sound)
	end
	audio.Volume = volume
	audio.PlaybackSpeed = SfxData.pitch(part.pitch or 1, SfxData.pitchSpread, math.random())
	local holder: Instance = audio
	if position then
		local attachment = Instance.new("Attachment")
		attachment.Name = "Sfx"
		attachment.Parent = Workspace.Terrain
		attachment.WorldPosition = position
		local emitter = Instance.new("AudioEmitter")
		emitter:SetDistanceAttenuation({
			[0] = 1,
			[12] = 1,
			[40] = 0.45,
			[80] = 0.15,
			[SfxData.limits.pc.maxDistance] = 0,
		})
		emitter.Parent = attachment
		audio.Parent = attachment
		wire(audio, emitter)
		holder = attachment
	else
		audio.Parent = folder
		wire(audio, output)
	end

	local done = false
	local entry = { priority = rank, stop = function() end }
	local function finish()
		if done then
			return
		end
		done = true
		active -= 1
		local index = table.find(playing, entry)
		if index then
			table.remove(playing, index)
		end
		holder:Destroy()
	end
	entry.stop = finish
	table.insert(playing, entry)
	audio.Ended:Connect(finish)
	task.delay(part.length or MAX_LENGTH, finish)
	audio:Play()
end

local uiCues: { [any]: boolean } = {}
for _, cue in SfxData.ui do
	uiCues[cue] = true
end

local function play(cue: SfxData.Cue?, position: Vector3?, own: boolean)
	if cue == nil then
		return
	end
	local category = if uiCues[cue] then "ui" else nil
	for _, part in cue do
		if part.delay then
			task.delay(part.delay, playNow, part, position, own, 1, nil, nil, category)
		else
			playNow(part, position, own, 1, nil, nil, category)
		end
	end
end

local lastMoment: { [string]: number } = {}

-- Moment du drapeau `sonVivant` (logic/SonVivant). Les annonces de danger font baisser le reste.
function SfxController.moment(name: string)
	local moment = SonVivant.moments[name]
	if not folder or moment == nil or not SonMixage.enabled() then
		return
	end
	local now = os.clock()
	if now - (lastMoment[name] or -math.huge) < moment.cooldown then
		return
	end
	lastMoment[name] = now
	if moment.priority >= SonVivant.priority.danger then
		SonMixage.announce("danger")
	end
	-- Le fichier du jeu s'il est envoyé, sinon les sons Roblox de remplacement.
	local sent = SonVivant.filePart(SonVivant.files[name], AudioAssets.asset)
	if sent then
		playNow(sent, nil, true, 1, nil, moment.priority)
		return
	end
	for _, part in moment.parts do
		if part.delay then
			task.delay(part.delay, playNow, part, nil, true, 1, nil, moment.priority)
		else
			playNow(part, nil, true, 1, nil, moment.priority)
		end
	end
end

local lastAction: { [string]: number } = {}

-- Son d'une action nommée (data/AudioEventsData), drapeau sonsActions. Fichier envoyé, sinon repli, sinon
-- silence. `position` nil : son à plat. `species` : voix d'une bête (AudioEventsData.betes).
function SfxController.action(
	name: string,
	position: Vector3?,
	own: boolean,
	species: string?,
	priority: number?
): boolean
	if not folder or not actionsOn() then
		return false
	end
	local resolved = AudioEvents.resolve(name, math.random())
	local bete = AudioEvents.bete(species)
	-- Deux bêtes différentes ne se font pas taire l'une l'autre.
	local key = if bete then `{name}:{species}` else name
	local now = os.clock()
	if now - (lastAction[key] or -math.huge) < resolved.cooldown then
		return false
	end
	local part: any = nil
	if resolved.kind == "file" and resolved.file then
		local region = AudioAssets.region(resolved.file)
		part = {
			sound = resolved.file,
			asset = AudioAssets.asset(resolved.file),
			region = region,
			length = if region then region.to - region.from + 0.2 else nil,
			volume = resolved.volume,
		}
	elseif resolved.kind == "fallback" then
		part = { sound = resolved.sound, volume = resolved.volume, pitch = resolved.pitch }
	else
		return false
	end
	if bete then
		if resolved.kind == "fallback" and bete.repli then
			part.sound = bete.repli
		end
		part.pitch = (part.pitch or 1) * bete.pitch
		part.volume *= bete.volume
	end
	lastAction[key] = now
	playNow(part, position, own, 1, nil, priority, resolved.group)
	return true
end

-- Son synthétisé propre à un coup (data/SfxCustom.lua) ; sans envoi Roblox il n'existe pas et rien ne
-- joue : le son historique de la phase reste alors en place. `volume` : 0 à 1.
function SfxController.custom(
	name: string,
	position: Vector3?,
	own: boolean,
	volume: number?
): boolean
	if not folder or not SfxCustom.sounds[name] then
		if folder and SonMixage.enabled() then
			local echo = SonVivant.filePart(SonVivant.echoes[name], AudioAssets.asset, volume)
			if echo then
				playNow(echo, position, own, 1)
				return true
			end
		end
		-- Les noms d'action (forge.marteau...) passent par la table des événements.
		if actionsOn() and AudioEventsData.events[name] then
			return SfxController.action(name, position, own)
		end
		return false
	end
	play({ { sound = name, volume = volume or 0.8, pitch = 1 } }, position, own)
	return true
end

-- Bruitage d'une action de combat (recettes SfxData.combat). `position` nil : son du joueur local.
function SfxController.combat(name: string, position: Vector3?, own: boolean)
	if folder then
		play(SfxData.combat[name], position, own)
	end
end

---------------------------------------------------------------------------------------------------
-- Combat : mêmes événements que les effets visuels.

local skillsById: { [string]: any } = {}
for _, list in SkillData.classes do
	for _, skill in list do
		skillsById[skill.id] = skill
	end
end
local bosses = SfxData.bossIds(Bestiary)

local function onEvent(event: any)
	if
		type(event) ~= "table"
		or type(event.key) ~= "string"
		or typeof(event.casterPosition) ~= "Vector3"
	then
		return
	end
	local root = localRoot()
	local mine = root ~= nil and event.caster == root
	local atMe = root ~= nil and event.target == root
	local cue: SfxData.Cue? = nil
	if event.source == "weapon" then
		cue = SfxData.weaponCue(event.key, event.target ~= nil)
	elseif event.source == "skill" then
		local skill = skillsById[event.key]
		cue = if skill then SfxData.skills[SfxData.skillFamily(skill)] else nil
	elseif event.source == "monster" then
		cue = SfxData.monsterCue(event.key, bosses)
	elseif event.source == "armor" then
		cue = SfxData.armorCue(event.key)
	end
	local position: Vector3? = if mine then nil else event.casterPosition
	if cue and event.source == "monster" and actionsOn() then
		local kind, species = string.match(event.key, "^(%a+)_(.+)$")
		local voiced = AudioEvents.bete(species) ~= nil
		if voiced and (kind == "attack" or kind == "death") then
			cue = AudioEvents.withoutSound(cue, if kind == "attack" then "splat" else "groan")
			local name = if kind == "attack" then "monstre.attaque" else "monstre.mort"
			SfxController.action(name, position, atMe, species)
		end
	end
	play(cue, position, mine or atMe)
end

---------------------------------------------------------------------------------------------------
-- Interface : clics, pages, récompenses et niveaux.

local hooked: { [Instance]: boolean } = setmetatable({}, { __mode = "k" }) :: any

local function hook(object: Instance)
	if hooked[object] then
		return
	end
	if object.Name == "PageBackdrop" and object:IsA("GuiObject") then
		hooked[object] = true
		object:GetPropertyChangedSignal("Visible"):Connect(function()
			if not object.Visible then
				play(SfxData.ui.close, nil, true)
			end
		end)
	elseif object:IsA("Frame") and object.Parent and object.Parent.Name == "PageBackdrop" then
		hooked[object] = true
		object:GetPropertyChangedSignal("Visible"):Connect(function()
			if object.Visible then
				play(SfxData.ui.open, nil, true)
			end
		end)
	elseif object:IsA("GuiButton") then
		hooked[object] = true
		object.Activated:Connect(function()
			-- Les boutons de combat ont déjà le son de l'action.
			if object:GetAttribute("Silent") then
				return
			end
			play(SfxData.ui.click, nil, true)
		end)
	end
end

local function watchInterface(playerGui: Instance)
	table.insert(connections, playerGui.DescendantAdded:Connect(hook))
	for _, object in playerGui:GetDescendants() do
		hook(object)
	end
end

local function watchProgress()
	local level: number? = nil
	local ecus: number? = nil
	local lastReward = 0
	local function check()
		local player = State.player
		if player == nil or not running then
			return
		end
		if level and player.level > level then
			play(SfxData.ui.level, nil, true)
		elseif ecus and player.ecus > ecus and os.clock() - lastReward > REWARD_INTERVAL then
			lastReward = os.clock()
			play(SfxData.ui.reward, nil, true)
		end
		level, ecus = player.level, player.ecus
	end
	State.onChange(check)
	check()
end

---------------------------------------------------------------------------------------------------
-- Actions muettes jusqu'ici (drapeau sonsActions). Rien n'est envoyé au serveur.

local REMOTES = {
	"DeathState",
	"LootReceived",
	"AchievementUnlocked",
	"ChestOpened",
	"PlayFinisher",
	"PecheEtat",
	"CuisineSon",
	"ForgeChanged",
	"CraftingChanged",
	"DungeonNotice",
	"DialogueNode",
}

-- La roue du menu s'ouvre sans bouton : son voile « Catcher » dit quand.
local function watchWheel(object: Instance)
	if
		object.Name ~= "Catcher"
		or not object:IsA("GuiObject")
		or object.Parent == nil
		or object.Parent.Name ~= "MarkMenu"
	then
		return
	end
	table.insert(
		connections,
		object:GetPropertyChangedSignal("Visible"):Connect(function()
			SfxController.action(if object.Visible then "marque.ouvrir" else "ui.fermer", nil, true)
		end)
	)
end

-- Une bête ou un corps détruit coupe ses écoutes : elles sortent de la liste de temps en temps, sinon elle grossit
-- pendant toute la partie.
local nextPrune = 200
local function prune()
	if #connections < nextPrune then
		return
	end
	for index = #connections, 1, -1 do
		if not connections[index].Connected then
			table.remove(connections, index)
		end
	end
	nextPrune = #connections + 200
end

local function watchSheath(character: Model)
	prune()
	table.insert(
		connections,
		character:GetAttributeChangedSignal("Sheathed"):Connect(function()
			local away = character:GetAttribute("Sheathed") == true
			SfxController.action(if away then "combat.rengainer" else "combat.degainer", nil, true)
		end)
	)
end

-- Approche : le serveur pose « Annonce » sur le monstre qui prévient.
local function watchBeast(object: Instance)
	local parent = object.Parent
	if not object:IsA("BasePart") or parent == nil or parent.Name ~= "Greybox" then
		return
	end
	prune()
	table.insert(
		connections,
		object:GetAttributeChangedSignal("Annonce"):Connect(function()
			local sign = object:GetAttribute("Annonce")
			local species = object:GetAttribute("Species")
			if type(sign) == "string" and sign ~= "" and AudioEvents.bete(species) then
				local danger = if SonMixage.enabled() then SonVivant.priority.danger else nil
				SfxController.action(
					"monstre.alerte",
					object.Position,
					false,
					species :: string,
					danger
				)
			end
		end)
	)
end

-- Sons laissés à un geste, qui les joue au moment du choc (GestesMetiers, drapeau animMetiers) ; nil : aucun.
local confie: ((name: string) -> boolean)? = nil

function SfxController.confier(filtre: (name: string) -> boolean)
	confie = filtre
end

local function watchActions()
	local memory = {}
	table.insert(connections, Workspace.DescendantAdded:Connect(watchBeast))
	task.spawn(function()
		local greybox = Workspace:FindFirstChild("Greybox")
		for _, object in if greybox then greybox:GetChildren() else {} do
			watchBeast(object)
		end
	end)
	for _, remote in REMOTES do
		task.spawn(function()
			local connection = RemoteClient.listen(remote, function(payload: any)
				local name = AudioEvents.reaction(remote, payload, memory)
				if name and not (confie ~= nil and confie(name)) then
					local at = if type(payload) == "table"
							and remote == "PlayFinisher"
							and typeof(payload.position) == "Vector3"
						then payload.position
						else nil
					SfxController.action(name, at, true)
				end
			end)
			if connection ~= nil then
				table.insert(connections, connection)
			end
		end)
	end
	-- L'état de départ du sac, pour que la première action sonne aussi.
	local getters: { [string]: string } = {
		ForgeChanged = "GetForgeState",
		CraftingChanged = "GetCraftingState",
	}
	for remote, getter in getters do
		task.spawn(function()
			local ok, state = RemoteClient.invoke(getter)
			if ok then
				AudioEvents.reaction(remote, state, memory)
			end
		end)
	end
	table.insert(
		connections,
		ProximityPromptService.PromptTriggered:Connect(
			function(prompt: ProximityPrompt, player: Player)
				if player == localPlayer then
					local name = AudioEvents.prompt(prompt:GetAttribute("GatherKind"))
					if not (confie ~= nil and confie(name)) then
						SfxController.action(name, nil, true)
					end
				end
			end
		)
	)
	table.insert(connections, localPlayer.CharacterAdded:Connect(watchSheath))
	if localPlayer.Character then
		watchSheath(localPlayer.Character)
	end
	task.spawn(function()
		local playerGui = localPlayer:WaitForChild("PlayerGui")
		table.insert(connections, playerGui.DescendantAdded:Connect(watchWheel))
		for _, object in playerGui:GetDescendants() do
			watchWheel(object)
		end
	end)
end

---------------------------------------------------------------------------------------------------
-- Ambiances et musique.

type Track = { audio: AudioPlayer, level: number, volume: number }

local function track(part: SfxData.Part): Track
	local audio = audioPlayer(part.sound)
	audio.Looping = true
	audio.PlaybackSpeed = part.pitch or 1
	audio.Volume = 0
	audio.Parent = folder
	wire(audio, output)
	return { audio = audio, level = 0, volume = part.volume }
end

-- Boucle tirée d'un de nos fichiers (sabots), drapeau `sonVivant`. nil tant qu'il n'est pas envoyé.
function SfxController.loop(name: string, volume: number): ((on: boolean) -> ())?
	local asset = AudioAssets.asset(name)
	if not folder or asset == nil or not SonMixage.enabled() then
		return nil
	end
	local audio = Instance.new("AudioPlayer")
	audio.Name = name
	audio.Asset = asset
	audio.Looping = true
	audio.Parent = folder
	wire(audio, output)
	local started = false
	return function(on: boolean)
		audio.Volume = volume * SonMixage.factor("effects") * SonMixage.duck()
		if on ~= started then
			started = on
			if on then
				audio:Play()
			else
				audio:Stop()
			end
		end
	end
end

local function updateTrack(entry: Track, target: number, master: number, category: string?)
	entry.level = SfxData.fade(entry.level, target, TICK, SfxData.fadeSeconds)
	entry.audio.Volume = entry.volume
		* entry.level
		* master
		* SonMixage.factor(category or "ambience")
		* SonMixage.duck()
	local audible = entry.level > 0 and master > 0
	if audible and not entry.audio.IsPlaying then
		entry.audio:Play()
	elseif not audible and entry.audio.IsPlaying then
		entry.audio:Stop()
	end
end

local function flatDistance(a: Vector3, x: number, z: number): number
	return math.sqrt((a.X - x) ^ 2 + (a.Z - z) ^ 2)
end

local function nearestFire(position: Vector3): (number?, Vector3?)
	local best: number? = nil
	local where: Vector3? = nil
	for fire in fires do
		local parent = fire.Parent
		if parent == nil then
			fires[fire] = nil
			continue
		end
		local at = if parent:IsA("BasePart")
			then parent.Position
			elseif parent:IsA("Attachment") then parent.WorldPosition
			else nil
		if at and fire.Enabled then
			local distance = (at - position).Magnitude
			if best == nil or distance < best then
				best, where = distance, at
			end
		end
	end
	return best, where
end

local waterParams = RaycastParams.new()
waterParams.FilterType = Enum.RaycastFilterType.Include
waterParams.FilterDescendantsInstances = { Workspace.Terrain }
waterParams.IgnoreWater = false

-- Fontaine d'une ville ou eau du terrain autour du joueur. Les villes sont celles du monde chargé
-- (WorldPlaces) : les coordonnées du continent tombent dans le vide sur la place de 3072 studs.
local function nearestWater(position: Vector3, continent: boolean): number?
	local best: number? = nil
	for _, city in WorldPlaces.cities(continent) do
		local distance = flatDistance(position, city.x, city.z)
		if distance < SfxData.waterRange and (best == nil or distance < best) then
			best = distance
		end
	end
	for _, radius in { 0, 20, 40 } do
		for step = 0, if radius == 0 then 0 else 7 do
			local angle = step * math.pi / 4
			local from = position
				+ Vector3.new(math.cos(angle) * radius, 20, math.sin(angle) * radius)
			local hit = Workspace:Raycast(from, Vector3.new(0, -80, 0), waterParams)
			if hit and hit.Material == Enum.Material.Water and (best == nil or radius < best) then
				best = radius
			end
		end
	end
	return best
end

-- Les hameaux de SfxData sont les lieux de départ en coordonnées du continent : dans le monde local ils
-- sont déjà des villes de WorldPlaces, donc seul le continent les consulte.
local function inTown(position: Vector3, continent: boolean): boolean
	for _, city in WorldPlaces.cities(continent) do
		if flatDistance(position, city.x, city.z) <= city.radius + 20 then
			return true
		end
	end
	if continent then
		for _, hamlet in SfxData.hamlets do
			if flatDistance(position, hamlet.x, hamlet.z) <= hamlet.radius then
				return true
			end
		end
	end
	return false
end

-- Le menu d'arrivée est reconnu à son ScreenGui actif.
local function menuOpen(playerGui: Instance): boolean
	local menu = playerGui:FindFirstChild("MainMenu")
	return menu ~= nil and menu:IsA("ScreenGui") and menu.Enabled
end

-- Couches dont AudioBaladeController joue déjà un vrai fichier : on ne les double pas.
local function covered(name: string): boolean
	if (ServerConfig.features :: any).audioBalade ~= true then
		return false
	end
	local family = AmbianceRegionsData.layers[name].family
	local file = if family == "vent"
		then "amb_vent_herbe"
		elseif name == "eau" then "amb_riviere_pres"
		else nil
	return file ~= nil and AudioAssets.asset(file) ~= nil
end

-- Drapeau `ambianceRegions` : couches par région, à la place des boucles et des sons ponctuels ci-dessous.
local function regionalAmbience(): (boolean) -> ()
	local tracks: { [string]: Track } = {}
	for name, layer in AmbianceRegionsData.layers do
		if layer.kind == "boucle" then
			tracks[name] = track(layer.parts[1] :: any)
			local file = SonVivant.layerFiles[name]
			local asset = if file and SonMixage.enabled() then AudioAssets.asset(file) else nil
			if asset then
				tracks[name].audio.Asset = asset
				tracks[name].audio.PlaybackSpeed = 1
			end
		end
	end
	local levels: { [string]: number } = {}
	local targets: { [string]: number } = {}
	local nextScatter: { [string]: number } = {}
	local firePosition: Vector3? = nil
	local water: number? = nil
	local fire: number? = nil
	local sinceSense = SENSE_EVERY
	local nextThunder = 0

	return function(menu: boolean)
		local place = AmbianceRegionsSense.read()
		local root = localRoot()
		sinceSense += TICK
		if root and sinceSense >= SENSE_EVERY then
			sinceSense = 0
			fire, firePosition = nearestFire(root.Position)
			water = nearestWater(root.Position, WorldMode.isContinent())
		end
		local weather, intensity = AmbianceRegionsSense.weather()
		targets = if menu
			then {}
			else AmbianceRegions.levels({
				region = place.region,
				town = place.town,
				night = SfxData.isNight(Lighting.ClockTime),
				weather = weather,
				intensity = intensity,
				combat = place.combat,
				indoors = place.indoors,
				dungeon = place.dungeon,
				water = water,
				fire = fire,
			}, mobile)
		levels = AmbianceRegions.advance(levels, targets, TICK, place.combat, mobile)

		local effects = setting("VolumeEffets")
		local count = 0
		for name, entry in tracks do
			local level = if covered(name) then 0 else levels[name] or 0
			entry.audio.Volume = entry.volume
				* level
				* effects
				* SonMixage.factor("ambience")
				* SonMixage.duck()
			if level > 0 and effects > 0 then
				count += 1
			end
			local audible = level > 0 and effects > 0
			if audible and not entry.audio.IsPlaying then
				entry.audio:Play()
			elseif not audible and entry.audio.IsPlaying then
				entry.audio:Stop()
			end
		end

		local now = os.clock()
		for name, level in levels do
			local layer = AmbianceRegionsData.layers[name]
			if
				layer.kind == "ponctuel"
				and level > 0.05
				and targets[name] ~= nil
				and now >= (nextScatter[name] or 0)
			then
				local min, max = layer.min or 1, layer.max or 2
				nextScatter[name] = now + min + math.random() * (max - min)
				local part = layer.parts[math.random(#layer.parts)]
				local at = if name == "feu" then firePosition else nil
				local own = if SonMixage.enabled()
					then SonVivant.filePart(SonVivant.layerFiles[name], AudioAssets.asset, 0.3)
					else nil
				playNow(own or (part :: any), at, false, level, true)
			end
		end
		if weather == "orage" and not menu and not place.indoors and now >= nextThunder then
			local span = SonVivant.thunder
			nextThunder = now + span.min + math.random() * (span.max - span.min)
			SfxController.moment("tonnerre")
		end
		SonMixage.report("regions", count)
	end
end

local function runAmbience(playerGui: Instance)
	local living = AmbianceRegionsSense.enabled() or SonMixage.enabled()
	local regional = if living then regionalAmbience() else nil
	local loops: { [string]: Track } = {}
	for name, part in (if regional then {} else SfxData.loops) :: typeof(SfxData.loops) do
		loops[name] = track(part)
	end
	local music: { [string]: Track } = {}
	for name, part in SfxData.music do
		music[name] = track(part)
	end
	local levels: { [string]: number } = {}
	local targets: { [string]: number } = {}
	local nextScatter: { [string]: number } = {}
	local firePosition: Vector3? = nil
	local sinceSense = SENSE_EVERY

	while running do
		sinceSense += TICK
		if regional == nil and sinceSense >= SENSE_EVERY then
			sinceSense = 0
			local root = localRoot()
			if root then
				local fire, where = nearestFire(root.Position)
				local continent = WorldMode.isContinent()
				firePosition = where
				targets = SfxData.ambience({
					night = SfxData.isNight(Lighting.ClockTime),
					town = inTown(root.Position, continent),
					fire = fire,
					water = nearestWater(root.Position, continent),
				})
			end
		end

		local menu = menuOpen(playerGui)
		if regional then
			regional(menu)
		end
		local effects = setting("VolumeEffets")
		for name, target in targets do
			levels[name] = SfxData.fade(
				levels[name] or 0,
				if menu then 0 else target,
				TICK,
				SfxData.fadeSeconds
			)
		end
		for name, entry in loops do
			updateTrack(entry, if menu then 0 else targets[name] or 0, effects)
		end
		local current = if menu then "menu" else "exploration"
		-- Le réglage 0.5 par défaut correspond au volume prévu dans SfxData.
		local musicVolume = setting("VolumeMusique") / SfxData.defaults.VolumeMusique
		for name, entry in music do
			local dirigee = name == "exploration"
				and localPlayer:GetAttribute("MusiqueDirigee") == true
			updateTrack(
				entry,
				if name == current and not dirigee then 1 else 0,
				musicVolume,
				"music"
			)
		end
		if SonMixage.enabled() then
			local count = 0
			for _, list in { loops, music } do
				for _, entry in list do
					if entry.audio.IsPlaying then
						count += 1
					end
				end
			end
			SonMixage.report("sfx", count)
		end

		local now = os.clock()
		for name, layer in SfxData.scatter do
			local level = levels[name] or 0
			if level > 0.05 and now >= (nextScatter[name] or 0) then
				nextScatter[name] = now + layer.min + math.random() * (layer.max - layer.min)
				local part = layer.parts[math.random(#layer.parts)]
				local at = if name == "feu" then firePosition else nil
				playNow(part, at, false, level, true)
			end
		end
		task.wait(TICK)
	end
end

---------------------------------------------------------------------------------------------------

local function setup()
	folder = Instance.new("Folder")
	folder.Name = "Sfx"
	folder.Parent = SoundService
	output = Instance.new("AudioDeviceOutput")
	output.Player = localPlayer
	output.Parent = folder

	-- Les sons 3D ont besoin d'un auditeur. Le réglage DefaultListenerLocation n'est pas lisible
	-- par un script de jeu : on regarde si le moteur en a déjà posé un.
	local camera = Workspace.CurrentCamera
	local character = localPlayer.Character
	local existing = (camera and camera:FindFirstChildWhichIsA("AudioListener", true))
		or (character and character:FindFirstChildWhichIsA("AudioListener", true))
	if camera and not existing then
		local listener = Instance.new("AudioListener")
		listener.Parent = camera
		local heard = Instance.new("AudioDeviceOutput")
		heard.Player = localPlayer
		heard.Parent = listener
		wire(listener, heard)
	end

	-- Précharge les sons pour que le premier coup ne soit pas muet.
	local preload: { Instance } = {}
	for key in SfxData.sounds do
		local audio = audioPlayer(key)
		audio.Parent = folder
		table.insert(preload, audio)
	end
	task.spawn(function()
		ContentProvider:PreloadAsync(preload)
	end)
end

function SfxController.start()
	running = true
	mobile = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	setup()
	task.spawn(function()
		local connection = RemoteClient.listen("PlayVfx", onEvent)
		if connection ~= nil then
			table.insert(connections, connection)
		end
	end)
	task.spawn(function()
		local connection = RemoteClient.listen("NpcNotice", function()
			play(SfxData.ui.notice, nil, true)
		end)
		if connection ~= nil then
			table.insert(connections, connection)
		end
	end)
	watchProgress()
	if actionsOn() then
		watchActions()
	end

	local function addFire(object: Instance)
		if object:IsA("Fire") then
			fires[object] = true
		end
	end
	table.insert(connections, Workspace.DescendantAdded:Connect(addFire))
	-- Aucun tag n'est posé sur les feux : le parcours initial est découpé par lots pour ne pas
	-- bloquer une image. DescendantAdded est déjà connecté, donc rien n'est manqué.
	task.spawn(function()
		local count = 0
		for _, object in Workspace:GetDescendants() do
			addFire(object)
			count += 1
			if count % SCAN_BATCH == 0 then
				task.wait()
			end
		end
	end)

	task.spawn(function()
		local playerGui = localPlayer:WaitForChild("PlayerGui")
		watchInterface(playerGui)
		runAmbience(playerGui)
	end)
end

-- Arrête les ambiances, coupe les écouteurs et retire le dossier de sons (définitif).
function SfxController.stop()
	running = false
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
	table.clear(fires)
	if folder then
		folder:Destroy()
	end
end

return SfxController
