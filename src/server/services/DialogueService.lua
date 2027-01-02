--!strict
-- Serveur des conversations : ouvre une conversation sur demande (remote DialogueOpen) ou pour l'histoire
-- (`play`), reçoit les choix (DialogueChoose) et renvoie le nœud courant (DialogueNode). Il garde une session
-- par joueur (shared/logic/DialogueFlow.lua) et contrôle la distance à chaque action.
-- Les effets d'une réplique s'appliquent tous ou aucun, avant que la conversation n'avance
-- (DialogueFlow.applyEffects) ; les gains déjà pris sont inscrits dans le profil (dialogueRewarded).
-- Désactivé par défaut : ServerConfig.features.dialogue.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Books = require(Shared.logic.Books)
local ClassData = require(Shared.data.ClassData)
local Classes = require(Shared.logic.Classes)
local ConsumableData = require(Shared.data.ConsumableData)
local DialogueFlow = require(Shared.logic.DialogueFlow)
local DialogueTrees = require(Shared.data.DialogueTrees)
local MaterialData = require(Shared.data.MaterialData)
local ProgressionData = require(Shared.data.ProgressionData)
local DataService = require(script.Parent.Parent.persistence.DataService)
local RemoteService = require(script.Parent.Parent.remotes.RemoteService)
local AuditLog = require(script.Parent.AuditLog)
local ClassService = require(script.Parent.ClassService)
local CraftingService = require(script.Parent.CraftingService)
local ForgeService = require(script.Parent.ForgeService)
local GameEvents = require(script.Parent.GameEvents)
local NpcService = require(script.Parent.NpcService)
local ProgressionService = require(script.Parent.ProgressionService)

export type Point = DialogueFlow.Point

-- Réglages injectés par le démarrage.
export type Options = {
	-- Position actuelle d'un PNJ (identifiant du PNJ) ; nil si inconnue. Sans elle, aucune conversation
	-- ne s'ouvre : le serveur refuse plutôt que de deviner une position.
	positionOf: ((npcId: string) -> Vector3?)?,
	-- Contexte joueur lu par les conditions des réponses ; par défaut, tout le profil.
	contextOf: ((player: Player) -> DialogueFlow.Context)?,
}

-- Scène jouée pour l'histoire (voir `play`).
export type Scene = {
	tree: any,
	-- Où se tient la scène en ce moment : personnage ou objet.
	at: () -> Vector3?,
	-- Appelé à la fin ; `completed` est faux si le joueur a remis la conversation à plus tard.
	onEnd: (completed: boolean) -> (),
}

local DialogueService = {}

-- Période de nettoyage des conversations expirées (secondes) : bien en deçà de IDLE_SECONDS.
local SWEEP_SECONDS = 30

local sessions = DialogueFlow.newSessions()
local options: Options = {}
local started = false
-- Conversation en cours de chaque joueur : son arbre, sa position, et la suite à donner.
local scenes: { [Player]: Scene } = {}
-- États de quêtes et drapeaux calculés fournis par l'histoire (voir `setStoryContext`).
local storyContext: ((player: Player, data: any) -> ({ [string]: string }, { [string]: string }))? =
	nil

local classes = Classes.new(ClassData, ProgressionData.stats.affinity)
local books = Books.new({
	changeCooldownSeconds = ClassData.changeCooldownSeconds,
	commonBookPrice = ClassData.commonBookPrice,
	maxBooksPerPlayer = ClassData.maxBooksPerPlayer,
}, classes)

local knownMaterials: { [string]: boolean } = {}
for _, material in MaterialData.materials do
	knownMaterials[material.id] = true
end
local knownConsumables: { [string]: boolean } = {}
for _, consumable in ConsumableData.consumables do
	knownConsumables[consumable.id] = true
end

local function newEnv(): DialogueFlow.Env
	return {
		now = os.time(),
		isMaterial = function(id: string): boolean
			return knownMaterials[id] == true
		end,
		isConsumable = function(id: string): boolean
			return knownConsumables[id] == true
		end,
		books = books,
		newId = function(): string
			return HttpService:GenerateGUID(false)
		end,
	}
end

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

local function scenePoint(scene: Scene): Point?
	local position = scene.at()
	return if position ~= nil then toPoint(position) else nil
end

local function contextOf(player: Player): DialogueFlow.Context
	local custom = options.contextOf
	if custom ~= nil then
		return custom(player)
	end
	local data = DataService.get(player)
	local quests, extra = nil, nil
	if storyContext ~= nil and data ~= nil then
		quests, extra = storyContext(player, data)
	end
	return DialogueFlow.contextOf(data, quests, extra)
end

-- Suite d'une réplique acceptée : ce que le profil seul ne fait pas (expérience, quête, boutique, envois).
local function followUp(player: Player, applied: DialogueFlow.Applied)
	if applied.xp > 0 then
		local ok = pcall(ProgressionService.grant, player, applied.xp, 0)
		if not ok then
			AuditLog.record(
				"dialogue_effect_failed",
				{ userId = player.UserId, kind = "giveXp" },
				"warn"
			)
		end
	end
	local cut: { [string]: number } = applied.cut or {}
	for id, count in cut do
		AuditLog.record("reward_cut", { userId = player.UserId, item = id, count = count }, "warn")
	end
	if applied.inventory then
		pcall(ForgeService.pushInitial, player)
		pcall(CraftingService.pushInitial, player)
	end
	if applied.book ~= nil then
		pcall(ClassService.pushInitial, player)
		pcall(ProgressionService.pushInitial, player)
	end
	for _, questId in applied.quests do
		-- Une quête principale démarre d'elle-même : seules les quêtes secondaires sont à accepter ici.
		pcall(NpcService.startQuest, player, questId)
	end
	for flag, value in applied.flags do
		pcall(GameEvents.emit, player, "choiceMade", { target = flag, value = value })
	end
end

-- Envoie au joueur l'état de la conversation : le nœud courant, ou la fin, ou le motif de refus.
local function push(player: Player, scene: Scene?, result: DialogueFlow.Result, shop: string?)
	local payload: { [string]: any } = {
		ok = result.ok,
		reason = result.reason,
		npcId = if scene ~= nil then scene.tree.npcId else nil,
		ended = result.ended,
		shop = shop,
	}
	if result.view ~= nil then
		payload.speaker = result.view.speaker
		payload.text = result.view.text
		payload.options = result.view.options
		if scene ~= nil then
			payload.keyed = scene.tree.keyed == true
			payload.position = scene.at()
		end
	end
	RemoteService.push(player, "DialogueNode", payload)
end

local function refuse(player: Player, scene: Scene?, reason: string)
	DialogueFlow.close(sessions, player.UserId)
	scenes[player] = nil
	push(player, scene, { ok = false, reason = reason, effects = {}, ended = true })
end

-- Requête commune à l'ouverture et au choix. `box.applied` reçoit ce qui reste à faire après l'écriture.
local function requestFor(
	player: Player,
	at: Point,
	npc: Point,
	box: { applied: DialogueFlow.Applied? }
): DialogueFlow.Request
	return {
		now = os.clock(),
		context = contextOf(player),
		player = at,
		npc = npc,
		commit = function(tree: any, effects: { any }): (boolean, string?)
			local applied, reason =
				DialogueFlow.applyEffects(DataService.get(player), tree, effects, newEnv())
			if applied == nil then
				AuditLog.record(
					"dialogue_effects_refused",
					{ userId = player.UserId, tree = tree.id or tree.npcId, reason = reason },
					"warn"
				)
				return false, reason
			end
			box.applied = applied
			return true, nil
		end,
		refresh = function(): DialogueFlow.Context
			return contextOf(player)
		end,
	}
end

local function open(player: Player, scene: Scene): boolean
	local at, npc = playerPoint(player), scenePoint(scene)
	if at == nil or npc == nil then
		-- Une conversation précédente ne doit pas rester utilisable pendant que la position est inconnue.
		refuse(player, scene, if at == nil then "no_character" else "npc_unknown_position")
		return false
	end
	local box: { applied: DialogueFlow.Applied? } = {}
	local result =
		DialogueFlow.open(sessions, player.UserId, scene.tree, requestFor(player, at, npc, box))
	if result.ok then
		scenes[player] = scene
	else
		scenes[player] = nil
	end
	push(player, scene, result, if box.applied ~= nil then box.applied.shop else nil)
	if box.applied ~= nil then
		followUp(player, box.applied)
	end
	return result.ok
end

local function onOpen(player: Player, npcId: string)
	open(player, {
		tree = DialogueTrees.trees[npcId],
		at = function(): Vector3?
			local positionOf = options.positionOf
			return if positionOf ~= nil then positionOf(npcId) else nil
		end,
		onEnd = function() end,
	})
end

local function onChoose(player: Player, index: number)
	local scene = scenes[player]
	if scene == nil or DialogueFlow.npcOf(sessions, player.UserId) == nil then
		refuse(player, nil, "no_session")
		return
	end
	local at, npc = playerPoint(player), scenePoint(scene)
	-- Position inconnue : on ne laisse pas avancer la conversation sans savoir où elle se tient.
	if at == nil or npc == nil then
		refuse(player, scene, "no_character")
		return
	end
	local box: { applied: DialogueFlow.Applied? } = {}
	local result =
		DialogueFlow.choose(sessions, player.UserId, index, requestFor(player, at, npc, box))
	if result.ended then
		scenes[player] = nil
	end
	push(player, scene, result, if box.applied ~= nil then box.applied.shop else nil)
	if box.applied ~= nil then
		followUp(player, box.applied)
	end
	if result.ok and result.ended then
		scene.onEnd(result.completed == true)
	end
end

-- Joue une scène de l'histoire. Renvoie faux si elle n'a pas pu s'ouvrir (trop loin, service éteint).
function DialogueService.play(player: Player, scene: Scene): boolean
	if not started then
		return false
	end
	return open(player, scene)
end

-- Branche ce que l'histoire sait du joueur : états de ses quêtes, drapeaux calculés (jamais enregistrés).
function DialogueService.setStoryContext(provider: (
	player: Player,
	data: any
) -> ({ [string]: string }, { [string]: string }))
	storyContext = provider
end

function DialogueService.start(config: Options?)
	assert(not started, "DialogueService already started")
	started = true
	options = config or {}
	RemoteService.on("DialogueOpen", onOpen)
	RemoteService.on("DialogueChoose", onChoose)
	NpcService.setTreeLookup(function(npcId: string): boolean
		return DialogueTrees.trees[npcId] ~= nil
	end)
	-- Une conversation ne survit pas à la déconnexion du joueur. Les récompenses, elles, sont dans le profil.
	Players.PlayerRemoving:Connect(function(player: Player)
		DialogueFlow.close(sessions, player.UserId)
		scenes[player] = nil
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
