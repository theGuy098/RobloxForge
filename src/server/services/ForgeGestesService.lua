--!strict
-- Forge en cinq gestes, côté serveur : relie logic/ForgeSeance (déroulé, transaction) au profil, au filtre de texte de
-- Roblox et aux remotes. Aucune règle ici. Ne fait rien tant que `start` n'est pas appelé.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ForgeSeance = require(Shared.logic.ForgeSeance)
local Textes = require(Shared.data.textes.Forge)
local WeaponCatalog = require(Shared.data.WeaponCatalog)
local AuditLog = require(script.Parent.AuditLog)
local DestinyService = require(script.Parent.DestinyService)
local ForgeFeux = require(script.Parent.ForgeFeux)
local ForgeService = require(script.Parent.ForgeService)
local GameEvents = require(script.Parent.GameEvents)
local GestureService = require(script.Parent.GestureService)
local TradeGel = require(script.Parent.TradeGel)
local DataService = require(script.Parent.Parent.persistence.DataService)
local RemoteService = require(script.Parent.Parent.remotes.RemoteService)
local SuccesEnvois = require(script.Parent.SuccesEnvois)

local ForgeGestesService = {}

local SECONDS_PER_DAY = 86400
-- Lieu gravé dans l'histoire de l'objet : attribut « Lieu » de l'enclume ou d'un de ses parents.
local PLACE_ATTRIBUTE = "Lieu"

local random = Random.new()
local started = false

-- Un forgeron tombé ne forge plus : rien n'est pris tant qu'il n'est pas revenu à l'enclume.
local function placeOf(player: Player): string?
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if humanoid == nil or humanoid.Health <= 0 then
		return nil
	end
	local node = ForgeService.nearestForge(player)
	if node == nil then
		return nil
	end
	local at: Instance? = node
	while at ~= nil and at ~= game do
		local lieu = at:GetAttribute(PLACE_ATTRIBUTE)
		if type(lieu) == "string" then
			return lieu
		end
		at = at.Parent
	end
	return ""
end

local function english(player: Player): boolean
	return string.sub(player.LocaleId, 1, 2) == "en"
end

function ForgeGestesService.start()
	if started then
		return
	end
	started = true
	local seance = ForgeSeance.new({
		regles = ForgeFeux.regles,
		forge = ForgeService.forge,
		weapons = WeaponCatalog.weapons,
		data = DataService.get,
		lieu = placeOf,
		effective = function(data: any): number
			return (ForgeService.context(data))
		end,
		artisan = function(player: Player): string
			return player.DisplayName
		end,
		texte = function(key: string, player: Player): string
			return (if english(player) then Textes.en else Textes.fr)[key]
		end,
		filtrer = function(player: Player, text: string): string?
			local ok, filtered = (pcall :: any)(function()
				return TextService:FilterStringAsync(text, player.UserId)
					:GetNonChatStringForBroadcastAsync()
			end)
			return if ok then filtered else nil
		end,
		maintenant = os.clock,
		jour = function(): number
			return os.time() // SECONDS_PER_DAY
		end,
		rng = function(): number
			return random:NextNumber()
		end,
		uid = function(): string
			return HttpService:GenerateGUID(false)
		end,
		gele = function(player: Player, key: string): number
			return TradeGel.frozenQuantity(player, "material:" .. key)
		end,
		geste = function(player: Player, step: string)
			GestureService.show(player, if step == "stop" then step else "forge_" .. step)
		end,
		forgee = function(player: Player, itemId: string, item: any)
			AuditLog.record("forge_gestes", {
				userId = player.UserId,
				itemId = itemId,
				defId = item.defId,
				rarity = item.rarity,
				itemLevel = item.itemLevel,
			})
			ForgeService.pushInitial(player)
			pcall(DestinyService.action, player, "forge")
			pcall(GameEvents.emit, player, "weaponForged", { rarity = item.rarity })
			pcall(SuccesEnvois.objets, player, DataService.get(player), item)
		end,
		decrireFeu = function(id: string, player: Player): string?
			for _, feu in ForgeFeux.feux do
				if feu.id == id then
					return if english(player) then feu.en else feu.fr
				end
			end
			return nil
		end,
	} :: any)

	RemoteService.on("Forge5Ouvrir", function(player: Player, action: string): any
		return if action == "ouvrir" then seance.ouvrir(player) else seance.abandonner(player)
	end)
	RemoteService.on("Forge5Choisir", seance.choisir)
	RemoteService.on("Forge5Valider", seance.valider)
	RemoteService.on("Forge5Finir", seance.finir)
	Players.PlayerRemoving:Connect(seance.oublier)
end

return ForgeGestesService
