--!strict
-- Annonces des boss en combat : changements de phase et télégraphes des compétences nommées.
-- Ce service n'inflige AUCUN dégât et ne touche pas à la logique de combat de MonsterService. Il lit les
-- PV des boss, calcule la phase (BossPhases), publie l'état sur le modèle du boss (attributs BossPhase,
-- BossEnraged, BossTelegraph) et envoie les évènements aux joueurs proches (remotes BossPhaseChanged et
-- BossTelegraph). Désactivé par défaut : ServerConfig.features.bossTelegraph (voir docs/boss_integration.md).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BossPhaseData = require(Shared.data.BossPhaseData)
local BossPhases = require(Shared.logic.BossPhases)
local BossTelegraphPlan = require(Shared.logic.BossTelegraphPlan)
local RemoteService = require(script.Parent.Parent.remotes.RemoteService)

-- Contrôle des boss quatre fois par seconde : assez fin pour des préavis d'au moins 0,9 s.
local TICK_SECONDS = 0.25
-- Intervalle entre deux annonces à cadence normale (phase 1). Il est divisé par la cadence de la phase,
-- donc un boss plus avancé annonce plus souvent.
local ANNOUNCE_INTERVAL = 9
-- Portée en studs : un boss n'annonce que s'il y a un joueur à portée, et seuls les joueurs à portée
-- reçoivent l'annonce. Évite d'envoyer des zones à des joueurs qui ne peuvent pas les voir.
local ANNOUNCE_RANGE = 150
-- La signature d'un boss est toujours annoncée en danger maximal, quelle que soit la phase.
local SIGNATURE_DANGER = "rouge"

type Skill = { id: string, name: string, kind: string, windup: number, shapes: { any } }

type Entry = {
	part: BasePart,
	bossId: string,
	machine: BossPhases.Machine,
	skills: { [string]: Skill },
	signatureId: string,
	nextAnnounce: number,
	cursor: number, -- rang de la prochaine compétence (rotation déterministe, sans tirage aléatoire)
	telegraphToken: number, -- change à chaque annonce ou annulation, pour ne pas effacer la suivante
	dead: boolean,
}

type Nearby = { player: Player, position: Vector3, distance: number }

local BossPhaseService = {}

local tracked: { [BasePart]: Entry } = {}
local started = false

local function bossIdOf(part: BasePart): string?
	local species = part:GetAttribute("Species")
	if type(species) == "string" and BossPhaseData.bosses[species] ~= nil then
		return species
	end
	return nil
end

-- Joueurs dont le personnage est à portée du boss, avec leur distance au boss.
local function playersNear(position: Vector3): { Nearby }
	local found: { Nearby } = {}
	for _, player in Players:GetPlayers() do
		local character = player.Character
		if character ~= nil then
			local root = character:FindFirstChild("HumanoidRootPart")
			if root ~= nil and root:IsA("BasePart") then
				local distance = (root.Position - position).Magnitude
				if distance <= ANNOUNCE_RANGE then
					table.insert(
						found,
						{ player = player, position = root.Position, distance = distance }
					)
				end
			end
		end
	end
	return found
end

local function nearestOf(nearby: { Nearby }): Nearby?
	local best: Nearby? = nil
	for _, candidate in nearby do
		if best == nil or candidate.distance < best.distance then
			best = candidate
		end
	end
	return best
end

-- Efface l'annonce en cours (phase qui change, boss mort). Les zones déjà envoyées finissent seules.
local function cancelTelegraph(entry: Entry)
	entry.telegraphToken += 1
	entry.part:SetAttribute("BossTelegraph", "")
end

local function trackBoss(part: BasePart, bossId: string, now: number)
	local data = BossPhaseData.bosses[bossId]
	-- BossPhases.new lève une erreur si la donnée de boss est invalide : on ignore alors ce boss sans
	-- interrompre les autres.
	local ok, machineOrError = pcall(BossPhases.new, data)
	if not ok then
		warn(
			"[RobloxForge] BossPhaseService : boss ignoré "
				.. bossId
				.. " : "
				.. tostring(machineOrError)
		)
		tracked[part] = nil
		return
	end

	local skills: { [string]: Skill } = {}
	for _, skill in data.skills do
		skills[skill.id] = skill
	end
	skills[data.signatureSkill.id] = data.signatureSkill

	local entry: Entry = {
		part = part,
		bossId = bossId,
		machine = machineOrError,
		skills = skills,
		signatureId = data.signatureSkill.id,
		nextAnnounce = now + ANNOUNCE_INTERVAL,
		cursor = 0,
		telegraphToken = 0,
		dead = false,
	}
	tracked[part] = entry
	part:SetAttribute("BossPhase", 1)
	part:SetAttribute("BossEnraged", false)
	part:SetAttribute("BossTelegraph", "")
end

-- Ajoute les boss vivants du dossier Greybox (même repère que BossBar et WorldService).
local function scan(now: number)
	local greybox = Workspace:FindFirstChild("Greybox")
	if greybox == nil then
		return
	end
	for _, item in greybox:GetChildren() do
		-- Un boss joué par BossMondeCombat annonce déjà ses propres zones.
		if
			item:IsA("BasePart")
			and item:GetAttribute("Boss") == true
			and item:GetAttribute("BossPilote") ~= true
			and tracked[item] == nil
		then
			local bossId = bossIdOf(item)
			if bossId ~= nil then
				trackBoss(item, bossId, now)
			end
		end
	end
end

-- Compétence nommée suivante de la phase courante. Les attaques génériques (m1, charge, cone) ne sont pas
-- annoncées ici : elles n'ont pas de nom ni de forme dans BossPhaseData.
local function pickSkill(entry: Entry): Skill?
	local candidates: { Skill } = {}
	for _, identifier in entry.machine:currentAttacks() do
		local skill = entry.skills[identifier]
		if skill ~= nil then
			table.insert(candidates, skill)
		end
	end
	if #candidates == 0 then
		return nil
	end
	local skill = candidates[(entry.cursor % #candidates) + 1]
	entry.cursor += 1
	return skill
end

-- Forme des zones pour le client : tout est déjà en coordonnées du monde, le client n'a rien à calculer.
local function zonesPayload(zones: { any }): { any }
	local list: { any } = {}
	for _, zone in zones do
		table.insert(list, {
			shape = zone.shape,
			startedAt = zone.startedAt,
			windup = zone.windup,
			danger = zone.danger,
			pattern = zone.pattern,
			color = zone.color,
		})
	end
	return list
end

-- Annonce une compétence : zones en coordonnées du monde, envoyées aux joueurs à portée.
local function announce(entry: Entry, now: number, nearby: { Nearby }, target: Nearby)
	local skill = pickSkill(entry)
	if skill == nil then
		return
	end
	local part = entry.part
	local look = part.CFrame.LookVector
	local anchors: BossTelegraphPlan.Anchors = {
		boss = { x = part.Position.X, z = part.Position.Z },
		target = { x = target.position.X, z = target.position.Z },
		forward = { x = look.X, z = look.Z },
	}
	local danger: string? = if skill.id == entry.signatureId then SIGNATURE_DANGER else nil
	local plan, reason =
		BossTelegraphPlan.build(skill :: any, entry.machine.index, anchors, now, danger)
	if plan == nil then
		warn(
			"[RobloxForge] BossPhaseService : annonce impossible pour "
				.. skill.id
				.. " : "
				.. tostring(reason)
		)
		return
	end

	entry.telegraphToken += 1
	local token = entry.telegraphToken
	part:SetAttribute("BossTelegraph", plan.name)
	-- L'attribut reste vrai jusqu'à la dernière zone ; une annonce plus récente l'emporte sur ce délai.
	task.delay(math.max(0, plan.endsAt - now), function()
		if entry.telegraphToken == token and part.Parent ~= nil then
			part:SetAttribute("BossTelegraph", "")
		end
	end)

	local payload = {
		boss = entry.bossId,
		skill = plan.skillId,
		name = plan.name,
		danger = plan.danger,
		startedAt = now,
		endsAt = plan.endsAt,
		zones = zonesPayload(plan.zones),
	}
	for _, recipient in nearby do
		local ok, err = pcall(function(): any
			RemoteService.push(recipient.player, "BossTelegraph", payload)
			return nil
		end)
		if not ok then
			warn("[RobloxForge] BossPhaseService : télégraphe non envoyé : " .. tostring(err))
		end
	end
	-- Cadence de la phase courante : un boss plus rapide annonce plus souvent.
	entry.nextAnnounce = now + ANNOUNCE_INTERVAL / entry.machine:modifiers(now).attackSpeed
end

-- Traite les évènements produits par la machine d'état. Les invocations ne sont pas gérées ici :
-- ce service n'annonce que, il n'appelle aucun add.
local function publish(entry: Entry, events: { BossPhases.Event })
	local part = entry.part
	for _, event in events do
		if event.kind == "phase" then
			part:SetAttribute("BossPhase", event.phase)
			cancelTelegraph(entry)
			local payload = {
				boss = entry.bossId,
				phase = event.phase,
				text = event.text,
				endsAt = event.endsAt,
			}
			for _, recipient in playersNear(part.Position) do
				local ok, err = pcall(function(): any
					RemoteService.push(recipient.player, "BossPhaseChanged", payload)
					return nil
				end)
				if not ok then
					warn(
						"[RobloxForge] BossPhaseService : changement de phase non envoyé : "
							.. tostring(err)
					)
				end
			end
		elseif event.kind == "enrage" then
			part:SetAttribute("BossEnraged", true)
		end
	end
end

-- Un boss mort est remis à zéro ; s'il réapparaît sur le même modèle, il repart de la phase 1.
local function stepBoss(entry: Entry, now: number)
	local part = entry.part
	local health = part:GetAttribute("Health")
	local maximum = part:GetAttribute("MaxHealth")
	if
		part:GetAttribute("Boss") ~= true
		or type(health) ~= "number"
		or type(maximum) ~= "number"
	then
		return
	end
	if maximum <= 0 then
		return
	end

	if health <= 0 then
		if not entry.dead then
			entry.dead = true
			entry.machine:reset()
			cancelTelegraph(entry)
			part:SetAttribute("BossPhase", 1)
			part:SetAttribute("BossEnraged", false)
		end
		return
	end
	if entry.dead then
		entry.dead = false
		entry.nextAnnounce = now + ANNOUNCE_INTERVAL
	end

	publish(entry, entry.machine:onHealth(health / maximum, now))
	publish(entry, entry.machine:onTick(now, 0))

	-- Pas d'annonce pendant la transition : le boss est invulnérable et annonce sa phase.
	local modifiers = entry.machine:modifiers(now)
	if modifiers.damageTaken == 0 or now < entry.nextAnnounce then
		return
	end
	local nearby = playersNear(part.Position)
	local target = nearestOf(nearby)
	if target == nil then
		return
	end
	announce(entry, now, nearby, target)
end

local function tickAll()
	local now = Workspace:GetServerTimeNow()
	scan(now)
	for part, entry in tracked do
		if part.Parent == nil then
			tracked[part] = nil
		else
			local ok, err = pcall(function(): any
				stepBoss(entry, now)
				return nil
			end)
			if not ok then
				warn("[RobloxForge] BossPhaseService : " .. entry.bossId .. " : " .. tostring(err))
			end
		end
	end
end

-- Démarre la surveillance. Idempotent : un second appel ne lance pas une seconde boucle.
function BossPhaseService.start()
	if started then
		return
	end
	started = true
	task.spawn(function()
		while true do
			local ok, err = pcall(function(): any
				tickAll()
				return nil
			end)
			if not ok then
				warn("[RobloxForge] BossPhaseService : " .. tostring(err))
			end
			task.wait(TICK_SECONDS)
		end
	end)
end

return BossPhaseService
