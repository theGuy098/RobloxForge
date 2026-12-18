--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local AdminFlow = Loader.load("logic", "AdminFlow")

local ADMIN_ID = 1001
local OTHER_ID = 3003
local POLICY = { userIds = { ADMIN_ID }, studioOnlyDebug = true }
local NO_ADMIN_POLICY = { userIds = {}, studioOnlyDebug = true }
local ACTOR = { name = "fausse-instance" }

-- Exécuteurs de test : chacun enregistre ses appels ; les actions dont le nom figure dans `failing`
-- renvoient false, celles dans `crashing` lèvent une erreur.
local function executorsFor(
	calls: { any },
	failing: { [string]: string }?,
	crashing: { [string]: boolean }?
)
	local executors = {}
	for _, name in { "tp", "give", "kick", "ban", "mute", "announce", "heal", "setlevel", "spawn" } do
		executors[name] = function(args, actor)
			if crashing and crashing[name] then
				error("erreur interne")
			end
			table.insert(calls, { name = name, args = args, actor = actor })
			local reason = failing and failing[name]
			if reason then
				return false, reason
			end
			return true, nil
		end
	end
	return executors
end

-- Traite une ligne avec une horloge donnée et l'état précédent.
local function handle(text: any, now: number, state: any, opts: any?)
	local options = opts or {}
	return AdminFlow.handle({
		actorId = options.actorId or ADMIN_ID,
		actor = ACTOR,
		text = text,
		policy = options.policy or POLICY,
		executors = options.executors or executorsFor({}),
		state = state,
		now = now,
	})
end

return function()
	describe("console d'administration (logique pure)", function()
		it("refuse en silence un joueur qui n'est pas administrateur, sans exécuter", function()
			local calls = {}
			local outcome = handle("/give epee 5", 100, nil, {
				actorId = OTHER_ID,
				executors = executorsFor(calls),
			})
			expect(outcome.accepted).to.equal(false)
			expect(outcome.silent).to.equal(true)
			expect(outcome.code).to.equal("not_admin")
			expect(#calls).to.equal(0)
		end)

		it("ne reconnaît jamais un administrateur à partir de son nom", function()
			local outcome = handle("/announce bonjour", 100, nil, {
				actorId = "1001",
				executors = executorsFor({}),
			})
			expect(outcome.accepted).to.equal(false)
			expect(outcome.code).to.equal("not_admin")
		end)

		it("ne donne aucun droit à un modérateur ou à un UserId absent de la liste", function()
			local policy =
				{ userIds = { ADMIN_ID }, studioOnlyDebug = true, moderatorIds = { OTHER_ID } }
			local outcome =
				handle("/kick Pierre", 100, nil, { actorId = OTHER_ID, policy = policy })
			expect(outcome.accepted).to.equal(false)
			expect(outcome.silent).to.equal(true)
		end)

		it("reste muette quand aucun administrateur n'est configuré", function()
			local calls = {}
			local outcome = handle("/heal", 100, nil, {
				actorId = ADMIN_ID,
				policy = NO_ADMIN_POLICY,
				executors = executorsFor(calls),
			})
			expect(outcome.code).to.equal("disabled")
			expect(outcome.silent).to.equal(true)
			expect(#calls).to.equal(0)
		end)

		it("traite une console sans politique comme désactivée", function()
			local outcome = AdminFlow.handle({
				actorId = ADMIN_ID,
				actor = ACTOR,
				text = "/heal",
				policy = nil,
				executors = executorsFor({}),
				state = nil,
				now = 100,
			})
			expect(outcome.code).to.equal("disabled")
			expect(outcome.accepted).to.equal(false)
		end)

		it("exécute la commande d'un administrateur avec ses arguments et l'acteur", function()
			local calls = {}
			local outcome = handle("/give epee_de_fer 5", 100, nil, {
				executors = executorsFor(calls),
			})
			expect(outcome.accepted).to.equal(true)
			expect(outcome.silent).to.equal(false)
			expect(outcome.code).to.equal("ok")
			expect(#calls).to.equal(1)
			expect(calls[1].name).to.equal("give")
			expect(calls[1].args.item).to.equal("epee_de_fer")
			expect(calls[1].args.count).to.equal(5)
			expect(calls[1].actor).to.equal(ACTOR)
		end)

		it(
			"répond par un code d'erreur lisible à une commande inconnue, sans exécuter",
			function()
				local calls = {}
				local outcome =
					handle("/supprimer_tout", 100, nil, { executors = executorsFor(calls) })
				expect(outcome.accepted).to.equal(false)
				expect(outcome.silent).to.equal(false)
				expect(outcome.code).to.equal("unknown_command")
				expect(#calls).to.equal(0)
			end
		)

		it("refuse un argument invalide sans exécuter", function()
			local calls = {}
			local outcome = handle("/give epee 0", 100, nil, { executors = executorsFor(calls) })
			expect(outcome.code).to.equal("out_of_range")
			expect(#calls).to.equal(0)
		end)

		it("refuse une ligne qui ne commence pas par une barre oblique", function()
			local outcome = handle("bonjour tout le monde", 100, nil)
			expect(outcome.code).to.equal("not_a_command")
			expect(outcome.accepted).to.equal(false)
		end)

		it("refuse une ligne trop longue avant toute analyse", function()
			local outcome = handle("/announce " .. string.rep("a", 400), 100, nil)
			expect(outcome.code).to.equal("too_long")
		end)

		it("refuse une entrée qui n'est pas une chaîne", function()
			local outcome = handle(42, 100, nil)
			expect(outcome.code).to.equal("invalid_input")
			expect(outcome.accepted).to.equal(false)
		end)

		it(
			"signale « non disponible » une commande reconnue sans exécuteur, sans la compter",
			function()
				local executors = executorsFor({})
				executors.spawn = nil
				local outcome = handle("/spawn gobelin", 100, nil, { executors = executors })
				expect(outcome.code).to.equal("unavailable")
				expect(outcome.accepted).to.equal(false)
				expect(outcome.state.count).to.equal(0)
			end
		)

		it("ignore une ligne identique répétée dans le délai de rejeu", function()
			local calls = {}
			local executors = executorsFor(calls)
			local first = handle("/heal", 100, nil, { executors = executors })
			local second = handle("/heal", 101, first.state, { executors = executors })
			expect(first.accepted).to.equal(true)
			expect(second.accepted).to.equal(false)
			expect(second.code).to.equal("replay")
			expect(#calls).to.equal(1)
		end)

		it("accepte de nouveau la même ligne une fois le délai de rejeu écoulé", function()
			local calls = {}
			local executors = executorsFor(calls)
			local first = handle("/heal", 100, nil, { executors = executors })
			local later = handle("/heal", 100 + AdminFlow.REPLAY_SECONDS + 1, first.state, {
				executors = executors,
			})
			expect(later.accepted).to.equal(true)
			expect(#calls).to.equal(2)
		end)

		it("plafonne les actions par fenêtre de cadence", function()
			local executors = executorsFor({})
			local state = nil
			for index = 1, AdminFlow.MAX_PER_WINDOW do
				local outcome =
					handle("/announce message " .. index, 100, state, { executors = executors })
				expect(outcome.accepted).to.equal(true)
				state = outcome.state
			end
			local blocked =
				handle("/announce message de trop", 100, state, { executors = executors })
			expect(blocked.accepted).to.equal(false)
			expect(blocked.code).to.equal("rate_limited")
			expect(blocked.silent).to.equal(false)
		end)

		it("rouvre la cadence après la fenêtre, avec un compteur remis à zéro", function()
			local executors = executorsFor({})
			local state = nil
			for index = 1, AdminFlow.MAX_PER_WINDOW do
				state =
					handle("/announce message " .. index, 100, state, { executors = executors }).state
			end
			local after =
				handle("/announce après la fenêtre", 100 + AdminFlow.WINDOW_SECONDS, state, {
					executors = executors,
				})
			expect(after.accepted).to.equal(true)
			expect(after.state.count).to.equal(1)
		end)

		it("ne compte pas un rejeu ni une commande refusée dans la cadence", function()
			local executors = executorsFor({})
			local first = handle("/heal", 100, nil, { executors = executors })
			local replayed = handle("/heal", 100, first.state, { executors = executors })
			expect(replayed.state.count).to.equal(first.state.count)
		end)

		it("signale un échec d'exécuteur par son motif, sans l'accepter", function()
			local outcome = handle("/heal", 100, nil, {
				executors = executorsFor({}, { heal = "player_not_found" }),
			})
			expect(outcome.accepted).to.equal(false)
			expect(outcome.code).to.equal("player_not_found")
			expect(outcome.silent).to.equal(false)
		end)

		it("isole une erreur levée par un exécuteur et n'expose pas son détail", function()
			local outcome = handle("/heal", 100, nil, {
				executors = executorsFor({}, nil, { heal = true }),
			})
			expect(outcome.accepted).to.equal(false)
			expect(outcome.code).to.equal("error")
			expect(string.find(outcome.code, "interne")).to.equal(nil)
		end)

		it("journalise une action acceptée avec l'identité de l'administrateur", function()
			local outcome = handle("/kick Pierre spam", 500, nil)
			expect(outcome.auditLine).to.be.ok()
			expect(string.find(outcome.auditLine, "acteur=" .. ADMIN_ID, 1, true)).to.never.equal(
				nil
			)
			expect(string.find(outcome.auditLine, "commande=kick", 1, true)).to.never.equal(nil)
			expect(string.find(outcome.auditLine, "resultat=ok", 1, true)).to.never.equal(nil)
		end)

		it(
			"journalise le refus d'un non-administrateur avec son identifiant et un motif",
			function()
				local outcome = handle(
					"/give epee 5",
					500,
					nil,
					{ actorId = OTHER_ID, executors = executorsFor({}) }
				)
				expect(outcome.auditLine).to.be.ok()
				expect(string.find(outcome.auditLine, "acteur=" .. OTHER_ID, 1, true)).to.never.equal(
					nil
				)
				expect(string.find(outcome.auditLine, "resultat=refus:not_admin", 1, true)).to.never.equal(
					nil
				)
			end
		)

		it("produit le même résultat pour les mêmes entrées (déterminisme)", function()
			local first =
				handle("/ban Pierre 2h arnaque", 700, nil, { executors = executorsFor({}) })
			local second =
				handle("/ban Pierre 2h arnaque", 700, nil, { executors = executorsFor({}) })
			expect(first.code).to.equal(second.code)
			expect(first.accepted).to.equal(second.accepted)
			expect(first.auditLine).to.equal(second.auditLine)
		end)

		it("démarre une fenêtre neuve quand l'horloge a reculé", function()
			local executors = executorsFor({})
			local state = nil
			for index = 1, AdminFlow.MAX_PER_WINDOW do
				state = handle(
					"/announce message " .. index,
					1000,
					state,
					{ executors = executors }
				).state
			end
			local rewound =
				handle("/announce horloge reculée", 900, state, { executors = executors })
			expect(rewound.accepted).to.equal(true)
		end)
	end)
end
