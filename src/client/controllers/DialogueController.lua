--!strict
-- Contrôleur client des conversations avec les PNJ. Il reçoit le nœud courant du serveur (remote DialogueNode),
-- le garde pour l'interface, et envoie les intentions du joueur (DialogueOpen, DialogueChoose). Il ne décide
-- jamais du contenu : avant d'envoyer, il ne fait que vérifier la forme (type, bornes, réponse proposée) et la
-- cadence, pour éviter les requêtes qui seraient rejetées. Le serveur valide de nouveau tout. Il ne démarre rien
-- de lui-même et ne modifie pas DialoguePanel (branchement décrit dans docs/dialogues_integration.md).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local DialogueTrees = require(Shared.data.DialogueTrees)
local DialogueTree = require(Shared.logic.DialogueTree)
local RemoteClient = require(script.Parent.RemoteClient)

export type Option = { index: number, text: string, exit: boolean }
export type View = {
	npcId: string,
	speaker: string,
	text: string,
	options: { Option },
}

local DialogueController = {}

-- Délai minimal entre deux choix (secondes) : le serveur accepte davantage, mais un double clic ne doit pas
-- envoyer deux réponses à la suite.
local MIN_CHOOSE_INTERVAL = 0.25

local started = false
local current: View? = nil
local lastReason: string? = nil
local lastChooseAt = -math.huge
local listeners: { (view: View?) -> () } = {}

local function isWhole(value: any): boolean
	return type(value) == "number" and value == value and math.floor(value) == value
end

-- Vérifie la forme d'un nœud reçu. Une réponse mal formée rend la conversation inutilisable côté client.
local function validOption(option: any): boolean
	return type(option) == "table"
		and isWhole(option.index)
		and option.index >= 0
		and option.index <= DialogueTree.MAX_CHOICES
		and type(option.text) == "string"
		and type(option.exit) == "boolean"
end

local function notify()
	for _, callback in listeners do
		local ok, err = pcall(function()
			callback(current)
		end)
		if not ok then
			warn("[RobloxForge] DialogueController : écouteur en erreur : " .. tostring(err))
		end
	end
end

local function onNode(payload: any)
	if type(payload) ~= "table" or type(payload.ok) ~= "boolean" then
		warn("[RobloxForge] DialogueController : réponse de conversation mal formée")
		current = nil
		notify()
		return
	end
	if not payload.ok then
		lastReason = if type(payload.reason) == "string" then payload.reason else "refused"
		current = nil
		notify()
		return
	end
	lastReason = nil
	if payload.ended == true then
		current = nil
		notify()
		return
	end
	local valid = type(payload.npcId) == "string"
		and type(payload.speaker) == "string"
		and type(payload.text) == "string"
		and type(payload.options) == "table"
		and #payload.options > 0
	if valid then
		for _, option in payload.options do
			if not validOption(option) then
				valid = false
				break
			end
		end
	end
	if not valid then
		warn("[RobloxForge] DialogueController : nœud de conversation incomplet, ignoré")
		current = nil
		notify()
		return
	end
	current = {
		npcId = payload.npcId,
		speaker = payload.speaker,
		text = payload.text,
		options = payload.options,
	}
	notify()
end

-- Écoute les nœuds envoyés par le serveur. Sans effet si déjà démarré.
function DialogueController.start()
	if started then
		return
	end
	started = true
	-- La connexion reste active toute la session : pas besoin de la garder pour la retirer.
	RemoteClient.listen("DialogueNode", onNode)
end

-- Nœud courant (locuteur, texte, réponses accessibles), ou nil hors conversation.
function DialogueController.getNode(): View?
	return current
end

-- Motif du dernier refus du serveur (« too_far », « expired »…), ou nil.
function DialogueController.lastReason(): string?
	return lastReason
end

-- S'abonne aux changements de nœud. Renvoie la fonction qui retire l'abonnement.
function DialogueController.onNode(callback: (view: View?) -> ()): () -> ()
	table.insert(listeners, callback)
	return function()
		local index = table.find(listeners, callback)
		if index ~= nil then
			table.remove(listeners, index)
		end
	end
end

-- Demande l'ouverture d'une conversation avec un PNJ livré. Renvoie faux si l'identifiant est inconnu
-- ou si la requête n'a pas pu partir. La réponse arrive ensuite par onNode.
function DialogueController.open(npcId: string): boolean
	if type(npcId) ~= "string" or DialogueTrees.trees[npcId] == nil then
		return false
	end
	return RemoteClient.fire("DialogueOpen", npcId)
end

-- Envoie le choix d'index donné. Refuse (faux) si : pas de conversation, index non entier ou hors bornes,
-- réponse absente du nœud affiché, ou cadence trop rapide. Le nœud affiché n'est remplacé qu'à la réponse
-- du serveur.
function DialogueController.choose(index: number): boolean
	local node = current
	if node == nil or not isWhole(index) then
		return false
	end
	if index < 0 or index > DialogueTree.MAX_CHOICES then
		return false
	end
	local offered = false
	for _, option in node.options do
		if option.index == index then
			offered = true
			break
		end
	end
	if not offered then
		return false
	end
	local now = os.clock()
	if now - lastChooseAt < MIN_CHOOSE_INTERVAL then
		return false
	end
	lastChooseAt = now
	return RemoteClient.fire("DialogueChoose", index)
end

-- Oublie la conversation affichée côté client (fermeture du panneau). Le serveur la retire à son expiration.
function DialogueController.forget()
	if current == nil then
		return
	end
	current = nil
	notify()
end

return DialogueController
