--!strict
-- Relais des émotes, phrases toutes faites et gestes d'ouverture vers les joueurs proches. Le client n'envoie qu'un
-- identifiant ; il est vérifié ici (connu, cadence). Aucun effet sur le jeu. Rien tant que `start` n'est pas appelé.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AnimVieData = require(Shared.data.AnimVieData)
local EmoteData = require(Shared.data.EmoteData)
local GestureData = require(Shared.data.GestureData)
local GestureTimeline = require(Shared.logic.GestureTimeline)
local MarqueDessin = require(Shared.logic.MarqueDessin)
local ServerConfig = require(Shared.data.ServerConfig)
local RemoteService = require(script.Parent.Parent.remotes.RemoteService)

local GestureService = {}

-- Au-delà, un geste ne se voit pas : inutile de l'envoyer.
local RANGE = 120

-- Drapeau `marqueAvantBras` : chacun voit la marque des autres grandir. Le niveau change rarement : un relevé suffit.
local PALIER_ATTRIBUTE = "PalierMarque"
local PALIER_PERIOD = 5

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
		-- Un geste gagné (maîtrise d'arme) : seulement pour qui le serveur l'a accordé.
		if EmoteData.gagnes[id] ~= nil and player:GetAttribute("Geste_" .. id) ~= true then
			return
		end
		last[player] = now
	end
	GestureService.show(player, id)
end

-- Pose sur chaque joueur le dessin de sa marque (1 à 6), et rien d'autre de son profil.
local function watchMarks()
	local DataService = require(script.Parent.Parent.persistence.DataService)
	while true do
		for _, player in Players:GetPlayers() do
			local data = DataService.get(player)
			if data ~= nil then
				local palier = MarqueDessin.palier(data.level)
				if player:GetAttribute(PALIER_ATTRIBUTE) ~= palier then
					player:SetAttribute(PALIER_ATTRIBUTE, palier)
				end
			end
		end
		task.wait(PALIER_PERIOD)
	end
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
	if (ServerConfig.features :: any).maitriseArmes == true then
		for id in EmoteData.gagnes do
			known[id] = true
		end
	end
	if (ServerConfig.features :: any).gestesVie == true then
		for id in AnimVieData.gestes do
			known["vie_" .. id] = true
		end
		-- Le corps tombé reste entier : chaque client joue la chute (GesteVieController).
		local function entier(player: Player)
			player.CharacterAdded:Connect(function(character: Model)
				local humanoid = character:WaitForChild("Humanoid", 10)
				if humanoid ~= nil and humanoid:IsA("Humanoid") then
					humanoid.BreakJointsOnDeath = false
				end
			end)
		end
		Players.PlayerAdded:Connect(entier)
		for _, player in Players:GetPlayers() do
			entier(player)
		end
	end
	RemoteService.on("PlayGesture", relay)
	if (ServerConfig.features :: any).marqueAvantBras == true then
		task.spawn(watchMarks)
	end
	Players.PlayerRemoving:Connect(function(player: Player)
		last[player] = nil
	end)
end

return GestureService
