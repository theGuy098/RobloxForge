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
local QuestFlow = load("logic", "QuestFlow")
local Reputation = load("logic", "Reputation")
local ReputationData = load("data", "ReputationData")

-- Même forme que DialogueTree.Context (non importé : le module est chargé dynamiquement).
export type Context = {
	level: number?,
	quests: { [string]: string }?,
	reputation: { [string]: number }?,
	items: { [string]: number }?,
	hasClass: boolean?,
	flags: { [string]: any }?,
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
	-- Applique les effets, tout ou rien, avant que la conversation n'avance. S'il refuse, elle reste où elle est.
	commit: ((tree: any, effects: { any }) -> (boolean, string?))?,
	-- Contexte relu après `commit` : la réplique suivante voit le drapeau ou l'objet qui vient de changer.
	refresh: (() -> Context)?,
}

-- Résultat d'une ouverture ou d'un choix. `view` (speaker, text, options) n'est présent que si la
-- conversation continue ; `effects` sont les effets à appliquer, sous forme de données.
export type Result = {
	ok: boolean,
	reason: string?,
	view: { speaker: string, text: string, options: { any } }?,
	effects: { any },
	ended: boolean,
	-- Conversation terminée par une vraie sortie (ni « plus tard », ni sortie de secours) : la scène est jouée.
	completed: boolean?,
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

local function contextAfter(request: Request): Context
	return if request.refresh ~= nil then request.refresh() else request.context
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

	local state, effects = DialogueTree.start(tree, request.context)
	if request.commit ~= nil then
		local ok, reason = request.commit(tree, effects)
		if not ok then
			sessions[key] = nil
			return refusal(reason or "effect_refused")
		end
	end
	sessions[key] = { npcId = tree.npcId, state = state, lastSeen = request.now }
	return {
		ok = true,
		view = DialogueTree.view(state, contextAfter(request)),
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

	local choice = (session.state.tree.nodes[session.state.nodeId] or { choices = {} }).choices[index]
	local completed = choice ~= nil and choice.later ~= true
	if request.commit ~= nil then
		local ok, refused = request.commit(session.state.tree, effects)
		if not ok then
			-- Rien n'a été appliqué : la même réplique reste affichée, le joueur peut répondre autre chose.
			return {
				ok = false,
				reason = refused or "effect_refused",
				view = DialogueTree.view(session.state, request.context),
				effects = {},
				ended = false,
			}
		end
	end

	session.lastSeen = request.now
	if state.ended then
		sessions[key] = nil
		return { ok = true, effects = effects, ended = true, completed = completed }
	end
	session.state = state
	return {
		ok = true,
		view = DialogueTree.view(state, contextAfter(request)),
		effects = effects,
		ended = false,
	}
end

-- Ferme la conversation du joueur (déconnexion, fermeture du panneau). Sans effet s'il n'y en a pas.
function DialogueFlow.close(sessions: Sessions, key: any)
	sessions[key] = nil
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
-- `takeItem` et `giveBook` en font partie : un don ou un livre ne se rejoue pas si la scène recommence.
local REWARD_KINDS: { [string]: boolean } = {
	giveXp = true,
	giveItem = true,
	reputation = true,
	takeItem = true,
	giveBook = true,
}

-- Identifiant stable de chaque effet de récompense d'un arbre, sous la forme « npcId/nodeId/emplacement » :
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
	-- Une marque commune remplace l'emplacement : un seul des effets qui la portent sera accordé.
	for effect in ids do
		if type(effect.claim) == "string" then
			ids[effect] = tostring(tree.id or tree.npcId) .. "/claim/" .. effect.claim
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

-- ---------------------------------------------------------------------------------------------
-- Application des effets au profil, et contexte lu dans le profil.
-- ---------------------------------------------------------------------------------------------

-- Ce que l'appelant fournit pour appliquer des effets : l'heure, les catalogues, les livres de classe.
export type Env = {
	-- Heure du serveur (os.time), pour les plafonds journaliers de réputation.
	now: number,
	isMaterial: (id: string) -> boolean,
	isConsumable: (id: string) -> boolean,
	-- Livres de classe (module Books) et identifiant neuf ; absents = aucun livre donné.
	books: any?,
	newId: (() -> string)?,
}

-- Ce qu'il reste à faire au service une fois le profil écrit.
export type Applied = {
	xp: number,
	flags: { [string]: string },
	quests: { string },
	shop: string?,
	book: string?,
	-- Vrai si des objets, des matériaux ou des livres ont changé (inventaire à renvoyer au client).
	inventory: boolean,
	-- Quantités perdues au plafond d'une pile (objet -> nombre), à journaliser par le service.
	cut: { [string]: number }?,
}

-- Mêmes bornes que DataSchema.LIMITS (storyFlags, flagValue, dialogueRewards, counter).
DialogueFlow.MAX_FLAGS = 100
DialogueFlow.MAX_FLAG_VALUE = 32
DialogueFlow.MAX_REWARDED = 500
DialogueFlow.MAX_STOCK = 1000000000

local function tableOr(value: any): { [string]: any }
	return if type(value) == "table" then value else {}
end

-- Contexte d'un joueur lu dans son profil. Un champ absent se lit comme vide : aucune condition n'échoue à
-- cause d'un profil ancien. `quests` : états déjà connus de l'appelant (histoire) ; `extra` : drapeaux
-- calculés, jamais enregistrés (variante du secret de la marque, etc.).
function DialogueFlow.contextOf(
	profile: any,
	quests: { [string]: string }?,
	extra: { [string]: string }?
): Context
	local data = tableOr(profile)
	local items: { [string]: number } = {}
	for key, count in tableOr(data.materials) do
		if type(count) == "number" then
			local base = string.match(key, "^(.-)@%a+$") or key
			items[base] = (items[base] or 0) + count
		end
	end
	for key, count in tableOr(data.consumables) do
		if type(count) == "number" then
			items[key] = (items[key] or 0) + count
		end
	end
	local states: { [string]: string } = {}
	local side = tableOr(data.quests)
	for id in tableOr(side.active) :: { [string]: any } do
		states[id] = "active"
	end
	local main = tableOr(data.mainQuest)
	if type(main.current) == "string" then
		states[main.current] = "active"
	end
	for _, list in { tableOr(side.done), tableOr(main.done) } :: { any } do
		for id, done in list :: { [string]: any } do
			if done == true then
				states[id] = "done"
			end
		end
	end
	for id, state in tableOr(quests) do
		states[id] = state
	end
	local points: { [string]: number } = {}
	for city in tableOr(data.reputation) :: { [string]: any } do
		points[city] = Reputation.points(data.reputation, city)
	end
	local flags: { [string]: any } = table.clone(tableOr(data.storyFlags))
	for id, value in tableOr(extra) do
		flags[id] = value
	end
	return {
		level = if type(data.level) == "number" then data.level else 1,
		quests = states,
		reputation = points,
		items = items,
		hasClass = type(data.classId) == "string" and data.classId ~= "",
		flags = flags,
	}
end

-- Variation de réputation d'un montant libre, avec les plafonds journaliers habituels. Un plafond atteint
-- n'est pas une erreur : le joueur gagne ce qui reste, parfois rien.
local function shiftReputation(state: any, city: string, amount: number, now: number): any
	local data = table.clone(ReputationData)
	data.gains = { dialogue = math.abs(amount) }
	data.losses = { dialogue = math.abs(amount) }
	local shift = if amount > 0 then Reputation.gain else Reputation.loss
	return (shift(data, state, city, "dialogue", now))
end

local function isCity(city: any): boolean
	return table.find(ReputationData.cities, city) ~= nil
end

-- Applique tous les effets d'une réplique au profil, ou aucun. Tout est vérifié sur des copies ; le profil
-- n'est écrit qu'à la fin, d'un seul tenant. Renvoie ce que le service doit encore faire, ou nil et le motif.
-- - Un gain déjà pris est ignoré (rejouer une réplique ne paie pas deux fois).
-- - Un choix d'histoire est définitif : écrire une autre valeur est refusé (« choice_locked »).
function DialogueFlow.applyEffects(
	profile: any,
	tree: any,
	effects: { any },
	env: Env
): (Applied?, string?)
	if type(profile) ~= "table" then
		return nil, "profile_missing"
	end
	local rewarded: { string } = table.clone(tableOr(profile.dialogueRewarded) :: any)
	local due = DialogueFlow.claimRewards(rewarded, tree, effects)
	if #rewarded > DialogueFlow.MAX_REWARDED then
		return nil, "rewards_full"
	end
	local materials = table.clone(tableOr(profile.materials))
	local consumables = table.clone(tableOr(profile.consumables))
	local flags = table.clone(tableOr(profile.storyFlags))
	local reputation = tableOr(profile.reputation)
	local applied: Applied = { xp = 0, flags = {}, quests = {}, inventory = false }

	for _, effect in due do
		local kind = effect.kind
		if kind == "giveXp" then
			applied.xp += effect.amount
		elseif kind == "giveItem" then
			local stock = if env.isMaterial(effect.item)
				then materials
				elseif env.isConsumable(effect.item) then consumables
				else nil
			if stock == nil then
				return nil, "unknown_item"
			end
			local wanted = (stock[effect.item] or 0) + effect.count
			stock[effect.item] = math.min(wanted, DialogueFlow.MAX_STOCK)
			if wanted > DialogueFlow.MAX_STOCK then
				local cut: { [string]: number } = applied.cut or {}
				cut[effect.item] = wanted - DialogueFlow.MAX_STOCK
				applied.cut = cut
			end
			applied.inventory = true
		elseif kind == "takeItem" then
			local owned = consumables[effect.item] or 0
			if env.isConsumable(effect.item) and owned >= effect.count then
				consumables[effect.item] = if owned == effect.count
					then nil
					else owned - effect.count
			elseif not QuestFlow.takeMaterial(materials, effect.item, effect.count) then
				return nil, "not_enough_items"
			end
			applied.inventory = true
		elseif kind == "setFlag" then
			local value = effect.value or DialogueTree.FLAG_SET
			local held = flags[effect.flag]
			if held ~= nil and held ~= value then
				return nil, "choice_locked"
			end
			if #value > DialogueFlow.MAX_FLAG_VALUE then
				return nil, "bad_flag"
			end
			flags[effect.flag] = value
			applied.flags[effect.flag] = value
		elseif kind == "reputation" then
			if not isCity(effect.city) then
				return nil, "unknown_city"
			end
			reputation = shiftReputation(reputation, effect.city, effect.amount, env.now)
		elseif kind == "giveBook" then
			if env.books == nil or env.newId == nil or applied.book ~= nil then
				return nil, "no_books"
			end
			applied.book = effect.class
		elseif kind == "startQuest" then
			table.insert(applied.quests, effect.quest)
		elseif kind == "openShop" then
			applied.shop = effect.npc
		else
			return nil, "unknown_effect"
		end
	end
	local count = 0
	for _ in flags do
		count += 1
	end
	if count > DialogueFlow.MAX_FLAGS then
		return nil, "too_many_flags"
	end
	-- Le livre est la dernière étape qui peut refuser ; `Books.grant` vérifie tout avant d'écrire.
	if applied.book ~= nil then
		local books, id = env.books, (env.newId :: () -> string)()
		local ok, reason = books.grant(profile, applied.book, id)
		if not ok and reason ~= "already_owned" then
			return nil, reason
		end
		-- Première classe : le livre reçu est ouvert tout de suite. Sinon, il attend dans le sac.
		if ok and profile.classId == nil then
			books.equip(profile, id, env.now)
		end
		applied.inventory = true
	end

	profile.materials = materials
	profile.consumables = consumables
	profile.storyFlags = flags
	profile.reputation = reputation
	profile.dialogueRewarded = rewarded
	return applied, nil
end

return DialogueFlow
