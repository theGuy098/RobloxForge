--!strict
-- Choisit et applique le préréglage de qualité du client : ombres, rayons de soleil (via
-- l'attribut « QualiteEffets » lu par LightQualityController), cadence d'images. Il surveille les FPS
-- chaque seconde et descend ou remonte d'un cran (QualityProfile.adapt), sauf si le joueur a fixé un
-- préréglage. Purement local : rien n'est écrit vers le serveur ni dans les réglages du joueur.
--
-- Ce contrôleur ne remplace aucun autre contrôleur : les autres lisent ses accesseurs
-- (densityScale, particleScale…) ou s'abonnent à onChanged.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local QualityPresets = require(Shared.data.QualityPresets)
local QualityProfile = require(Shared.logic.QualityProfile)
local PerfMonitor = require(script.Parent.PerfMonitor)

-- Une mesure de FPS par seconde ; QualityProfile.adapt moyenne les 5 dernières.
local SAMPLE_PERIOD = 1
local HISTORY = 5
-- Marge sur la cadence visée : une image arrivant un peu tôt (gigue) ne doit pas être sautée.
local FRAME_TOLERANCE = 0.9
-- Taille de repli quand la caméra n'est pas encore prête : assez grande pour ne pas faire
-- passer l'appareil en « très bas » par erreur.
local FALLBACK_VIEWPORT_W = 1920
local FALLBACK_VIEWPORT_H = 1080

local QualityController = {}

local started = false
-- Tant que c'est vrai, la boucle d'échantillonnage tourne ; stop() la termine.
local running = false
local applied = false
local mobile = false
-- Avant start(), le préréglage « bas » sert de valeur prudente.
local currentId = "bas"
local userChoice = "auto"
local state = QualityProfile.newState(false)
local history: { number } = {}
local listeners: { (string, any) -> () } = {}
local lastFrameAt = -math.huge

-- Vrai sur un téléphone ou une tablette : l'entrée préférée est tactile, ou la plateforme est
-- iOS / Android. L'API de plateforme est lue sous pcall : en cas d'absence, on se fie à l'entrée.
local function isMobileDevice(): boolean
	if UserInputService.PreferredInput == Enum.PreferredInput.Touch then
		return true
	end
	local ok, platform = pcall(function()
		return (UserInputService :: any):GetPlatform()
	end)
	if not ok or typeof(platform) ~= "EnumItem" then
		return false
	end
	return platform.Name == "IOS" or platform.Name == "Android"
end

local function viewport(): (number, number)
	local camera = Workspace.CurrentCamera
	if camera ~= nil then
		local size = camera.ViewportSize
		if size.X > 0 and size.Y > 0 then
			return size.X, size.Y
		end
	end
	return FALLBACK_VIEWPORT_W, FALLBACK_VIEWPORT_H
end

-- Typé `any` : le champ `memoryMb` de QualityProfile.DeviceInfo n'est pas fourni ici, faute
-- d'API de mémoire sûre dans ce projet.
local function deviceInfo(): any
	local width, height = viewport()
	return {
		touch = mobile,
		screenW = width,
		screenH = height,
		avgFps = PerfMonitor.fps(),
		userChoice = userChoice,
	}
end

-- Pose l'attribut lu par LightQualityController : « basse » coupe les rayons de soleil et allège le
-- bloom. Il n'est réécrit que si la valeur change, pour ne pas déclencher ses écouteurs inutilement.
local function syncEffectsAttribute(sunRays: boolean)
	local player = Players.LocalPlayer
	if player == nil then
		return
	end
	local value = if sunRays then "haute" else "basse"
	if player:GetAttribute("QualiteEffets") ~= value then
		player:SetAttribute("QualiteEffets", value)
	end
end

local function setPreset(id: string)
	if applied and id == currentId then
		return
	end
	applied = true
	currentId = id
	local preset = QualityPresets.byId[id]
	Lighting.GlobalShadows = preset.shadows
	syncEffectsAttribute(preset.sunRays)
	for _, listener in listeners do
		local ok, err = pcall(listener :: any, id, preset)
		if not ok then
			warn(`[RobloxForge] réglage qualité : {err}`)
		end
	end
end

-- Boucle d'échantillonnage : une mesure par seconde, puis décision si le choix est automatique.
local function sampleLoop()
	while running do
		task.wait(SAMPLE_PERIOD)
		local fps = PerfMonitor.fps()
		if fps ~= nil then
			table.insert(history, fps)
			if #history > HISTORY then
				table.remove(history, 1)
			end
		end
		if userChoice == "auto" then
			local nextId, nextState = QualityProfile.adapt(currentId, history, os.clock(), state)
			state = nextState
			if nextId ~= currentId then
				setPreset(nextId)
			end
		end
	end
end

-- Détecte l'appareil, applique le préréglage et lance la mesure des FPS. Sans effet au second appel.
function QualityController.start()
	if started then
		return
	end
	started = true
	running = true
	mobile = isMobileDevice()
	state = QualityProfile.newState(mobile)
	PerfMonitor.start()
	setPreset(QualityProfile.detect(deviceInfo()))
	task.spawn(sampleLoop)
end

-- Choix du joueur : « auto » ou un identifiant de préréglage. Un choix explicite désactive
-- l'adaptation automatique ; « auto » détecte à nouveau l'appareil.
function QualityController.setUserChoice(choice: string)
	if choice ~= "auto" and not QualityProfile.isPreset(choice) then
		warn(`[RobloxForge] préréglage de qualité inconnu : {choice}`)
		return
	end
	userChoice = choice
	if not started then
		return
	end
	if choice == "auto" then
		state = QualityProfile.newState(mobile)
		setPreset(QualityProfile.detect(deviceInfo()))
	else
		setPreset(choice)
	end
end

-- Arrête la mesure des FPS et l'adaptation automatique (définitif). Le préréglage courant reste appliqué.
function QualityController.stop()
	running = false
	PerfMonitor.stop()
end

function QualityController.current(): string
	return currentId
end

function QualityController.preset(): any
	return QualityPresets.byId[currentId]
end

function QualityController.densityScale(): number
	return QualityPresets.byId[currentId].densityScale
end

function QualityController.particleScale(): number
	return QualityPresets.byId[currentId].particleScale
end

function QualityController.maxNpcAnimated(): number
	return QualityPresets.byId[currentId].maxNpcAnimated
end

function QualityController.maxVfxSimultaneous(): number
	return QualityPresets.byId[currentId].maxVfxSimultaneous
end

-- Abonne `listener(id, preset)` aux changements. Il est appelé aussitôt avec le préréglage courant
-- si celui-ci est déjà appliqué. Renvoie la fonction qui désabonne.
function QualityController.onChanged(listener: (string, any) -> ()): () -> ()
	table.insert(listeners, listener)
	if applied then
		local ok, err = pcall(listener :: any, currentId, QualityPresets.byId[currentId])
		if not ok then
			warn(`[RobloxForge] réglage qualité : {err}`)
		end
	end
	return function()
		local index = table.find(listeners, listener)
		if index ~= nil then
			table.remove(listeners, index)
		end
	end
end

-- Vrai quand l'image courante doit être sautée pour respecter le plafond d'images par seconde du
-- préréglage. Les autres contrôleurs espacent leurs mises à jour d'après ce résultat. À appeler une
-- seule fois par image, par un seul appelant, sinon le compte des images sautées est faussé.
function QualityController.shouldSkipFrame(): boolean
	local cap = QualityPresets.byId[currentId].fpsCap
	if cap == nil then
		return false
	end
	local now = os.clock()
	if now - lastFrameAt < (1 / cap) * FRAME_TOLERANCE then
		return true
	end
	lastFrameAt = now
	return false
end

return QualityController
