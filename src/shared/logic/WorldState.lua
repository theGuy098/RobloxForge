--!strict
-- L'état du monde partagé par tous les serveurs (PD §19, §24). Logique pure : le stockage, la messagerie et
-- l'heure sont fournis par l'appelant.
--
-- Principe : on ne fait qu'ajouter. Chaque serveur regroupe ses ajouts en lots numérotés ; le document
-- retient le dernier numéro appliqué de chaque serveur, donc un lot renvoyé après une réponse perdue n'est
-- jamais compté deux fois, et un lot qui n'est pas passé est renvoyé tel quel : rien n'est perdu.
-- Un domaine est découpé en morceaux (un serveur écrit toujours dans le même) pour étaler les écritures.

export type Doc = {
	rev: number,
	counters: { [string]: number },
	-- Valeurs posées une seule fois : le premier qui écrit gagne.
	once: { [string]: any },
	seen: { [string]: { seq: number, at: number } },
}
export type Batch = {
	server: string,
	seq: number,
	created: number,
	add: { [string]: number },
	once: { [string]: any },
}
export type Store = {
	get: (key: string) -> (boolean, any),
	update: (key: string, transform: (old: any) -> any) -> (boolean, any),
}
export type Messaging = {
	publish: (topic: string, text: string) -> boolean,
	subscribe: (topic: string, callback: (text: string) -> ()) -> (),
}
export type DomainSettings = {
	shards: number,
	flushSeconds: number,
	refreshSeconds: number?,
	retentionSeconds: number,
}
export type DomainConfig = {
	store: Store,
	shards: number,
	flushSeconds: number,
	-- nil : jamais relu tout seul (lecture à la demande avec `refresh`).
	refreshSeconds: number?,
	-- Âge au-delà duquel un serveur est oublié du document ; un lot plus vieux est abandonné.
	retentionSeconds: number,
}

local WorldState = {}

-- Réglages des domaines (le stockage est ajouté par l'appelant). Calculés pour rester loin des limites de
-- Roblox (voir docs/chantiers/monde_vivant.md).
WorldState.DOMAINS = {
	chantiers = { shards = 4, flushSeconds = 60, refreshSeconds = 120, retentionSeconds = 86400 },
	plaque = { shards = 16, flushSeconds = 120, retentionSeconds = 86400 },
	evenements = { shards = 8, flushSeconds = 30, refreshSeconds = 60, retentionSeconds = 21600 },
	verdicts = { shards = 1, flushSeconds = 30, refreshSeconds = 120, retentionSeconds = 86400 },
	-- Salle des Chroniques : écrit rarement, relu seulement à la demande (ChroniquesService).
	chroniques = { shards = 1, flushSeconds = 60, retentionSeconds = 86400 },
} :: { [string]: DomainSettings }
WorldState.PUBLISH_SECONDS = 60
WorldState.MIN_REFRESH_SECONDS = 30
WorldState.MAX_BACKOFF_SECONDS = 300
WorldState.TOPIC = "monde"
-- Plus grand ajout accepté en une fois.
WorldState.MAX_ADD = 1e9

local function validKey(key: any): boolean
	return type(key) == "string" and #key > 0 and #key <= 80
end

local function validAmount(amount: any): boolean
	return type(amount) == "number"
		and amount == amount
		and amount > 0
		and amount <= WorldState.MAX_ADD
		and math.floor(amount) == amount
end

local function copyDoc(old: any): Doc
	local doc: Doc = { rev = 0, counters = {}, once = {}, seen = {} }
	if type(old) ~= "table" then
		return doc
	end
	if type(old.rev) == "number" then
		doc.rev = old.rev
	end
	for name in { counters = true, once = true, seen = true } do
		if type(old[name]) == "table" then
			(doc :: any)[name] = table.clone(old[name])
		end
	end
	return doc
end

-- Numéro de morceau (base 0) d'un serveur.
function WorldState.shardOf(serverId: string, shards: number): number
	local hash = 0
	for i = 1, #serverId do
		hash = (hash * 31 + string.byte(serverId, i)) % 1000003
	end
	return hash % math.max(1, shards)
end

function WorldState.wasApplied(doc: any, batch: Batch): boolean
	local entry = type(doc) == "table" and type(doc.seen) == "table" and doc.seen[batch.server]
	return type(entry) == "table" and entry.seq >= batch.seq
end

-- Applique un lot à un document. Ne modifie pas `old` : sûr à rejouer (UpdateAsync peut le faire).
function WorldState.apply(old: any, batch: Batch, now: number, retention: number): Doc
	local doc = copyDoc(old)
	if WorldState.wasApplied(doc, batch) then
		return doc
	end
	for key, amount in batch.add do
		if validKey(key) and validAmount(amount) then
			doc.counters[key] = (doc.counters[key] or 0) + amount
		end
	end
	for key, value in batch.once do
		if validKey(key) and doc.once[key] == nil then
			doc.once[key] = value
		end
	end
	for server, entry in doc.seen do
		if now - entry.at > retention then
			doc.seen[server] = nil
		end
	end
	doc.seen[batch.server] = { seq = batch.seq, at = now }
	doc.rev += 1
	return doc
end

----------------------------------------------------------------------------------------------------------
-- Le nœud d'un serveur : copie locale, ajouts en attente, envoi et relecture.

export type Node = {
	add: (domain: string, key: string, amount: number) -> boolean,
	setOnce: (domain: string, key: string, value: any) -> boolean,
	total: (domain: string, key: string) -> number,
	once: (domain: string, key: string) -> any,
	-- Tous les compteurs commençant par `prefix`, indexés par la fin de la clé.
	entries: (domain: string, prefix: string) -> { [string]: number },
	-- Vrai quand tous les morceaux du domaine ont été lus au moins une fois.
	loaded: (domain: string) -> boolean,
	refresh: (domain: string) -> boolean,
	flush: (domain: string) -> boolean,
	tick: () -> (),
	flushAll: () -> boolean,
	setActive: (domain: string, active: boolean) -> (),
	dropped: () -> number,
}

type Domain = {
	config: DomainConfig,
	shard: number,
	seq: number,
	pending: { add: { [string]: number }, once: { [string]: any } },
	inflight: Batch?,
	docs: { [number]: Doc },
	nextFlush: number,
	failures: number,
	nextRefresh: number,
	lastRefresh: number,
	stale: boolean,
	active: boolean,
	busy: boolean,
}

export type NodeOptions = {
	serverId: string,
	now: () -> number,
	domains: { [string]: DomainConfig },
	messaging: Messaging?,
}

function WorldState.newNode(options: NodeOptions): Node
	local now = options.now
	local serverId = options.serverId
	local domains: { [string]: Domain } = {}
	local lastPublish = -math.huge
	local droppedBatches = 0

	for name, config in options.domains do
		domains[name] = {
			config = config,
			shard = WorldState.shardOf(serverId, config.shards),
			seq = 0,
			pending = { add = {}, once = {} },
			docs = {},
			nextFlush = now() + config.flushSeconds,
			failures = 0,
			nextRefresh = now(),
			lastRefresh = -math.huge,
			stale = false,
			active = true,
			busy = false,
		}
	end

	local function adopt(domain: Domain, index: number, doc: any)
		local known = domain.docs[index]
		-- Un document plus ancien que la copie est ignoré.
		if known == nil or type(doc) == "table" and (doc.rev or 0) >= known.rev then
			domain.docs[index] = copyDoc(doc)
		end
		local batch = domain.inflight
		if batch ~= nil and index == domain.shard and WorldState.wasApplied(doc, batch) then
			domain.inflight = nil
		end
	end

	local function refresh(name: string): boolean
		local domain = domains[name]
		if domain == nil then
			return false
		end
		domain.lastRefresh = now()
		domain.stale = false
		local all = true
		for index = 0, domain.config.shards - 1 do
			local ok, doc = domain.config.store.get(`{name}_{index}`)
			if ok then
				adopt(domain, index, doc)
			else
				all = false
			end
		end
		return all
	end

	local function publish(name: string)
		local messaging = options.messaging
		if messaging ~= nil and now() - lastPublish >= WorldState.PUBLISH_SECONDS then
			lastPublish = now()
			messaging.publish(WorldState.TOPIC, name)
		end
	end

	local function flush(name: string): boolean
		local domain = domains[name]
		if domain == nil or domain.busy then
			return false
		end
		local batch = domain.inflight
		if batch ~= nil and now() - batch.created > domain.config.retentionSeconds * 0.8 then
			-- Panne trop longue : le document ne saurait plus reconnaître un doublon.
			droppedBatches += 1
			domain.inflight = nil
			batch = nil
		end
		if batch == nil then
			if next(domain.pending.add) == nil and next(domain.pending.once) == nil then
				return true
			end
			domain.seq += 1
			batch = {
				server = serverId,
				seq = domain.seq,
				created = now(),
				add = domain.pending.add,
				once = domain.pending.once,
			}
			domain.pending = { add = {}, once = {} }
			domain.inflight = batch
		end
		local sending = batch :: Batch
		domain.busy = true
		local ok, doc = domain.config.store.update(`{name}_{domain.shard}`, function(old)
			return WorldState.apply(old, sending, now(), domain.config.retentionSeconds)
		end)
		domain.busy = false
		if ok then
			domain.failures = 0
			adopt(domain, domain.shard, doc)
			publish(name)
			return true
		end
		domain.failures += 1
		return false
	end

	local node = {} :: Node

	function node.add(name: string, key: string, amount: number): boolean
		local domain = domains[name]
		if domain == nil or not validKey(key) or not validAmount(amount) then
			return false
		end
		domain.pending.add[key] = (domain.pending.add[key] or 0) + amount
		return true
	end

	function node.setOnce(name: string, key: string, value: any): boolean
		local domain = domains[name]
		if domain == nil or not validKey(key) or value == nil or node.once(name, key) ~= nil then
			return false
		end
		domain.pending.once[key] = value
		return true
	end

	-- Total connu : ce qui est confirmé, plus les ajouts de ce serveur pas encore confirmés.
	function node.total(name: string, key: string): number
		local domain = domains[name]
		if domain == nil then
			return 0
		end
		local sum = domain.pending.add[key] or 0
		if domain.inflight ~= nil then
			sum += domain.inflight.add[key] or 0
		end
		for _, doc in domain.docs do
			sum += doc.counters[key] or 0
		end
		return sum
	end

	function node.entries(name: string, prefix: string): { [string]: number }
		local out: { [string]: number } = {}
		local domain = domains[name]
		if domain == nil then
			return out
		end
		local function merge(counters: { [string]: number })
			for key, amount in counters do
				if string.sub(key, 1, #prefix) == prefix then
					local rest = string.sub(key, #prefix + 1)
					out[rest] = (out[rest] or 0) + amount
				end
			end
		end
		for _, doc in domain.docs do
			merge(doc.counters)
		end
		if domain.inflight ~= nil then
			merge(domain.inflight.add)
		end
		merge(domain.pending.add)
		return out
	end

	-- Valeur posée une seule fois : seulement ce que le stockage a confirmé.
	function node.once(name: string, key: string): any
		local domain = domains[name]
		if domain == nil then
			return nil
		end
		for _, doc in domain.docs do
			if doc.once[key] ~= nil then
				return doc.once[key]
			end
		end
		return nil
	end

	function node.loaded(name: string): boolean
		local domain = domains[name]
		if domain == nil then
			return false
		end
		for index = 0, domain.config.shards - 1 do
			if domain.docs[index] == nil then
				return false
			end
		end
		return true
	end

	node.refresh = refresh
	node.flush = flush

	function node.tick()
		local t = now()
		for name, domain in domains do
			if t >= domain.nextFlush then
				flush(name)
				-- Après un échec, on attend de plus en plus longtemps.
				local wait = domain.config.flushSeconds * 2 ^ math.min(domain.failures, 6)
				domain.nextFlush = t + math.min(wait, WorldState.MAX_BACKOFF_SECONDS)
			end
			local every = domain.config.refreshSeconds
			if every ~= nil and domain.active then
				local asked = domain.stale
					and t - domain.lastRefresh >= WorldState.MIN_REFRESH_SECONDS
				if asked or t >= domain.nextRefresh then
					refresh(name)
					domain.nextRefresh = t + every
				end
			end
		end
	end

	-- À la fermeture du serveur : envoie tout. Vrai s'il ne reste rien.
	function node.flushAll(): boolean
		local clean = true
		for name, domain in domains do
			for _ = 1, 2 do
				flush(name)
			end
			if
				domain.inflight ~= nil
				or next(domain.pending.add) ~= nil
				or next(domain.pending.once) ~= nil
			then
				clean = false
			end
		end
		return clean
	end

	function node.setActive(name: string, active: boolean)
		local domain = domains[name]
		if domain ~= nil then
			domain.active = active
		end
	end

	function node.dropped(): number
		return droppedBatches
	end

	if options.messaging ~= nil then
		options.messaging.subscribe(WorldState.TOPIC, function(name: string)
			local domain = domains[name]
			if domain ~= nil then
				domain.stale = true
			end
		end)
	end

	return node
end

return WorldState
