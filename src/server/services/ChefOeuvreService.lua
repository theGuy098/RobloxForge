--!strict
-- Chefs-d'œuvre de forge (drapeau `chefsOeuvre`, éteint). Le serveur vérifie la pièce, prend les matériaux et les
-- écus, puis marque l'objet. Aucun pari. L'arme tenue qui est un chef-d'œuvre scintille. NON VÉRIFIÉ EN STUDIO.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Data = require(Shared.data.ChefOeuvreData)
local MaterialData = require(Shared.data.MaterialData)
local ServerConfig = require(Shared.data.ServerConfig)
local Logic = require(Shared.logic.ChefOeuvre)
local DataService = require(script.Parent.Parent.persistence.DataService)
local ForgeService = require(script.Parent.ForgeService)
local GestureService = require(script.Parent.GestureService)
local TradeGel = require(script.Parent.TradeGel)
local RemoteService = require(script.Parent.Parent.remotes.RemoteService)

local ChefOeuvreService = {}

local SPARKLE = "ChefOeuvreEclat"
local started = false

local function rarityOf(id: string): string?
	local material = MaterialData.byId[id]
	return material and material.rarity
end

local function apply(player: Player)
	local data: any = DataService.get(player)
	local character = player.Character
	if data == nil or character == nil then
		return
	end
	local item = data.equippedWeaponId and data.items[data.equippedWeaponId]
	local rank = item and item.chef
	character:SetAttribute(Data.auraAttribute, rank)
	pcall(function()
		local root = character:FindFirstChild("HumanoidRootPart")
		local old = root and root:FindFirstChild(SPARKLE)
		if old ~= nil then
			old:Destroy()
		end
		if root ~= nil and rank ~= nil then
			local sparkle = Instance.new("Sparkles")
			sparkle.Name = SPARKLE
			sparkle.Parent = root
		end
	end)
end

local function view(player: Player, reason: string?): any
	local data: any = DataService.get(player)
	if data == nil then
		return { ok = false, reason = "indisponible" }
	end
	local pieces = {}
	for uid, item in data.items do
		if Logic.candidate(item, player.DisplayName) then
			table.insert(pieces, {
				uid = uid,
				defId = item.defId,
				name = item.givenName,
				quality = item.quality,
				level = item.itemLevel,
				chef = item.chef,
			})
		end
	end
	table.sort(pieces, function(a: any, b: any): boolean
		return a.uid < b.uid
	end)
	local _, owned = Logic.cost(data, rarityOf)
	return {
		ok = reason == nil,
		reason = reason,
		vue = { pieces = pieces, ecus = data.ecus, materials = owned },
	}
end

local function make(player: Player, uid: string): any
	local data: any = DataService.get(player)
	if data == nil then
		return { ok = false, reason = "indisponible" }
	end
	local reason = Logic.make(data, uid, player.DisplayName, rarityOf, {
		ecus = TradeGel.frozenEcus(player),
		item = function(id: string)
			return TradeGel.frozenQuantity(player, "item:" .. id)
		end,
		material = function(id: string)
			return TradeGel.frozenQuantity(player, "material:" .. id)
		end,
	})
	if reason == nil then
		apply(player)
		ForgeService.pushInitial(player)
		pcall(GestureService.show, player, Data.gesture)
	end
	return view(player, reason)
end

local function watch(player: Player)
	local function watchCharacter(character: Model)
		character:GetAttributeChangedSignal("WeaponCategory"):Connect(function()
			apply(player)
		end)
		apply(player)
	end
	player.CharacterAdded:Connect(watchCharacter)
	if player.Character ~= nil then
		task.spawn(watchCharacter, player.Character)
	end
end

function ChefOeuvreService.start()
	if started or (ServerConfig.features :: any).chefsOeuvre ~= true then
		return
	end
	started = true
	RemoteService.on("ChefOeuvreEtat", function(player: Player): any
		return view(player)
	end)
	RemoteService.on("ChefOeuvreFaire", make)
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
end

return ChefOeuvreService
