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
local Series = require(Shared.logic.Series)
local NomMagasin = require(script.Parent.Parent.persistence.NomMagasin)
local DataService = require(script.Parent.Parent.persistence.DataService)
local ForgeService = require(script.Parent.ForgeService)
local GestureService = require(script.Parent.GestureService)
local TradeGel = require(script.Parent.TradeGel)
local RemoteService = require(script.Parent.Parent.remotes.RemoteService)

local ChefOeuvreService = {}

local SPARKLE = "ChefOeuvreEclat"
local STORE_NAME = "Chefs_series_v1"
local RETRY_SECONDS = 30
local started = false
local store: any = nil
-- Dernière tentative par pièce : une panne du magasin n'est pas martelée.
local tried: { [string]: number } = {}

-- Ouvert à la première demande seulement.
local function dataStore(): any
	local remote: any = nil
	return {
		update = function(key: string, transform: (any) -> any)
			return pcall(function()
				remote = remote
					or game:GetService("DataStoreService"):GetDataStore(NomMagasin(STORE_NAME))
				return (remote:UpdateAsync(key, transform))
			end)
		end,
	}
end

-- Donne leur numéro aux chefs-d'œuvre qui l'attendent. Rien n'est repayé : le numéro est lié à la pièce, le
-- redemander (panne, réponse perdue) rend le même.
local function number(player: Player, now: boolean?)
	local data: any = DataService.get(player)
	if data == nil then
		return
	end
	local waiting = {}
	for uid, item in data.items do
		if item.chef ~= nil and item.serie == nil then
			if now or os.clock() - (tried[uid] or -math.huge) >= RETRY_SECONDS then
				table.insert(waiting, { uid = uid, defId = item.defId })
			end
		end
	end
	for _, piece in waiting do
		tried[piece.uid] = os.clock()
		local given: number? = nil
		local ok = store.update("serie_" .. piece.defId, function(old: any)
			local doc, n = Series.assign(old, piece.uid)
			given = n
			return doc
		end)
		-- La mise à jour a suspendu le fil : le profil et la pièce sont relus.
		local fresh: any = DataService.get(player)
		local item = fresh and fresh.items[piece.uid]
		if ok and given ~= nil and item ~= nil and item.serie == nil then
			item.serie = given
		end
	end
end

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
				serie = item.serie,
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
		number(player, true)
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

-- `deps` (essais) : `store` (update).
function ChefOeuvreService.start(deps: { store: any? }?)
	if started or (ServerConfig.features :: any).chefsOeuvre ~= true then
		return
	end
	started = true
	store = (deps and deps.store) or dataStore()
	RemoteService.on("ChefOeuvreEtat", function(player: Player): any
		number(player)
		return view(player)
	end)
	RemoteService.on("ChefOeuvreFaire", make)
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
end

return ChefOeuvreService
