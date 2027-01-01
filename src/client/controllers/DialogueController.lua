--!strict
-- Contrôleur client des conversations avec les PNJ. Il reçoit le nœud courant du serveur (remote DialogueNode),
-- le garde pour l'interface, et envoie les intentions du joueur (DialogueOpen, DialogueChoose). Il ne décide
-- jamais du contenu : avant d'envoyer, il ne fait que vérifier la forme (type, bornes, réponse proposée) et la
-- cadence, pour éviter les requêtes qui seraient rejetées. Le serveur valide de nouveau tout. Il ne démarre rien
-- de lui-même ; DialoguePanel s'abonne par `onNode` et affiche ce qu'il garde.
-- Il montre aussi l'objet que l'histoire demande de toucher (remote StoryState), par une invite locale.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local DialogueTrees = require(Shared.data.DialogueTrees)
local Lieux = require(Shared.data.histoire.Lieux)
local ObjetsTenusData = require(Shared.data.ObjetsTenusData)
local ServerConfig = require(Shared.data.ServerConfig)
local Strings = require(Shared.data.Strings)
local Noms = require(Shared.data.noms.Noms)
local DialogueTree = require(Shared.logic.DialogueTree)
local HeldObjects = require(script.Parent.Parent.ui.HeldObjects)
local RemoteClient = require(script.Parent.RemoteClient)

export type Option = { index: number, text: string, exit: boolean }
export type View = {
	npcId: string,
	speaker: string,
	text: string,
	options: { Option },
	-- Où se tient la conversation : le panneau se ferme quand le joueur s'en éloigne.
	position: Vector3?,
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
local shopHandler: ((npcId: string) -> ())? = nil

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
		-- Refus sans fin (objet manquant, réponse fermée) : la même réplique reste affichée, avec le motif.
		if payload.ended ~= false then
			current = nil
		end
		notify()
		return
	end
	lastReason = nil
	if type(payload.shop) == "string" and shopHandler ~= nil then
		task.defer(shopHandler, payload.shop)
	end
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
	-- Scènes de l'histoire : le serveur envoie des clés, traduites ici dans la langue du joueur.
	local keyed = payload.keyed == true
	local list: { Option } = {}
	for _, option in payload.options do
		table.insert(list, {
			index = option.index,
			-- 0 : sortie de secours, la même dans toutes les conversations.
			text = if option.index == 0
				then Strings.get(if keyed then "hist_partir" else "npc_bye")
				elseif keyed then Strings.get(option.text)
				else Noms.dire(option.text),
			exit = option.exit,
		})
	end
	current = {
		npcId = payload.npcId,
		speaker = if keyed then Strings.get(payload.speaker) else Noms.dire(payload.speaker),
		text = if keyed then Strings.get(payload.text) else Noms.dire(payload.text),
		options = list,
		position = if typeof(payload.position) == "Vector3" then payload.position else nil,
	}
	notify()
end

-- Invite du point de l'histoire : une ancre invisible et une lueur douce, pour ce joueur seulement.
local storyAnchor: Part? = nil
local GLOW_COLOR = Color3.fromRGB(255, 205, 120)
-- Le serveur place l'invite à deux studs au-dessus du sol.
local HAUTEUR_INVITE = 2
-- Recherche du sol sous un objet posé à côté du point.
local SOL_DEPUIS, SOL_LONG = 6, 20

-- Drapeau `objets3D` : vrais objets au point de l'histoire, chez ce joueur seulement (l'invite et les règles ne
-- changent pas). `passager` part avec le point ; un décor `reste` est posé une fois.
local passager: Folder? = nil
local poses: { [string]: Folder } = {}

local function solSous(position: Vector3): number
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignores: { Instance } = {}
	for _, player in Players:GetPlayers() do
		if player.Character ~= nil then
			table.insert(ignores, player.Character)
		end
	end
	for _, dossier in poses do
		table.insert(ignores, dossier)
	end
	params.FilterDescendantsInstances = ignores
	local hit = Workspace:Raycast(
		position + Vector3.new(0, SOL_DEPUIS, 0),
		Vector3.new(0, -SOL_LONG, 0),
		params
	)
	return if hit ~= nil then hit.Position.Y else position.Y
end

local function poserObjets(id: string, sol: Vector3)
	local decor = ObjetsTenusData.histoire[id]
	if decor == nil or poses[id] then
		return
	end
	local point: any = Lieux.points[id]
	local batiment = if point ~= nil and point.dans ~= nil then Lieux.batiments[point.dans] else nil
	local repere = CFrame.new(sol)
		* CFrame.Angles(0, math.rad(if batiment ~= nil then batiment.lacet else 0), 0)
	local dossier = Instance.new("Folder")
	dossier.Name = "StoryObjets"
	for _, pose in decor.objets do
		local model = HeldObjects.modele(ObjetsTenusData.dossiers.histoire, pose.modele)
		if model == nil then
			dossier:Destroy() -- pas encore importé : l'invite et sa lueur suffisent, comme avant
			return
		end
		local at = repere * CFrame.new(pose.at[1], 0, pose.at[2])
		-- Au point même, le serveur a déjà trouvé le sol.
		local y = if pose.at[1] == 0 and pose.at[2] == 0 then sol.Y else solSous(at.Position)
		model:PivotTo(
			at * CFrame.new(0, y - sol.Y, 0) * CFrame.Angles(0, math.rad(pose.lacet or 0), 0)
		)
		model.Parent = dossier
	end
	dossier.Parent = Workspace
	if decor.reste then
		poses[id] = dossier
	else
		passager = dossier
	end
end

local function onStoryState(payload: any)
	if passager ~= nil then
		passager:Destroy()
		passager = nil
	end
	if storyAnchor ~= nil then
		storyAnchor:Destroy()
		storyAnchor = nil
	end
	if
		type(payload) ~= "table"
		or type(payload.id) ~= "string"
		or typeof(payload.position) ~= "Vector3"
		or type(payload.name) ~= "string"
		or type(payload.action) ~= "string"
	then
		return -- rien à toucher ici
	end
	local id: string = payload.id
	local anchor = Instance.new("Part")
	anchor.Name = "StoryPoint"
	anchor.Size = Vector3.one
	anchor.Transparency = 1
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanTouch = false
	anchor.CanQuery = false
	anchor.Position = payload.position
	local glow = Instance.new("PointLight")
	glow.Color = GLOW_COLOR
	glow.Brightness = 1.2
	glow.Range = 10
	glow.Shadows = false
	glow.Parent = anchor
	local prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText = Strings.get(payload.name)
	prompt.ActionText = Strings.get(payload.action)
	prompt.MaxActivationDistance = if type(payload.radius) == "number" then payload.radius else 10
	prompt.RequiresLineOfSight = false
	prompt.Triggered:Connect(function()
		if current == nil then
			RemoteClient.fire("StoryInteract", id)
		end
	end)
	prompt.Parent = anchor
	anchor.Parent = Workspace
	storyAnchor = anchor
	poserObjets(id, payload.position - Vector3.new(0, HAUTEUR_INVITE, 0))
end

-- Écoute les nœuds envoyés par le serveur. Sans effet si déjà démarré.
function DialogueController.start()
	if started then
		return
	end
	started = true
	-- La connexion reste active toute la session : pas besoin de la garder pour la retirer.
	RemoteClient.listen("DialogueNode", onNode)
	if (ServerConfig.features :: any).story == true then
		-- À part : l'attente du remote ne doit pas retarder les conversations.
		task.spawn(RemoteClient.listen, "StoryState", onStoryState)
	end
end

-- Nœud courant (locuteur, texte, réponses accessibles), ou nil hors conversation.
function DialogueController.getNode(): View?
	return current
end

-- Motif du dernier refus du serveur (« too_far », « expired »…), ou nil.
function DialogueController.lastReason(): string?
	return lastReason
end

-- Reçoit la demande d'ouvrir une boutique au cours d'une conversation (identifiant du marchand).
function DialogueController.onShop(handler: (npcId: string) -> ())
	shopHandler = handler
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
