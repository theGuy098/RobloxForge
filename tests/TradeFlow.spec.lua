--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local TradeFlow = Loader.load("logic", "TradeFlow")

local IRON = "material:fer_brut"
local SWORD = "item:uid-1"
local POTION = "consumable:potion"
local T0 = 1000

-- Valeur unitaire des objets : le fer vaut 10 écus, l'épée 500, la potion 40.
local VALUES = { [IRON] = 10, [SWORD] = 500, [POTION] = 40 }

local function valueOf(key: string): number?
	return VALUES[key]
end

local function newFlow(overrides: any?)
	local state = TradeFlow.new(valueOf, overrides)
	return state
end

-- Inventaires de départ : Alice a des écus, du fer et une épée ; Bob a des écus et du fer.
local function inventories()
	return {
		alice = { ecus = 1000, goods = { [IRON] = 10, [SWORD] = 1 } },
		bob = { ecus = 500, goods = { [IRON] = 5 } },
	}
end

local function offer(items: any?, ecus: number?)
	return { items = items or {}, ecus = ecus or 0 }
end

local function item(key: string, quantity: number)
	return { key = key, quantity = quantity }
end

-- Ouvre un échange entre Alice et Bob : demande puis acceptation. Renvoie l'état et l'identifiant.
local function openTrade(state: any, now: number): (any, string)
	local asked = TradeFlow.request(state, "alice", "bob", now)
	local accepted = TradeFlow.respond(asked.state, "bob", asked.requestId, true, now)
	return accepted.state, accepted.sessionId
end

return function()
	describe("création", function()
		it("refuse une fonction de valeur absente", function()
			local state, reason = TradeFlow.new(nil, nil)
			expect(state).to.equal(nil)
			expect(reason).to.be.ok()
		end)

		it("refuse une durée de validité nulle", function()
			local state, reason = TradeFlow.new(valueOf, { requestTtlSeconds = 0 })
			expect(state).to.equal(nil)
			expect(reason).to.be.ok()
		end)

		it("refuse un plafond de valeur négatif", function()
			local state = TradeFlow.new(valueOf, { maxValuePerSide = -1 })
			expect(state).to.equal(nil)
		end)

		it("complète la configuration partielle avec les valeurs par défaut", function()
			local state = newFlow({ maxPendingRequests = 5 })
			expect(state.config.maxPendingRequests).to.equal(5)
			expect(state.config.requestTtlSeconds).to.equal(
				TradeFlow.DEFAULT_CONFIG.requestTtlSeconds
			)
		end)
	end)

	describe("demandes", function()
		it("ouvre une demande valable avec son échéance", function()
			local result = TradeFlow.request(newFlow(), "alice", "bob", T0)
			expect(result.ok).to.equal(true)
			expect(result.state.requests[result.requestId].expiresAt).to.equal(T0 + 30)
		end)

		it("refuse une demande à soi-même", function()
			local result = TradeFlow.request(newFlow(), "alice", "alice", T0)
			expect(result.ok).to.equal(false)
		end)

		it("refuse un identifiant vide", function()
			local result = TradeFlow.request(newFlow(), "", "bob", T0)
			expect(result.ok).to.equal(false)
		end)

		it("refuse une horloge invalide", function()
			local result = TradeFlow.request(newFlow(), "alice", "bob", 0 / 0)
			expect(result.ok).to.equal(false)
		end)

		it("refuse une demande à un joueur déjà en échange", function()
			local state, _ = openTrade(newFlow(), T0)
			local result = TradeFlow.request(state, "carol", "bob", T0 + 10)
			expect(result.ok).to.equal(false)
			expect(result.reason).to.equal("joueur déjà en échange")
		end)

		it("refuse une seconde demande trop rapprochée", function()
			local first = TradeFlow.request(newFlow(), "alice", "bob", T0)
			local second = TradeFlow.request(first.state, "alice", "carol", T0 + 1)
			expect(second.ok).to.equal(false)
			expect(second.reason).to.equal("demande trop rapprochée")
		end)

		it("accepte une nouvelle demande une fois la cadence écoulée", function()
			local first = TradeFlow.request(newFlow(), "alice", "bob", T0)
			local second = TradeFlow.request(first.state, "alice", "carol", T0 + 3)
			expect(second.ok).to.equal(true)
		end)

		it("refuse une demande déjà en attente vers le même joueur", function()
			local first =
				TradeFlow.request(newFlow({ requestCooldownSeconds = 0 }), "alice", "bob", T0)
			local second = TradeFlow.request(first.state, "alice", "bob", T0 + 1)
			expect(second.ok).to.equal(false)
			expect(second.reason).to.equal("demande déjà en attente")
		end)

		it("refuse au-delà du nombre de demandes en attente", function()
			local state = newFlow({ requestCooldownSeconds = 0, maxPendingRequests = 2 })
			state = TradeFlow.request(state, "alice", "bob", T0).state
			state = TradeFlow.request(state, "alice", "carol", T0).state
			local third = TradeFlow.request(state, "alice", "dave", T0)
			expect(third.ok).to.equal(false)
			expect(third.reason).to.equal("trop de demandes en attente")
		end)

		it("compte les demandes expirées comme libres", function()
			local state = newFlow({ requestCooldownSeconds = 0, maxPendingRequests = 1 })
			state = TradeFlow.request(state, "alice", "bob", T0).state
			local later = TradeFlow.request(state, "alice", "carol", T0 + 30)
			expect(later.ok).to.equal(true)
		end)

		it(
			"liste les demandes valables reçues, de la plus ancienne à la plus récente",
			function()
				local state = newFlow({ requestCooldownSeconds = 0 })
				state = TradeFlow.request(state, "alice", "bob", T0).state
				state = TradeFlow.request(state, "carol", "bob", T0).state
				local incoming = TradeFlow.incomingFor(state, "bob", T0 + 1)
				expect(#incoming).to.equal(2)
				expect(incoming[1].fromId).to.equal("alice")
			end
		)
	end)

	describe("réponse aux demandes", function()
		it("acceptation : crée un échange et rend les deux joueurs occupés", function()
			local state, sessionId = openTrade(newFlow(), T0)
			expect(sessionId).to.equal("echange-demande-1")
			expect(state.active["alice"]).to.equal(sessionId)
			expect(state.active["bob"]).to.equal(sessionId)
		end)

		it("refus : aucun échange créé et demande retirée", function()
			local asked = TradeFlow.request(newFlow(), "alice", "bob", T0)
			local refused = TradeFlow.respond(asked.state, "bob", asked.requestId, false, T0)
			expect(refused.ok).to.equal(true)
			expect(refused.sessionId).to.equal(nil)
			expect(refused.state.requests[asked.requestId]).to.equal(nil)
			expect(next(refused.state.active)).to.equal(nil)
		end)

		it("double acceptation : la seconde réponse est sans effet", function()
			local asked = TradeFlow.request(newFlow(), "alice", "bob", T0)
			local first = TradeFlow.respond(asked.state, "bob", asked.requestId, true, T0)
			local second = TradeFlow.respond(first.state, "bob", asked.requestId, true, T0)
			expect(second.ok).to.equal(false)
			expect(second.reason).to.equal("demande inconnue")
		end)

		it("refuse une demande expirée et la retire", function()
			local asked = TradeFlow.request(newFlow(), "alice", "bob", T0)
			local late = TradeFlow.respond(asked.state, "bob", asked.requestId, true, T0 + 30)
			expect(late.ok).to.equal(false)
			expect(late.reason).to.equal("demande expirée")
			expect(late.state.requests[asked.requestId]).to.equal(nil)
		end)

		it("seul le destinataire peut répondre", function()
			local asked = TradeFlow.request(newFlow(), "alice", "bob", T0)
			local wrong = TradeFlow.respond(asked.state, "carol", asked.requestId, true, T0)
			expect(wrong.ok).to.equal(false)
			expect(wrong.reason).to.equal("demande adressée à un autre joueur")
		end)

		it("refuse une acceptation si le destinataire est devenu occupé entre-temps", function()
			-- Carol demande Alice ; Alice entre en échange avec Bob avant de répondre à Carol.
			local state = newFlow({ requestCooldownSeconds = 0 })
			local fromCarol = TradeFlow.request(state, "carol", "alice", T0)
			local toBob = TradeFlow.request(fromCarol.state, "alice", "bob", T0)
			local opened = TradeFlow.respond(toBob.state, "bob", toBob.requestId, true, T0)
			local refused = TradeFlow.respond(opened.state, "alice", fromCarol.requestId, true, T0)
			expect(refused.ok).to.equal(false)
			expect(refused.reason).to.equal("joueur déjà en échange")
			expect(refused.state.requests[fromCarol.requestId]).to.equal(nil)
		end)
	end)

	describe("offres et plafond de valeur", function()
		it("met à jour l'offre dans l'échange ouvert", function()
			local state, _ = openTrade(newFlow(), T0)
			local result =
				TradeFlow.offer(state, "alice", offer({ item(IRON, 3) }, 20), T0, inventories())
			expect(result.ok).to.equal(true)
			expect(TradeFlow.sessionOf(result.state, "alice").a.offer.ecus).to.equal(20)
		end)

		it("refuse une offre sans échange en cours", function()
			local result =
				TradeFlow.offer(newFlow(), "alice", offer({ item(IRON, 1) }), T0, inventories())
			expect(result.ok).to.equal(false)
			expect(result.reason).to.equal("aucun échange en cours")
		end)

		it("duplication impossible : on ne propose jamais plus que ce qu'on possède", function()
			local state, _ = openTrade(newFlow(), T0)
			local result =
				TradeFlow.offer(state, "alice", offer({ item(IRON, 11) }), T0, inventories())
			expect(result.ok).to.equal(false)
			expect(result.reason).to.equal("objet non possédé : " .. IRON)
		end)

		it(
			"duplication impossible : une même ligne d'objet ne peut pas être répétée",
			function()
				local state, _ = openTrade(newFlow(), T0)
				local result = TradeFlow.offer(
					state,
					"alice",
					offer({ item(IRON, 2), item(IRON, 2) }),
					T0,
					inventories()
				)
				expect(result.ok).to.equal(false)
			end
		)

		it(
			"valeur plafonnée : une offre au-delà du plafond est refusée sans rien changer",
			function()
				local state, _ = openTrade(newFlow({ maxValuePerSide = 100 }), T0)
				local result =
					TradeFlow.offer(state, "alice", offer({ item(SWORD, 1) }), T0, inventories())
				expect(result.ok).to.equal(false)
				expect(result.reason).to.equal("valeur de l'offre au-delà du plafond")
				expect(TradeFlow.sessionOf(result.state, "alice").a.offer.items[1]).to.equal(nil)
			end
		)

		it("valeur plafonnée : une offre exactement au plafond est acceptée", function()
			local state, _ = openTrade(newFlow({ maxValuePerSide = 100 }), T0)
			local result =
				TradeFlow.offer(state, "alice", offer({ item(IRON, 10) }), T0, inventories())
			expect(result.ok).to.equal(true)
		end)

		it("valeur : les écus comptent dans le plafond", function()
			local state, _ = openTrade(newFlow({ maxValuePerSide = 100 }), T0)
			local result = TradeFlow.offer(state, "alice", offer({}, 101), T0, inventories())
			expect(result.ok).to.equal(false)
		end)

		it("refuse un objet sans valeur connue", function()
			local state, _ = openTrade(newFlow(), T0)
			local result = TradeFlow.offer(
				state,
				"alice",
				offer({ item("item:inconnu", 1) }),
				T0,
				inventories()
			)
			expect(result.ok).to.equal(false)
			expect(result.reason).to.equal("objet sans valeur connue : item:inconnu")
		end)

		it("refuse une offre malformée", function()
			local state, _ = openTrade(newFlow(), T0)
			local result = TradeFlow.offer(state, "alice", "pas une offre", T0, inventories())
			expect(result.ok).to.equal(false)
			expect(result.reason).to.equal("offre invalide")
		end)

		it("refuse une quantité nulle ou fractionnaire", function()
			local state, _ = openTrade(newFlow(), T0)
			expect(TradeFlow.offer(state, "alice", offer({ item(IRON, 0) }), T0, inventories()).ok).to.equal(
				false
			)
			expect(
				TradeFlow.offer(state, "alice", offer({ item(IRON, 1.5) }), T0, inventories()).ok
			).to.equal(false)
		end)

		it("gèle les objets proposés et seulement eux", function()
			local state, _ = openTrade(newFlow(), T0)
			state =
				TradeFlow.offer(state, "alice", offer({ item(IRON, 4) }), T0, inventories()).state
			expect(TradeFlow.frozenQuantity(state, "alice", IRON)).to.equal(4)
			expect(TradeFlow.frozenQuantity(state, "alice", SWORD)).to.equal(0)
			expect(TradeFlow.frozenQuantity(state, "carol", IRON)).to.equal(0)
		end)
	end)

	describe("verrouillage, confirmation et conclusion", function()
		it(
			"conclut un échange confirmé par les deux joueurs et libère leurs sessions",
			function()
				local state, sessionId = openTrade(newFlow(), T0)
				state =
					TradeFlow.offer(state, "alice", offer({ item(IRON, 2) }), T0, inventories()).state
				state = TradeFlow.lock(state, "alice", T0, inventories()).state
				state = TradeFlow.lock(state, "bob", T0, inventories()).state
				state = TradeFlow.confirm(state, "alice", T0, inventories()).state
				state = TradeFlow.confirm(state, "bob", T0, inventories()).state
				local settled = TradeFlow.settle(state, sessionId, T0, inventories())
				expect(settled.ok).to.equal(true)
				expect(#settled.ops > 0).to.equal(true)
				expect(settled.state.active["alice"]).to.equal(nil)
				expect(settled.state.active["bob"]).to.equal(nil)
			end
		)

		it("rejeu : une confirmation après conclusion n'a aucun effet", function()
			local state, sessionId = openTrade(newFlow(), T0)
			state =
				TradeFlow.offer(state, "alice", offer({ item(IRON, 1) }, 5), T0, inventories()).state
			state = TradeFlow.lock(state, "alice", T0, inventories()).state
			state = TradeFlow.lock(state, "bob", T0, inventories()).state
			state = TradeFlow.confirm(state, "alice", T0, inventories()).state
			state = TradeFlow.confirm(state, "bob", T0, inventories()).state
			state = TradeFlow.settle(state, sessionId, T0, inventories()).state
			local replay = TradeFlow.confirm(state, "alice", T0, inventories())
			expect(replay.ok).to.equal(false)
			expect(replay.reason).to.equal("aucun échange en cours")
		end)

		it("rejeu : conclure deux fois le même échange est refusé", function()
			local state, sessionId = openTrade(newFlow(), T0)
			state =
				TradeFlow.offer(state, "alice", offer({ item(IRON, 1) }, 5), T0, inventories()).state
			state = TradeFlow.lock(state, "alice", T0, inventories()).state
			state = TradeFlow.lock(state, "bob", T0, inventories()).state
			state = TradeFlow.confirm(state, "alice", T0, inventories()).state
			state = TradeFlow.confirm(state, "bob", T0, inventories()).state
			local first = TradeFlow.settle(state, sessionId, T0, inventories())
			local second = TradeFlow.settle(first.state, sessionId, T0, inventories())
			expect(second.ok).to.equal(false)
			expect(second.reason).to.equal("échange inconnu")
		end)

		it("double verrouillage : le second est refusé", function()
			local state, _ = openTrade(newFlow(), T0)
			state = TradeFlow.lock(state, "alice", T0, inventories()).state
			local again = TradeFlow.lock(state, "alice", T0, inventories())
			expect(again.ok).to.equal(false)
			expect(again.reason).to.equal("déjà verrouillé")
		end)

		it("modifier l'offre après verrouillage rouvre les deux verrous", function()
			local state, _ = openTrade(newFlow(), T0)
			state = TradeFlow.lock(state, "alice", T0, inventories()).state
			state = TradeFlow.lock(state, "bob", T0, inventories()).state
			state = TradeFlow.offer(state, "bob", offer({ item(IRON, 1) }), T0, inventories()).state
			local session = TradeFlow.sessionOf(state, "alice")
			expect(session.state).to.equal("open")
			expect(session.a.locked).to.equal(false)
		end)

		it("confirmation impossible sans verrous des deux côtés", function()
			local state, _ = openTrade(newFlow(), T0)
			state = TradeFlow.lock(state, "alice", T0, inventories()).state
			local result = TradeFlow.confirm(state, "alice", T0, inventories())
			expect(result.ok).to.equal(false)
		end)

		it(
			"objet déjà vendu : la confirmation échoue si l'objet n'est plus possédé",
			function()
				local state, _ = openTrade(newFlow(), T0)
				state = TradeFlow.offer(
					state,
					"alice",
					offer({ item(SWORD, 1) }),
					T0,
					inventories()
				).state
				state = TradeFlow.lock(state, "alice", T0, inventories()).state
				state = TradeFlow.lock(state, "bob", T0, inventories()).state
				local sold = inventories()
				sold.alice.goods[SWORD] = 0
				local result = TradeFlow.confirm(state, "alice", T0, sold)
				expect(result.ok).to.equal(false)
				expect(result.reason).to.equal("objet non possédé : " .. SWORD)
				expect(result.state.active["alice"]).to.never.equal(nil)
			end
		)

		it(
			"objet déjà vendu : la conclusion échoue aussi, avec l'état d'origine intact",
			function()
				local state, sessionId = openTrade(newFlow(), T0)
				state = TradeFlow.offer(
					state,
					"alice",
					offer({ item(SWORD, 1) }),
					T0,
					inventories()
				).state
				state = TradeFlow.lock(state, "alice", T0, inventories()).state
				state = TradeFlow.lock(state, "bob", T0, inventories()).state
				state = TradeFlow.confirm(state, "alice", T0, inventories()).state
				state = TradeFlow.confirm(state, "bob", T0, inventories()).state
				local sold = inventories()
				sold.alice.goods[SWORD] = 0
				local result = TradeFlow.settle(state, sessionId, T0, sold)
				expect(result.ok).to.equal(false)
				expect(state.sessions[sessionId]).to.never.equal(nil)
			end
		)

		it(
			"l'état d'origine reste intact après conclusion (retour possible si l'application échoue)",
			function()
				local state, sessionId = openTrade(newFlow(), T0)
				state = TradeFlow.offer(
					state,
					"alice",
					offer({ item(IRON, 1) }, 5),
					T0,
					inventories()
				).state
				state = TradeFlow.lock(state, "alice", T0, inventories()).state
				state = TradeFlow.lock(state, "bob", T0, inventories()).state
				state = TradeFlow.confirm(state, "alice", T0, inventories()).state
				state = TradeFlow.confirm(state, "bob", T0, inventories()).state
				local before = state
				local settled = TradeFlow.settle(state, sessionId, T0, inventories())
				expect(settled.ok).to.equal(true)
				expect(before.sessions[sessionId]).to.never.equal(nil)
				expect(before.active["alice"]).to.equal(sessionId)
			end
		)

		it("conclusion refusée tant que l'échange n'est pas confirmé", function()
			local state, sessionId = openTrade(newFlow(), T0)
			state = TradeFlow.lock(state, "alice", T0, inventories()).state
			local result = TradeFlow.settle(state, sessionId, T0, inventories())
			expect(result.ok).to.equal(false)
		end)

		it("les retraits viennent avant les ajouts dans les opérations", function()
			local state, sessionId = openTrade(newFlow(), T0)
			state =
				TradeFlow.offer(state, "alice", offer({ item(IRON, 2) }, 5), T0, inventories()).state
			state = TradeFlow.offer(state, "bob", offer({ item(IRON, 1) }), T0, inventories()).state
			state = TradeFlow.lock(state, "alice", T0, inventories()).state
			state = TradeFlow.lock(state, "bob", T0, inventories()).state
			state = TradeFlow.confirm(state, "alice", T0, inventories()).state
			state = TradeFlow.confirm(state, "bob", T0, inventories()).state
			local ops = TradeFlow.settle(state, sessionId, T0, inventories()).ops
			local seenAddition = false
			for _, op in ops do
				if op.kind == "add" then
					seenAddition = true
				end
				if op.kind == "remove" then
					expect(seenAddition).to.equal(false)
				end
			end
		end)
	end)

	describe("annulations", function()
		it("annulation en cours de route : les deux joueurs sont libérés", function()
			local state, _ = openTrade(newFlow(), T0)
			state = TradeFlow.lock(state, "alice", T0, inventories()).state
			state = TradeFlow.cancel(state, "bob", T0).state
			expect(state.active["alice"]).to.equal(nil)
			expect(state.active["bob"]).to.equal(nil)
		end)

		it("après annulation, toute action sur l'échange est refusée", function()
			local state, _ = openTrade(newFlow(), T0)
			state = TradeFlow.cancel(state, "alice", T0).state
			local result = TradeFlow.lock(state, "alice", T0, inventories())
			expect(result.ok).to.equal(false)
			expect(result.reason).to.equal("aucun échange en cours")
		end)

		it("déconnexion : cancelFor annule l'échange et retire les demandes du joueur", function()
			local state = newFlow({ requestCooldownSeconds = 0 })
			state = TradeFlow.request(state, "carol", "alice", T0).state
			local opened = openTrade(state, T0)
			local result = TradeFlow.cancelFor(opened, "alice", T0 + 1)
			expect(result.ok).to.equal(true)
			expect(result.sessionId ~= nil).to.equal(true)
			expect(result.state.active["bob"]).to.equal(nil)
			expect(next(result.state.requests)).to.equal(nil)
		end)

		it("cancelFor sans échange ouvert ne change que les demandes", function()
			local asked = TradeFlow.request(newFlow(), "alice", "bob", T0)
			local result = TradeFlow.cancelFor(asked.state, "bob", T0)
			expect(result.ok).to.equal(true)
			expect(result.sessionId).to.equal(nil)
			expect(next(result.state.requests)).to.equal(nil)
		end)

		it("mort ou éloignement : un autre échange n'est pas touché", function()
			local state, _ = openTrade(newFlow(), T0)
			local other = TradeFlow.request(state, "carol", "dave", T0)
			local result = TradeFlow.cancelFor(other.state, "carol", T0)
			expect(result.state.active["alice"] ~= nil).to.equal(true)
		end)

		it("expiration : un échange inactif depuis 60 secondes est annulé au balayage", function()
			local state, _ = openTrade(newFlow(), T0)
			local swept = TradeFlow.sweep(state, T0 + 60)
			expect(swept.active["alice"]).to.equal(nil)
			expect(swept.active["bob"]).to.equal(nil)
		end)

		it("expiration : un échange encore vivant n'est pas annulé au balayage", function()
			local state, _ = openTrade(newFlow(), T0)
			local swept = TradeFlow.sweep(state, T0 + 59)
			expect(swept.active["alice"] ~= nil).to.equal(true)
		end)

		it("balayage : retire les demandes expirées", function()
			local asked = TradeFlow.request(newFlow(), "alice", "bob", T0)
			local swept = TradeFlow.sweep(asked.state, T0 + 30)
			expect(swept.requests[asked.requestId]).to.equal(nil)
		end)

		it("balayage avec une horloge invalide ne change rien", function()
			local state, _ = openTrade(newFlow(), T0)
			local swept = TradeFlow.sweep(state, -1)
			expect(swept).to.equal(state)
		end)
	end)

	describe("déterminisme et immutabilité", function()
		it("une même suite d'actions donne le même résultat", function()
			local function run()
				local state, sessionId = openTrade(newFlow(), T0)
				state = TradeFlow.offer(
					state,
					"alice",
					offer({ item(IRON, 3) }, 7),
					T0,
					inventories()
				).state
				state = TradeFlow.lock(state, "alice", T0, inventories()).state
				return TradeFlow.lock(state, "bob", T0, inventories()).state.sessions[sessionId].state
			end
			expect(run()).to.equal(run())
		end)

		it("une action ne modifie jamais l'état reçu", function()
			local state, _ = openTrade(newFlow(), T0)
			local before =
				TradeFlow.offer(state, "alice", offer({ item(IRON, 1) }), T0, inventories())
			expect(TradeFlow.sessionOf(state, "alice").a.offer.ecus).to.equal(0)
			expect(before.ok).to.equal(true)
		end)

		it(
			"la demande et sa réponse ne partagent aucune table avec l'état précédent",
			function()
				local start = newFlow()
				local asked = TradeFlow.request(start, "alice", "bob", T0)
				expect(start.requests[asked.requestId]).to.equal(nil)
				expect(next(start.active)).to.equal(nil)
			end
		)
	end)
end
