--!strict
-- Conversations en cours (logique pure, aucune API Roblox). Le serveur garde une session par joueur :
-- quel PNJ, quel nœud de l'arbre, et depuis quand le joueur n'a rien fait. Ce module décide si une
-- ouverture ou un choix est recevable ; l'arbre lui-même reste celui de DialogueTree.
--
-- L'horloge (secondes), les positions (joueur, PNJ) et le contexte joueur sont fournis par l'appelant :
-- ce module ne lit rien de Roblox, donc il se teste sous Lune. Aucune fonction ne déclenche d'effet : les
-- effets renvoyés sont des données, appliquées (ou non) par le serveur.

-- Chargement d'un module voisin, dans Roblox comme dans les tests Lune.
local function load(group: string, name: string): any
	if game ~= nil then
		return (require :: any)((script :: any).Parent.Parent[group][name])
	end
	return (require :: any)("../" .. group .. "/" .. name)
end

local DialogueTree = load("logic", "DialogueTree")

-- Même forme que DialogueTree.Context (non importé : le module est chargé dynamiquement).
export type Context = {
	level: number?,
	quests: { [string]: string }?,
	reputation: { [string]: number }?,
	items: { [string]: number }?,
	flags: { [string]: boolean | string }?,
	friendship: { [string]: number }?,
}

export type Point = { x: number, y: number, z: number }

-- État d'arbre tel que produit par DialogueTree.start / choose.
export type TreeState = { tree: any, nodeId: string, ended: boolean }

export type Session = {
	npcId: string,
	state: TreeState,
	-- Dernier instant d'activité du joueur (secondes, horloge de l'appelant).
	lastSeen: number,
}

-- Sessions par clé (identifiant du joueur). Une clé n'a jamais plus d'une session.
export type Sessions = { [any]: Session }

export type Request = {
	-- Instant courant, en secondes.
	now: number,
	context: Context,
	-- Position du joueur et du PNJ (même repère).
	player: Point,
	npc: Point,
	-- Distance maximale joueur-PNJ, en studs ; DialogueFlow.MAX_DISTANCE si absente.
	maxDistance: number?,
	-- Applique les effets AVANT que la conversation avance. Faux = rien n'a été écrit : la réponse est refusée
	-- (« effects_refused ») et le joueur reste sur la même réplique. Absent = l'appelant applique `effects`.
	apply: ((effects: { any }) -> boolean)?,
}

-- Résultat d'une ouverture ou d'un choix. `view` (speaker, text, options) n'est présent que si la
-- conversation continue ; `effects` sont les effets à appliquer, sous forme de données.
export type Result = {
	ok: boolean,
	reason: string?,
	view: { speaker: string, text: string, options: { any } }?,
	effects: { any },
	ended: boolean,
	-- Vrai si la conversation est allée à son terme (une vraie réponse, pas la sortie de secours).
	completed: boolean?,
	-- Arbre de la conversation close, pour savoir laquelle vient de finir.
	tree: any?,
}

local DialogueFlow = {}

-- Distance joueur-PNJ au-delà de laquelle la conversation s'interrompt. Égale à CLOSE_DISTANCE du
-- DialoguePanel (22 studs) : le serveur n'est jamais plus strict que le panneau, qui se fermerait sinon.
DialogueFlow.MAX_DISTANCE = 22
-- Durée d'inactivité au-delà de laquelle une conversation est expirée (secondes).
DialogueFlow.IDLE_SECONDS = 120

local function finite(value: any): boolean
	return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

local function refusal(reason: string): Result
	return { ok = false, reason = reason, effects = {}, ended = true }
end

function DialogueFlow.newSessions(): Sessions
	return {}
end

-- Vrai si les deux points sont à au plus `maxDistance` l'un de l'autre. Un point incomplet, ou une
-- distance maximale absente, négative ou non finie, refuse : en cas de doute, la conversation ne s'ouvre pas.
function DialogueFlow.inRange(a: Point, b: Point, maxDistance: number?): boolean
	local limit = maxDistance or DialogueFlow.MAX_DISTANCE
	if not finite(limit) or limit < 0 then
		return false
	end
	if type(a) ~= "table" or type(b) ~= "table" then
		return false
	end
	if
		not (
			finite(a.x)
			and finite(a.y)
			and finite(a.z)
			and finite(b.x)
			and finite(b.y)
			and finite(b.z)
		)
	then
		return false
	end
	local dx, dy, dz = a.x - b.x, a.y - b.y, a.z - b.z
	-- Comparaison des carrés : pas de racine carrée à chaque requête.
	return dx * dx + dy * dy + dz * dz <= limit * limit
end

-- Vrai si la session est restée inactive plus de IDLE_SECONDS. Une horloge invalide compte comme expirée.
function DialogueFlow.isExpired(session: Session, now: number): boolean
	if not finite(now) then
		return true
	end
	return now - session.lastSeen > DialogueFlow.IDLE_SECONDS
end

-- Ouvre une conversation avec le PNJ de l'arbre `tree`. Si ce joueur en avait déjà une, elle est remplacée :
-- un joueur n'a jamais deux conversations à la fois. Les conversations des autres joueurs ne sont pas touchées.
function DialogueFlow.open(sessions: Sessions, key: any, tree: any, request: Request): Result
	if key == nil then
		return refusal("no_player")
	end
	if
		type(tree) ~= "table"
		or type(tree.npcId) ~= "string"
		or type(tree.nodes) ~= "table"
		or tree.nodes[tree.start] == nil
	then
		return refusal("unknown_npc")
	end
	if not finite(request.now) then
		return refusal("bad_clock")
	end
	if not DialogueFlow.inRange(request.player, request.npc, request.maxDistance) then
		-- Une conversation précédente ne survit pas à un déplacement qui la rend hors de portée.
		sessions[key] = nil
		return refusal("too_far")
	end

	local state, effects = DialogueTree.start(tree)
	if request.apply ~= nil and #effects > 0 and not request.apply(effects) then
		sessions[key] = nil
		return refusal("effects_refused")
	end
	sessions[key] = { npcId = tree.npcId, state = state, lastSeen = request.now }
	return {
		ok = true,
		view = DialogueTree.view(state, request.context),
		effects = effects,
		ended = false,
	}
end

-- Applique le choix `index` (position dans les réponses proposées, 0 pour la sortie de secours).
-- - Index mal formé (non entier, hors de 0..MAX_CHOICES) : refusé, session intacte.
-- - Aucune session, session expirée, joueur hors de portée : la session est retirée.
-- - Réponse non proposée à ce moment : refusée, session intacte, délai d'inactivité non renouvelé.
-- - Conversation terminée (réponse sans suite) : session retirée, effets renvoyés.
function DialogueFlow.choose(sessions: Sessions, key: any, index: any, request: Request): Result
	if
		type(index) ~= "number"
		or not finite(index)
		or math.floor(index) ~= index
		or index < 0
		or index > DialogueTree.MAX_CHOICES
	then
		return refusal("bad_index")
	end
	local session = sessions[key]
	if session == nil then
		return refusal("no_session")
	end
	if not finite(request.now) or DialogueFlow.isExpired(session, request.now) then
		sessions[key] = nil
		return refusal("expired")
	end
	if not DialogueFlow.inRange(request.player, request.npc, request.maxDistance) then
		sessions[key] = nil
		return refusal("too_far")
	end

	local state, effects, reason = DialogueTree.choose(session.state, index, request.context)
	if reason == "choice_unavailable" then
		-- Le joueur peut réessayer avec une réponse proposée : rien n'est modifié, pas même l'activité.
		return { ok = false, reason = reason, effects = {}, ended = false }
	end
	if reason ~= nil then
		-- État incohérent (nœud absent, conversation déjà close) : on repart d'une conversation neuve.
		sessions[key] = nil
		return refusal(reason)
	end

	session.lastSeen = request.now
	if request.apply ~= nil and #effects > 0 and not request.apply(effects) then
		return { ok = false, reason = "effects_refused", effects = {}, ended = false }
	end
	if state.ended then
		sessions[key] = nil
		return {
			ok = true,
			effects = effects,
			ended = true,
			completed = index ~= 0,
			tree = state.tree,
		}
	end
	session.state = state
	return {
		ok = true,
		view = DialogueTree.view(state, request.context),
		effects = effects,
		ended = false,
	}
end

-- Ferme la conversation du joueur (déconnexion, fermeture du panneau). Sans effet s'il n'y en a pas.
function DialogueFlow.close(sessions: Sessions, key: any)
	sessions[key] = nil
end

-- Arbre de la conversation en cours, ou nil.
function DialogueFlow.treeOf(sessions: Sessions, key: any): any?
	local session = sessions[key]
	return if session ~= nil then session.state.tree else nil
end

-- Identifiant du PNJ de la conversation en cours, ou nil. Sert au serveur pour retrouver sa position.
function DialogueFlow.npcOf(sessions: Sessions, key: any): string?
	local session = sessions[key]
	if session == nil then
		return nil
	end
	return session.npcId
end

-- Retire les sessions expirées et renvoie leur nombre. À appeler périodiquement pour ne pas garder
-- de conversations de joueurs partis sans prévenir.
function DialogueFlow.sweep(sessions: Sessions, now: number): number
	local removed = 0
	for key, session in sessions do
		if DialogueFlow.isExpired(session, now) then
			sessions[key] = nil
			removed += 1
		end
	end
	return removed
end

-- Effets qui donnent quelque chose au joueur : chacun ne s'applique qu'une fois par joueur (correctif C1).
-- Les autres effets (drapeaux, quêtes, boutique) ne sont pas des gains et restent renvoyés à chaque passage.
local REWARD_KINDS: { [string]: boolean } = {
	giveXp = true,
	giveEcus = true,
	giveItem = true,
	giveBook = true,
	reputation = true,
	friendship = true,
}

-- Identifiant stable de chaque effet de récompense d'un arbre, sous la forme « npcId/nodeId/emplacement »
-- (ou « id/nodeId/emplacement » pour un arbre qui a son propre identifiant) :
-- « e<i> » pour le i-ème effet d'entrée du nœud, « c<k>.<i> » pour le i-ème effet de la réponse k.
-- Ces identifiants sont écrits dans le profil (champ dialogueRewarded) : ils ne dépendent que des données de
-- l'arbre, jamais de l'ordre des appels ni de la mémoire du serveur. Renvoie une table effet -> identifiant.
local function rewardIds(tree: any): { [any]: string }
	local ids: { [any]: string } = {}
	if type(tree) ~= "table" or type(tree.nodes) ~= "table" then
		return ids
	end
	local nodeIds: { string } = {}
	for nodeId in tree.nodes do
		if type(nodeId) == "string" then
			table.insert(nodeIds, nodeId)
		end
	end
	-- Ordre trié : si une même table d'effet figurait deux fois, son identifiant ne dépendrait pas de l'ordre
	-- de parcours de la table (qui n'est pas garanti).
	table.sort(nodeIds)
	for _, nodeId in nodeIds do
		local node = tree.nodes[nodeId]
		if type(node) == "table" then
			local base = tostring(tree.id or tree.npcId) .. "/" .. nodeId .. "/"
			for i, effect in node.onEnter or {} do
				if type(effect) == "table" and ids[effect] == nil then
					ids[effect] = base .. "e" .. tostring(i)
				end
			end
			for k, choice in node.choices or {} do
				for i, effect in (type(choice) == "table" and choice.effects or {}) do
					if type(effect) == "table" and ids[effect] == nil then
						ids[effect] = base .. "c" .. tostring(k) .. "." .. tostring(i)
					end
				end
			end
		end
	end
	return ids
end

-- Renvoie les effets à appliquer maintenant. Les récompenses déjà inscrites dans `rewarded` ne sont pas
-- renvoyées ; les nouvelles y sont ajoutées, sur place : c'est la liste d'identifiants du profil, donc elle
-- survit à une reconnexion. Règles :
-- - un effet qui n'est pas une récompense est renvoyé à chaque passage ;
-- - une récompense absente de l'arbre n'a pas d'identifiant : elle n'est jamais accordée, car sans trace elle
--   pourrait l'être à chaque passage ;
-- - profil non chargé (`rewarded` nil) : aucune récompense n'est accordée, les autres effets sont renvoyés.
-- La liste d'effets reçue n'est pas modifiée.
function DialogueFlow.claimRewards(rewarded: { string }?, tree: any, effects: { any }): { any }
	local kept: { any } = {}
	local ids = rewardIds(tree)
	local known: { [string]: boolean } = {}
	if rewarded ~= nil then
		for _, id in rewarded do
			known[id] = true
		end
	end
	for _, effect in effects do
		if type(effect) == "table" and REWARD_KINDS[effect.kind] == true then
			local id = ids[effect]
			if rewarded ~= nil and id ~= nil and known[id] ~= true then
				known[id] = true
				table.insert(rewarded, id)
				table.insert(kept, effect)
			end
		else
			table.insert(kept, effect)
		end
	end
	return kept
end

-- Vrai si la liste d'effets contient au moins une récompense (gain) : sert à journaliser un refus.
function DialogueFlow.hasReward(effects: { any }): boolean
	for _, effect in effects do
		if type(effect) == "table" and REWARD_KINDS[effect.kind] == true then
			return true
		end
	end
	return false
end

-- Identifiants de toutes les récompenses d'un arbre (une entrée par effet de gain, triés). Sert aux tests :
-- chaque identifiant doit tenir dans une clé de profil (DataSchema.LIMITS.idLength).
function DialogueFlow.rewardIdsOf(tree: any): { string }
	local list: { string } = {}
	for effect, id in rewardIds(tree) do
		if REWARD_KINDS[effect.kind] == true then
			table.insert(list, id)
		end
	end
	table.sort(list)
	return list
end

return DialogueFlow
