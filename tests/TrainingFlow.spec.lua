--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local TrainingFlow = Loader.load("logic", "TrainingFlow")

-- Situation type d'une demande acceptable : le test modifie un seul champ à la fois.
local function allowed(overrides)
	local check = {
		requesterId = 1,
		targetId = 2,
		requesterDead = true,
		targetFound = true,
		targetAlive = true,
		sameGroup = true,
		targetInPrivateDungeon = false,
	}
	for key, value in overrides do
		check[key] = value
	end
	return check
end

-- Situation type d'un spectateur en cours, sans changement.
local function ongoing(overrides)
	local state = {
		requesterDead = true,
		targetFound = true,
		targetAlive = true,
		sameGroup = true,
		targetInPrivateDungeon = false,
	}
	for key, value in overrides do
		state[key] = value
	end
	return state
end

local function snapshot(overrides)
	local base = {
		total = 1200,
		hits = 4,
		maxHit = 500,
		dps5 = 240,
		dps15 = 80,
		combatSeconds = 12.4,
		barPercent = 40,
	}
	for key, value in overrides do
		base[key] = value
	end
	return base
end

return function()
	describe("TrainingFlow.canSpectate : demande acceptée", function()
		it("accepte un mort qui regarde un membre vivant de son groupe", function()
			local ok, reason = TrainingFlow.canSpectate(allowed({}))
			expect(ok).to.equal(true)
			expect(reason).to.equal(nil)
		end)

		it("accepte un identifiant de cible passé en flottant entier", function()
			expect(TrainingFlow.canSpectate(allowed({ targetId = 42.0 }))).to.equal(true)
		end)
	end)

	describe("TrainingFlow.canSpectate : refus de forme", function()
		it("refuse un identifiant absent", function()
			-- Une table constructeur `{ targetId = nil }` ne porte pas la clé : on retire le champ explicitement.
			local check = allowed({})
			check.targetId = nil
			local ok, reason = TrainingFlow.canSpectate(check)
			expect(ok).to.equal(false)
			expect(reason).to.equal(TrainingFlow.REASONS.invalidTarget)
		end)

		it("refuse une chaîne, même numérique", function()
			expect(TrainingFlow.canSpectate(allowed({ targetId = "2" }))).to.equal(false)
		end)

		it("refuse un identifiant nul ou négatif", function()
			expect(TrainingFlow.canSpectate(allowed({ targetId = 0 }))).to.equal(false)
			expect(TrainingFlow.canSpectate(allowed({ targetId = -5 }))).to.equal(false)
		end)

		it("refuse un identifiant fractionnaire ou non fini", function()
			expect(TrainingFlow.canSpectate(allowed({ targetId = 2.5 }))).to.equal(false)
			expect(TrainingFlow.canSpectate(allowed({ targetId = 0 / 0 }))).to.equal(false)
			expect(TrainingFlow.canSpectate(allowed({ targetId = math.huge }))).to.equal(false)
		end)

		it("refuse de se regarder soi-même", function()
			local ok, reason = TrainingFlow.canSpectate(allowed({ targetId = 1 }))
			expect(ok).to.equal(false)
			expect(reason).to.equal(TrainingFlow.REASONS.self)
		end)
	end)

	describe("TrainingFlow.canSpectate : règles de jeu", function()
		it("refuse une cible introuvable sur ce serveur", function()
			local ok, reason = TrainingFlow.canSpectate(allowed({ targetFound = false }))
			expect(ok).to.equal(false)
			expect(reason).to.equal(TrainingFlow.REASONS.notFound)
		end)

		it("refuse un demandeur encore vivant", function()
			local ok, reason = TrainingFlow.canSpectate(allowed({ requesterDead = false }))
			expect(ok).to.equal(false)
			expect(reason).to.equal(TrainingFlow.REASONS.notDead)
		end)

		it("refuse une cible morte", function()
			local ok, reason = TrainingFlow.canSpectate(allowed({ targetAlive = false }))
			expect(ok).to.equal(false)
			expect(reason).to.equal(TrainingFlow.REASONS.targetDead)
		end)

		it("refuse une cible hors du groupe, sans consentement de remote", function()
			local ok, reason = TrainingFlow.canSpectate(allowed({ sameGroup = false }))
			expect(ok).to.equal(false)
			expect(reason).to.equal(TrainingFlow.REASONS.notInGroup)
		end)

		it("refuse une cible dans un donjon privé, même du groupe", function()
			local ok, reason = TrainingFlow.canSpectate(allowed({ targetInPrivateDungeon = true }))
			expect(ok).to.equal(false)
			expect(reason).to.equal(TrainingFlow.REASONS.privateDungeon)
		end)

		it(
			"applique la forme avant les règles : une cible invalide ne touche pas aux autres contrôles",
			function()
				local ok, reason =
					TrainingFlow.canSpectate(allowed({ targetId = "x", targetFound = false }))
				expect(ok).to.equal(false)
				expect(reason).to.equal(TrainingFlow.REASONS.invalidTarget)
			end
		)

		it("donne toujours la même réponse pour une même situation", function()
			local first, firstReason = TrainingFlow.canSpectate(allowed({ sameGroup = false }))
			local second, secondReason = TrainingFlow.canSpectate(allowed({ sameGroup = false }))
			expect(first).to.equal(second)
			expect(firstReason).to.equal(secondReason)
		end)
	end)

	describe("TrainingFlow.endReason : arrêt d'un spectateur en cours", function()
		it("ne demande aucun arrêt tant que la situation tient", function()
			expect(TrainingFlow.endReason(ongoing({}))).to.equal(nil)
		end)

		it("arrête quand le spectateur est relevé", function()
			expect(TrainingFlow.endReason(ongoing({ requesterDead = false }))).to.equal(
				TrainingFlow.REASONS.revived
			)
		end)

		it("arrête quand la cible a quitté le serveur", function()
			expect(TrainingFlow.endReason(ongoing({ targetFound = false }))).to.equal(
				TrainingFlow.REASONS.targetGone
			)
		end)

		it("arrête quand la cible meurt", function()
			expect(TrainingFlow.endReason(ongoing({ targetAlive = false }))).to.equal(
				TrainingFlow.REASONS.targetDead
			)
		end)

		it("arrête quand la cible quitte le groupe", function()
			expect(TrainingFlow.endReason(ongoing({ sameGroup = false }))).to.equal(
				TrainingFlow.REASONS.notInGroup
			)
		end)

		it("arrête quand la cible entre dans un donjon privé", function()
			expect(TrainingFlow.endReason(ongoing({ targetInPrivateDungeon = true }))).to.equal(
				TrainingFlow.REASONS.privateDungeon
			)
		end)

		it(
			"signale d'abord la relance du spectateur quand plusieurs changements se cumulent",
			function()
				local reason =
					TrainingFlow.endReason(ongoing({ requesterDead = false, targetFound = false }))
				expect(reason).to.equal(TrainingFlow.REASONS.revived)
			end
		)
	end)

	describe("TrainingFlow.statsPayload : relevé envoyé au client", function()
		it("arrondit les dégâts et les coups à l'entier", function()
			local stats =
				TrainingFlow.statsPayload(snapshot({ total = 1199.6, hits = 3.4, maxHit = 499.5 }))
			expect(stats.total).to.equal(1200)
			expect(stats.hits).to.equal(3)
			expect(stats.maxHit).to.equal(500)
		end)

		it("arrondit les DPS et la durée au dixième", function()
			local stats = TrainingFlow.statsPayload(
				snapshot({ dps5 = 240.04, dps15 = 80.06, combatSeconds = 12.44 })
			)
			expect(stats.dps5).to.equal(240)
			expect(stats.dps15).to.equal(80.1)
			expect(stats.combatSeconds).to.equal(12.4)
		end)

		it("ramène un nombre non fini ou négatif à zéro", function()
			local stats =
				TrainingFlow.statsPayload(snapshot({ dps5 = 0 / 0, dps15 = -4, total = math.huge }))
			expect(stats.dps5).to.equal(0)
			expect(stats.dps15).to.equal(0)
			expect(stats.total).to.equal(0)
		end)

		it("borne la barre de vie entre 0 et 100", function()
			expect(TrainingFlow.statsPayload(snapshot({ barPercent = 250 })).barPercent).to.equal(
				100
			)
			expect(TrainingFlow.statsPayload(snapshot({ barPercent = -3 })).barPercent).to.equal(0)
		end)

		it("transporte le bilan du combat précédent seulement quand on le fournit", function()
			expect(TrainingFlow.statsPayload(snapshot({}), "Mannequin : 4 coup(s).").report).to.equal(
				"Mannequin : 4 coup(s)."
			)
			expect(TrainingFlow.statsPayload(snapshot({})).report).to.equal(nil)
		end)
	end)

	describe("TrainingFlow.readPayload : contrôle côté client", function()
		it("relit un relevé valide tel quel", function()
			local stats = TrainingFlow.readPayload(TrainingFlow.statsPayload(snapshot({}), "bilan"))
			expect(stats).to.be.ok()
			expect(stats.total).to.equal(1200)
			expect(stats.report).to.equal("bilan")
		end)

		it("refuse une charge utile qui n'est pas une table", function()
			local stats, reason = TrainingFlow.readPayload("bonjour")
			expect(stats).to.equal(nil)
			expect(reason).to.equal("forme")
		end)

		it("refuse un champ manquant ou non numérique", function()
			local payload = TrainingFlow.statsPayload(snapshot({}))
			payload.dps5 = nil
			local stats, reason = TrainingFlow.readPayload(payload)
			expect(stats).to.equal(nil)
			expect(reason).to.equal("valeur_dps5")
		end)

		it("refuse une barre de vie au-delà de 100", function()
			local payload = TrainingFlow.statsPayload(snapshot({}))
			payload.barPercent = 101
			expect(TrainingFlow.readPayload(payload)).to.equal(nil)
		end)

		it("refuse un nombre de coups fractionnaire", function()
			local payload = TrainingFlow.statsPayload(snapshot({}))
			payload.hits = 2.5
			local stats, reason = TrainingFlow.readPayload(payload)
			expect(stats).to.equal(nil)
			expect(reason).to.equal("valeur_hits")
		end)

		it("ignore un bilan qui n'est pas du texte", function()
			local payload = TrainingFlow.statsPayload(snapshot({}))
			payload.report = 42
			local stats = TrainingFlow.readPayload(payload)
			expect(stats).to.be.ok()
			expect(stats.report).to.equal(nil)
		end)
	end)

	describe("TrainingFlow.shouldPush : cadence des relevés", function()
		it("envoie le tout premier relevé", function()
			expect(TrainingFlow.shouldPush(nil, 10)).to.equal(true)
		end)

		it("n'envoie pas tant que l'intervalle minimal n'est pas écoulé", function()
			expect(TrainingFlow.shouldPush(10, 10.2)).to.equal(false)
		end)

		it("envoie à nouveau une fois l'intervalle écoulé", function()
			expect(TrainingFlow.shouldPush(10, 10 + TrainingFlow.PUSH_INTERVAL)).to.equal(true)
		end)

		it("n'envoie rien pour un horodatage invalide", function()
			expect(TrainingFlow.shouldPush(nil, 0 / 0)).to.equal(false)
			expect(TrainingFlow.shouldPush(10, math.huge)).to.equal(false)
		end)
	end)

	describe("TrainingFlow.dummyPosition : pose du mannequin", function()
		it("décale le mannequin de OFFSET studs sur l'axe X, à même Z", function()
			local x, z = TrainingFlow.dummyPosition(100, 250)
			expect(x).to.equal(100 + TrainingFlow.OFFSET)
			expect(z).to.equal(250)
		end)

		it("ne pose rien pour une coordonnée non finie", function()
			local x, z = TrainingFlow.dummyPosition(0 / 0, 250)
			expect(x).to.equal(nil)
			expect(z).to.equal(nil)
		end)
	end)

	describe("TrainingFlow : constantes", function()
		it("garde le libellé du mannequin en français", function()
			expect(TrainingFlow.LABEL).to.equal("Mannequin d'entraînement")
		end)

		it("reconnaît un identifiant utilisateur plausible", function()
			expect(TrainingFlow.isUserId(1)).to.equal(true)
			expect(TrainingFlow.isUserId(1e10)).to.equal(true)
			expect(TrainingFlow.isUserId(1.5)).to.equal(false)
		end)
	end)
end
