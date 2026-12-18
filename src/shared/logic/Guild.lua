--!strict
-- Guildes : nom, rangs et permissions, invitations, coffre commun, XP et niveau de guilde,
-- message du jour, journal d'actions et succession automatique du chef.
-- Logique pure et immutable : chaque opération renvoie (true, nouvel état) ou (false, raison).
-- Les instants (`now`, en secondes) et les règles de réglage viennent de SocialConfig.
-- Aucun appel Roblox : la persistance et la modération réelle du texte relèvent du service.

local SocialConfig = (require :: any)(
	if game ~= nil then script.Parent.Parent.data.SocialConfig else "../data/SocialConfig"
)
local Transaction = (require :: any)(
	if game ~= nil then script.Parent.Transaction else "./Transaction"
)

export type Member = { rank: string, joinedAt: number, lastActiveAt: number }
export type Invite = { fromId: number, sentAt: number }
export type JournalEntry = { at: number, actorId: number, kind: string, detail: string }
export type Withdrawals = { day: number, ecus: number, items: number }

export type Guild = {
	name: string,
	createdAt: number,
	-- Un seul membre porte le rang « chef ». Tant que la guilde existe, il y en a toujours un.
	members: { [number]: Member },
	invites: { [number]: Invite },
	xp: number,
	motd: string,
	-- Coffre à plat, compatible avec Transaction : la clé « ecus » pour les écus, « item:<id> » pour les objets.
	bank: { [string]: number },
	-- Retraits du jour par joueur, réinitialisés quand le jour change.
	withdrawals: { [number]: Withdrawals },
	-- Journal borné à `journalMaxEntries` ; actorId = 0 pour une action du système.
	journal: { JournalEntry },
}

-- Goods : écus et objets à déposer ou retirer. Les objets sont indexés par identifiant.
export type Goods = { ecus: number?, items: { [string]: number }? }

local Guild = {}

local SECONDS_PER_DAY = 86400
local ECUS_KEY = "ecus"
local SYSTEM_ACTOR = 0

-- Accents courants ramenés à leur lettre de base. Les accents sont acceptés dans les noms (ils
-- restent affichés), mais la comparaison et le filtre de mots interdits les ignorent.
local ACCENT_FOLD: { [string]: string } = {
	["à"] = "a",
	["â"] = "a",
	["ä"] = "a",
	["á"] = "a",
	["ã"] = "a",
	["ç"] = "c",
	["é"] = "e",
	["è"] = "e",
	["ê"] = "e",
	["ë"] = "e",
	["î"] = "i",
	["ï"] = "i",
	["í"] = "i",
	["ì"] = "i",
	["ô"] = "o",
	["ö"] = "o",
	["ó"] = "o",
	["ò"] = "o",
	["õ"] = "o",
	["ù"] = "u",
	["û"] = "u",
	["ü"] = "u",
	["ú"] = "u",
	["ÿ"] = "y",
	["ñ"] = "n",
	["œ"] = "oe",
	["æ"] = "ae",
	["À"] = "A",
	["Â"] = "A",
	["Ä"] = "A",
	["Á"] = "A",
	["Ã"] = "A",
	["Ç"] = "C",
	["É"] = "E",
	["È"] = "E",
	["Ê"] = "E",
	["Ë"] = "E",
	["Î"] = "I",
	["Ï"] = "I",
	["Í"] = "I",
	["Ì"] = "I",
	["Ô"] = "O",
	["Ö"] = "O",
	["Ó"] = "O",
	["Ò"] = "O",
	["Õ"] = "O",
	["Ù"] = "U",
	["Û"] = "U",
	["Ü"] = "U",
	["Ú"] = "U",
	["Ñ"] = "N",
	["Œ"] = "OE",
	["Æ"] = "AE",
}

-- Substitutions courantes du leetspeak (« 4dm1n » devient « admin »).
local LEET: { [string]: string } = {
	["0"] = "o",
	["1"] = "i",
	["3"] = "e",
	["4"] = "a",
	["5"] = "s",
	["7"] = "t",
	["@"] = "a",
	["$"] = "s",
	["!"] = "i",
}

local function isTime(value: any): boolean
	return type(value) == "number" and value == value and math.abs(value) < math.huge
end

local function isUserId(value: any): boolean
	return type(value) == "number"
		and value > 0
		and value < math.huge
		and math.floor(value) == value
end

-- Compte strictement positif et entier : seule forme acceptée pour une quantité échangée.
local function isCount(value: any): boolean
	return type(value) == "number"
		and value > 0
		and value < math.huge
		and math.floor(value) == value
end

local function isGuild(value: any): boolean
	return type(value) == "table"
		and type(value.name) == "string"
		and type(value.members) == "table"
		and type(value.invites) == "table"
		and type(value.bank) == "table"
		and type(value.journal) == "table"
		and type(value.xp) == "number"
end

-- Forme de comparaison d'un nom : sans accents, en minuscules, leetspeak corrigé, sans séparateurs
-- et sans lettres répétées. Sert au filtre de mots interdits et à l'unicité des noms.
function Guild.comparisonKey(name: string): string
	local text = name
	for accented, base in ACCENT_FOLD do
		text = string.gsub(text, accented, base)
	end
	text = string.lower(text)
	text = string.gsub(text, ".", LEET)
	text = string.gsub(text, "[^%w]", "")
	-- « admmin » et « adminn » doivent donner la même clé que « admin ». Le motif ne sait pas répéter
	-- une capture (« %1+ » n'est pas valide en Lua) : on retire les doublons un par un, jusqu'à stabilité.
	local previous = nil
	while previous ~= text do
		previous = text
		text = string.gsub(text, "(%w)%1", "%1")
	end
	return text
end

-- Filtre de mots interdits, MOT PAR MOT. Une comparaison par sous-chaîne refuserait « Badminton »
-- (qui contient « admin ») ; ici chaque mot du nom (séparé par un espace ou un tiret) est comparé à
-- chaque terme interdit après normalisation. Le pluriel d'un terme interdit (« admins ») est refusé
-- aussi, pour ne pas contourner la liste par un simple « s ». Le nom est déjà validé en [%w -] à ce stade.
local function containsBannedWord(folded: string): boolean
	local bannedKeys: { [string]: boolean } = {}
	for _, word in SocialConfig.guild.bannedWords do
		bannedKeys[Guild.comparisonKey(word)] = true
	end
	for token in string.gmatch(folded, "[^ %-]+") do
		local wordKey = Guild.comparisonKey(token)
		if bannedKeys[wordKey] == true then
			return true
		end
		local lastIndex = #wordKey
		if
			string.sub(wordKey, lastIndex) == "s"
			and bannedKeys[string.sub(wordKey, 1, lastIndex - 1)] == true
		then
			return true
		end
	end
	return false
end

-- Vérifie le nom d'une guilde. Renvoie (true, nil) ou (false, raison).
function Guild.validateName(name: any): (boolean, string?)
	if type(name) ~= "string" then
		return false, "nom invalide"
	end
	local folded = name :: string
	for accented, base in ACCENT_FOLD do
		folded = string.gsub(folded, accented, base)
	end
	local length = #folded
	if length < SocialConfig.guild.nameMinLength or length > SocialConfig.guild.nameMaxLength then
		return false, "longueur du nom hors limites"
	end
	-- Lettres, chiffres, espaces simples et tirets ; ni espace au début ou à la fin, ni double espace.
	if
		string.find(folded, "^%w[%w %-]*%w$") == nil
		or string.find(folded, "  ", 1, true) ~= nil
	then
		return false, "caractères ou espaces non autorisés"
	end
	if containsBannedWord(folded) then
		return false, "nom interdit"
	end
	return true, nil
end

-- Copie de travail : les tables modifiées sont recopiées, l'état reçu reste intact.
local function copy(guild: Guild): Guild
	local members: { [number]: Member } = {}
	for userId, member in guild.members do
		members[userId] = table.clone(member)
	end
	local withdrawals: { [number]: Withdrawals } = {}
	for userId, entry in guild.withdrawals do
		withdrawals[userId] = table.clone(entry)
	end
	return {
		name = guild.name,
		createdAt = guild.createdAt,
		members = members,
		invites = table.clone(guild.invites),
		xp = guild.xp,
		motd = guild.motd,
		bank = table.clone(guild.bank),
		withdrawals = withdrawals,
		journal = table.clone(guild.journal),
	}
end

-- Ajoute une entrée au journal et retire les plus anciennes au-delà de la limite.
local function record(guild: Guild, at: number, actorId: number, kind: string, detail: string)
	table.insert(guild.journal, { at = at, actorId = actorId, kind = kind, detail = detail })
	local limit = SocialConfig.guild.journalMaxEntries
	while #guild.journal > limit do
		table.remove(guild.journal, 1)
	end
end

local function rankOf(guild: Guild, userId: number): string?
	local member = guild.members[userId]
	return if member ~= nil then member.rank else nil
end

local function rankConfig(guild: Guild, userId: number): any?
	local rank = rankOf(guild, userId)
	return if rank ~= nil then SocialConfig.guild.ranks[rank] else nil
end

local function levelOf(rank: string): number
	local config = SocialConfig.guild.ranks[rank]
	return if config ~= nil then config.level else 0
end

local function memberCount(guild: Guild): number
	local count = 0
	for _ in guild.members do
		count += 1
	end
	return count
end

local function inviteCount(guild: Guild): number
	local count = 0
	for _ in guild.invites do
		count += 1
	end
	return count
end

-- Copie sans les invitations périmées (même règle de 60 s que pour les groupes).
local function pruned(guild: Guild, now: number): Guild
	local next = copy(guild)
	for userId, invite in next.invites do
		if now - invite.sentAt >= SocialConfig.invite.ttlSeconds then
			next.invites[userId] = nil
		end
	end
	return next
end

-- Renvoie le rang immédiatement supérieur à `level`, ou nil s'il n'en existe pas.
local function rankAbove(level: number): string?
	for rankName, config in SocialConfig.guild.ranks do
		if config.level == level + 1 then
			return rankName
		end
	end
	return nil
end

-- Niveau de guilde déduit de l'XP cumulée (seuils de SocialConfig, niveau 1 dès 0 XP).
function Guild.level(guild: Guild): number
	local level = 1
	for index, threshold in SocialConfig.guild.xpThresholds do
		if guild.xp >= threshold then
			level = index
		end
	end
	return level
end

-- Taille maximale : base, plus une extension par niveau de guilde, plafonnée.
function Guild.maxMembers(guild: Guild): number
	local extra = (Guild.level(guild) - 1) * SocialConfig.guild.extraMembersPerLevel
	return math.min(SocialConfig.guild.maxMembersCap, SocialConfig.guild.baseMaxMembers + extra)
end

function Guild.isDisbanded(guild: Guild): boolean
	return memberCount(guild) == 0
end

-- Identifiant du chef, ou nil si la guilde est dissoute.
function Guild.leaderId(guild: Guild): number?
	for userId, member in guild.members do
		if member.rank == "chef" then
			return userId
		end
	end
	return nil
end

-- Rang d'un membre, ou nil s'il n'est pas dans la guilde.
function Guild.rankOf(guild: Guild, userId: number): string?
	return rankOf(guild, userId)
end

-- Permission d'un membre : vrai si son rang l'autorise à faire l'action demandée.
function Guild.can(guild: Guild, userId: number, permission: string): boolean
	local config = rankConfig(guild, userId)
	if config == nil then
		return false
	end
	return (config :: any)[permission] == true
end

-- Crée une guilde dont le fondateur devient chef. Le nom est vérifié ici ; son unicité est
-- l'affaire du service, qui doit comparer les clés de Guild.comparisonKey.
function Guild.create(name: string, founderId: number, now: number): (boolean, Guild | string)
	if not isTime(now) or not isUserId(founderId) then
		return false, "paramètres invalides"
	end
	local ok, reason = Guild.validateName(name)
	if not ok then
		return false, reason :: string
	end
	local guild: Guild = {
		name = name,
		createdAt = now,
		members = {
			[founderId] = { rank = "chef", joinedAt = now, lastActiveAt = now },
		},
		invites = {},
		xp = 0,
		motd = "",
		bank = {},
		withdrawals = {},
		journal = {},
	}
	record(guild, now, founderId, "creation", "guilde créée")
	return true, guild
end

-- Invitation d'un joueur. Demande la permission « canInvite » et la place libre.
function Guild.invite(
	guild: Guild,
	actorId: number,
	targetId: number,
	now: number,
	targetInOtherGuild: boolean?
): (boolean, Guild | string)
	if not isGuild(guild) or not isTime(now) or not isUserId(actorId) or not isUserId(targetId) then
		return false, "paramètres invalides"
	end
	if not Guild.can(guild, actorId, "canInvite") then
		return false, "permission d'inviter refusée"
	end
	local next = pruned(guild, now)
	if next.members[targetId] ~= nil then
		return false, "déjà membre de la guilde"
	end
	if targetInOtherGuild == true then
		return false, "déjà dans une autre guilde"
	end
	if next.invites[targetId] ~= nil then
		return false, "invitation déjà en attente"
	end
	if memberCount(next) + inviteCount(next) >= Guild.maxMembers(next) then
		return false, "guilde complète"
	end
	next.invites[targetId] = { fromId = actorId, sentAt = now }
	return true, next
end

-- Le joueur invité accepte : il entre comme « recrue ».
function Guild.acceptInvite(guild: Guild, targetId: number, now: number): (boolean, Guild | string)
	if not isGuild(guild) or not isTime(now) or not isUserId(targetId) then
		return false, "paramètres invalides"
	end
	local next = pruned(guild, now)
	if next.invites[targetId] == nil then
		return false, "aucune invitation valable"
	end
	if memberCount(next) >= Guild.maxMembers(next) then
		return false, "guilde complète"
	end
	next.invites[targetId] = nil
	next.members[targetId] = { rank = "recrue", joinedAt = now, lastActiveAt = now }
	record(next, now, targetId, "adhesion", "a rejoint la guilde")
	return true, next
end

function Guild.declineInvite(guild: Guild, targetId: number, now: number): (boolean, Guild | string)
	if not isGuild(guild) or not isTime(now) or not isUserId(targetId) then
		return false, "paramètres invalides"
	end
	local next = pruned(guild, now)
	if next.invites[targetId] == nil then
		return false, "aucune invitation valable"
	end
	next.invites[targetId] = nil
	return true, next
end

-- Un membre quitte la guilde. Le chef ne peut partir qu'après avoir transmis la direction,
-- sauf s'il est seul : dans ce cas la guilde est dissoute.
function Guild.leave(guild: Guild, userId: number, now: number): (boolean, Guild | string)
	if not isGuild(guild) or not isTime(now) or not isUserId(userId) then
		return false, "paramètres invalides"
	end
	if guild.members[userId] == nil then
		return false, "n'est pas membre de la guilde"
	end
	local next = copy(guild)
	if rankOf(guild, userId) == "chef" and memberCount(guild) > 1 then
		return false, "le chef doit transmettre la guilde avant de partir"
	end
	next.members[userId] = nil
	if memberCount(next) == 0 then
		next.invites = {}
	else
		record(next, now, userId, "depart", "a quitté la guilde")
	end
	return true, next
end

-- Exclusion d'un membre de rang inférieur par un membre ayant la permission « canKick ».
function Guild.kick(
	guild: Guild,
	actorId: number,
	targetId: number,
	now: number
): (boolean, Guild | string)
	if not isGuild(guild) or not isTime(now) or not isUserId(actorId) or not isUserId(targetId) then
		return false, "paramètres invalides"
	end
	if actorId == targetId then
		return false, "impossible de s'exclure soi-même"
	end
	if not Guild.can(guild, actorId, "canKick") then
		return false, "permission d'exclure refusée"
	end
	local targetRank = rankOf(guild, targetId)
	if targetRank == nil then
		return false, "n'est pas membre de la guilde"
	end
	local actorRank = rankOf(guild, actorId) :: string
	if levelOf(targetRank) >= levelOf(actorRank) then
		return false, "rang égal ou supérieur, exclusion refusée"
	end
	local next = copy(guild)
	next.members[targetId] = nil
	record(next, now, actorId, "exclusion", "exclusion d'un membre")
	return true, next
end

-- Montée d'un membre d'un rang. Il faut la permission « canPromote » et rester sous son propre rang.
function Guild.promote(
	guild: Guild,
	actorId: number,
	targetId: number,
	now: number
): (boolean, Guild | string)
	if not isGuild(guild) or not isTime(now) or not isUserId(actorId) or not isUserId(targetId) then
		return false, "paramètres invalides"
	end
	if not Guild.can(guild, actorId, "canPromote") then
		return false, "permission de promouvoir refusée"
	end
	local targetRank = rankOf(guild, targetId)
	if targetRank == nil then
		return false, "n'est pas membre de la guilde"
	end
	local newRank = rankAbove(levelOf(targetRank))
	if newRank == nil then
		return false, "rang maximal atteint"
	end
	local actorRank = rankOf(guild, actorId) :: string
	if levelOf(newRank) >= levelOf(actorRank) then
		return false, "rang supérieur au vôtre, promotion refusée"
	end
	local next = copy(guild)
	next.members[targetId].rank = newRank
	record(next, now, actorId, "promotion", "promu " .. newRank)
	return true, next
end

-- Transmission de la direction : le chef devient officier, le membre désigné devient chef.
function Guild.transferLeadership(
	guild: Guild,
	actorId: number,
	targetId: number,
	now: number
): (boolean, Guild | string)
	if not isGuild(guild) or not isTime(now) or not isUserId(actorId) or not isUserId(targetId) then
		return false, "paramètres invalides"
	end
	if rankOf(guild, actorId) ~= "chef" then
		return false, "seul le chef peut transmettre la guilde"
	end
	if actorId == targetId or guild.members[targetId] == nil then
		return false, "cible invalide"
	end
	local next = copy(guild)
	next.members[actorId].rank = "officier"
	next.members[targetId].rank = "chef"
	record(next, now, actorId, "transfert", "direction transmise")
	return true, next
end

-- Message du jour : permission « canEditMotd », longueur en caractères (UTF-8). Le contenu doit
-- aussi passer le filtre de modération du service (TextService) avant d'être enregistré.
function Guild.setMotd(
	guild: Guild,
	actorId: number,
	text: string,
	now: number
): (boolean, Guild | string)
	if not isGuild(guild) or not isTime(now) or not isUserId(actorId) or type(text) ~= "string" then
		return false, "paramètres invalides"
	end
	if not Guild.can(guild, actorId, "canEditMotd") then
		return false, "permission de modifier le message refusée"
	end
	local trimmed = string.match(text, "^%s*(.-)%s*$") or ""
	local length = utf8.len(trimmed)
	if length == nil then
		return false, "texte invalide"
	end
	if length > SocialConfig.guild.motdMaxLength then
		return false, "message trop long"
	end
	local next = copy(guild)
	next.motd = trimmed
	record(next, now, actorId, "message", "message du jour modifié")
	return true, next
end

-- Dépôt dans le coffre : tout membre peut déposer, sans limite.
function Guild.deposit(
	guild: Guild,
	userId: number,
	goods: Goods,
	now: number
): (boolean, Guild | string)
	if not isGuild(guild) or not isTime(now) or not isUserId(userId) then
		return false, "paramètres invalides"
	end
	if rankOf(guild, userId) == nil then
		return false, "n'est pas membre de la guilde"
	end
	local ops, reason = Guild.toOps("add", goods)
	if ops == nil then
		return false, reason :: string
	end
	local ok, result = Transaction.apply(guild.bank, ops)
	if not ok then
		return false, result :: string
	end
	local next = copy(guild)
	next.bank = result :: any
	record(next, now, userId, "depot", "dépôt au coffre")
	return true, next
end

-- Retrait du coffre : permission « canUseBank », plafonds journaliers propres au rang du joueur.
function Guild.withdraw(
	guild: Guild,
	userId: number,
	goods: Goods,
	now: number
): (boolean, Guild | string)
	if not isGuild(guild) or not isTime(now) or not isUserId(userId) then
		return false, "paramètres invalides"
	end
	if not Guild.can(guild, userId, "canUseBank") then
		return false, "permission de retrait refusée"
	end
	local ops, reason = Guild.toOps("remove", goods)
	if ops == nil then
		return false, reason :: string
	end
	local config = rankConfig(guild, userId) :: any

	local ecus = if goods.ecus ~= nil then goods.ecus :: number else 0
	local items = 0
	local itemCounts: { [string]: number } = goods.items or {}
	for _, count in itemCounts do
		items += count
	end

	-- Le compteur repart de zéro chaque jour (jour = découpage de l'horloge en périodes de 24 h).
	local day = math.floor(now / SECONDS_PER_DAY)
	local used = guild.withdrawals[userId]
	if used == nil or used.day ~= day then
		used = { day = day, ecus = 0, items = 0 }
	end
	if used.ecus + ecus > config.dailyEcuWithdraw then
		return false, "plafond journalier d'écus dépassé"
	end
	if used.items + items > config.dailyItemWithdraw then
		return false, "plafond journalier d'objets dépassé"
	end

	local ok, result = Transaction.apply(guild.bank, ops)
	if not ok then
		return false, result :: string
	end
	local next = copy(guild)
	next.bank = result :: any
	next.withdrawals[userId] = { day = day, ecus = used.ecus + ecus, items = used.items + items }
	record(next, now, userId, "retrait", "retrait du coffre")
	return true, next
end

-- Gain d'XP de guilde (par le système, ex. quêtes de guilde). Le niveau se déduit de l'XP.
function Guild.addXp(guild: Guild, amount: number, now: number): (boolean, Guild | string)
	if not isGuild(guild) or not isTime(now) or not isCount(amount) then
		return false, "paramètres invalides"
	end
	local before = Guild.level(guild)
	local next = copy(guild)
	next.xp = guild.xp + amount
	local after = Guild.level(next)
	if after > before then
		record(next, now, SYSTEM_ACTOR, "niveau", "niveau " .. after)
	end
	return true, next
end

-- Marque le membre comme actif. Sert à la succession : un chef inactif perd la direction.
function Guild.touch(guild: Guild, userId: number, now: number): (boolean, Guild | string)
	if not isGuild(guild) or not isTime(now) or not isUserId(userId) then
		return false, "paramètres invalides"
	end
	if guild.members[userId] == nil then
		return false, "n'est pas membre de la guilde"
	end
	local next = copy(guild)
	next.members[userId].lastActiveAt = now
	return true, next
end

-- Succession automatique : si le chef n'a pas été actif depuis `inactivityDaysBeforeSuccession` jours,
-- la direction passe au membre actif le plus gradé, puis au plus ancien, puis au plus petit identifiant
-- (ordre total, donc déterministe). Sans successeur actif, la guilde reste inchangée.
function Guild.succession(guild: Guild, now: number): (boolean, Guild | string)
	if not isGuild(guild) or not isTime(now) then
		return false, "paramètres invalides"
	end
	local leader = Guild.leaderId(guild)
	if leader == nil then
		return true, guild
	end
	local window = SocialConfig.guild.inactivityDaysBeforeSuccession * SECONDS_PER_DAY
	if now - guild.members[leader].lastActiveAt < window then
		return true, guild
	end

	local best: number? = nil
	for userId, member in guild.members do
		local active = userId ~= leader and now - member.lastActiveAt < window
		if active then
			if best == nil then
				best = userId
			else
				local current = guild.members[best]
				local levelA = levelOf(member.rank)
				local levelB = levelOf(current.rank)
				if
					levelA > levelB
					or (levelA == levelB and member.joinedAt < current.joinedAt)
					or (levelA == levelB and member.joinedAt == current.joinedAt and userId < best)
				then
					best = userId
				end
			end
		end
	end
	if best == nil then
		return true, guild
	end

	local next = copy(guild)
	next.members[leader].rank = "officier"
	next.members[best].rank = "chef"
	record(next, now, SYSTEM_ACTOR, "succession", "direction transmise après inactivité")
	return true, next
end

-- Convertit des écus et objets en opérations Transaction. `kind` vaut « add » ou « remove ».
-- Renvoie (ops, nil) ou (nil, raison).
function Guild.toOps(kind: string, goods: Goods): ({ any }?, string?)
	if type(goods) ~= "table" then
		return nil, "lot invalide"
	end
	local ops: { any } = {}
	if goods.ecus ~= nil then
		if not isCount(goods.ecus) then
			return nil, "quantité d'écus invalide"
		end
		table.insert(ops, { kind = kind, key = ECUS_KEY, amount = goods.ecus })
	end
	local itemCounts: { [string]: number } = goods.items or {}
	for itemId, count in itemCounts do
		if type(itemId) ~= "string" or itemId == "" then
			return nil, "identifiant d'objet invalide"
		end
		if not isCount(count) then
			return nil, "quantité d'objet invalide"
		end
		table.insert(ops, { kind = kind, key = "item:" .. itemId, amount = count })
	end
	if #ops == 0 then
		return nil, "lot vide"
	end
	return ops, nil
end

return Guild
