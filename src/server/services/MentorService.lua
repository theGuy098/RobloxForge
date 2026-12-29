--!strict
-- Maître et apprenti côté serveur (PD §17.2) : présence, distance, offres. Les règles sont dans logic/Mentor.
-- La Salle des serments n'est pas encore construite : on signe l'un à côté de l'autre.
-- Ne fait rien tant que `start` n'est pas appelé (drapeau « mentor »).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Mentor = require(Shared.logic.Mentor)
local MentorData = require(Shared.data.MentorData)
local AuditLog = require(script.Parent.AuditLog)
local ForgeFeux = require(script.Parent.ForgeFeux)
local RemoteService = require(script.Parent.Parent.remotes.RemoteService)

export type Deps = {
	getData: ((player: Player) -> any)?,
}

local MentorService = {}

local deps: Deps = {}
local started = false
-- Offres en attente : apprenti -> maître -> instant.
local offers: { [number]: { [number]: number } } = {}

local function fail(reason: string?): any
	return { ok = false, reason = reason }
end

local function dataOf(player: Player): any
	local getData = deps.getData
	return getData and getData(player)
end

local function together(a: Player, b: Player): boolean
	local first = a.Character and a.Character:FindFirstChild("HumanoidRootPart")
	local second = b.Character and b.Character:FindFirstChild("HumanoidRootPart")
	return first ~= nil
		and second ~= nil
		and ((first :: BasePart).Position - (second :: BasePart).Position).Magnitude
			<= MentorData.range
end

-- L'autre joueur, présent et à côté, avec les deux profils ; ou la raison.
local function pair(player: Player, otherId: number): (any, any, Player?, string?)
	local other = Players:GetPlayerByUserId(otherId)
	if other == nil or other == player or not together(player, other) then
		return nil, nil, nil, "away"
	end
	local mine, theirs = dataOf(player), dataOf(other)
	if mine == nil or theirs == nil then
		return nil, nil, nil, "no_profile"
	end
	return mine, theirs, other, nil
end

-- Efface les liens rompus en l'absence de l'un des deux.
local function reconcile(player: Player, data: any)
	local master = Players:GetPlayerByUserId(data.mentor.master)
	local masterData = master and dataOf(master)
	if master and masterData then
		Mentor.reconcile(masterData, master.UserId, data, player.UserId)
	end
	for _, id: number in table.clone(data.mentor.apprentices :: { number }) do
		local apprentice = Players:GetPlayerByUserId(id)
		local apprenticeData = apprentice and dataOf(apprentice)
		if apprenticeData then
			Mentor.reconcile(data, player.UserId, apprenticeData, id)
		end
	end
end

-- Nom d'un feu : envoyé seulement à qui le connaît ou peut le recevoir (secret d'auteur).
local function named(technique: string): any
	local id = string.sub(technique, #MentorData.techniquePrefix + 1)
	for _, feu in ForgeFeux.feux do
		if feu.id == id then
			return { id = technique, fr = feu.fr, en = feu.en }
		end
	end
	return nil
end

local function state(player: Player): any
	local data = dataOf(player)
	if data == nil then
		return fail("no_profile")
	end
	reconcile(player, data)
	local apprentices = {}
	for _, id in data.mentor.apprentices do
		local other = Players:GetPlayerByUserId(id)
		local theirs = other and dataOf(other)
		local teachable = {}
		if theirs then
			for _, technique in Mentor.teachable(data, player.UserId, theirs) do
				table.insert(teachable, named(technique))
			end
		end
		table.insert(apprentices, {
			userId = id,
			name = if other then other.DisplayName else nil,
			teachable = teachable,
		})
	end
	local master = Players:GetPlayerByUserId(data.mentor.master)
	return {
		ok = true,
		master = data.mentor.master,
		masterName = if master then master.DisplayName else nil,
		apprentices = apprentices,
		canTeach = data.forgeLevel >= MentorData.masterForgeLevel,
	}
end

local function offer(player: Player, apprenticeId: number): any
	local mine, theirs, apprentice, reason = pair(player, apprenticeId)
	if apprentice == nil then
		return fail(reason)
	end
	reconcile(player, mine)
	local ok, why = Mentor.canSign(mine, player.UserId, theirs, apprenticeId)
	if not ok then
		return fail(why)
	end
	local waiting = offers[apprenticeId] or {}
	offers[apprenticeId] = waiting
	waiting[player.UserId] = os.clock()
	RemoteService.push(apprentice, "MentorOffered", {
		userId = player.UserId,
		name = player.DisplayName,
	})
	return { ok = true }
end

local function accept(player: Player, masterId: number): any
	local waiting = offers[player.UserId]
	local at = waiting and waiting[masterId]
	if waiting == nil or at == nil or os.clock() - at > MentorData.offerSeconds then
		return fail("no_offer")
	end
	local mine, theirs, _, reason = pair(player, masterId)
	if reason then
		return fail(reason)
	end
	waiting[masterId] = nil
	local ok, why = Mentor.sign(theirs, masterId, mine, player.UserId)
	if not ok then
		return fail(why)
	end
	AuditLog.record("mentor_signed", { userId = player.UserId, master = masterId })
	return { ok = true }
end

local function teach(player: Player, apprenticeId: number, technique: string): any
	local mine, theirs, _, reason = pair(player, apprenticeId)
	if reason then
		return fail(reason)
	end
	local ok, why = Mentor.teach(mine, player.UserId, theirs, apprenticeId, technique)
	if not ok then
		return fail(why)
	end
	AuditLog.record(
		"mentor_taught",
		{ userId = apprenticeId, master = player.UserId, technique = technique }
	)
	return { ok = true }
end

local function finish(player: Player, otherId: number): any
	local data = dataOf(player)
	if data == nil then
		return fail("no_profile")
	end
	if not Mentor.forget(data, otherId) then
		return fail("not_bound")
	end
	local other = Players:GetPlayerByUserId(otherId)
	local theirs = other and dataOf(other)
	if theirs then
		Mentor.forget(theirs, player.UserId)
	end
	AuditLog.record("mentor_ended", { userId = player.UserId, other = otherId })
	return { ok = true }
end

function MentorService.start(injected: Deps?)
	if started then
		return
	end
	started = true
	deps = if injected then table.clone(injected) else {}
	if deps.getData == nil then
		local DataService = require(script.Parent.Parent.persistence.DataService)
		deps.getData = DataService.get
	end
	RemoteService.on("MentorState", state)
	RemoteService.on("MentorOffer", offer)
	RemoteService.on("MentorAccept", accept)
	RemoteService.on("MentorTeach", teach)
	RemoteService.on("MentorEnd", finish)
	Players.PlayerRemoving:Connect(function(player: Player)
		offers[player.UserId] = nil
		for _, waiting in offers do
			waiting[player.UserId] = nil
		end
	end)
end

return MentorService
