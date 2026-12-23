--!strict
-- Musique par région et par situation (côté client). Toutes les 0,5 s, il rassemble le contexte du
-- joueur (région, ville, grotte, nuit, combat, boss, menu, victoire), demande la piste à MusicDirector
-- et la joue en fondu croisé avec TweenService. Les pistes sont dans shared/data/MusicData.lua ; une
-- piste sans identifiant d'asset reste muette, donc aucun son n'est joué tant que le créateur n'a pas
-- fourni la musique.
--
-- La musique passe par le SoundGroup « Music » quand AudioMixController l'a créé, sinon par
-- SoundService. Le réglage « Mix_music » s'applique donc sans code ici. Tout passe par pcall : une
-- erreur de musique ne doit jamais bloquer le reste du jeu.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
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
local WorldMode = require(script.Parent.Parent.ui.WorldMode)

local MusicController = {}

-- Période de décision : assez courte pour réagir à l'entrée dans une ville, assez longue pour rester léger.
local TICK = 0.5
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
local currentSound: Sound? = nil
local victoryUntil = -math.huge
local lastCombatSignal = -math.huge
-- Incrémenté à chaque changement : un démarrage différé devenu obsolète ne joue pas.
local generation = 0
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
	local continent = WorldMode.isContinent()
	local hostile, boss = nearbyMonsters(position)
	local cave = CaveAmbience.isInside({ x = position.X, y = position.Y, z = position.Z }, CavePlan)
	return {
		now = now,
		menu = menu,
		victory = now < victoryUntil,
		boss = boss,
		combat = hostile or now - lastCombatSignal < COMBAT_SIGNAL_WINDOW,
		inCave = cave,
		inTown = inTown(position, continent),
		night = DayNight.isNight(DayNight.clockTime(serverNow())),
		region = regionAt(position, continent),
	}
end

-- Fondu d'un son vers un volume. `onDone` s'exécute à la fin du fondu.
local function fade(sound: Sound, to: number, seconds: number, onDone: (() -> ())?)
	local tween = TweenService:Create(
		sound,
		TweenInfo.new(math.max(seconds, 0.01), Enum.EasingStyle.Linear),
		{ Volume = to }
	)
	if onDone then
		tween.Completed:Connect(onDone)
	end
	tween:Play()
end

local function stopSound(sound: Sound)
	sound:Stop()
	sound:Destroy()
end

-- Coupe la piste en cours en fondu, sans en lancer une autre.
local function fadeOutCurrent(seconds: number)
	local old = currentSound
	currentSound = nil
	if old then
		fade(old, 0, seconds, function()
			stopSound(old)
		end)
	end
end

local function routeSound(sound: Sound)
	local group = SoundService:FindFirstChild("Music")
	if group ~= nil and group:IsA("SoundGroup") then
		sound.SoundGroup = group
	end
	sound.Parent = SoundService
end

-- Lance la décision : fondu croisé avec la piste en cours, après le silence éventuel.
local function play(decision: MusicDirector.Decision)
	generation += 1
	local token = generation
	fadeOutCurrent(decision.fadeOut)

	local track = MusicData.tracks[decision.trackKey]
	-- Piste sans identifiant : rien à jouer, c'est le silence voulu tant que la musique n'est pas fournie.
	if track == nil or track.assetId == nil then
		return
	end
	local assetId = track.assetId

	local function begin()
		if token ~= generation or not enabled then
			return
		end
		local sound = Instance.new("Sound")
		sound.Name = decision.trackKey
		sound.SoundId = assetId
		-- Sound.Looped (et non Looping, propriété d'AudioPlayer).
		sound.Looped = decision.loop
		sound.Volume = 0
		routeSound(sound)
		sound:Play()
		currentSound = sound
		fade(sound, decision.volume, decision.fadeIn)
	end

	if decision.startAfter > 0 then
		task.delay(decision.startAfter, begin)
	else
		begin()
	end
end

local function step()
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

-- Arrêt complet : fondu de la piste en cours et oubli de l'état, pour repartir proprement.
local function stopAll()
	generation += 1
	currentKey = nil
	memory = MusicDirector.initial(os.clock())
	fadeOutCurrent(MusicData.tracks.musique_menu.fadeOut)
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
