--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local QuestJournal = Loader.load("logic", "QuestJournal")
local SideQuestData = Loader.load("data", "SideQuestData")
local MainQuestData = Loader.load("data", "MainQuestData")

-- Instants de référence (secondes UNIX, UTC) : 1970-01-01 est un jeudi.
local DAY = 86400
local MONDAY = 4 * DAY -- 1970-01-05, premier lundi
local WEEK = 7 * DAY

local function entry(id, source, level, status, extra)
	local e = {
		id = id,
		source = source,
		title = "Titre " .. id,
		level = level,
		status = status,
	}
	for key, value in extra or {} do
		e[key] = value
	end
	return e
end

local function ids(list)
	local result = {}
	for _, e in list do
		table.insert(result, e.id)
	end
	return table.concat(result, ",")
end

return function()
	describe("réinitialisation UTC", function()
		it("une quotidienne est due au passage de minuit UTC", function()
			expect(QuestJournal.resetDue(DAY - 1, DAY, "daily")).to.equal(true)
		end)

		it("une quotidienne n'est pas due dans la même journée", function()
			expect(QuestJournal.resetDue(DAY + 10, DAY + 3600, "daily")).to.equal(false)
		end)

		it("une quotidienne réinitialisée à l'instant est due le lendemain seulement", function()
			expect(QuestJournal.resetDue(DAY, 2 * DAY - 1, "daily")).to.equal(false)
			expect(QuestJournal.resetDue(DAY, 2 * DAY, "daily")).to.equal(true)
		end)

		it("une quête jamais réinitialisée est due", function()
			expect(QuestJournal.resetDue(nil, 12345, "weekly")).to.equal(true)
		end)

		it("une horloge qui recule ne déclenche aucune réinitialisation", function()
			expect(QuestJournal.resetDue(5 * DAY, 2 * DAY, "daily")).to.equal(false)
		end)

		it("une hebdomadaire se réinitialise le lundi à minuit UTC", function()
			expect(QuestJournal.resetDue(MONDAY - 1, MONDAY, "weekly")).to.equal(true)
			expect(QuestJournal.resetDue(MONDAY + 10, MONDAY + WEEK - 1, "weekly")).to.equal(false)
			expect(QuestJournal.resetDue(MONDAY + 10, MONDAY + WEEK, "weekly")).to.equal(true)
		end)

		it("calcule la prochaine quotidienne, strictement après l'instant donné", function()
			expect(QuestJournal.nextReset(DAY + 3600, "daily")).to.equal(2 * DAY)
			expect(QuestJournal.nextReset(DAY, "daily")).to.equal(2 * DAY)
		end)

		it("calcule la prochaine hebdomadaire (lundi suivant)", function()
			expect(QuestJournal.nextReset(MONDAY, "weekly")).to.equal(MONDAY + WEEK)
			expect(QuestJournal.nextReset(MONDAY + 3 * DAY, "weekly")).to.equal(MONDAY + WEEK)
		end)

		it("refuse une période inconnue", function()
			local ok = pcall(QuestJournal.resetDue, 0, 10, "mensuelle")
			expect(ok).to.equal(false)
		end)

		it("refuse un instant qui n'est pas un nombre fini", function()
			local ok = pcall(QuestJournal.resetDue, 0, 0 / 0, "daily")
			expect(ok).to.equal(false)
		end)
	end)

	describe("tri et filtres", function()
		it("place la quête suivie en premier, puis l'intrigue, puis le niveau", function()
			local journal = QuestJournal.new({
				entry("secondaire_bas", "side", 1, "active"),
				entry("principale", "main", 9, "active"),
				entry("secondaire_haut", "side", 5, "active"),
				entry("secondaire_suivie", "side", 20, "active"),
			})
			journal:track("secondaire_suivie")
			expect(ids(journal:entries())).to.equal(
				"secondaire_suivie,principale,secondaire_bas,secondaire_haut"
			)
		end)

		it("filtre les quêtes en cours", function()
			local journal = QuestJournal.new({
				entry("a", "side", 1, "active"),
				entry("b", "side", 1, "done"),
				entry("c", "side", 1, "available"),
			})
			expect(ids(journal:entries("active"))).to.equal("a")
		end)

		it("filtre les quêtes terminées", function()
			local journal = QuestJournal.new({
				entry("a", "side", 1, "active"),
				entry("b", "side", 1, "done"),
			})
			expect(ids(journal:entries("done"))).to.equal("b")
		end)

		it("refuse un filtre inconnu", function()
			local journal = QuestJournal.new({ entry("a", "side", 1, "active") })
			expect(pcall(journal.entries, journal, "tous")).to.equal(false)
		end)
	end)

	describe("quête suivie", function()
		it("formate la ligne de suivi avec l'objectif et la progression", function()
			local journal = QuestJournal.new({
				entry(
					"a",
					"main",
					1,
					"active",
					{ label = "Récolter du fer", count = 2, required = 6 }
				),
			})
			journal:track("a")
			expect(journal:trackedLine()).to.equal("Titre a : Récolter du fer (2/6)")
		end)

		it("n'affiche pas de progression pour un objectif unique", function()
			local journal = QuestJournal.new({
				entry(
					"a",
					"main",
					1,
					"active",
					{ label = "Parler au sergent", count = 0, required = 1 }
				),
			})
			journal:track("a")
			expect(journal:trackedLine()).to.equal("Titre a : Parler au sergent")
		end)

		it("ne renvoie aucune ligne quand rien n'est suivi", function()
			local journal = QuestJournal.new({ entry("a", "main", 1, "active") })
			expect(journal:trackedLine()).to.equal(nil)
		end)

		it("refuse de suivre une quête inconnue, verrouillée ou terminée", function()
			local journal = QuestJournal.new({
				entry("verrouillee", "side", 9, "locked"),
				entry("terminee", "side", 1, "done"),
			})
			expect(select(2, journal:track("fantome"))).to.equal("unknown_quest")
			expect(select(2, journal:track("verrouillee"))).to.equal("not_trackable")
			expect(select(2, journal:track("terminee"))).to.equal("not_trackable")
		end)

		it("arrête le suivi avec untrack", function()
			local journal = QuestJournal.new({ entry("a", "main", 1, "active") })
			journal:track("a")
			journal:untrack()
			expect(journal:tracked()).to.equal(nil)
		end)

		it(
			"restaure la quête suivie depuis une sauvegarde, et ignore une quête disparue",
			function()
				local journal = QuestJournal.new(
					{ entry("a", "main", 1, "active") },
					{ tracked = "a" }
				)
				expect(journal:tracked().id).to.equal("a")
				local orphan = QuestJournal.new(
					{ entry("a", "main", 1, "active") },
					{ tracked = "supprimee" }
				)
				expect(orphan:tracked()).to.equal(nil)
				expect(journal:serialize().tracked).to.equal("a")
			end
		)
	end)

	describe("objectifs et validation des entrées", function()
		it("borne le compte à la quantité requise", function()
			expect(QuestJournal.objectiveLine("Abattre", 9, 6)).to.equal("Abattre (6/6)")
		end)

		it("renvoie une ligne vide sans libellé", function()
			expect(QuestJournal.objectiveLine(nil, 1, 1)).to.equal("")
		end)

		it("refuse deux quêtes avec le même identifiant", function()
			local ok = pcall(QuestJournal.new, {
				entry("a", "main", 1, "active"),
				entry("a", "side", 2, "active"),
			})
			expect(ok).to.equal(false)
		end)

		it("refuse une quête périodique sans période", function()
			local ok = pcall(QuestJournal.new, { entry("p", "periodic", 1, "active") })
			expect(ok).to.equal(false)
		end)

		it("refuse une période sur une quête qui n'est pas périodique", function()
			local ok =
				pcall(QuestJournal.new, { entry("s", "side", 1, "active", { period = "daily" }) })
			expect(ok).to.equal(false)
		end)

		it("refuse une source ou un statut inconnu", function()
			expect(pcall(QuestJournal.new, { entry("a", "guilde", 1, "active") })).to.equal(false)
			expect(pcall(QuestJournal.new, { entry("a", "main", 1, "fini") })).to.equal(false)
		end)
	end)

	describe("réinitialisation des quêtes périodiques", function()
		it("renvoie les quêtes périodiques dont la période est écoulée", function()
			local journal = QuestJournal.new({
				entry(
					"quotidienne_ancienne",
					"periodic",
					1,
					"active",
					{ period = "daily", lastReset = DAY }
				),
				entry(
					"quotidienne_recente",
					"periodic",
					1,
					"active",
					{ period = "daily", lastReset = 2 * DAY }
				),
				entry("hebdo_jamais", "periodic", 1, "available", { period = "weekly" }),
				entry("principale", "main", 1, "active"),
			})
			expect(table.concat(journal:dueResets(2 * DAY + 60), ",")).to.equal(
				"hebdo_jamais,quotidienne_ancienne"
			)
		end)
	end)

	describe("données réelles", function()
		it("accepte toutes les quêtes secondaires du jeu, sans identifiant en double", function()
			local list = {}
			for _, quest in SideQuestData.quests do
				table.insert(list, entry(quest.id, "side", quest.level, "available"))
			end
			local journal = QuestJournal.new(list)
			expect(#journal:entries()).to.equal(#SideQuestData.quests)
		end)

		it(
			"range toute l'intrigue du prologue avant les secondaires, même de niveau supérieur",
			function()
				local list = {}
				for _, quest in MainQuestData.quests do
					table.insert(list, entry(quest.id, "main", quest.level, "available"))
				end
				table.insert(list, entry("secondaire_niveau_1", "side", 1, "available"))
				local sorted = QuestJournal.new(list):entries()
				expect(sorted[1].id).to.equal("prologue_port")
				expect(sorted[#MainQuestData.quests].id).to.equal("prologue_aureval")
				expect(sorted[#sorted].id).to.equal("secondaire_niveau_1")
			end
		)
	end)
end
