--!strict
-- Musique par lieu et par situation (côté client). Toutes les 0,5 s, il rassemble le contexte du joueur (lieu ou
-- région, grotte, nuit, combat, boss, menu, victoire) et demande la piste à MusicDirector ; toutes les 0,1 s, il
-- amène les volumes vers leur cible (fondu croisé). Les pistes sont dans shared/data/MusicData.lua ; une piste sans
-- identifiant reste muette. Deux pistes qui partagent un fichier s'enchaînent sans le relancer, et un morceau
-- quitté est mis en pause pour reprendre où il en était.
--
-- Deux mondes : avec Workspace.Carte, les lieux de la nouvelle carte ; sinon les régions de l'ancienne.
--
-- Ce contrôleur est le seul à régler le volume de ses sons : réglage du joueur (ou SoundGroup « Music » quand
-- AudioMixController l'a créé, jamais les deux) et baisse pendant les dialogues (MusicDuck). Tout passe par
-- pcall : une erreur de musique ne doit jamais bloquer le reste du jeu.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AudioAssets = require(Shared.data.AudioAssets)
local AudioMix = require(Shared.logic.AudioMix)
local Bestiary = require(Shared.data.Bestiary)
local ContinentData = require(Shared.data.ContinentData)
local MusicData = require(Shared.data.MusicData)
local SfxData = require(Shared.data.SfxData)
local WorldPlaces = require(Shared.logic.WorldPlaces)
local CaveAmbience = require(Shared.logic.CaveAmbience)
local CavePlan = require(Shared.logic.CavePlan)
local DayNight = require(Shared.logic.DayNight)
local MusicDirector = require(Shared.logic.MusicDirector)
local Spawning = require(Shared.logic.Spawning)
local CombatController = require(script.Parent.combat.CombatController)
local MusicDuck = require(script.Parent.MusicDuck)
local SonMixage = require(script.Parent.SonMixage)
local WorldMode = require(script.Parent.Parent.ui.WorldMode)

local MusicController = {}

-- Période de décision : assez courte pour réagir à l'entrée dans une ville, assez longue pour rester léger.
local TICK = 0.5
-- Période des fondus.
local MIX_TICK = 0.1
-- Une action de combat est « récente » pendant ce délai ; elle compte comme combat pour ce tick.
local COMBAT_SIGNAL_WINDOW = 1
-- Les monstres trop petits (décor) et l'introduction ne déclenchent jamais la musique de combat.
local MIN_MONSTER_SIZE = 1.5
local INTRO_MONSTER = "IntroSlime"

-- Actions de CombatController qui signalent un combat en cours (les refus n'en sont pas).
local COMBAT_EVENTS: { [string]: boolean } = {
	cooldown = true,
	combo = true,
	skill = true,
	ultimate = true,
	parry = true,
}

local localPlayer = Players.LocalPlayer
local spawning = Spawning.new(Bestiary :: any, ContinentData :: any)

local enabled = true
local started = false
-- Tant que c'est vrai, la boucle de décision tourne ; stop() la termine.
local running = false
local memory = MusicDirector.initial(os.clock())
local currentKey: string? = nil
-- Un son par fichier ; `level` va de 0 (en pause) à 1 (volume `base`).
type Voice = { sound: Sound, level: number, base: number, fadeIn: number, fadeOut: number }
local voices: { [string]: Voice } = {}
-- Identifiant du morceau voulu (nil = silence) et instant à partir duquel il peut entrer.
local wantedAsset: string? = nil
local wantedAt = 0
local victoryUntil = -math.huge
local lastCombatSignal = -math.huge
local warned = false

-- Instant du serveur pour le cycle jour/nuit ; repli sur l'horloge locale si l'API manque.
local function serverNow(): number
	local ok, now = pcall(function()
		return Workspace:GetServerTimeNow()
	end)
	if ok and typeof(now) == "number" then
		return now
	end
	return os.clock()
end

local function flatDistance(a: Vector3, x: number, z: number): number
	return math.sqrt((a.X - x) ^ 2 + (a.Z - z) ^ 2)
end

-- Ville ou hameau : même rayon que SfxController, pour que l'ambiance et la musique changent ensemble.
-- Les villes viennent de WorldPlaces : le monde local de la place n'a que ses trois villes. Les hameaux
-- de SfxData sont les lieux de départ en coordonnées du continent ; dans le monde local, ces mêmes lieux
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

-- Région du continent sous le joueur. Le monde local est le coin de départ du continent, décalé de
-- `ContinentData.start` (voir NpcService) : on y retrouve la région par ce décalage, faute de quoi la
-- recherche tombe sur la région la plus proche de l'origine du continent, qui n'a rien à voir avec la place.
local function regionAt(position: Vector3, continent: boolean): string?
	local x, z = MusicDirector.regionPoint(continent, position.X, position.Z, ContinentData.start)
	local zone = spawning.zoneAt(x, z)
	return if zone then zone.region else nil
end

-- Monstres du Greybox proches : présence d'un hostile (non passif) et d'un boss.
-- Les faunes pacifiques portent l'attribut « Passive » ; elles ne déclenchent pas le combat.
local function nearbyMonsters(position: Vector3): (boolean, boolean)
	local folder = Workspace:FindFirstChild("Greybox")
	if folder == nil then
		return false, false
	end
	local hostile, boss = false, false
	local range = MusicData.timing.combatRangeStuds
	for _, item in folder:GetChildren() do
		if
			item:IsA("BasePart")
			and item.Transparency < 0.5
			and item.Name ~= INTRO_MONSTER
			and item.Size.X >= MIN_MONSTER_SIZE
			and item:GetAttribute("Passive") ~= true
			and flatDistance(position, item.Position.X, item.Position.Z) < range
		then
			hostile = true
			if item:GetAttribute("Boss") == true then
				boss = true
				break
			end
		end
	end
	return hostile, boss
end

local function menuOpen(): boolean
	local gui = localPlayer:FindFirstChild("PlayerGui")
	local menu = if gui then gui:FindFirstChild("MainMenu") else nil
	return menu ~= nil and menu:IsA("ScreenGui") and menu.Enabled
end

-- Rassemble le contexte. nil si le personnage n'existe pas encore (rien à décider).
local function gatherContext(now: number): MusicDirector.Context?
	local menu = menuOpen()
	local character = localPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not (root and root:IsA("BasePart")) then
		if menu then
			return {
				now = now,
				menu = true,
				victory = false,
				boss = false,
				combat = false,
				inCave = false,
				inTown = false,
				night = false,
				region = nil,
			}
		end
		return nil
	end
	local position = root.Position
	local hostile, boss = nearbyMonsters(position)
	local cave: boolean, town: boolean, night: boolean, region: string?
	if Workspace:FindFirstChild("Carte") ~= nil then
		-- Nouvelle carte : la ville ne prime pas sur la nuit, le lieu choisit la piste du jour.
		cave = MusicDirector.inCave(position.X, position.Z)
		town = false
		night = DayNight.isNight(Lighting.ClockTime)
		region = MusicDirector.lieuAt(position.X, position.Z)
	else
		local continent = WorldMode.isContinent()
		cave = CaveAmbience.isInside({ x = position.X, y = position.Y, z = position.Z }, CavePlan)
		town = inTown(position, continent)
		night = DayNight.isNight(DayNight.clockTime(serverNow()))
		region = regionAt(position, continent)
	end
	return {
		now = now,
		menu = menu,
		victory = now < victoryUntil,
		boss = boss,
		combat = hostile or now - lastCombatSignal < COMBAT_SIGNAL_WINDOW,
		inCave = cave,
		inTown = town,
		night = night,
		region = region,
	}
end

local function assetOf(track: MusicData.Track): string?
	return track.assetId or (if track.file then AudioAssets.asset(track.file) else nil)
end

-- Note le morceau voulu ; les fondus sont faits par `mix`.
local function play(decision: MusicDirector.Decision)
	local track = MusicData.tracks[decision.trackKey]
	-- Piste sans identifiant : rien à jouer, c'est le silence voulu tant que la musique n'est pas fournie.
	local asset = if track then assetOf(track) else nil
	if asset ~= wantedAsset then
		wantedAsset = asset
		wantedAt = os.clock() + decision.startAfter
	end
	if asset == nil then
		return
	end
	local voice = voices[asset]
	if voice == nil then
		local sound = Instance.new("Sound")
		sound.Name = track.file or decision.trackKey
		sound.SoundId = asset
		-- Sound.Looped (et non Looping, propriété d'AudioPlayer).
		sound.Looped = decision.loop
		sound.Volume = 0
		local group = SoundService:FindFirstChild("Music")
		if group ~= nil and group:IsA("SoundGroup") then
			sound.SoundGroup = group
		end
		sound.Parent = SoundService
		voice = { sound = sound, level = 0, base = 0, fadeIn = 1, fadeOut = 1 }
		voices[asset] = voice
	end
	voice.base = decision.volume
	voice.fadeIn = track.fadeIn
	voice.fadeOut = track.fadeOut
end

-- Avance les fondus de `dt` secondes et applique le volume de chaque morceau.
local function mix(dt: number)
	local routed = SoundService:FindFirstChild("Music")
	local factor = if routed ~= nil and routed:IsA("SoundGroup")
		then 1
		else AudioMix.musicFactor(
			localPlayer:GetAttribute("Mix_music") or localPlayer:GetAttribute("VolumeMusique"),
			localPlayer:GetAttribute("Mix_master")
		)
	local duck = MusicDuck.gain()
	local now = os.clock()
	for asset, voice in voices do
		local on = enabled and running and asset == wantedAsset and now >= wantedAt
		if on then
			if not voice.sound.IsPlaying then
				if voice.sound.IsPaused then
					voice.sound:Resume()
				else
					voice.sound:Play()
				end
			end
			voice.level = math.min(1, voice.level + dt / voice.fadeIn)
		else
			voice.level = math.max(0, voice.level - dt / voice.fadeOut)
			if voice.level == 0 and voice.sound.IsPlaying then
				voice.sound:Pause()
			end
		end
		voice.sound.Volume = voice.level * voice.base * factor * duck
	end
	if SonMixage.enabled() then
		local count = 0
		for _, voice in voices do
			count += if voice.sound.IsPlaying then 1 else 0
		end
		SonMixage.report("musique", count)
	end
end

-- Signale à SfxController que la musique du jeu est prise en charge ici (nouvelle carte avec au moins un morceau).
local function claim()
	local owned = false
	if enabled and Workspace:FindFirstChild("Carte") ~= nil then
		for _, file in MusicData.files do
			owned = owned or AudioAssets.asset(file) ~= nil
		end
	end
	localPlayer:SetAttribute("MusiqueDirigee", if owned then true else nil)
end

local function step()
	claim()
	local context = gatherContext(os.clock())
	if context == nil then
		return
	end
	local decision, nextMemory = MusicDirector.decide(context, memory)
	memory = nextMemory
	if decision.trackKey ~= currentKey then
		currentKey = decision.trackKey
		play(decision)
	end
end

-- Oubli de l'état : les morceaux s'éteignent en fondu dans `mix`, et la décision repart de zéro.
local function stopAll()
	currentKey = nil
	wantedAsset = nil
	memory = MusicDirector.initial(os.clock())
	localPlayer:SetAttribute("MusiqueDirigee", nil)
end

-- Active ou coupe la musique (réglage du menu). Sans effet sur les effets sonores.
function MusicController.setEnabled(value: boolean)
	if enabled == value then
		return
	end
	enabled = value
	if not value then
		stopAll()
	end
end

function MusicController.isEnabled(): boolean
	return enabled
end

-- Clé de la piste en cours, nil en silence. Utile au débogage et aux tests d'intégration.
function MusicController.currentTrack(): string?
	return currentKey
end

-- À appeler quand un boss tombe : la musique de victoire prend le dessus pendant 10 s.
function MusicController.announceVictory()
	victoryUntil = os.clock() + MusicData.timing.victorySeconds
end

-- Arrête la boucle de décision et coupe la piste en cours en fondu (définitif). L'écouteur de combat, que
-- CombatController ne sait pas retirer, devient inerte.
function MusicController.stop()
	running = false
	stopAll()
end

function MusicController.start()
	if started then
		return
	end
	started = true
	running = true
	MusicDuck.start()
	task.spawn(function()
		while running or next(voices) ~= nil do
			local dt = task.wait(MIX_TICK)
			pcall(mix, dt)
			if not running then
				for asset, voice in voices do
					if voice.level == 0 then
						voice.sound:Destroy()
						voices[asset] = nil
					end
				end
			end
		end
	end)
	local ok, err = pcall(function()
		CombatController.onChange(function(name: string)
			if running and COMBAT_EVENTS[name] then
				lastCombatSignal = os.clock()
			end
		end)
	end)
	if not ok then
		warn(`[MusicController] Signal de combat indisponible : {err}`)
	end
	task.spawn(function()
		while running do
			task.wait(TICK)
			if enabled then
				local stepOk, stepErr = pcall(function(): any
					step()
					return nil
				end)
				if not stepOk and not warned then
					warned = true
					warn(`[MusicController] Erreur de musique ignorée : {stepErr}`)
				end
			end
		end
	end)
end

return MusicController
