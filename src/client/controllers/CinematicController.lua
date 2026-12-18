--!strict
-- Contrôleur client des cinématiques : reçoit l'ordre de lecture du serveur (remote CinematicPlay),
-- vérifie l'identifiant, joue via CinematicPlayer et signale la fin au serveur (remote CinematicSeen).
-- Il ne démarre jamais rien de lui-même. La caméra revient toujours au joueur : si la lecture échoue,
-- on l'arrête et on remet la caméra en mode normal. Activé par ServerConfig.features.cinematics
-- (voir docs/cinematiques_integration.md).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CinematicFlow = require(Shared.logic.CinematicFlow)
local CinematicPlayer = require(script.Parent.CinematicPlayer)
local RemoteClient = require(script.Parent.RemoteClient)

local CinematicController = {}

local localPlayer = Players.LocalPlayer
local started = false

-- Position de repli quand le serveur ne fournit pas d'ancre valable : la racine du personnage.
-- L'origine sert en dernier recours, pour que la lecture reste possible même sans personnage.
local function fallbackAnchor(): Vector3
	local character = localPlayer.Character
	local root = if character ~= nil then character:FindFirstChild("HumanoidRootPart") else nil
	if root ~= nil and root:IsA("BasePart") then
		return root.Position
	end
	return Vector3.zero
end

-- Remet la caméra en mode normal si une erreur l'a laissée en Scriptable sans lecture en cours.
-- Tout l'accès passe par pcall : la caméra ne doit jamais rester bloquée à cause de ce contrôleur.
local function restoreCamera()
	pcall(function()
		local camera = Workspace.CurrentCamera
		if camera == nil then
			return
		end
		local playing = CinematicPlayer.isPlaying()
		if CinematicFlow.needsCameraRestore(camera.CameraType.Name, playing) then
			camera.CameraType = Enum.CameraType.Custom
		end
	end)
end

-- Callback de fin : la cinématique est marquée vue côté serveur, qu'elle ait été regardée ou passée.
local function finishedCallback(id: string): () -> ()
	return function()
		RemoteClient.fire("CinematicSeen", id)
	end
end

local function onPlay(payload: any)
	if type(payload) ~= "table" then
		warn("[RobloxForge] CinematicController : ordre de lecture mal formé")
		return
	end
	local id = payload.id
	if not CinematicFlow.isKnown(id) then
		warn(`[RobloxForge] CinematicController : cinématique inconnue ignorée : {tostring(id)}`)
		return
	end
	local anchor = if typeof(payload.anchor) == "Vector3" then payload.anchor else fallbackAnchor()
	local yaw = if type(payload.yaw) == "number" then payload.yaw else 0
	local context = CinematicFlow.parseContext(payload.context)

	-- Une erreur ici ne doit ni bloquer le jeu ni laisser la caméra figée.
	local ok, message = pcall(CinematicPlayer.play, id, anchor, yaw, finishedCallback(id), context)
	if not ok then
		warn(`[RobloxForge] cinématique {id} : {tostring(message)}`)
		pcall(CinematicPlayer.skip)
		restoreCamera()
	end
end

function CinematicController.start()
	if started then
		return
	end
	started = true
	local connection = RemoteClient.listen("CinematicPlay", onPlay)
	if connection == nil then
		warn("[RobloxForge] CinematicController : remote CinematicPlay absent, aucune cinématique")
	end
end

return CinematicController
