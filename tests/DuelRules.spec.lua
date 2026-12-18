--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local DuelRules = Loader.load("logic", "DuelRules")
local ArenaConfig = Loader.load("data", "ArenaConfig")

-- Réglages de test, fixes, pour que les tests ne dépendent pas des valeurs d'équilibrage.
local CONFIG = {
	inviteSeconds = 30,
	challengeCooldownSeconds = 60,
	rematchCooldownSeconds = 300,
	durationSeconds = 120,
	arenaRadius = 40,
	pvpDamageFactor = 0.6,
	pvpDamageFactorMin = 0.3,
	pvpDamageFactorMax = 1.0,
}

-- NaN construit sans division par zéro, pour tester les valeurs non numériques.
local NAN = math.huge - math.huge

local function player(userId, overrides)
	local state = {
		userId = userId,
		inQuest = false,
		inDungeon = false,
		inDuel = false,
		inArena = true,
		connected = true,
		health = 100,
		maxHealth = 100,
	}
	for key, value in overrides or {} do
		state[key] = value
	end
	return state
end

-- Renvoie une proposition valide entre deux joueurs libres, à l'instant `now`.
local function proposalContext(now, overrides)
	local context = {
		challenger = player(1),
		target = player(2),
		now = now or 1000,
		lastChallengeAt = nil,
		lastPairDuelEndedAt = nil,
	}
	for key, value in overrides or {} do
		context[key] = value
	end
	return context
end

-- Invitation acceptée puis démarrée : duel actif à `now`, avec les joueurs fournis.
local function activeDuel(now, challenger, target)
	local context = proposalContext(now)
	local _, invite = DuelRules.propose(context, CONFIG)
	local _, pending = DuelRules.accept(
		invite,
		2,
		{ now = now, challenger = challenger or player(1), target = target or player(2) }
	)
	local _, duel = DuelRules.start(
		pending,
		{ now = now, challenger = challenger or player(1), target = target or player(2) },
		CONFIG
	)
	return duel
end

return function()
	describe("proposition de duel", function()
		it("accepte deux joueurs libres et crée une invitation expirable", function()
			local ok, invite, reason = DuelRules.propose(proposalContext(1000), CONFIG)
			expect(ok).to.equal(true)
			expect(reason).to.equal(nil)
			expect(invite.challengerId).to.equal(1)
			expect(invite.targetId).to.equal(2)
			expect(invite.expiresAt).to.equal(1030)
		end)

		it("enregistre le consentement du défieur dès l'envoi", function()
			local _, invite = DuelRules.propose(proposalContext(1000), CONFIG)
			expect(invite.consent[1]).to.equal(true)
			expect(invite.consent[2]).to.equal(nil)
		end)

		it("refuse un duel contre soi-même", function()
			local ok, _, reason =
				DuelRules.propose(proposalContext(1000, { target = player(1) }), CONFIG)
			expect(ok).to.equal(false)
			expect(reason).to.equal("self")
		end)

		it("refuse un identifiant joueur invalide", function()
			local ok, _, reason =
				DuelRules.propose(proposalContext(1000, { target = player(0) }), CONFIG)
			expect(ok).to.equal(false)
			expect(reason).to.equal("invalid_player")
		end)

		it("refuse un identifiant non entier", function()
			local ok, _, reason =
				DuelRules.propose(proposalContext(1000, { challenger = player(1.5) }), CONFIG)
			expect(ok).to.equal(false)
			expect(reason).to.equal("invalid_player")
		end)

		it("refuse un instant non fini", function()
			local ok, _, reason = DuelRules.propose(proposalContext(NAN), CONFIG)
			expect(ok).to.equal(false)
			expect(reason).to.equal("invalid_time")
		end)

		it("refuse si le défieur est en quête", function()
			local ok, _, reason = DuelRules.propose(
				proposalContext(1000, { challenger = player(1, { inQuest = true }) }),
				CONFIG
			)
			expect(ok).to.equal(false)
			expect(reason).to.equal("challenger_quest")
		end)

		it("refuse si la cible est en donjon", function()
			local ok, _, reason = DuelRules.propose(
				proposalContext(1000, { target = player(2, { inDungeon = true }) }),
				CONFIG
			)
			expect(ok).to.equal(false)
			expect(reason).to.equal("target_dungeon")
		end)

		it("refuse si un joueur est déjà en duel", function()
			local ok, _, reason = DuelRules.propose(
				proposalContext(1000, { target = player(2, { inDuel = true }) }),
				CONFIG
			)
			expect(ok).to.equal(false)
			expect(reason).to.equal("target_in_duel")
		end)

		it("refuse si un joueur est mort", function()
			local ok, _, reason = DuelRules.propose(
				proposalContext(1000, { challenger = player(1, { health = 0 }) }),
				CONFIG
			)
			expect(ok).to.equal(false)
			expect(reason).to.equal("challenger_dead")
		end)

		it("refuse si un joueur est déconnecté", function()
			local ok, _, reason = DuelRules.propose(
				proposalContext(1000, { target = player(2, { connected = false }) }),
				CONFIG
			)
			expect(ok).to.equal(false)
			expect(reason).to.equal("target_disconnected")
		end)

		it("impose le délai entre deux défis du même joueur", function()
			local ok, _, reason =
				DuelRules.propose(proposalContext(1000, { lastChallengeAt = 980 }), CONFIG)
			expect(ok).to.equal(false)
			expect(reason).to.equal("cooldown")
		end)

		it("accepte un défi une fois le délai écoulé", function()
			local ok = DuelRules.propose(proposalContext(1000, { lastChallengeAt = 940 }), CONFIG)
			expect(ok).to.equal(true)
		end)

		it("refuse un défi quand l'horloge du dernier défi est incohérente", function()
			local ok, _, reason =
				DuelRules.propose(proposalContext(1000, { lastChallengeAt = NAN }), CONFIG)
			expect(ok).to.equal(false)
			expect(reason).to.equal("cooldown")
		end)

		it("interdit de rejouer tout de suite contre le même adversaire", function()
			local ok, _, reason =
				DuelRules.propose(proposalContext(1000, { lastPairDuelEndedAt = 800 }), CONFIG)
			expect(ok).to.equal(false)
			expect(reason).to.equal("rematch_cooldown")
		end)

		it("autorise la revanche après le délai de paire", function()
			local ok =
				DuelRules.propose(proposalContext(1000, { lastPairDuelEndedAt = 600 }), CONFIG)
			expect(ok).to.equal(true)
		end)
	end)

	describe("acceptation et consentement mutuel", function()
		it("crée un duel en attente quand la cible accepte", function()
			local _, invite = DuelRules.propose(proposalContext(1000), CONFIG)
			local ok, duel = DuelRules.accept(
				invite,
				2,
				{ now = 1005, challenger = player(1), target = player(2) }
			)
			expect(ok).to.equal(true)
			expect(duel.status).to.equal("pending")
			expect(duel.consent[1]).to.equal(true)
			expect(duel.consent[2]).to.equal(true)
		end)

		it("refuse l'acceptation de quelqu'un d'autre que la cible", function()
			local _, invite = DuelRules.propose(proposalContext(1000), CONFIG)
			local ok, _, reason = DuelRules.accept(
				invite,
				1,
				{ now = 1005, challenger = player(1), target = player(2) }
			)
			expect(ok).to.equal(false)
			expect(reason).to.equal("not_target")
		end)

		it("refuse une acceptation après l'échéance de l'invitation", function()
			local _, invite = DuelRules.propose(proposalContext(1000), CONFIG)
			local ok, _, reason = DuelRules.accept(
				invite,
				2,
				{ now = 1030, challenger = player(1), target = player(2) }
			)
			expect(ok).to.equal(false)
			expect(reason).to.equal("expired")
		end)

		it("refuse si l'identité des joueurs ne correspond plus à l'invitation", function()
			local _, invite = DuelRules.propose(proposalContext(1000), CONFIG)
			local ok, _, reason = DuelRules.accept(
				invite,
				2,
				{ now = 1005, challenger = player(3), target = player(2) }
			)
			expect(ok).to.equal(false)
			expect(reason).to.equal("player_mismatch")
		end)

		it("une invitation reste ouverte jusqu'à son échéance exclue", function()
			local _, invite = DuelRules.propose(proposalContext(1000), CONFIG)
			expect(DuelRules.isInviteOpen(invite, 1029.9)).to.equal(true)
			expect(DuelRules.isInviteOpen(invite, 1030)).to.equal(false)
		end)
	end)

	describe("démarrage du duel", function()
		it("démarre quand les deux joueurs consentent, sont libres et dans l'arène", function()
			local duel = activeDuel(1000)
			expect(duel.status).to.equal("active")
			expect(duel.startedAt).to.equal(1000)
			expect(duel.endsAt).to.equal(1120)
		end)

		it("refuse de démarrer si un joueur est sorti de l'arène", function()
			local _, invite = DuelRules.propose(proposalContext(1000), CONFIG)
			local _, pending = DuelRules.accept(
				invite,
				2,
				{ now = 1005, challenger = player(1), target = player(2) }
			)
			local ok, _, reason = DuelRules.start(
				pending,
				{ now = 1006, challenger = player(1, { inArena = false }), target = player(2) },
				CONFIG
			)
			expect(ok).to.equal(false)
			expect(reason).to.equal("challenger_out_of_arena")
		end)

		it("refuse de démarrer si la cible est entrée en quête entre-temps", function()
			local _, invite = DuelRules.propose(proposalContext(1000), CONFIG)
			local _, pending = DuelRules.accept(
				invite,
				2,
				{ now = 1005, challenger = player(1), target = player(2) }
			)
			local ok, _, reason = DuelRules.start(
				pending,
				{ now = 1006, challenger = player(1), target = player(2, { inQuest = true }) },
				CONFIG
			)
			expect(ok).to.equal(false)
			expect(reason).to.equal("target_quest")
		end)

		it("refuse de démarrer sans le consentement de la cible", function()
			local pending =
				{ challengerId = 1, targetId = 2, consent = { [1] = true }, status = "pending" }
			local ok, _, reason = DuelRules.start(
				pending,
				{ now = 1006, challenger = player(1), target = player(2) },
				CONFIG
			)
			expect(ok).to.equal(false)
			expect(reason).to.equal("no_consent")
		end)

		it("ne redémarre jamais un duel déjà actif", function()
			local duel = activeDuel(1000)
			local ok, _, reason = DuelRules.start(
				duel,
				{ now = 1010, challenger = player(1), target = player(2) },
				CONFIG
			)
			expect(ok).to.equal(false)
			expect(reason).to.equal("not_pending")
		end)

		it("refuse de démarrer avec un instant non fini", function()
			local _, invite = DuelRules.propose(proposalContext(1000), CONFIG)
			local _, pending = DuelRules.accept(
				invite,
				2,
				{ now = 1005, challenger = player(1), target = player(2) }
			)
			local ok, _, reason = DuelRules.start(
				pending,
				{ now = math.huge, challenger = player(1), target = player(2) },
				CONFIG
			)
			expect(ok).to.equal(false)
			expect(reason).to.equal("invalid_time")
		end)
	end)

	describe("issue du duel", function()
		it("reste en cours tant que personne ne perd et que le temps n'est pas écoulé", function()
			local duel = activeDuel(1000)
			expect(
				DuelRules.resolve(duel, { now = 1050, challenger = player(1), target = player(2) })
			).to.equal(nil)
		end)

		it("donne la victoire à l'adversaire quand les PV du défieur tombent à zéro", function()
			local duel = activeDuel(1000)
			local outcome = DuelRules.resolve(
				duel,
				{ now = 1050, challenger = player(1, { health = 0 }), target = player(2) }
			)
			expect(outcome.winnerId).to.equal(2)
			expect(outcome.reason).to.equal("health")
		end)

		it("donne la défaite à un joueur sorti de l'arène", function()
			local duel = activeDuel(1000)
			local outcome = DuelRules.resolve(
				duel,
				{ now = 1050, challenger = player(1), target = player(2, { inArena = false }) }
			)
			expect(outcome.winnerId).to.equal(1)
			expect(outcome.reason).to.equal("out_of_arena")
		end)

		it("donne la défaite à un joueur déconnecté", function()
			local duel = activeDuel(1000)
			local outcome = DuelRules.resolve(
				duel,
				{ now = 1050, challenger = player(1, { connected = false }), target = player(2) }
			)
			expect(outcome.winnerId).to.equal(2)
			expect(outcome.reason).to.equal("disconnected")
		end)

		it("déclare un match nul quand les deux joueurs perdent au même instant", function()
			local duel = activeDuel(1000)
			local outcome = DuelRules.resolve(duel, {
				now = 1050,
				challenger = player(1, { health = 0 }),
				target = player(2, { health = 0 }),
			})
			expect(outcome.winnerId).to.equal(nil)
			expect(outcome.reason).to.equal("draw")
		end)

		it(
			"déclare un nul si un joueur sort de l'arène pendant que l'autre se déconnecte",
			function()
				local duel = activeDuel(1000)
				local outcome = DuelRules.resolve(duel, {
					now = 1050,
					challenger = player(1, { inArena = false }),
					target = player(2, { connected = false }),
				})
				expect(outcome.reason).to.equal("draw")
			end
		)

		it("à l'échéance, la plus grande part de PV l'emporte", function()
			local duel = activeDuel(1000)
			local outcome = DuelRules.resolve(duel, {
				now = 1120,
				challenger = player(1, { health = 40, maxHealth = 100 }),
				target = player(2, { health = 80, maxHealth = 100 }),
			})
			expect(outcome.winnerId).to.equal(2)
			expect(outcome.reason).to.equal("timeout")
		end)

		it("compare les parts de PV et non les valeurs brutes à l'échéance", function()
			local duel = activeDuel(1000)
			-- 300 PV sur 1000 (30 %) contre 50 PV sur 100 (50 %) : le second a la plus grande part.
			local outcome = DuelRules.resolve(duel, {
				now = 1120,
				challenger = player(1, { health = 300, maxHealth = 1000 }),
				target = player(2, { health = 50, maxHealth = 100 }),
			})
			expect(outcome.winnerId).to.equal(2)
		end)

		it("déclare un nul à l'échéance quand les parts de PV sont égales", function()
			local duel = activeDuel(1000)
			local outcome = DuelRules.resolve(duel, {
				now = 1120,
				challenger = player(1, { health = 50, maxHealth = 100 }),
				target = player(2, { health = 100, maxHealth = 200 }),
			})
			expect(outcome.winnerId).to.equal(nil)
			expect(outcome.reason).to.equal("draw")
		end)

		it("ne résout pas un duel qui n'est pas actif", function()
			local pending = { challengerId = 1, targetId = 2, consent = {}, status = "pending" }
			expect(
				DuelRules.resolve(
					pending,
					{ now = 1200, challenger = player(1, { health = 0 }), target = player(2) }
				)
			).to.equal(nil)
		end)
	end)

	describe("dégâts PvP et récompenses", function()
		it("applique le facteur PvP aux dégâts PvE", function()
			expect(DuelRules.pvpDamage(100, CONFIG)).to.be.near(60, 0.0001)
		end)

		it("ramène au minimum un facteur trop faible", function()
			expect(DuelRules.pvpFactor({
				pvpDamageFactor = 0.01,
				pvpDamageFactorMin = 0.3,
				pvpDamageFactorMax = 1,
			})).to.equal(0.3)
		end)

		it("ne dépasse jamais le plafond absolu, même si la configuration le permet", function()
			expect(DuelRules.pvpFactor({
				pvpDamageFactor = 2,
				pvpDamageFactorMin = 0.3,
				pvpDamageFactorMax = 2,
			})).to.equal(1)
			expect(
				DuelRules.pvpDamage(
					100,
					{ pvpDamageFactor = 5, pvpDamageFactorMin = 0.3, pvpDamageFactorMax = 5 }
				)
			).to.equal(100)
		end)

		it("prend le minimum pour un facteur non fini", function()
			expect(DuelRules.pvpFactor({
				pvpDamageFactor = NAN,
				pvpDamageFactorMin = 0.4,
				pvpDamageFactorMax = 1,
			})).to.equal(0.4)
		end)

		it("ne produit aucun dégât négatif ni non fini", function()
			expect(DuelRules.pvpDamage(-50, CONFIG)).to.equal(0)
			expect(DuelRules.pvpDamage(NAN, CONFIG)).to.equal(0)
			expect(DuelRules.pvpDamage(math.huge, CONFIG)).to.equal(0)
		end)

		it("ne donne aucune XP ni aucun butin PvE", function()
			local rewards = DuelRules.pveRewards()
			expect(rewards.xp).to.equal(0)
			expect(rewards.loot).to.equal(false)
		end)
	end)

	describe("arène et anti-abus", function()
		it("accepte une distance dans le rayon, bord inclus", function()
			expect(DuelRules.isInsideArena(40, CONFIG)).to.equal(true)
			expect(DuelRules.isInsideArena(0, CONFIG)).to.equal(true)
		end)

		it("refuse une distance au-delà du rayon ou invalide", function()
			expect(DuelRules.isInsideArena(40.01, CONFIG)).to.equal(false)
			expect(DuelRules.isInsideArena(-1, CONFIG)).to.equal(false)
			expect(DuelRules.isInsideArena(NAN, CONFIG)).to.equal(false)
		end)

		it("produit la même clé de paire quel que soit l'ordre", function()
			expect(DuelRules.pairKey(3, 7)).to.equal("3:7")
			expect(DuelRules.pairKey(7, 3)).to.equal("3:7")
		end)

		it("ne produit pas de clé de paire pour un joueur seul ou invalide", function()
			expect(DuelRules.pairKey(4, 4)).to.equal(nil)
			expect(DuelRules.pairKey(4, 0)).to.equal(nil)
		end)

		it("le réglage du projet est cohérent avec les bornes du module", function()
			expect(ArenaConfig.pvpDamageFactorMin <= ArenaConfig.pvpDamageFactor).to.equal(true)
			expect(ArenaConfig.pvpDamageFactor <= ArenaConfig.pvpDamageFactorMax).to.equal(true)
			expect(ArenaConfig.pvpDamageFactorMax <= 1).to.equal(true)
		end)

		it(
			"la configuration du projet suffit à un duel complet sans argument explicite",
			function()
				local _, invite = DuelRules.propose(proposalContext(1000))
				expect(invite.expiresAt).to.equal(1000 + ArenaConfig.inviteSeconds)
			end
		)
	end)
end
