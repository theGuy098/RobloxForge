--!strict
-- Contrôleur client de la quête principale et du tutoriel. Il écoute QuestState, garde le dernier état
-- reçu et prévient les abonnés. Aucune interface ici : le HUD s'abonne. Il n'envoie que des intentions
-- (passer le tutoriel, choisir la quête suivie) ; le serveur valide tout, et ce contrôleur ne valide
-- jamais une étape. Toute écoute, tout envoi et tout abonné passent par pcall.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RemoteClient = require(script.Parent.RemoteClient)
local ServerConfig = require(ReplicatedStorage:WaitForChild("Shared").data.ServerConfig)

local QuestController = {}

local started = false
local listening: RBXScriptConnection? = nil
local state: any = nil
local nextSubscriberId = 0
local subscribers: { [number]: (any) -> () } = {}

-- Vérifie la forme minimale d'un QuestState reçu. Une charge inattendue est ignorée.
local function isView(value: any): boolean
	return typeof(value) == "table"
		and typeof(value.tutorial) == "table"
		and typeof(value.messages) == "table"
end

-- Appelle chaque abonné séparément : un abonné fautif ne doit pas empêcher les autres d'être prévenus.
local function dispatch(view: any)
	for _, callback in subscribers do
		local ok, err = pcall(function()
			callback(view)
		end)
		if not ok then
			warn("[RobloxForge] QuestController : abonné en erreur : " .. tostring(err))
		end
	end
end

local function onState(payload: any)
	if not isView(payload) then
		return
	end
	state = payload
	dispatch(payload)
end

-- Gestes d'interface que le serveur ne voit pas (caméra tournée, inventaire ouvert, carte ouverte). Chacun est
-- signalé au tutoriel par TutorialSignal, au plus une fois toutes les SIGNAL_COOLDOWN secondes ; le serveur valide
-- le nom, limite la fréquence et ne leur attache aucune récompense propre.
local SIGNAL_COOLDOWN = 20
local CAMERA_TURN_DEGREES = 15
local lastSignal: { [string]: number } = {}
local gestureConnections: { RBXScriptConnection } = {}

local function signal(name: string)
	local now = os.clock()
	local last = lastSignal[name]
	if last ~= nil and now - last < SIGNAL_COOLDOWN then
		return
	end
	lastSignal[name] = now
	pcall(RemoteClient.fire, "TutorialSignal", name)
end

local function watchMap(gui: Instance)
	if gui:IsA("GuiObject") and gui.Name == "Expanded" then
		if gui.Visible then
			signal("mapOpened")
		end
		table.insert(
			gestureConnections,
			gui:GetPropertyChangedSignal("Visible"):Connect(function()
				if gui.Visible then
					signal("mapOpened")
				end
			end)
		)
	end
end

local function watchGestures()
	-- Caméra : un tour d'au moins CAMERA_TURN_DEGREES depuis la dernière direction de référence.
	local anchor: Vector3? = nil
	local threshold = math.cos(math.rad(CAMERA_TURN_DEGREES))
	table.insert(
		gestureConnections,
		RunService.Heartbeat:Connect(function()
			local camera = workspace.CurrentCamera
			if camera == nil then
				return
			end
			local look = camera.CFrame.LookVector
			if anchor == nil then
				anchor = look
			elseif anchor:Dot(look) < threshold then
				anchor = look
				signal("cameraMoved")
			end
		end)
	)
	-- Drapeau `histoireSecours` : hors de l'ancien monde, la grande carte est CartePage (le cadre « Expanded » n'existe
	-- pas), sans quoi l'étape « Ouvrir la carte » du tutoriel ne se validait jamais.
	if
		(ServerConfig.features :: any).histoireSecours == true
		and not ServerConfig.profiles[ServerConfig.profile].oldWorld
	then
		local found, CartePage = pcall(function()
			return require((script.Parent.Parent :: any).ui.CartePage) :: any
		end)
		if found then
			table.insert(
				gestureConnections,
				RunService.Heartbeat:Connect(function()
					if CartePage.estOuverte() then
						signal("mapOpened")
					end
				end)
			)
		end
	end
	-- Inventaire : la page « inventory » du gestionnaire de pages.
	local ok, PageManager = pcall(function()
		return require((script.Parent.Parent :: any).ui.PageManager) :: any
	end)
	if ok then
		pcall(function()
			PageManager.onChange(function(id: string?)
				if id == "inventory" then
					signal("inventoryOpened")
				end
			end)
		end)
	end
	-- Carte : le cadre « Expanded » de la minimap, quand il devient visible.
	local player = Players.LocalPlayer
	local playerGui = player and player:FindFirstChildOfClass("PlayerGui")
	if playerGui ~= nil then
		for _, item in playerGui:GetDescendants() do
			watchMap(item)
		end
		table.insert(gestureConnections, playerGui.DescendantAdded:Connect(watchMap))
	end
end

-- Démarre l'écoute de QuestState. Sans effet si elle est déjà active.
function QuestController.start()
	if started then
		return
	end
	started = true
	local ok, connection = pcall(function()
		return RemoteClient.listen("QuestState", onState)
	end)
	if ok then
		listening = connection
	else
		warn("[RobloxForge] QuestController : écoute impossible : " .. tostring(connection))
	end
	local watched, problem = pcall(function(): any
		watchGestures()
		return nil
	end)
	if not watched then
		warn("[RobloxForge] QuestController : gestes non suivis : " .. tostring(problem))
	end
end

-- Dernier état reçu, ou nil tant que le serveur n'a rien envoyé.
function QuestController.getState(): any
	return state
end

-- Abonne une fonction aux changements. Renvoie la fonction qui annule l'abonnement.
function QuestController.onChanged(callback: (any) -> ()): () -> ()
	nextSubscriberId += 1
	local id = nextSubscriberId
	subscribers[id] = callback
	return function()
		subscribers[id] = nil
	end
end

-- Journal complet reçu (toutes les quêtes connues du serveur). Compatibilité : un état sans `journal`
-- (ancienne version du serveur) donne simplement une liste vide.
function QuestController.getJournal(): { any }
	if state ~= nil and typeof(state.journal) == "table" then
		return state.journal
	end
	return {}
end

-- Identifiant de la quête suivie, ou nil si rien n'est suivi ou si le serveur ne le transmet pas.
function QuestController.getTrackedId(): string?
	if state ~= nil and typeof(state.trackedId) == "string" then
		return state.trackedId
	end
	return nil
end

-- Demande de passer l'étape en cours (« step ») ou tout le tutoriel (« tutorial »).
function QuestController.skipTutorial(choice: string): boolean
	local ok, sent = pcall(RemoteClient.fire, "TutorialSkip", choice)
	return ok and sent == true
end

-- Suit une quête du journal (identifiant), ou ne suit plus rien avec une chaîne vide.
function QuestController.track(questId: string): boolean
	local ok, sent = pcall(RemoteClient.fire, "QuestTrack", questId)
	return ok and sent == true
end

-- Coupe l'écoute du remote. Le contrôleur peut être redémarré ensuite.
function QuestController.stop()
	if listening ~= nil then
		pcall(function()
			listening:Disconnect()
		end)
		listening = nil
	end
	for _, connection in gestureConnections do
		connection:Disconnect()
	end
	table.clear(gestureConnections)
	started = false
end

return QuestController
