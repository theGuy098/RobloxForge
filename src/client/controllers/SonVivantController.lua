--!strict
-- Son des moments jusque-là muets (drapeau `sonVivant`) : annonces et phases de boss, monture et sabots,
-- quêtes, boss de monde, récompense du jour, compétence en recharge. N'envoie rien et ne décide rien : il écoute ce que le serveur annonce déjà. Les recettes et les priorités
-- sont dans shared/logic/SonVivant.lua ; SfxController les joue.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local SonVivant = require(Shared.logic.SonVivant)
local ServerConfig = require(Shared.data.ServerConfig)
local CombatController = require(script.Parent.combat.CombatController)
local RemoteClient = require(script.Parent.RemoteClient)
local SfxController = require(script.Parent.SfxController)
local SonMixage = require(script.Parent.SonMixage)

local SonVivantController = {}

local started = false

local function listen(remote: string, callback: (any) -> ())
	task.spawn(function()
		RemoteClient.listen(remote, function(payload: any)
			if type(payload) == "table" then
				callback(payload)
			end
		end)
	end)
end

function SonVivantController.start()
	if started or not SonMixage.enabled() then
		return
	end
	started = true

	listen("BossTelegraph", function()
		SfxController.moment("boss_annonce")
	end)
	listen("BossPhaseChanged", function()
		SfxController.moment("boss_phase")
	end)
	listen("QueteRareEvent", function(payload)
		if payload.kind == "annonce" then
			SfxController.moment("quete_rare")
		elseif payload.kind == "reussie" then
			SfxController.moment("quete_finie")
		end
	end)

	local done: number? = nil
	listen("QuestState", function(payload)
		local count = SonVivant.questsDone(payload)
		if count ~= nil then
			if done ~= nil and count > done then
				SfxController.moment("quete_finie")
			end
			done = count
		end
	end)

	local phase: string? = nil
	listen("WorldEventState", function(payload)
		local boss = payload.boss
		local now: string = if type(boss) == "table" then tostring(boss.phase) else "aucun"
		local name = SonVivant.worldMoment(phase, now)
		phase = now
		if name then
			SfxController.moment(name)
		end
	end)

	local claimDay: number? = nil
	listen("DailyRewardState", function(payload)
		local claimed, day = SonVivant.claimed(claimDay, payload)
		claimDay = day
		if claimed then
			SfxController.moment("recompense")
		end
	end)

	-- Avec `retoursCombat`, RetoursCombatController joue déjà le refus.
	CombatController.onChange(function(name: string)
		if name == "refused" and (ServerConfig.features :: any).retoursCombat ~= true then
			SfxController.moment("recharge")
		end
	end)

	local player = Players.LocalPlayer
	local gallop: ((boolean) -> ())? = nil
	RunService.Heartbeat:Connect(function()
		local mounted = player:GetAttribute("MountId")
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local fast = false
		if type(mounted) == "string" and mounted ~= "" and root and root:IsA("BasePart") then
			local speed = root.AssemblyLinearVelocity
			fast = Vector3.new(speed.X, 0, speed.Z).Magnitude >= SonVivant.gallopSpeed
				and math.abs(speed.Y) < 4
		end
		if fast and gallop == nil then
			gallop = SfxController.loop("son_sabots", 0.4)
		end
		if gallop then
			gallop(fast)
		end
	end)

	local mount = player:GetAttribute("MountId")
	player:GetAttributeChangedSignal("MountId"):Connect(function()
		local now = player:GetAttribute("MountId")
		if now ~= mount then
			mount = now
			local riding = type(now) == "string" and now ~= ""
			SfxController.moment(if riding then "monture_appel" else "monture_descente")
		end
	end)
end

return SonVivantController
