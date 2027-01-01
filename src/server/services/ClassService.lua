--!strict
-- Classes et livres côté serveur : achat des classes communes, utilisation d'un livre, déclencheurs
-- de test des quêtes de rareté (les vraies quêtes arrivent en phase 9). Toute la logique vient de
-- shared/logic (Classes, Books) ; ce service ne fait que l'appliquer au profil et prévenir le client.

local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Books = require(Shared.logic.Books)
local ClassData = require(Shared.data.ClassData)
local Classes = require(Shared.logic.Classes)
local ProgressionData = require(Shared.data.ProgressionData)
local AuditLog = require(script.Parent.AuditLog)
local DataService = require(script.Parent.Parent.persistence.DataService)
local ProgressionService = require(script.Parent.ProgressionService)
local RemoteService = require(script.Parent.Parent.remotes.RemoteService)
local SuccesEnvois = require(script.Parent.SuccesEnvois)

local classes = Classes.new(ClassData, ProgressionData.stats.affinity)
local books = Books.new({
	changeCooldownSeconds = ClassData.changeCooldownSeconds,
	commonBookPrice = ClassData.commonBookPrice,
	maxBooksPerPlayer = ClassData.maxBooksPerPlayer,
}, classes)

local random = Random.new()

local SHOP_TAG = "ClassShop"
local SHOP_RANGE = 14
local SHOP_RANGE_TOLERANCE = 6

local ClassService = {}

-- Le joueur doit se trouver près d'un bibliothécaire (PNJ d'une ville) pour acheter.
local function isNearShop(player: Player): boolean
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if root == nil then
		return false
	end
	for _, shop in CollectionService:GetTagged(SHOP_TAG) do
		if
			shop:IsA("BasePart")
			and ((shop :: BasePart).Position - (root :: BasePart).Position).Magnitude
				<= SHOP_RANGE + SHOP_RANGE_TOLERANCE
		then
			return true
		end
	end
	return false
end

local function newBookId(): string
	return HttpService:GenerateGUID(false)
end

-- Photographie envoyée au client : classe active, livres possédés, délai restant, prix des communes.
local function snapshot(data: DataService.PlayerData): { [string]: any }
	local list = {}
	for bookId, book in data.books do
		table.insert(list, { id = bookId, classId = book.classId, state = book.state })
	end
	table.sort(list, function(a, b)
		return a.classId < b.classId
	end)
	return {
		classId = data.classId,
		books = list,
		cooldown = books.cooldownRemaining(data, os.time()),
		price = ClassData.commonBookPrice,
	}
end

local function push(player: Player, data: DataService.PlayerData)
	RemoteService.push(player, "ClassChanged", snapshot(data))
	ProgressionService.pushInitial(player)
end

local function reply(
	player: Player,
	data: DataService.PlayerData,
	ok: boolean,
	reason: string?
): any
	push(player, data)
	return { ok = ok, reason = reason, state = snapshot(data) }
end

-- Ajoute un livre obtenu par une quête, un coffre ou un boss. Renvoie (succès, raison, classe).
function ClassService.grantBook(player: Player, classId: string): (boolean, string?, string)
	local data = DataService.get(player)
	if data == nil then
		return false, "no_data", classId
	end
	local ok, reason = books.grant(data, classId, newBookId())
	AuditLog.record(
		"book_granted",
		{ userId = player.UserId, classId = classId, ok = ok, reason = reason }
	)
	if ok then
		pcall(SuccesEnvois.envoyer, player, "bookObtained")
	end
	push(player, data)
	return ok, reason, classId
end

ClassService.shopTag = SHOP_TAG

function ClassService.start()
	RemoteService.on("GetClassState", function(player: Player): any
		local data = DataService.get(player)
		return if data then snapshot(data) else nil
	end)

	RemoteService.on("BuyClassBook", function(player: Player, classId: string): any
		local data = DataService.get(player)
		if data == nil then
			return nil
		end
		if not isNearShop(player) then
			return reply(player, data, false, "too_far")
		end
		local ok, reason = books.buy(data, classId, newBookId())
		if ok then
			pcall(SuccesEnvois.envoyer, player, "bookObtained")
		end
		AuditLog.record(
			"book_bought",
			{ userId = player.UserId, classId = classId, ok = ok, reason = reason }
		)
		return reply(player, data, ok, reason)
	end)

	RemoteService.on("UseBook", function(player: Player, bookId: string): any
		local data = DataService.get(player)
		if data == nil then
			return nil
		end
		local ok, reason = books.equip(data, bookId, os.time())
		if ok then
			AuditLog.record("class_equipped", { userId = player.UserId, classId = data.classId })
			pcall(SuccesEnvois.envoyer, player, "classChosen")
			print(
				string.format(
					"[RobloxForge] %s : classe équipée (%s)",
					player.Name,
					tostring(data.classId)
				)
			)
		end
		return reply(player, data, ok, reason)
	end)

	-- Tirage de rareté (99 / 0,6 / 0,3 / 0,1 %). Un seul tirage donne le livre ; en grand nombre,
	-- seules les statistiques sont renvoyées (test de la répartition, rien n'est ajouté au profil).
	RemoteService.on("DebugRollBook", function(player: Player, count: number): any
		local function rng(): number
			return random:NextNumber()
		end
		if count == 1 then
			local classId = classes.rollClass(rng)
			local ok, reason = ClassService.grantBook(player, classId)
			return { ok = ok, reason = reason, classId = classId, count = 1 }
		end
		local tally = { commune = 0, rare = 0, epique = 0, legendaire = 0 }
		for _ = 1, count do
			local rarity = classes.rollRarity(rng)
			tally[rarity] += 1
		end
		return { ok = true, count = count, tally = tally }
	end)

	RemoteService.on("DebugGrantClass", function(player: Player, classId: string): any
		local ok, reason = ClassService.grantBook(player, classId)
		return { ok = ok, reason = reason, classId = classId }
	end)

	-- Test : donne le livre si besoin et l'équipe tout de suite (délai ignoré).
	RemoteService.on("DebugEquipClass", function(player: Player, classId: string): any
		local data = DataService.get(player)
		if data == nil then
			return nil
		end
		if not books.ownsClass(data, classId) then
			local ok, reason = books.grant(data, classId, newBookId())
			if not ok then
				return reply(player, data, false, reason)
			end
		end
		if data.classId ~= classId then
			data.classChangedAt = 0
			for bookId, book in data.books do
				if book.classId == classId then
					local ok, reason = books.equip(data, bookId, os.time())
					if not ok then
						return reply(player, data, false, reason)
					end
				end
			end
		end
		return reply(player, data, true, nil)
	end)

	-- Livre non commun tel que donné par une quête rare (60 / 30 / 10 %).
	RemoteService.on("DebugGrantNonCommon", function(player: Player): any
		local classId = classes.rollNonCommonClass(function()
			return random:NextNumber()
		end)
		local ok, reason = ClassService.grantBook(player, classId)
		return { ok = ok, reason = reason, classId = classId }
	end)
end

function ClassService.pushInitial(player: Player)
	local data = DataService.get(player)
	if data ~= nil then
		RemoteService.push(player, "ClassChanged", snapshot(data))
	end
end

return ClassService
