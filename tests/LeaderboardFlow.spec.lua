--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local LeaderboardFlow = Loader.load("logic", "LeaderboardFlow")

-- Instants de référence (secondes Unix, UTC). Une semaine ISO va du lundi 00:00 au dimanche 23:59:59 :
-- dimanche 13 déc. 2026 23:59:59 est la fin de la semaine 50 ; lundi 14 déc. 00:00 ouvre la semaine 51 ;
-- dimanche 20 déc. 23:59:59 en est la fin ; lundi 21 déc. 00:00 ouvre la semaine 52.
local SUNDAY_END_W50 = 1797206399
local MONDAY_START_W51 = 1797206400
local SUNDAY_END_W51 = 1797811199
local MONDAY_START_W52 = 1797811200
local NOON = 1797206400 + 12 * 3600

-- Une file avec une paire (classement, joueur) déjà écrite à `at`, pour tester les délais.
local function queueWrittenAt(at: number)
	local queue = LeaderboardFlow.newQueue()
	LeaderboardFlow.record(queue, "boss_kills", 7, 10)
	LeaderboardFlow.markWritten(queue, "boss_kills|7", at)
	return queue
end

return function()
	describe("storeName", function()
		it("nomme le magasin par classement et par semaine ISO", function()
			expect(LeaderboardFlow.storeName("boss_kills", NOON)).to.equal(
				"RF_Classement_boss_kills_2026-S51"
			)
		end)

		it("change de magasin au passage à la semaine suivante", function()
			local sunday = LeaderboardFlow.storeName("harvest", SUNDAY_END_W50)
			local monday = LeaderboardFlow.storeName("harvest", MONDAY_START_W51)
			expect(sunday).to.equal("RF_Classement_harvest_2026-S50")
			expect(monday).to.equal("RF_Classement_harvest_2026-S51")
		end)

		it("garde le même magasin du lundi au dimanche d'une même semaine", function()
			expect(LeaderboardFlow.storeName("craft", MONDAY_START_W51)).to.equal(
				LeaderboardFlow.storeName("craft", SUNDAY_END_W51)
			)
		end)

		it("ouvre un nouveau magasin le lundi suivant", function()
			expect(LeaderboardFlow.storeName("craft", MONDAY_START_W52)).to.equal(
				"RF_Classement_craft_2026-S52"
			)
		end)

		it("renvoie nil pour un classement inconnu ou un instant invalide", function()
			expect(LeaderboardFlow.storeName("inconnu", NOON)).to.equal(nil)
			expect(LeaderboardFlow.storeName("craft", 0 / 0)).to.equal(nil)
			expect(LeaderboardFlow.storeName("craft", math.huge)).to.equal(nil)
		end)

		it("reste sous la limite de 50 caractères des DataStore", function()
			for _, board in LeaderboardFlow.BOARDS do
				local name = LeaderboardFlow.storeName(board, NOON)
				expect(#name <= 50).to.equal(true)
			end
		end)
	end)

	describe("isBoard", function()
		it("accepte les classements déclarés et refuse le reste", function()
			expect(LeaderboardFlow.isBoard("harvest")).to.equal(true)
			expect(LeaderboardFlow.isBoard("Harvest")).to.equal(false)
			expect(LeaderboardFlow.isBoard("")).to.equal(false)
			expect(LeaderboardFlow.isBoard(nil)).to.equal(false)
			expect(LeaderboardFlow.isBoard(3)).to.equal(false)
		end)
	end)

	describe("record", function()
		it("regroupe plusieurs gains d'un même joueur en une seule entrée", function()
			local queue = LeaderboardFlow.newQueue()
			LeaderboardFlow.record(queue, "craft", 9, 4)
			LeaderboardFlow.record(queue, "craft", 9, 6)
			expect(queue.pending["craft|9"].delta).to.equal(10)
		end)

		it("refuse un score négatif sans rien ajouter", function()
			local queue = LeaderboardFlow.newQueue()
			local ok, reason = LeaderboardFlow.record(queue, "craft", 9, -5)
			expect(ok).to.equal(false)
			expect(reason).to.equal("delta_invalid")
			expect(queue.pending["craft|9"]).to.equal(nil)
		end)

		it("refuse un gain décimal, NaN, infini, textuel ou absent", function()
			for _, bad in { 2.5, 0 / 0, math.huge, "5", nil } do
				local queue = LeaderboardFlow.newQueue()
				local ok, reason = LeaderboardFlow.record(queue, "craft", 9, bad)
				expect(ok).to.equal(false)
				expect(reason).to.equal("delta_invalid")
			end
		end)

		it("refuse un gain au-delà du maximum d'un appel", function()
			local queue = LeaderboardFlow.newQueue()
			local ok, reason =
				LeaderboardFlow.record(queue, "craft", 9, LeaderboardFlow.MAX_DELTA + 1)
			expect(ok).to.equal(false)
			expect(reason).to.equal("delta_invalid")
		end)

		it("accepte exactement le maximum d'un appel", function()
			local queue = LeaderboardFlow.newQueue()
			local ok = LeaderboardFlow.record(queue, "craft", 9, LeaderboardFlow.MAX_DELTA)
			expect(ok).to.equal(true)
		end)

		it("ne compte pas un gain nul comme une écriture", function()
			local queue = LeaderboardFlow.newQueue()
			local ok, reason = LeaderboardFlow.record(queue, "craft", 9, 0)
			expect(ok).to.equal(false)
			expect(reason).to.equal("empty")
			expect(next(queue.pending)).to.equal(nil)
		end)

		it("refuse un classement inconnu", function()
			local queue = LeaderboardFlow.newQueue()
			local _, reason = LeaderboardFlow.record(queue, "pvp", 9, 1)
			expect(reason).to.equal("board_invalid")
		end)

		it("refuse un identifiant de joueur invalide", function()
			local queue = LeaderboardFlow.newQueue()
			for _, bad in { 0, -4, 1.5, "9", nil } do
				local _, reason = LeaderboardFlow.record(queue, "craft", bad, 1)
				expect(reason).to.equal("user_id_invalid")
			end
		end)

		it("refuse un nouveau joueur quand la file est pleine", function()
			local queue = LeaderboardFlow.newQueue()
			for userId = 1, LeaderboardFlow.MAX_QUEUE do
				LeaderboardFlow.record(queue, "craft", userId, 1)
			end
			local ok, reason =
				LeaderboardFlow.record(queue, "craft", LeaderboardFlow.MAX_QUEUE + 1, 1)
			expect(ok).to.equal(false)
			expect(reason).to.equal("queue_full")
		end)

		it("laisse un joueur déjà en attente accumuler quand la file est pleine", function()
			local queue = LeaderboardFlow.newQueue()
			for userId = 1, LeaderboardFlow.MAX_QUEUE do
				LeaderboardFlow.record(queue, "craft", userId, 1)
			end
			local ok = LeaderboardFlow.record(queue, "craft", 1, 5)
			expect(ok).to.equal(true)
			expect(queue.pending["craft|1"].delta).to.equal(6)
		end)

		it("plafonne le total en attente d'une paire", function()
			local queue = LeaderboardFlow.newQueue()
			for _ = 1, 3 do
				LeaderboardFlow.record(queue, "craft", 9, LeaderboardFlow.MAX_DELTA)
			end
			local big = LeaderboardFlow.MAX_PENDING
			queue.pending["craft|9"].delta = big - 5
			LeaderboardFlow.record(queue, "craft", 9, 100)
			expect(queue.pending["craft|9"].delta).to.equal(big)
		end)

		it("garde séparés les classements d'un même joueur", function()
			local queue = LeaderboardFlow.newQueue()
			LeaderboardFlow.record(queue, "craft", 9, 2)
			LeaderboardFlow.record(queue, "harvest", 9, 3)
			expect(queue.pending["craft|9"].delta).to.equal(2)
			expect(queue.pending["harvest|9"].delta).to.equal(3)
		end)
	end)

	describe("due", function()
		it("rend due une paire jamais écrite", function()
			local queue = LeaderboardFlow.newQueue()
			LeaderboardFlow.record(queue, "craft", 9, 1)
			expect(#LeaderboardFlow.due(queue, NOON)).to.equal(1)
		end)

		it("n'écrit pas avant 60 s après la dernière écriture, mais écrit à 60 s", function()
			local queue = queueWrittenAt(1000)
			LeaderboardFlow.record(queue, "boss_kills", 7, 1)
			expect(#LeaderboardFlow.due(queue, 1059)).to.equal(0)
			expect(#LeaderboardFlow.due(queue, 1060)).to.equal(1)
		end)

		it("rend due une paire dont l'horloge a reculé", function()
			local queue = queueWrittenAt(5000)
			LeaderboardFlow.record(queue, "boss_kills", 7, 1)
			expect(#LeaderboardFlow.due(queue, 4000)).to.equal(1)
		end)

		it("ne renvoie rien pour une horloge invalide", function()
			local queue = LeaderboardFlow.newQueue()
			LeaderboardFlow.record(queue, "craft", 9, 1)
			expect(#LeaderboardFlow.due(queue, 0 / 0)).to.equal(0)
		end)

		it("renvoie les paires dans un ordre stable", function()
			local queue = LeaderboardFlow.newQueue()
			LeaderboardFlow.record(queue, "harvest", 3, 1)
			LeaderboardFlow.record(queue, "boss_kills", 8, 1)
			LeaderboardFlow.record(queue, "boss_kills", 2, 1)
			local items = LeaderboardFlow.due(queue, NOON)
			expect(items[1].key).to.equal("boss_kills|2")
			expect(items[2].key).to.equal("boss_kills|8")
			expect(items[3].key).to.equal("harvest|3")
		end)

		it("ne retient pas les paires d'un même joueur dans un autre classement", function()
			local queue = queueWrittenAt(1000)
			LeaderboardFlow.record(queue, "harvest", 7, 4)
			local items = LeaderboardFlow.due(queue, 1000)
			expect(#items).to.equal(1)
			expect(items[1].board).to.equal("harvest")
		end)
	end)

	describe("markWritten et markFailed", function()
		it("retire le gain écrit de la file", function()
			local queue = LeaderboardFlow.newQueue()
			LeaderboardFlow.record(queue, "craft", 9, 4)
			LeaderboardFlow.markWritten(queue, "craft|9", NOON)
			expect(queue.pending["craft|9"]).to.equal(nil)
		end)

		it("garde un gain reçu pendant l'écriture", function()
			local queue = LeaderboardFlow.newQueue()
			LeaderboardFlow.record(queue, "craft", 9, 4)
			LeaderboardFlow.record(queue, "craft", 9, 3)
			LeaderboardFlow.markWritten(queue, "craft|9", NOON, 4)
			expect(queue.pending["craft|9"].delta).to.equal(3)
		end)

		it("garde un échec reporté après une écriture partielle", function()
			local queue = LeaderboardFlow.newQueue()
			LeaderboardFlow.record(queue, "craft", 9, 4)
			LeaderboardFlow.markFailed(queue, "craft|9", NOON)
			LeaderboardFlow.record(queue, "craft", 9, 2)
			expect(queue.pending["craft|9"].delta).to.equal(6)
		end)

		it("garde le gain après un échec et reporte la tentative", function()
			local queue = LeaderboardFlow.newQueue()
			LeaderboardFlow.record(queue, "craft", 9, 4)
			LeaderboardFlow.markFailed(queue, "craft|9", NOON)
			expect(queue.pending["craft|9"].delta).to.equal(4)
			expect(#LeaderboardFlow.due(queue, NOON + 59)).to.equal(0)
			expect(#LeaderboardFlow.due(queue, NOON + 60)).to.equal(1)
		end)

		it("allonge le délai à chaque échec consécutif", function()
			local queue = LeaderboardFlow.newQueue()
			LeaderboardFlow.record(queue, "craft", 9, 4)
			LeaderboardFlow.markFailed(queue, "craft|9", NOON)
			LeaderboardFlow.markFailed(queue, "craft|9", NOON + 60)
			expect(queue.retryAt["craft|9"]).to.equal(NOON + 60 + 120)
		end)

		it("oublie les échecs après une écriture réussie", function()
			local queue = LeaderboardFlow.newQueue()
			LeaderboardFlow.record(queue, "craft", 9, 4)
			LeaderboardFlow.markFailed(queue, "craft|9", NOON)
			LeaderboardFlow.record(queue, "craft", 9, 1)
			LeaderboardFlow.markWritten(queue, "craft|9", NOON + 900)
			LeaderboardFlow.record(queue, "craft", 9, 1)
			expect(queue.failures["craft|9"]).to.equal(nil)
			expect(queue.retryAt["craft|9"]).to.equal(nil)
		end)
	end)

	describe("backoffSeconds", function()
		it("ne retarde rien sans échec", function()
			expect(LeaderboardFlow.backoffSeconds(0)).to.equal(0)
			expect(LeaderboardFlow.backoffSeconds(nil)).to.equal(0)
		end)

		it("double le délai à chaque échec à partir de 60 s", function()
			expect(LeaderboardFlow.backoffSeconds(1)).to.equal(60)
			expect(LeaderboardFlow.backoffSeconds(2)).to.equal(120)
			expect(LeaderboardFlow.backoffSeconds(3)).to.equal(240)
			expect(LeaderboardFlow.backoffSeconds(4)).to.equal(480)
		end)

		it("plafonne le délai à 15 minutes", function()
			expect(LeaderboardFlow.backoffSeconds(5)).to.equal(900)
			expect(LeaderboardFlow.backoffSeconds(50)).to.equal(900)
			expect(LeaderboardFlow.backoffSeconds(math.huge)).to.equal(0)
		end)

		it("refuse un nombre d'échecs négatif ou décimal", function()
			expect(LeaderboardFlow.backoffSeconds(-3)).to.equal(0)
			expect(LeaderboardFlow.backoffSeconds(1.5)).to.equal(0)
		end)
	end)

	describe("prune", function()
		it("oublie une date d'écriture ancienne sans attente", function()
			local queue = queueWrittenAt(1000)
			LeaderboardFlow.markWritten(queue, "boss_kills|7", 1000)
			LeaderboardFlow.prune(queue, 1100)
			expect(queue.lastWrite["boss_kills|7"]).to.equal(nil)
		end)

		it("garde une date encore utile pour une paire en attente", function()
			local queue = queueWrittenAt(1000)
			LeaderboardFlow.record(queue, "boss_kills", 7, 3)
			LeaderboardFlow.prune(queue, 1100)
			expect(queue.lastWrite["boss_kills|7"]).to.equal(1000)
		end)
	end)

	describe("applyWrite", function()
		it("compte un score absent comme zéro au premier gain", function()
			local score, accepted, reason = LeaderboardFlow.applyWrite(nil, 40, 3600)
			expect(score).to.equal(40)
			expect(accepted).to.equal(40)
			expect(reason).to.equal(nil)
		end)

		it("applique le plafond horaire d'un gain trop rapproché", function()
			local score, accepted = LeaderboardFlow.applyWrite(100, 9000, 60)
			expect(accepted).to.equal(83)
			expect(score).to.equal(183)
		end)

		it("accorde la fenêtre d'une heure quand l'instant précédent est inconnu", function()
			local score, accepted =
				LeaderboardFlow.applyWrite(0, 9000, LeaderboardFlow.UNKNOWN_ELAPSED_SECONDS)
			expect(accepted).to.equal(5000)
			expect(score).to.equal(5000)
		end)

		it("refuse un score stocké invalide", function()
			local score, _, reason = LeaderboardFlow.applyWrite(0 / 0, 10, 3600)
			expect(score).to.equal(nil)
			expect(reason).to.equal("score_invalid")
		end)
	end)

	describe("cache du top", function()
		it("renvoie la lecture pendant 120 s", function()
			local cache = {}
			LeaderboardFlow.cachePut(cache, "craft", { { rank = 1 } }, 1000)
			expect(LeaderboardFlow.cacheGet(cache, "craft", 1119)).to.be.ok()
		end)

		it("expire la lecture à 120 s", function()
			local cache = {}
			LeaderboardFlow.cachePut(cache, "craft", { { rank = 1 } }, 1000)
			expect(LeaderboardFlow.cacheGet(cache, "craft", 1120)).to.equal(nil)
		end)

		it("invalide la lecture si l'horloge a reculé", function()
			local cache = {}
			LeaderboardFlow.cachePut(cache, "craft", { { rank = 1 } }, 1000)
			expect(LeaderboardFlow.cacheGet(cache, "craft", 900)).to.equal(nil)
		end)

		it("ne renvoie rien pour une clé absente ou une horloge invalide", function()
			local cache = {}
			LeaderboardFlow.cachePut(cache, "craft", { { rank = 1 } }, 1000)
			expect(LeaderboardFlow.cacheGet(cache, "harvest", 1000)).to.equal(nil)
			expect(LeaderboardFlow.cacheGet(cache, "craft", 0 / 0)).to.equal(nil)
		end)

		it("n'enregistre pas une lecture à une horloge invalide", function()
			local cache = {}
			LeaderboardFlow.cachePut(cache, "craft", { { rank = 1 } }, math.huge)
			expect(next(cache)).to.equal(nil)
		end)
	end)

	describe("lecture du magasin", function()
		it("ignore les clés non numériques et les scores refusés", function()
			local entries = LeaderboardFlow.entriesFromStore({
				{ key = "abc", value = 10 },
				{ key = "12", value = -4 },
				{ key = "13", value = 7 },
			})
			expect(#entries).to.equal(1)
			expect(entries[1].userId).to.equal(13)
		end)

		it("borne le top à 50 lignes, dans l'ordre du classement", function()
			local raw = {}
			for userId = 1, 60 do
				table.insert(raw, { key = tostring(userId), value = userId })
			end
			local entries = LeaderboardFlow.entriesFromStore(raw)
			expect(#entries).to.equal(LeaderboardFlow.TOP_LIMIT)
			expect(entries[1].userId).to.equal(60)
		end)

		it("accepte un magasin vide", function()
			expect(#LeaderboardFlow.entriesFromStore({})).to.equal(0)
		end)
	end)

	describe("noms et lignes", function()
		it("accepte un pseudo Roblox de 3 à 20 caractères", function()
			expect(LeaderboardFlow.displayName("Ami_01")).to.equal("Ami_01")
			expect(LeaderboardFlow.displayName("abc")).to.equal("abc")
			expect(LeaderboardFlow.displayName(string.rep("a", 20))).to.equal(string.rep("a", 20))
		end)

		it("remplace un nom trop court, trop long ou non alphanumérique", function()
			expect(LeaderboardFlow.displayName("ab")).to.equal("Joueur")
			expect(LeaderboardFlow.displayName(string.rep("a", 21))).to.equal("Joueur")
			expect(LeaderboardFlow.displayName("<b>x</b>")).to.equal("Joueur")
			expect(LeaderboardFlow.displayName(nil)).to.equal("Joueur")
		end)

		it("numérote les lignes à partir de 1 avec le nom filtré", function()
			local entries = {
				{ userId = 1, score = 50, reachedAt = 0 },
				{ userId = 2, score = 20, reachedAt = 0 },
			}
			local rows = LeaderboardFlow.toRows(entries, { [1] = "Alpha", [2] = "bad name!" })
			expect(rows[1].rank).to.equal(1)
			expect(rows[1].name).to.equal("Alpha")
			expect(rows[2].name).to.equal("Joueur")
			expect(rows[2].score).to.equal(20)
		end)
	end)
end
