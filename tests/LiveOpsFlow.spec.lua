--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local LiveOpsFlow = Loader.load("logic", "LiveOpsFlow")
local Feedback = Loader.load("logic", "Feedback")

-- Un jour UTC commence à un multiple de 86400 : on se place au milieu d'un jour, loin de toute limite.
local DAY_START = 20000 * 86400
local NOON = DAY_START + 12 * 3600

local function entry(version: string)
	return {
		version = version,
		date = "2026-12-09",
		title = "Version " .. version,
		sections = { { kind = "ajouts", items = { "Une nouveauté" } } },
	}
end

-- Données de test : 0.1.0 < 0.2.0 < 0.10.0 (l'ordre se lit nombre par nombre, pas comme du texte).
local ENTRIES = { entry("0.1.0"), entry("0.2.0"), entry("0.10.0") }

local function feedback(category: string?, text: string?)
	return { category = category or "bug", text = text }
end

local function fresh()
	return Feedback.newState()
end

-- Texte de longueur exacte, en caractères ASCII.
local function text(length: number): string
	return string.rep("a", length)
end

return function()
	describe("LiveOpsFlow.pending (versions à montrer)", function()
		it("ne renvoie rien quand la version vue est la plus récente", function()
			local result = LiveOpsFlow.pending(ENTRIES, "0.10.0")
			expect(#result.versions).to.equal(0)
			expect(result.hidden).to.equal(0)
		end)

		it("montre tout à une première connexion (aucune version vue)", function()
			local result = LiveOpsFlow.pending(ENTRIES, "")
			expect(#result.versions).to.equal(3)
			expect(result.versions[1]).to.equal("0.10.0")
			expect(result.versions[3]).to.equal("0.1.0")
		end)

		it("ne montre que les versions plus récentes que la version vue", function()
			local result = LiveOpsFlow.pending(ENTRIES, "0.2.0")
			expect(#result.versions).to.equal(1)
			expect(result.versions[1]).to.equal("0.10.0")
		end)

		it("traite une version vue illisible comme absente", function()
			local result = LiveOpsFlow.pending(ENTRIES, "pas une version")
			expect(#result.versions).to.equal(3)
		end)

		it("traite une version vue nil comme absente", function()
			local result = LiveOpsFlow.pending(ENTRIES, nil)
			expect(#result.versions).to.equal(3)
		end)

		it("compte sans envoyer les versions au-delà de la limite", function()
			local many = {}
			for minor = 1, 8 do
				table.insert(many, entry("0." .. minor .. ".0"))
			end
			local result = LiveOpsFlow.pending(many, "")
			expect(#result.versions).to.equal(LiveOpsFlow.MAX_NOTES_SENT)
			expect(result.hidden).to.equal(8 - LiveOpsFlow.MAX_NOTES_SENT)
			expect(result.versions[1]).to.equal("0.8.0")
		end)

		it("ne modifie pas les données reçues", function()
			LiveOpsFlow.pending(ENTRIES, "")
			expect(ENTRIES[1].version).to.equal("0.1.0")
			expect(ENTRIES[3].version).to.equal("0.10.0")
		end)
	end)

	describe("LiveOpsFlow.acceptSeen (version vue)", function()
		it("accepte une version plus récente que la version vue", function()
			local stored, reason = LiveOpsFlow.acceptSeen(ENTRIES, "0.1.0", "0.2.0")
			expect(stored).to.equal("0.2.0")
			expect(reason).to.never.be.ok()
		end)

		it("ne fait jamais reculer la version vue", function()
			local stored = LiveOpsFlow.acceptSeen(ENTRIES, "0.10.0", "0.2.0")
			expect(stored).to.equal("0.10.0")
		end)

		it("accepte une première version quand rien n'a encore été vu", function()
			local stored = LiveOpsFlow.acceptSeen(ENTRIES, "", "0.1.0")
			expect(stored).to.equal("0.1.0")
		end)

		it("remplace une valeur vue illisible", function()
			local stored = LiveOpsFlow.acceptSeen(ENTRIES, "n'importe quoi", "0.2.0")
			expect(stored).to.equal("0.2.0")
		end)

		it("refuse une version inconnue des données", function()
			local stored, reason = LiveOpsFlow.acceptSeen(ENTRIES, "0.1.0", "9.9.9")
			expect(stored).to.equal("0.1.0")
			expect(reason).to.equal("unknownVersion")
		end)

		it("refuse une version mal formée", function()
			local stored, reason = LiveOpsFlow.acceptSeen(ENTRIES, "0.1.0", "0.2")
			expect(stored).to.equal("0.1.0")
			expect(reason).to.equal("invalidVersion")
		end)

		it("refuse une valeur qui n'est pas une chaîne", function()
			local _, reason = LiveOpsFlow.acceptSeen(ENTRIES, "0.1.0", 2)
			expect(reason).to.equal("invalidVersion")
		end)
	end)

	describe("LiveOpsFlow.prepareFeedback (retours joueurs)", function()
		it("accepte un retour correct et renvoie le contexte de la liste blanche", function()
			local submission, reason, nextState = LiveOpsFlow.prepareFeedback(
				feedback("bug", "Le bouton du marché ne répond pas."),
				{ version = "0.1.0", fps = 59.6, userId = 42 },
				fresh(),
				NOON
			)
			expect(reason).to.never.be.ok()
			expect(submission.category).to.equal("bug")
			expect(submission.context.version).to.equal("0.1.0")
			-- Les fps sont tronqués à l'entier (Feedback.attachContext), donc 59,6 devient 59.
			expect(submission.context.fps).to.equal(59)
			expect(submission.context.userId).to.equal(nil)
			expect(nextState.countToday).to.equal(1)
			expect(nextState.lastAt).to.equal(NOON)
		end)

		it("ne modifie pas l'état fourni", function()
			local state = fresh()
			LiveOpsFlow.prepareFeedback(
				feedback("idée", "Une carte plus lisible."),
				nil,
				state,
				NOON
			)
			expect(state.countToday).to.equal(0)
			expect(state.lastAt).to.equal(nil)
		end)

		it("refuse un retour trop fréquent", function()
			local first = fresh()
			local _, _, afterFirst =
				LiveOpsFlow.prepareFeedback(feedback(nil, text(12)), nil, first, NOON)
			local submission, reason =
				LiveOpsFlow.prepareFeedback(feedback(nil, text(12)), nil, afterFirst, NOON + 30)
			expect(submission).to.equal(nil)
			expect(reason).to.equal("tooSoon")
		end)

		it("refuse le onzième retour de la journée", function()
			local state = fresh()
			for i = 1, Feedback.DAILY_LIMIT do
				local _, _, nextState =
					LiveOpsFlow.prepareFeedback(feedback(nil, text(12)), nil, state, NOON + i * 200)
				state = nextState
			end
			local _, reason =
				LiveOpsFlow.prepareFeedback(feedback(nil, text(12)), nil, state, NOON + 11 * 200)
			expect(reason).to.equal("dailyLimit")
		end)

		it("refuse une catégorie hors de la liste fixe", function()
			local _, reason =
				LiveOpsFlow.prepareFeedback(feedback("divers", text(12)), nil, fresh(), NOON)
			expect(reason).to.equal("invalidCategory")
		end)

		it("refuse un texte vide ou composé uniquement d'espaces", function()
			local _, reason =
				LiveOpsFlow.prepareFeedback(feedback(nil, "   \n\t  "), nil, fresh(), NOON)
			expect(reason).to.equal("emptyText")
		end)

		it("refuse un texte trop court", function()
			local _, reason =
				LiveOpsFlow.prepareFeedback(feedback(nil, text(9)), nil, fresh(), NOON)
			expect(reason).to.equal("textTooShort")
		end)

		it("accepte un texte de exactement 300 caractères", function()
			local submission =
				LiveOpsFlow.prepareFeedback(feedback(nil, text(300)), nil, fresh(), NOON)
			expect(submission).to.be.ok()
		end)

		it("refuse un texte de 301 caractères", function()
			local _, reason =
				LiveOpsFlow.prepareFeedback(feedback(nil, text(301)), nil, fresh(), NOON)
			expect(reason).to.equal("textTooLong")
		end)

		it("compte les caractères et non les octets", function()
			-- 300 « é » font 600 octets mais 300 caractères : accepté.
			local accented = string.rep("é", 300)
			local submission =
				LiveOpsFlow.prepareFeedback(feedback(nil, accented), nil, fresh(), NOON)
			expect(submission).to.be.ok()
		end)

		it("refuse un texte qui n'est pas une chaîne", function()
			local _, reason =
				LiveOpsFlow.prepareFeedback({ category = "bug", text = 12 }, nil, fresh(), NOON)
			expect(reason).to.equal("invalidText")
		end)

		it("refuse une entrée qui n'est pas une table", function()
			local _, reason = LiveOpsFlow.prepareFeedback("bonjour", nil, fresh(), NOON)
			expect(reason).to.equal("invalidInput")
		end)

		it("refuse un texte contenant un lien", function()
			local _, reason = LiveOpsFlow.prepareFeedback(
				feedback(nil, "Voir https://example.com pour le détail"),
				nil,
				fresh(),
				NOON
			)
			expect(reason).to.equal("linkNotAllowed")
		end)

		it("refuse une horloge qui recule, pour ne pas contourner la limite", function()
			local state = { lastAt = NOON, day = math.floor(NOON / 86400), countToday = 1 }
			local _, reason =
				LiveOpsFlow.prepareFeedback(feedback(nil, text(12)), nil, state, NOON - 600)
			expect(reason).to.equal("clockBackwards")
		end)

		it("garde les catégories de la liste fixe identiques à celles de Feedback", function()
			expect(#LiveOpsFlow.CATEGORIES).to.equal(4)
			for _, category in LiveOpsFlow.CATEGORIES do
				expect(Feedback.CATEGORIES[category]).to.equal(true)
			end
		end)
	end)
end
