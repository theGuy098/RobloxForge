--!strict
-- Serveur des conversations avec les PNJ : ouvre une conversation sur demande (remote DialogueOpen), reçoit
-- les choix (DialogueChoose) et renvoie le nœud courant (DialogueNode). Il garde une session par joueur
-- (shared/logic/DialogueFlow.lua) et contrôle la distance au PNJ à chaque action. L'arbre et ses règles
-- viennent de shared/logic/DialogueTree.lua. Tous les effets d'une réponse passent par une seule transaction
-- (shared/logic/DialogueEffects.lua) : ils sont tous appliqués, ou la réponse est refusée et rien ne change.
-- Les récompenses déjà données sont inscrites dans le profil (champ dialogueRewarded) : une reconnexion ne
-- peut donc pas les redonner.
--
-- Une seule fenêtre pour tout le jeu : les conversations de l'histoire passent aussi par ici (`openTree`,
-- `setProvider`). Le client ne reçoit jamais que la réplique en cours et ses réponses.
-- Désactivé par défaut : ServerConfig.features.dialogue (voir docs/chantiers/histoire.md).

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local DialogueFlow = require(Shared.logic.DialogueFlow)
local DialogueEffects = require(Shared.logic.DialogueEffects)
local DialogueTrees = require(Shared.data.DialogueTrees)
local DataService = require(script.Parent.Parent.persistence.DataService)
local RemoteService = require(script.Parent.Parent.remotes.RemoteService)
local AuditLog = require(script.Parent.AuditLog)
local ClassService = require(script.Parent.ClassService)
local CraftingService = require(script.Parent.CraftingService)
local ForgeService = require(script.Parent.ForgeService)
local GameEvents = require(script.Parent.GameEvents)
local ProgressionService = require(script.Parent.ProgressionService)

export type Point = DialogueFlow.Point

-- Réglages injectés par le démarrage (voir docs/dialogues_integration.md).
export type Options = {
	-- Position actuelle d'un PNJ (identifiant du PNJ) ; nil si inconnue. Sans elle, aucune conversation
	-- ne s'ouvre : le serveur refuse plutôt que de deviner une position.
	positionOf: ((npcId: string) -> Vector3?)?,
	-- Contexte joueur lu par les conditions des réponses ; par défaut, tout ce que le profil contient
	-- (niveau, sac, quêtes, réputation, drapeaux, amitié : DialogueEffects.contextOf).
	contextOf: ((player: Player) -> DialogueFlow.Context)?,
}

-- Conversation ouverte par un autre service (l'histoire).
export type Conversation = {
	tree: any,
	-- Point autour duquel on parle, quand ce n'est pas un PNJ connu (repère, corps d'un animal).
	position: Vector3?,
	-- Distance maximale pour cette conversation ; celle de DialogueFlow sinon.
	maxDistance: number?,
	-- Appelée quand la conversation est allée à son terme, effets déjà appliqués.
	onCompleted: ((player: Player) -> ())?,
	-- Appelée pour chaque choix d'histoire posé (drapeau, valeur).
	onChoice: ((player: Player, flag: string, value: string) -> ())?,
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

-- Conversation en cours ouverte par un autre service, par joueur.
local conversations: { [Player]: Conversation } = {}
local provider: ((player: Player, npcId: string) -> Conversation?)? = nil

-- Contexte du joueur pour les conditions : celui de `contextOf` si le démarrage en fournit un.
local function contextOf(player: Player): DialogueFlow.Context
	local custom = options.contextOf
	if custom ~= nil then
		return custom(player)
	end
	return DialogueEffects.contextOf(DataService.get(player))
end

-- Applique des effets au profil, tout ou rien, puis renvoie au client ce qui a changé. `tree` : arbre d'où ils
-- viennent (chaque récompense n'est alors donnée qu'une fois). Renvoie (le plan, nil) ou (nil, raison).
function DialogueService.applyEffects(
	player: Player,
	effects: { any },
	tree: any?,
	npcId: string?
): (DialogueEffects.Plan?, string?)
	local data = DataService.get(player)
	local plan, reason = DialogueEffects.plan(data, effects, {
		now = os.time(),
		newId = function()
			return HttpService:GenerateGUID(false)
		end,
		tree = tree,
		npcId = npcId,
	})
	if plan == nil then
		AuditLog.record("dialogue_effects_refused", {
			userId = player.UserId,
			tree = if tree ~= nil then tree.id or tree.npcId else nil,
			reason = reason,
		}, "warn")
		return nil, reason
	end
	DialogueEffects.commit(data, plan)
	if plan.xp > 0 or plan.ecus > 0 then
		ProgressionService.grant(player, plan.xp, plan.ecus)
	end
	-- Affichage seulement : une erreur ici ne doit pas défaire ce qui est déjà acquis.
	if plan.bagChanged then
		pcall(ForgeService.pushInitial, player)
		pcall(CraftingService.pushInitial, player)
	end
	if plan.booksChanged then
		pcall(ClassService.pushInitial, player)
	end
	return plan, nil
end

-- Envoie au joueur l'état de la conversation : le nœud courant, ou la fin, ou le motif de refus.
local function push(player: Player, npcId: string?, result: DialogueFlow.Result, actions: { any }?)
	local payload: { [string]: any } = {
		ok = result.ok,
		reason = result.reason,
		npcId = npcId,
		ended = result.ended,
		actions = actions,
	}
	if result.view ~= nil then
		payload.speaker = result.view.speaker
		payload.text = result.view.text
		payload.options = result.view.options
	end
	RemoteService.push(player, "DialogueNode", payload)
end

-- Requête pour DialogueFlow : les effets sont appliqués avant que la conversation avance. `out` reçoit les
-- demandes d'interface et les choix, traités une fois la réplique suivante envoyée.
local function requestOf(
	player: Player,
	at: Point,
	npc: Point,
	tree: any,
	maxDistance: number?,
	out: { actions: { any }, choices: { any } }
): DialogueFlow.Request
	return {
		now = os.clock(),
		context = contextOf(player),
		player = at,
		npc = npc,
		maxDistance = maxDistance,
		apply = function(effects: { any }): boolean
			local plan = DialogueService.applyEffects(player, effects, tree, tree.npcId)
			if plan == nil then
				return false
			end
			for _, action in plan.actions do
				table.insert(out.actions, action)
			end
			for _, choice in plan.choices do
				table.insert(out.choices, choice)
			end
			return true
		end,
	}
end

local function pointOf(player: Player, npcId: string): Point?
	local conversation = conversations[player]
	if conversation ~= nil and conversation.position ~= nil then
		return toPoint(conversation.position)
	end
	return npcPoint(npcId)
end

-- Ouvre `conversation` : point d'entrée unique, pour les arbres livrés comme pour l'histoire. Renvoie vrai si
-- la fenêtre s'est ouverte. Le fait de jeu « on a parlé à ce PNJ » n'est émis qu'ici.
function DialogueService.openTree(player: Player, conversation: Conversation): boolean
	local tree = conversation.tree
	conversations[player] = conversation
	local at = playerPoint(player)
	local npc = pointOf(player, tree.npcId)
	if at == nil or npc == nil then
		-- Une conversation précédente ne doit pas rester utilisable pendant que la position est inconnue.
		DialogueFlow.close(sessions, player.UserId)
		conversations[player] = nil
		push(player, tree.npcId, {
			ok = false,
			reason = if at == nil then "no_character" else "npc_unknown_position",
			effects = {},
			ended = true,
		})
		return false
	end
	local out = { actions = {}, choices = {} }
	local request = requestOf(player, at, npc, tree, conversation.maxDistance, out)
	local result = DialogueFlow.open(sessions, player.UserId, tree, request)
	push(player, tree.npcId, result, out.actions)
	if not result.ok then
		conversations[player] = nil
		return false
	end
	pcall(GameEvents.emit, player, "npcConversation", { target = tree.npcId })
	return true
end

-- Conversation que l'histoire veut avoir avec ce PNJ, sinon rien. NpcService l'appelle avant d'ouvrir son
-- panneau habituel : vrai = la fenêtre est déjà prise, ne rien ouvrir d'autre.
function DialogueService.tryOpen(player: Player, npcId: string): boolean
	local ask = provider
	local conversation = if ask ~= nil then ask(player, npcId) else nil
	return conversation ~= nil and DialogueService.openTree(player, conversation)
end

-- Branche la source de conversations de l'histoire (StoryService).
function DialogueService.setProvider(source: ((player: Player, npcId: string) -> Conversation?)?)
	provider = source
end

-- Vrai si ce joueur est en pleine conversation.
function DialogueService.isTalking(player: Player): boolean
	return DialogueFlow.npcOf(sessions, player.UserId) ~= nil
end

local function onOpen(player: Player, npcId: string)
	if DialogueService.tryOpen(player, npcId) then
		return
	end
	local tree = DialogueTrees.trees[npcId]
	if tree == nil then
		push(player, npcId, { ok = false, reason = "unknown_npc", effects = {}, ended = true })
		return
	end
	DialogueService.openTree(player, { tree = tree })
end

local function onChoose(player: Player, index: number)
	local npcId = DialogueFlow.npcOf(sessions, player.UserId)
	local tree = DialogueFlow.treeOf(sessions, player.UserId)
	local conversation = conversations[player]
	if npcId == nil or tree == nil or conversation == nil then
		push(player, nil, { ok = false, reason = "no_session", effects = {}, ended = true })
		return
	end
	local at = playerPoint(player)
	local npc = pointOf(player, npcId)
	-- Position inconnue : on ne laisse pas avancer la conversation sans savoir où est le PNJ.
	if at == nil or npc == nil then
		DialogueFlow.close(sessions, player.UserId)
		conversations[player] = nil
		push(player, npcId, { ok = false, reason = "no_character", effects = {}, ended = true })
		return
	end
	local out = { actions = {}, choices = {} }
	local request = requestOf(player, at, npc, tree, conversation.maxDistance, out)
	local result = DialogueFlow.choose(sessions, player.UserId, index, request)
	if result.ended then
		conversations[player] = nil
	end
	push(player, npcId, result, out.actions)
	if conversation.onChoice ~= nil then
		for _, choice in out.choices do
			conversation.onChoice(player, choice.flag, choice.value)
		end
	end
	if result.ok and result.completed and conversation.onCompleted ~= nil then
		conversation.onCompleted(player)
	end
end

function DialogueService.start(config: Options?)
	options = config or {}
	RemoteService.on("DialogueOpen", onOpen)
	RemoteService.on("DialogueChoose", onChoose)
	-- Une conversation ne survit pas à la déconnexion du joueur. Les récompenses, elles, sont dans le profil.
	Players.PlayerRemoving:Connect(function(player: Player)
		DialogueFlow.close(sessions, player.UserId)
		conversations[player] = nil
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
