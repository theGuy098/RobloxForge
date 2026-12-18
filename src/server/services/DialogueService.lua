--!strict
-- Serveur des conversations avec les PNJ : ouvre une conversation sur demande (remote DialogueOpen), reçoit
-- les choix (DialogueChoose) et renvoie le nœud courant (DialogueNode). Il garde une session par joueur
-- (shared/logic/DialogueFlow.lua) et contrôle la distance au PNJ à chaque action. L'arbre et ses règles
-- viennent de shared/logic/DialogueTree.lua ; le serveur ne fait qu'appliquer les effets qu'il sait
-- appliquer. Les récompenses déjà données sont inscrites dans le profil (champ dialogueRewarded, profil v9) :
-- une reconnexion ne peut donc pas les redonner. Désactivé par défaut : ServerConfig.features.dialogue
-- (voir docs/dialogues_integration.md).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local DialogueFlow = require(Shared.logic.DialogueFlow)
local DialogueTrees = require(Shared.data.DialogueTrees)
local DataService = require(script.Parent.Parent.persistence.DataService)
local RemoteService = require(script.Parent.Parent.remotes.RemoteService)
local AuditLog = require(script.Parent.AuditLog)
local ProgressionService = require(script.Parent.ProgressionService)

export type Point = DialogueFlow.Point

-- Réglages injectés par le démarrage (voir docs/dialogues_integration.md).
export type Options = {
	-- Position actuelle d'un PNJ (identifiant du PNJ) ; nil si inconnue. Sans elle, aucune conversation
	-- ne s'ouvre : le serveur refuse plutôt que de deviner une position.
	positionOf: ((npcId: string) -> Vector3?)?,
	-- Contexte joueur lu par les conditions des réponses ; par défaut, niveau et matériaux.
	contextOf: ((player: Player) -> DialogueFlow.Context)?,
}

local DialogueService = {}

-- Période de nettoyage des conversations expirées (secondes) : bien en deçà de IDLE_SECONDS.
local SWEEP_SECONDS = 30

local sessions = DialogueFlow.newSessions()
local options: Options = {}

local function toPoint(position: Vector3): Point
	return { x = position.X, y = position.Y, z = position.Z }
end

-- Position du personnage vivant, ou nil (personnage absent ou mort) : pas de conversation sans joueur présent.
local function playerPoint(player: Player): Point?
	local character = player.Character
	if character == nil then
		return nil
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if humanoid == nil or humanoid.Health <= 0 or root == nil or not root:IsA("BasePart") then
		return nil
	end
	return toPoint(root.Position)
end

local function npcPoint(npcId: string): Point?
	local positionOf = options.positionOf
	if positionOf == nil then
		return nil
	end
	local position = positionOf(npcId)
	if position == nil then
		return nil
	end
	return toPoint(position)
end

-- Contexte par défaut : niveau et matériaux possédés. Quêtes, réputation et drapeaux ne sont pas encore
-- lus depuis le profil ici : tant que `contextOf` ne les fournit pas, les réponses qui les exigent restent
-- fermées, et seule la sortie de secours reste proposée.
local function defaultContext(player: Player): DialogueFlow.Context
	local data = DataService.get(player)
	return {
		level = ProgressionService.levelOf(player),
		items = if data ~= nil then data.materials else nil,
	}
end

-- Applique les effets qu'on sait appliquer aujourd'hui. Chaque appel est protégé : un effet en échec ne
-- doit ni bloquer la conversation ni corrompre le profil. Les autres effets sont journalisés, pas appliqués.
-- Contexte du joueur pour les conditions : celui de `contextOf` si le démarrage en fournit un.
local function contextOf(player: Player): DialogueFlow.Context
	local custom = options.contextOf
	if custom ~= nil then
		return custom(player)
	end
	return defaultContext(player)
end

local function applyEffects(player: Player, effects: { any })
	for _, effect in effects do
		if effect.kind == "giveXp" then
			local ok = pcall(ProgressionService.grant, player, effect.amount, 0)
			if not ok then
				AuditLog.record(
					"dialogue_effect_failed",
					{ userId = player.UserId, kind = effect.kind },
					"warn"
				)
			end
		else
			-- Effet non branché (objet, drapeau, réputation, quête, boutique) : tracé pour le suivi d'intégration.
			AuditLog.record(
				"dialogue_effect_deferred",
				{ userId = player.UserId, kind = effect.kind }
			)
		end
	end
end

-- Envoie au joueur l'état de la conversation : le nœud courant, ou la fin, ou le motif de refus.
local function push(player: Player, npcId: string?, result: DialogueFlow.Result)
	local payload: { [string]: any } = {
		ok = result.ok,
		reason = result.reason,
		npcId = npcId,
		ended = result.ended,
	}
	if result.view ~= nil then
		payload.speaker = result.view.speaker
		payload.text = result.view.text
		payload.options = result.view.options
	end
	RemoteService.push(player, "DialogueNode", payload)
end

-- Applique le résultat d'une ouverture ou d'un choix. Les récompenses ne sont accordées que si le profil est
-- chargé : sans profil, elles sont refusées (rien n'est donné ni inscrit). Les récompenses déjà inscrites dans
-- le profil ne sont pas renvoyées, et les nouvelles y sont inscrites avant d'être appliquées (correctif C1).
local function applyResult(player: Player, npcId: string, result: DialogueFlow.Result)
	if not result.ok then
		return
	end
	local data = DataService.get(player)
	local rewarded = if data ~= nil then data.dialogueRewarded else nil
	if rewarded == nil and DialogueFlow.hasReward(result.effects) then
		AuditLog.record(
			"dialogue_reward_refused",
			{ userId = player.UserId, npcId = npcId, reason = "profile_missing" },
			"warn"
		)
	end
	local tree = DialogueTrees.trees[npcId]
	applyEffects(player, DialogueFlow.claimRewards(rewarded, tree, result.effects))
end

local function onOpen(player: Player, npcId: string)
	local tree = DialogueTrees.trees[npcId]
	local context = contextOf(player)
	local at = playerPoint(player)
	local npc = npcPoint(npcId)
	if at == nil or npc == nil then
		-- Une conversation précédente ne doit pas rester utilisable pendant que la position est inconnue.
		DialogueFlow.close(sessions, player.UserId)
		push(player, npcId, {
			ok = false,
			reason = if at == nil then "no_character" else "npc_unknown_position",
			effects = {},
			ended = true,
		})
		return
	end
	local result = DialogueFlow.open(sessions, player.UserId, tree, {
		now = os.clock(),
		context = context,
		player = at,
		npc = npc,
	})
	applyResult(player, npcId, result)
	push(player, npcId, result)
end

local function onChoose(player: Player, index: number)
	local npcId = DialogueFlow.npcOf(sessions, player.UserId)
	if npcId == nil then
		push(player, nil, { ok = false, reason = "no_session", effects = {}, ended = true })
		return
	end
	local at = playerPoint(player)
	local npc = npcPoint(npcId)
	-- Position inconnue : on ne laisse pas avancer la conversation sans savoir où est le PNJ.
	if at == nil or npc == nil then
		DialogueFlow.close(sessions, player.UserId)
		push(player, npcId, { ok = false, reason = "no_character", effects = {}, ended = true })
		return
	end
	local result = DialogueFlow.choose(sessions, player.UserId, index, {
		now = os.clock(),
		context = contextOf(player),
		player = at,
		npc = npc,
	})
	applyResult(player, npcId, result)
	push(player, npcId, result)
end

function DialogueService.start(config: Options?)
	options = config or {}
	RemoteService.on("DialogueOpen", onOpen)
	RemoteService.on("DialogueChoose", onChoose)
	-- Une conversation ne survit pas à la déconnexion du joueur. Les récompenses, elles, sont dans le profil.
	Players.PlayerRemoving:Connect(function(player: Player)
		DialogueFlow.close(sessions, player.UserId)
	end)
	-- Filet de sécurité : les conversations inactives depuis trop longtemps sont retirées périodiquement.
	-- Une erreur de balayage est journalisée sans arrêter la boucle (F4).
	task.spawn(function()
		while true do
			task.wait(SWEEP_SECONDS)
			local ok, err = pcall(DialogueFlow.sweep, sessions, os.clock())
			if not ok then
				AuditLog.record("dialogue_sweep_failed", { error = tostring(err) }, "warn")
			end
		end
	end)
end

return DialogueService
