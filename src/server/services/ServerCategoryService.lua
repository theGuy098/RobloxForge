--!strict
-- Catégorie (Cercle) du serveur et affectation des joueurs.
-- Le premier joueur d'un serveur vide fixe sa catégorie. Un joueur d'une autre catégorie est redirigé
-- vers un serveur de sa catégorie (annuaire dans MemoryStore) ou vers un nouveau serveur réservé.
-- En cas d'erreur MemoryStore/Téléportation, le joueur reste sur place : on ne perd jamais un joueur.

local MemoryStoreService = game:GetService("MemoryStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ServerAssignment = require(Shared.logic.ServerAssignment)
local ServerConfig = require(Shared.data.ServerConfig)
local AuditLog = require(script.Parent.AuditLog)
local NomMagasin = require(script.Parent.Parent.persistence.NomMagasin)

type PlayerData = {
	level: number,
	matchmaking: { equipmentScore: number, questScore: number, category: string },
}

local config = ServerConfig.matchmaking

local ServerCategoryService = {}

local serverCategory: string? = nil
local listingMap: MemoryStoreSortedMap? = nil

function ServerCategoryService.category(): string?
	return serverCategory
end

local function publish()
	local map = listingMap
	local category = serverCategory
	-- En Studio, JobId est vide : il n'y a aucun serveur à inscrire dans l'annuaire.
	if map == nil or category == nil or game.JobId == "" then
		return
	end
	local count = #Players:GetPlayers()
	local ok, err = pcall(function()
		map:SetAsync(
			game.JobId,
			{ category = category, players = count },
			config.listingTtlSeconds,
			count
		)
	end)
	if not ok then
		AuditLog.record("listing_publish_failed", { error = tostring(err) }, "warn")
	end
end

local function fetchListings(): { ServerAssignment.Listing }
	local listings: { ServerAssignment.Listing } = {}
	local map = listingMap
	if map == nil then
		return listings
	end
	local ok, items = pcall(function()
		return map:GetRangeAsync(Enum.SortDirection.Descending, 200)
	end)
	if not ok then
		AuditLog.record("listing_fetch_failed", { error = tostring(items) }, "warn")
		return listings
	end
	for _, item in items do
		if item.key ~= game.JobId and type(item.value) == "table" then
			table.insert(listings, {
				jobId = item.key,
				category = tostring(item.value.category),
				players = tonumber(item.value.players) or 0,
			})
		end
	end
	return listings
end

local function redirect(player: Player, decision: ServerAssignment.Decision, category: string)
	local options = Instance.new("TeleportOptions")
	options:SetTeleportData({ category = category })
	local ok, err = pcall(function()
		if decision.action == "join" and decision.jobId ~= nil then
			options.ServerInstanceId = decision.jobId
		else
			-- Les définitions de types de luau-lsp sont en retard sur cette propriété de l'API Roblox.
			(options :: any).ReservedServerAccessCode = TeleportService:ReserveServer(game.PlaceId)
		end
		TeleportService:TeleportAsync(game.PlaceId, { player }, options)
	end)
	if not ok then
		AuditLog.record(
			"redirect_failed",
			{ userId = player.UserId, error = tostring(err) },
			"warn"
		)
	end
end

-- À appeler quand les données du joueur sont chargées.
function ServerCategoryService.assess(player: Player, data: PlayerData)
	local mm = data.matchmaking
	local index = ServerAssignment.powerIndex(config, data.level, mm.equipmentScore, mm.questScore)
	local category = ServerAssignment.categoryFor(config, index, mm.category)
	mm.category = category

	if serverCategory == nil then
		serverCategory = category
		publish()
		AuditLog.record("server_category_set", { category = category })
		return
	end

	local decision = ServerAssignment.decide(config, category, serverCategory, fetchListings())
	if decision.action == "stay" then
		return
	end
	AuditLog.record("category_mismatch", {
		userId = player.UserId,
		playerCategory = category,
		serverCategory = serverCategory,
		action = decision.action,
	})
	if RunService:IsStudio() then
		-- La téléportation n'existe pas en Studio : on journalise seulement.
		return
	end
	redirect(player, decision, category)
end

function ServerCategoryService.playerLeft(_: Player)
	-- Dernier joueur sur le point de partir : le serveur redevient libre de choisir sa catégorie.
	if #Players:GetPlayers() <= 1 then
		serverCategory = nil
		local map = listingMap
		if map ~= nil then
			pcall(function()
				map:RemoveAsync(game.JobId)
			end)
		end
	end
end

function ServerCategoryService.start()
	local ok, map = pcall(function()
		return MemoryStoreService:GetSortedMap(NomMagasin(config.mapName))
	end)
	if ok then
		listingMap = map
	else
		AuditLog.record("listing_unavailable", { error = tostring(map) }, "warn")
	end

	task.spawn(function()
		while true do
			publish()
			task.wait(config.listingRefreshSeconds)
		end
	end)

	game:BindToClose(function()
		local current = listingMap
		if current ~= nil then
			pcall(function()
				current:RemoveAsync(game.JobId)
			end)
		end
	end)
end

return ServerCategoryService
