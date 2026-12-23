--!strict
-- La Fêlure s'ouvre : annonce, éclats de ce serveur, récolte vérifiée sur place. Rien tant que `start` n'est
-- pas appelé avec de quoi placer les éclats et les donner.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local RiftData = require(Shared.data.RiftData)
local Rift = require(Shared.logic.Rift)
local RemoteService = require(script.Parent.Parent.remotes.RemoteService)

export type Deps = {
	-- Place de l'éclat `index` dans la région ; nil = pas d'éclat à cet endroit.
	shardPosition: (regionId: string, index: number) -> Vector3?,
	-- Ajoute la matière au sac ; faux si le profil refuse.
	grant: (player: Player, materialId: string, count: number) -> boolean,
}

local RiftService = {}

local deps: Deps? = nil
local field: Rift.Field? = nil
local told: { [Player]: string } = {}
local hotSince: { [Player]: number } = {}

local function harvest(player: Player, shard: number): any
	local injected = deps
	local now = os.time()
	local opening = Rift.current(now)
	local current = field
	if injected == nil or current == nil then
		return { ok = false, reason = "closed" }
	end
	local position = injected.shardPosition(opening.region, shard)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if position == nil or root == nil or (root.Position - position).Magnitude > RiftData.REACH then
		return { ok = false, reason = "too_far" }
	end
	local userId = tostring(player.UserId)
	local ok, reason = Rift.claim(current, opening, shard, userId, now)
	if not ok then
		return { ok = false, reason = reason }
	end
	if not injected.grant(player, RiftData.MATERIAL, 1) then
		-- Le don a échoué : l'éclat reste à prendre.
		current.taken[shard] = nil
		current.count[userId] -= 1
		return { ok = false, reason = "bag" }
	end
	hotSince[player] = now
	return { ok = true }
end

-- Pour la forge : le joueur a-t-il un éclat encore chaud ?
function RiftService.hasHotShard(player: Player): boolean
	local since = hotSince[player]
	return since ~= nil and Rift.isHot(since, os.time())
end

local function step()
	local now = os.time()
	local opening = Rift.current(now)
	local phase = Rift.phase(opening, now)
	if phase == "ouverte" and (field == nil or (field :: Rift.Field).id ~= opening.id) then
		field = Rift.newField(opening.id)
	end
	local news = `{opening.id}|{phase}`
	for _, player in Players:GetPlayers() do
		if told[player] ~= news then
			told[player] = news
			local shown = phase ~= "calme"
			RemoteService.push(player, "WorldNews", {
				rift = {
					phase = phase,
					start = opening.start,
					region = if shown then opening.region else nil,
				},
			})
		end
	end
end

function RiftService.start(injected: Deps?)
	if deps ~= nil or injected == nil then
		return
	end
	deps = injected
	RemoteService.on("RiftHarvest", harvest)
	Players.PlayerRemoving:Connect(function(player)
		told[player] = nil
		hotSince[player] = nil
	end)
	task.spawn(function()
		while true do
			local ok, err = pcall(step :: any)
			if not ok then
				warn("[RobloxForge] RiftService : " .. tostring(err))
			end
			task.wait(2)
		end
	end)
end

return RiftService
