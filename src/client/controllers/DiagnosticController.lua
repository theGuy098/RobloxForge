--!strict
-- Collecte les diagnostics du client pour un joueur sur téléphone, qui ne peut pas lire la fenêtre
-- Output de Studio. Il garde les avertissements et erreurs récents dans un tampon borné, relève les
-- statistiques (FPS, mémoire, qualité, zone, position) à la demande, et envoie les erreurs client au
-- serveur (ReportClientError) pour la télémétrie.
--
-- Ce contrôleur ne rend rien : c'est DiagnosticOverlay qui affiche. Il ne fait aucune écriture dans le
-- jeu, et ne rapporte jamais ses propres erreurs.

local Players = game:GetService("Players")
local LogService = game:GetService("LogService")
local ScriptContext = game:GetService("ScriptContext")
-- Typé `any` : Stats n'est pas exposé dans les types Roblox utilisés par ce projet.
local Stats: any = game:GetService("Stats")

local QualityController = require(script.Parent.QualityController)
local PerfMonitor = require(script.Parent.PerfMonitor)
local RemoteClient = require(script.Parent.RemoteClient)

export type Entry = {
	level: string,
	message: string,
	trace: string,
	time: number,
}

export type Position = { x: number, y: number, z: number }

export type Snapshot = {
	fps: number?,
	memoryMb: number?,
	quality: string?,
	zone: string?,
	position: Position?,
}

-- Nombre d'entrées gardées pour l'affichage. Au-delà, les plus anciennes sortent du tampon.
local BUFFER_CAPACITY = 200
-- Un envoi au serveur au plus par seconde ; le serveur applique aussi son propre débit.
local REPORT_PERIOD = 1
-- Plafond de la file d'envoi : au-delà, les erreurs ne sont plus transmises (elles restent affichées).
local REPORT_QUEUE_MAX = 20
-- Plafond de messages distincts transmis pendant la session, pour borner la mémoire et le trafic.
local REPORTED_MAX = 200
-- Limites du remote ReportClientError : 300 octets pour le message, 800 pour la trace.
local MAX_MESSAGE_BYTES = 300
local MAX_TRACE_BYTES = 800
-- Une même erreur peut arriver par ScriptContext.Error puis par LogService : on n'en garde qu'une.
local DUPLICATE_WINDOW = 1
local RECENT_MAX = 10
local REPORT_EVENT = "ReportClientError"
local PREFIX = "[RobloxForge]"

local DiagnosticController = {}

local started = false
-- Tant que c'est vrai, la boucle d'envoi tourne ; stop() le coupe et libère les connexions.
local running = false
local connections: { RBXScriptConnection } = {}
local sending = false
-- Vrai pendant qu'un envoi au serveur est en cours : les messages qui arrivent à ce moment ne sont pas
-- rapportés, pour qu'une erreur déclenchée par l'envoi lui-même ne reparte pas vers le serveur.
local reporting = false
local entries: { Entry } = {}
local pending: { { message: string, trace: string } } = {}
local reported: { [string]: boolean } = {}
local reportedCount = 0
local recent: { { message: string, time: number, fromScript: boolean } } = {}

-- Coupe un texte à `maxBytes` octets sans couper un caractère UTF-8 en deux.
local function cutBytes(text: string, maxBytes: number): string
	if #text <= maxBytes then
		return text
	end
	local cut = maxBytes
	-- Un octet de continuation (10xxxxxx) juste après la coupe signifie qu'elle tombe au milieu d'un
	-- caractère : on recule jusqu'au début de ce caractère.
	while cut > 0 do
		local nextByte = string.byte(text, cut + 1)
		if nextByte == nil or nextByte < 0x80 or nextByte >= 0xC0 then
			break
		end
		cut -= 1
	end
	return string.sub(text, 1, cut)
end

local function pushEntry(level: string, message: string, trace: string)
	table.insert(entries, { level = level, message = message, trace = trace, time = os.clock() })
	if #entries > BUFFER_CAPACITY then
		table.remove(entries, 1)
	end
end

-- Vrai si ce message reprend une erreur déjà reçue par l'autre canal (ScriptContext ou LogService)
-- dans la dernière seconde.
local function isDuplicate(message: string, fromScript: boolean): boolean
	local now = os.clock()
	for _, seen in recent do
		if
			seen.fromScript ~= fromScript
			and seen.message ~= ""
			and now - seen.time <= DUPLICATE_WINDOW
		then
			if
				string.find(message, seen.message, 1, true) ~= nil
				or string.find(seen.message, message, 1, true) ~= nil
			then
				return true
			end
		end
	end
	return false
end

local function rememberRecent(message: string, fromScript: boolean)
	table.insert(recent, { message = message, time = os.clock(), fromScript = fromScript })
	if #recent > RECENT_MAX then
		table.remove(recent, 1)
	end
end

-- Met l'erreur en file pour le serveur. Chaque message distinct n'est transmis qu'une fois par session.
local function queueReport(message: string, trace: string)
	if
		reported[message] ~= nil
		or reportedCount >= REPORTED_MAX
		or #pending >= REPORT_QUEUE_MAX
	then
		return
	end
	reported[message] = true
	reportedCount += 1
	table.insert(pending, {
		message = cutBytes(message, MAX_MESSAGE_BYTES),
		trace = cutBytes(trace, MAX_TRACE_BYTES),
	})
end

local function recordError(message: string, trace: string, fromScript: boolean)
	if reporting then
		return
	end
	if isDuplicate(message, fromScript) then
		return
	end
	rememberRecent(message, fromScript)
	pushEntry("E", message, trace)
	queueReport(message, trace)
end

-- LogService.MessageOut : erreurs, avertissements, et messages « [RobloxForge] » imprimés.
local function onMessageOut(message: string, messageType: Enum.MessageType)
	if reporting or type(message) ~= "string" then
		return
	end
	if messageType == Enum.MessageType.MessageError then
		recordError(message, "", false)
	elseif messageType == Enum.MessageType.MessageWarning then
		pushEntry("W", message, "")
	elseif
		messageType == Enum.MessageType.MessageOutput
		and string.sub(message, 1, #PREFIX) == PREFIX
	then
		pushEntry("I", message, "")
	end
end

-- ScriptContext.Error : erreur d'exécution d'un script côté client, avec sa pile.
local function onScriptError(message: string, trace: string?, _errorScript: Instance?)
	if reporting or type(message) ~= "string" then
		return
	end
	recordError(message, if type(trace) == "string" then trace else "", true)
end

-- Envoie une erreur de la file au serveur. Pas d'envoi tant qu'un envoi précédent n'est pas terminé.
local function sendOne()
	if sending then
		return
	end
	local item = table.remove(pending, 1)
	if item == nil then
		return
	end
	sending = true
	reporting = true
	-- Une erreur de transmission ne doit pas arrêter la boucle : elle est simplement ignorée.
	pcall(RemoteClient.fire, REPORT_EVENT, item.message, item.trace)
	reporting = false
	sending = false
end

local function reportLoop()
	while running do
		task.wait(REPORT_PERIOD)
		sendOne()
	end
end

local function readMemoryMb(): number?
	local ok, value = pcall(function()
		return Stats:GetTotalMemoryUsageMb()
	end)
	if ok and type(value) == "number" then
		return value
	end
	return nil
end

local function readQuality(): string?
	local ok, value = pcall(QualityController.current)
	if ok and type(value) == "string" then
		return value
	end
	return nil
end

local function readFps(): number?
	local ok, value = pcall(PerfMonitor.fps)
	if ok and type(value) == "number" then
		return value
	end
	return nil
end

-- ZoneTitle ne publie pas la zone courante : on lit le texte de son petit intitulé, qui est
-- le premier TextLabel de son interface. Si cette structure change, la zone affiche « ? ».
local function readZone(): string?
	local player = Players.LocalPlayer
	if player == nil then
		return nil
	end
	local playerGui: any = player:FindFirstChildOfClass("PlayerGui")
	local zoneGui: any = if playerGui ~= nil then playerGui:FindFirstChild("ZoneTitle") else nil
	local label: any = if zoneGui ~= nil then zoneGui:FindFirstChildWhichIsA("TextLabel") else nil
	if label == nil or label.Text == "" then
		return nil
	end
	return label.Text
end

local function readPosition(): Position?
	local player = Players.LocalPlayer
	local character = if player ~= nil then player.Character else nil
	local root = if character ~= nil then character:FindFirstChild("HumanoidRootPart") else nil
	if root == nil or not root:IsA("BasePart") then
		return nil
	end
	local position = root.Position
	return { x = position.X, y = position.Y, z = position.Z }
end

-- Démarre la collecte. Sans effet au second appel. À appeler en premier, pour capter les erreurs des
-- autres contrôleurs ; chaque connexion est protégée, un échec ne bloque pas le reste du démarrage.
function DiagnosticController.start()
	if started then
		return
	end
	started = true
	running = true
	pcall(function()
		table.insert(connections, LogService.MessageOut:Connect(onMessageOut))
	end)
	pcall(function()
		table.insert(connections, ScriptContext.Error:Connect(onScriptError))
	end)
	-- Sans effet si la mesure de FPS tourne déjà (QualityController la démarre aussi).
	pcall(PerfMonitor.start)
	task.spawn(reportLoop)
end

-- Arrête la collecte : déconnecte les écouteurs de journal et termine la boucle d'envoi. Définitif : start() reste sans effet ensuite.
function DiagnosticController.stop()
	running = false
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
end

-- Statistiques courantes. Chaque champ peut être nil si sa source n'est pas prête ; la fonction ne lève
-- jamais d'erreur.
function DiagnosticController.snapshot(): Snapshot
	return {
		fps = readFps(),
		memoryMb = readMemoryMb(),
		quality = readQuality(),
		zone = readZone(),
		position = readPosition(),
	}
end

-- Copie des entrées du tampon, de la plus ancienne à la plus récente. Modifier la copie ne touche pas
-- au tampon.
function DiagnosticController.entries(): { Entry }
	local copy: { Entry } = {}
	for _, entry in entries do
		table.insert(copy, table.clone(entry))
	end
	return copy
end

-- Vide le tampon affiché. Les erreurs déjà transmises au serveur restent comptées une seule fois.
function DiagnosticController.clear()
	entries = {}
end

return DiagnosticController
