--!strict
-- Règles du PvP optionnel : duels et arène (suggestion #80), isolées du combat PvE.
-- Logique pure : aucun service Roblox, aucune position. L'appelant fournit les instants (`now`, en
-- secondes), la présence de chaque joueur, ses points de vie et la distance au centre de l'arène.
-- Ainsi chaque décision est déterministe et testable sous Lune.
-- Trois principes : un duel exige le consentement explicite des deux joueurs, il ne rapporte
-- ni XP ni butin PvE, et il ne se joue jamais pendant une quête ou un donjon.

local ArenaConfig = (require :: any)(
	if game ~= nil then script.Parent.Parent.data.ArenaConfig else "../data/ArenaConfig"
)

export type Config = {
	inviteSeconds: number,
	challengeCooldownSeconds: number,
	rematchCooldownSeconds: number,
	durationSeconds: number,
	arenaRadius: number,
	pvpDamageFactor: number,
	pvpDamageFactorMin: number,
	pvpDamageFactorMax: number,
}

-- Ce que le serveur sait d'un joueur au moment de la décision.
export type PlayerState = {
	userId: number,
	inQuest: boolean,
	inDungeon: boolean,
	inDuel: boolean,
	inArena: boolean,
	connected: boolean,
	health: number,
	maxHealth: number,
}

export type ProposalContext = {
	challenger: PlayerState,
	target: PlayerState,
	now: number,
	-- Instant du dernier défi lancé par le défieur (nil s'il n'en a jamais lancé).
	lastChallengeAt: number?,
	-- Instant de fin du dernier duel entre ces deux joueurs (nil s'il n'y en a jamais eu).
	lastPairDuelEndedAt: number?,
}

export type Context = {
	now: number,
	challenger: PlayerState,
	target: PlayerState,
}

export type Invite = {
	challengerId: number,
	targetId: number,
	sentAt: number,
	expiresAt: number,
	-- Consentement par identifiant. Le défieur consent en envoyant l'invitation.
	consent: { [number]: boolean },
}

export type Duel = {
	challengerId: number,
	targetId: number,
	-- Un duel ne démarre que si les deux entrées valent true.
	consent: { [number]: boolean },
	status: "pending" | "active" | "ended",
	startedAt: number?,
	endsAt: number?,
}

-- Motif pour lequel un joueur perd le duel.
export type LossReason = "health" | "out_of_arena" | "disconnected"

-- "winnerId" est nil pour un match nul, et "reason" vaut alors "draw".
export type Outcome = {
	winnerId: number?,
	reason: LossReason | "timeout" | "draw",
}

-- Plafond absolu : un duel n'est jamais plus violent que le PvE, quelle que soit la configuration.
local MAX_FACTOR_CEILING = 1

local DuelRules = {}

local function isFinite(value: any): boolean
	return type(value) == "number" and value == value and math.abs(value) < math.huge
end

-- Un identifiant joueur est un entier strictement positif et fini.
local function isUserId(value: any): boolean
	return type(value) == "number"
		and value > 0
		and value < math.huge
		and math.floor(value) == value
end

local function configOf(config: Config?): Config
	-- Sans configuration explicite, on prend les réglages du projet. Les tests injectent les leurs.
	return (config or ArenaConfig) :: Config
end

local function isDead(state: PlayerState): boolean
	return not isFinite(state.health) or state.health <= 0
end

-- Part de PV restante, entre 0 et 1. Sert seulement à départager un duel arrivé à échéance.
local function healthRatio(state: PlayerState): number
	if not isFinite(state.maxHealth) or state.maxHealth <= 0 then
		return 0
	end
	return math.max(0, state.health) / state.maxHealth
end

-- Motif pour lequel ce joueur perd le duel en cours, ou nil s'il reste dans la course.
-- L'ordre compte : PV à 0 d'abord, puis sortie de l'arène, puis déconnexion.
local function lossOf(state: PlayerState): LossReason?
	if isDead(state) then
		return "health"
	end
	if not state.inArena then
		return "out_of_arena"
	end
	if not state.connected then
		return "disconnected"
	end
	return nil
end

-- Renvoie nil si le joueur peut participer, sinon la raison du refus.
function DuelRules.eligibility(state: PlayerState): string?
	if not isUserId(state.userId) then
		return "invalid_player"
	end
	if not state.connected then
		return "disconnected"
	end
	if state.inQuest then
		return "quest"
	end
	if state.inDungeon then
		return "dungeon"
	end
	if state.inDuel then
		return "in_duel"
	end
	if isDead(state) then
		return "dead"
	end
	return nil
end

-- Vrai si la distance au centre de l'arène reste dans son rayon. Une distance invalide est refusée.
function DuelRules.isInsideArena(distance: number, config: Config?): boolean
	return isFinite(distance) and distance >= 0 and distance <= configOf(config).arenaRadius
end

-- Clé stable d'une paire de joueurs, indépendante de l'ordre. Nil si la paire est invalide.
function DuelRules.pairKey(a: number, b: number): string?
	if not isUserId(a) or not isUserId(b) or a == b then
		return nil
	end
	local low = if a < b then a else b
	local high = if a < b then b else a
	return tostring(low) .. ":" .. tostring(high)
end

-- Facteur PvP effectif : borné par le minimum, le maximum et le plafond absolu.
-- Une valeur non finie tombe sur le minimum, le choix le plus prudent.
function DuelRules.pvpFactor(config: Config?): number
	local c = configOf(config)
	local floor = math.min(c.pvpDamageFactorMin, MAX_FACTOR_CEILING)
	local ceiling = math.min(c.pvpDamageFactorMax, MAX_FACTOR_CEILING)
	local factor = if isFinite(c.pvpDamageFactor) then c.pvpDamageFactor else floor
	return math.min(math.max(factor, floor), math.max(floor, ceiling))
end

-- Dégâts infligés en duel à partir des dégâts PvE calculés pour le même coup.
function DuelRules.pvpDamage(pveDamage: number, config: Config?): number
	if not isFinite(pveDamage) or pveDamage <= 0 then
		return 0
	end
	return pveDamage * DuelRules.pvpFactor(config)
end

-- Récompenses d'un duel : volontairement vides. Un duel ne donne ni XP ni butin PvE.
function DuelRules.pveRewards(): { xp: number, loot: boolean }
	return { xp = 0, loot = false }
end

-- Une invitation n'est valable que jusqu'à son échéance, exclue.
function DuelRules.isInviteOpen(invite: Invite, now: number): boolean
	return isFinite(now) and now < invite.expiresAt
end

-- Le défieur envoie une invitation. Refusé si l'un des deux joueurs n'est pas libre, si le défi est
-- trop rapproché, ou si la paire vient de finir un duel (anti-farm). En cas de doute sur un délai
-- (horloge incohérente, instant absent), on refuse : le cas douteux ne doit pas contourner l'anti-abus.
function DuelRules.propose(context: ProposalContext, config: Config?): (boolean, Invite?, string?)
	local c = configOf(config)
	local now = context.now
	if not isFinite(now) then
		return false, nil, "invalid_time"
	end
	local challenger, target = context.challenger, context.target
	if not isUserId(challenger.userId) or not isUserId(target.userId) then
		return false, nil, "invalid_player"
	end
	if challenger.userId == target.userId then
		return false, nil, "self"
	end
	local blocked = DuelRules.eligibility(challenger)
	if blocked ~= nil then
		return false, nil, "challenger_" .. blocked
	end
	blocked = DuelRules.eligibility(target)
	if blocked ~= nil then
		return false, nil, "target_" .. blocked
	end
	local lastChallenge = context.lastChallengeAt
	if
		lastChallenge ~= nil
		and (not isFinite(lastChallenge) or now - lastChallenge < c.challengeCooldownSeconds)
	then
		return false, nil, "cooldown"
	end
	local lastPair = context.lastPairDuelEndedAt
	if
		lastPair ~= nil and (not isFinite(lastPair) or now - lastPair < c.rematchCooldownSeconds)
	then
		return false, nil, "rematch_cooldown"
	end
	return true,
		{
			challengerId = challenger.userId,
			targetId = target.userId,
			sentAt = now,
			expiresAt = now + c.inviteSeconds,
			consent = { [challenger.userId] = true },
		},
		nil
end

-- La cible accepte : son consentement complète celui du défieur, le duel passe en attente de départ.
-- Seule la cible peut accepter, et seulement avant l'échéance de l'invitation.
function DuelRules.accept(
	invite: Invite,
	userId: number,
	context: Context
): (boolean, Duel?, string?)
	if not isFinite(context.now) then
		return false, nil, "invalid_time"
	end
	if userId ~= invite.targetId then
		return false, nil, "not_target"
	end
	if not DuelRules.isInviteOpen(invite, context.now) then
		return false, nil, "expired"
	end
	if
		context.challenger.userId ~= invite.challengerId
		or context.target.userId ~= invite.targetId
	then
		return false, nil, "player_mismatch"
	end
	if invite.consent[invite.challengerId] ~= true then
		return false, nil, "no_consent"
	end
	return true,
		{
			challengerId = invite.challengerId,
			targetId = invite.targetId,
			consent = { [invite.challengerId] = true, [invite.targetId] = true },
			status = "pending",
			startedAt = nil,
			endsAt = nil,
		},
		nil
end

-- Démarre le duel si les deux joueurs ont consenti, sont libres, vivants et dans l'arène.
-- Le contrôle est refait ici : la situation peut avoir changé depuis l'acceptation.
function DuelRules.start(duel: Duel, context: Context, config: Config?): (boolean, Duel?, string?)
	local c = configOf(config)
	if duel.status ~= "pending" then
		return false, nil, "not_pending"
	end
	if not isFinite(context.now) then
		return false, nil, "invalid_time"
	end
	if context.challenger.userId ~= duel.challengerId or context.target.userId ~= duel.targetId then
		return false, nil, "player_mismatch"
	end
	if duel.consent[duel.challengerId] ~= true or duel.consent[duel.targetId] ~= true then
		return false, nil, "no_consent"
	end
	local blocked = DuelRules.eligibility(context.challenger)
	if blocked ~= nil then
		return false, nil, "challenger_" .. blocked
	end
	blocked = DuelRules.eligibility(context.target)
	if blocked ~= nil then
		return false, nil, "target_" .. blocked
	end
	if not context.challenger.inArena then
		return false, nil, "challenger_out_of_arena"
	end
	if not context.target.inArena then
		return false, nil, "target_out_of_arena"
	end
	return true,
		{
			challengerId = duel.challengerId,
			targetId = duel.targetId,
			consent = table.clone(duel.consent),
			status = "active",
			startedAt = context.now,
			endsAt = context.now + c.durationSeconds,
		},
		nil
end

-- Calcule l'issue d'un duel actif. Renvoie nil tant que personne ne perd et que le temps n'est pas
-- écoulé. Un joueur qui perd ne gagne jamais ; si les deux perdent au même instant, c'est un nul.
function DuelRules.resolve(duel: Duel, context: Context): Outcome?
	if duel.status ~= "active" then
		return nil
	end
	local challengerLoss: LossReason? = lossOf(context.challenger)
	local targetLoss: LossReason? = lossOf(context.target)
	if challengerLoss ~= nil and targetLoss ~= nil then
		return { winnerId = nil, reason = "draw" }
	end
	if challengerLoss ~= nil then
		return { winnerId = duel.targetId, reason = challengerLoss }
	end
	if targetLoss ~= nil then
		return { winnerId = duel.challengerId, reason = targetLoss }
	end
	local endsAt = duel.endsAt
	if endsAt == nil or not isFinite(context.now) or context.now < endsAt then
		return nil
	end
	-- Temps écoulé sans perdant : on compare la part de PV, pas les valeurs brutes, car deux joueurs
	-- de niveaux différents n'ont pas la même barre de vie.
	local challengerRatio = healthRatio(context.challenger)
	local targetRatio = healthRatio(context.target)
	if challengerRatio == targetRatio then
		return { winnerId = nil, reason = "draw" }
	end
	if challengerRatio > targetRatio then
		return { winnerId = duel.challengerId, reason = "timeout" }
	end
	return { winnerId = duel.targetId, reason = "timeout" }
end

return DuelRules
