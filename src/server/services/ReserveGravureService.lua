--!strict
-- Gravure et Réserve interdite (drapeau `reserveGravure`, éteint : rien n'est branché). Le serveur décide de tout.
-- NON VÉRIFIÉ EN STUDIO.

local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ArmorData = require(Shared.data.ArmorData)
local ClassData = require(Shared.data.ClassData)
local ProgressionData = require(Shared.data.ProgressionData)
local Data = require(Shared.data.ReserveGravureData)
local ServerConfig = require(Shared.data.ServerConfig)
local Books = require(Shared.logic.Books)
local Classes = require(Shared.logic.Classes)
local Logic = require(Shared.logic.ReserveGravure)
local DataService = require(script.Parent.Parent.persistence.DataService)
local AuditLog = require(script.Parent.AuditLog)
local ClassService = require(script.Parent.ClassService)
local RemoteService = require(script.Parent.Parent.remotes.RemoteService)
local TradeGel = require(script.Parent.TradeGel)

local ReserveGravureService = {}

local started = false
local nearLibrarian: (player: Player) -> boolean
local books: any = nil

local function defaultNear(player: Player): boolean
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if root == nil then
		return false
	end
	for _, place in CollectionService:GetTagged(Data.shopTag) do
		if
			place:IsA("BasePart")
			and ((place :: BasePart).Position - (root :: BasePart).Position).Magnitude
				<= Data.shopRange
		then
			return true
		end
	end
	return false
end

local function today(): number
	return math.floor(os.time() / 86400)
end

local function view(player: Player, reason: string?): any
	local data: any = DataService.get(player)
	if data == nil then
		return { ok = false, reason = "indisponible" }
	end
	local reserve = {}
	local owned: { [string]: boolean } = {}
	local mine = {}
	for bookId, book in data.books do
		owned[book.classId] = true
		table.insert(
			mine,
			{ id = bookId, classId = book.classId, formula = Logic.bookFormula(data, bookId) }
		)
	end
	table.sort(mine, function(a, b)
		return a.classId < b.classId
	end)
	for _, book in Data.books do
		local done, target = Logic.progress(data, book.deed)
		table.insert(reserve, {
			classId = book.classId,
			kind = book.deed.kind,
			quest = book.deed.quest,
			done = done,
			target = target,
			obtained = Logic.obtained(data, book.classId),
			owned = owned[book.classId] == true,
		})
	end
	local weapons = {}
	for itemId, item in data.items do
		if ArmorData.byId[item.defId] == nil then
			table.insert(weapons, {
				id = itemId,
				defId = item.defId,
				givenName = item.givenName,
				formula = Logic.itemFormula(item),
			})
		end
	end
	table.sort(weapons, function(a, b)
		return a.id < b.id
	end)
	return {
		ok = reason == nil,
		reason = reason,
		vue = {
			canEngrave = Logic.canEngrave(data),
			open = Logic.isOpen(data),
			near = nearLibrarian(player),
			reserve = reserve,
			weapons = weapons,
			books = mine,
		},
	}
end

local function claim(player: Player, classId: string): any
	local data: any = DataService.get(player)
	if data == nil then
		return { ok = false, reason = "indisponible" }
	end
	if not nearLibrarian(player) then
		return view(player, "loin")
	end
	local reason = Logic.claim(data, books, classId, HttpService:GenerateGUID(false))
	if reason == nil then
		AuditLog.record("book_reserve", { userId = player.UserId, classId = classId })
		ClassService.pushInitial(player)
	end
	return view(player, reason)
end

local function engrave(player: Player, kind: string, id: string, formula: string): any
	local data: any = DataService.get(player)
	if data == nil then
		return { ok = false, reason = "indisponible" }
	end
	if not Logic.canEngrave(data) then
		return view(player, "fermee")
	end
	local reason: string? = "inconnu"
	if kind == "arme" then
		local item = data.items[id]
		if item ~= nil and ArmorData.byId[item.defId] == nil then
			reason = if TradeGel.frozenQuantity(player, "item:" .. id) > 0
				then "echange"
				else Logic.engraveItem(item, formula, today())
		end
	elseif kind == "livre" then
		reason = if TradeGel.frozenQuantity(player, "book:" .. id) > 0
			then "echange"
			else Logic.engraveBook(data, id, formula)
	end
	return view(player, reason)
end

-- `deps` (essais) : `near(player)` remplace la recherche d'un bibliothécaire dans le monde.
function ReserveGravureService.start(deps: { near: ((Player) -> boolean)? }?)
	if started or (ServerConfig.features :: any).reserveGravure ~= true then
		return
	end
	started = true
	nearLibrarian = (deps and deps.near) or defaultNear
	books = Books.new({
		changeCooldownSeconds = ClassData.changeCooldownSeconds,
		commonBookPrice = ClassData.commonBookPrice,
		maxBooksPerPlayer = ClassData.maxBooksPerPlayer,
	}, Classes.new(ClassData, ProgressionData.stats.affinity))
	RemoteService.on("ReserveGravureEtat", function(player: Player): any
		return view(player)
	end)
	RemoteService.on("ReserveGravureLivre", claim)
	RemoteService.on("ReserveGravureGraver", engrave)
end

return ReserveGravureService
