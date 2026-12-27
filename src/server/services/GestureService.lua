--!strict
-- Relais des émotes, phrases toutes faites et gestes d'ouverture vers les joueurs proches. Le client n'envoie qu'un
-- identifiant ; il est vérifié ici (connu, cadence). Aucun effet sur le jeu. Rien tant que `start` n'est pas appelé.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local EmoteData = require(Shared.data.EmoteData)
local GestureData = require(Shared.data.GestureData)
local GestureTimeline = require(Shared.logic.GestureTimeline)
local RemoteService = require(script.Parent.Parent.remotes.RemoteService)

local GestureService = {}

-- Au-delà, un geste ne se voit pas : inutile de l'envoyer.
local RANGE = 120

local started = false
local known: { [string]: any } = {}
local last: { [Player]: number } = {}

local function rootOf(player: Player): BasePart?
	local character = player.Character
	return if character then character.PrimaryPart else nil
end

-- Montre un geste aux joueurs proches. Pour un geste décidé par le serveur (la forge), aucune demande du client n'est
-- nécessaire ; `id` : geste connu des clients, ou « stop ».
function GestureService.show(player: Player, id: string)
	local root = rootOf(player)
	if root == nil then
		return
	end
	for _, other in Players:GetPlayers() do
		local at = if other ~= player then rootOf(other) else nil
		if at ~= nil and (at.Position - root.Position).Magnitude < RANGE then
			RemoteService.push(other, "GesturePlayed", { userId = player.UserId, id = id })
		end
	end
end

local function relay(player: Player, id: string)
	-- « stop » passe toujours : la cadence du remote suffit.
	if id ~= "stop" then
		local now = os.clock()
		if not GestureTimeline.canRelay(id, known, now, last[player]) then
			return
		end
		last[player] = now
	end
	GestureService.show(player, id)
end

function GestureService.start()
	if started then
		return
	end
	started = true
	for id in GestureData.gestures do
		known[id] = true
	end
	for id in EmoteData.emotes do
		known[id] = true
	end
	for _, phrase in EmoteData.phrases do
		known[phrase.id] = true
	end
	RemoteService.on("PlayGesture", relay)
	Players.PlayerRemoving:Connect(function(player: Player)
		last[player] = nil
	end)
end

return GestureService
