--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local WorldBossSchedule = Loader.load("logic", "WorldBossSchedule")

local PERIOD = WorldBossSchedule.config.period
local WINDOW = WorldBossSchedule.config.windowSeconds

local function boss(id, offset)
	return { id = id, name = `Boss {id}`, zone = "zone_rives", offset = offset }
end

local A = boss("a", 0)
local B = boss("b", 3600)
local C = boss("c", 7200)

return function()
	describe("WorldBossSchedule", function()
		describe("créneaux", function()
			it("ne signale aucun problème pour une définition valide", function()
				expect(#WorldBossSchedule.validate(A)).to.equal(0)
			end)

			it("refuse un décalage hors de la période", function()
				expect(#WorldBossSchedule.validate(boss("x", PERIOD)) > 0).to.equal(true)
			end)

			it("refuse un décalage négatif", function()
				expect(#WorldBossSchedule.validate(boss("x", -1)) > 0).to.equal(true)
			end)

			it("refuse une fenêtre qui atteint la période", function()
				local def = { id = "x", name = "X", zone = "z", offset = 0, windowSeconds = PERIOD }
				expect(#WorldBossSchedule.validate(def) > 0).to.equal(true)
			end)

			it("refuse une définition sans nom", function()
				expect(#WorldBossSchedule.validate({ id = "x", zone = "z", offset = 0 }) > 0).to.equal(
					true
				)
			end)

			it("est actif dès l'instant de début de fenêtre", function()
				local occurrence = WorldBossSchedule.active(5 * PERIOD + 0, A)
				expect(occurrence ~= nil).to.equal(true)
				expect(occurrence.startsAt).to.equal(5 * PERIOD)
			end)

			it("reste actif jusqu'à la dernière seconde de fenêtre", function()
				expect(WorldBossSchedule.active(PERIOD + WINDOW - 1, A) ~= nil).to.equal(true)
			end)

			it("n'est plus actif à la fin exacte de la fenêtre", function()
				expect(WorldBossSchedule.active(PERIOD + WINDOW, A)).to.equal(nil)
			end)

			it("n'est pas actif avant sa fenêtre", function()
				expect(WorldBossSchedule.active(PERIOD - 1, A)).to.equal(nil)
			end)

			it("dure exactement 25 minutes par défaut", function()
				local occurrence = WorldBossSchedule.active(PERIOD, A)
				expect(occurrence.endsAt - occurrence.startsAt).to.equal(1500)
			end)

			it("revient toutes les 3 heures", function()
				local first = WorldBossSchedule.next(0, A)
				local second = WorldBossSchedule.next(first.startsAt, A)
				expect(second.startsAt - first.startsAt).to.equal(PERIOD)
			end)

			it("donne pour next un créneau strictement postérieur à now", function()
				for _, now in { 0, 1, 1499, 1500, 10799, 10800, 123456 } do
					expect(WorldBossSchedule.next(now, A).startsAt > now).to.equal(true)
				end
			end)

			it("ne compte pas le créneau en cours dans next", function()
				local current = WorldBossSchedule.active(PERIOD + 10, A)
				expect(WorldBossSchedule.next(PERIOD + 10, A).startsAt).to.equal(
					current.startsAt + PERIOD
				)
			end)

			it("gère les instants négatifs (avant l'époque) sans erreur", function()
				local occurrence = WorldBossSchedule.next(-1, A)
				expect(occurrence.startsAt).to.equal(0)
				expect(WorldBossSchedule.active(-1, A)).to.equal(nil)
			end)

			it("respecte le décalage propre au boss", function()
				local occurrence = WorldBossSchedule.next(0, B)
				expect(occurrence.startsAt).to.equal(3600)
			end)

			it("est déterministe : mêmes entrées, mêmes sorties", function()
				local first = WorldBossSchedule.next(98765, C)
				local second = WorldBossSchedule.next(98765, C)
				expect(first.startsAt).to.equal(second.startsAt)
				expect(first.index).to.equal(second.index)
			end)

			it("ne fait jamais chevaucher deux fenêtres d'un même boss", function()
				local last = WorldBossSchedule.active(0, A)
				for k = 1, 20 do
					local occurrence = WorldBossSchedule.next(k * PERIOD - 1, A)
					expect(occurrence.startsAt >= last.endsAt).to.equal(true)
					last = occurrence
				end
			end)
		end)

		describe("unicité", function()
			it("ne renvoie aucun boss quand aucune fenêtre n'est ouverte", function()
				expect(WorldBossSchedule.activeOne(PERIOD - 1, { A, B, C })).to.equal(nil)
			end)

			it("renvoie le seul boss actif", function()
				local occurrence = WorldBossSchedule.activeOne(3600 + 10, { A, B, C })
				expect(occurrence.id).to.equal("b")
			end)

			it("ne laisse qu'un boss actif quand deux fenêtres se recouvrent", function()
				local overlapping = boss("d", 600)
				local occurrence = WorldBossSchedule.activeOne(700, { A, overlapping })
				expect(occurrence ~= nil).to.equal(true)
				expect(occurrence.id).to.equal("a")
			end)

			it("départage à égalité de début par l'ordre de la liste", function()
				local twin = boss("twin", 0)
				expect(WorldBossSchedule.activeOne(10, { A, twin }).id).to.equal("a")
				expect(WorldBossSchedule.activeOne(10, { twin, A }).id).to.equal("twin")
			end)
		end)

		describe("chevauchements", function()
			it("ne signale pas de recouvrement entre décalages éloignés", function()
				expect(WorldBossSchedule.overlaps(A, B)).to.equal(false)
			end)

			it("signale un recouvrement entre décalages trop proches", function()
				expect(WorldBossSchedule.overlaps(A, boss("e", 1000))).to.equal(true)
			end)

			it("détecte un recouvrement à cheval sur le début de période", function()
				expect(WorldBossSchedule.overlaps(boss("f", PERIOD - 100), boss("g", 100))).to.equal(
					true
				)
			end)

			it("ne compare pas des boss de périodes différentes", function()
				local slow = { id = "slow", name = "Lent", zone = "z", offset = 0, period = 7200 }
				expect(WorldBossSchedule.overlaps(A, slow)).to.equal(false)
			end)

			it("ne signale aucun conflit dans le calendrier par défaut", function()
				expect(#WorldBossSchedule.conflicts({ A, B, C })).to.equal(0)
			end)

			it("liste la paire en conflit", function()
				local found = WorldBossSchedule.conflicts({ A, boss("h", 500) })
				expect(found[1]).to.equal("a/h")
			end)
		end)

		describe("annonces", function()
			it("annonce la pré-alerte 10 minutes avant", function()
				local announcement = WorldBossSchedule.announce(3600 - 900, B)
				expect(announcement.kind).to.equal("prealerte")
				expect(announcement.leadSeconds).to.equal(300)
			end)

			it("annonce l'alerte 1 minute avant", function()
				local announcement = WorldBossSchedule.announce(3600 - 300, B)
				expect(announcement.kind).to.equal("alerte")
				expect(announcement.leadSeconds).to.equal(240)
			end)

			it("annonce l'apparition à l'instant de début", function()
				local announcement = WorldBossSchedule.announce(3600 - 30, B)
				expect(announcement.kind).to.equal("apparition")
				expect(announcement.leadSeconds).to.equal(30)
			end)

			it("annonce l'éclipse à la fin de la fenêtre sans mort", function()
				local announcement = WorldBossSchedule.announce(3600 + 100, B)
				expect(announcement.kind).to.equal("eclipse")
				expect(announcement.leadSeconds).to.equal(WINDOW - 100)
			end)

			it("annonce la mort si le boss tombe pendant la fenêtre", function()
				local announcement = WorldBossSchedule.announce(3600 + 10, B, 3600 + 500)
				expect(announcement.kind).to.equal("mort")
				expect(announcement.leadSeconds).to.equal(490)
			end)

			it(
				"n'annonce rien de plus après une mort passée, avant le créneau suivant",
				function()
					local announcement = WorldBossSchedule.announce(3600 + 100, B, 3600 + 50)
					expect(announcement.kind).to.equal("prealerte")
					expect(announcement.startsAt).to.equal(3600 + PERIOD)
				end
			)

			it("passe au créneau suivant une fois la fenêtre close", function()
				local announcement = WorldBossSchedule.announce(3600 + WINDOW + 1, B)
				expect(announcement.kind).to.equal("prealerte")
				expect(announcement.startsAt).to.equal(3600 + PERIOD)
			end)

			it("donne un message en français qui nomme le boss", function()
				local announcement = WorldBossSchedule.announce(3600 - 900, B)
				expect(string.find(announcement.message, "Boss b", 1, true) ~= nil).to.equal(true)
				expect(string.find(announcement.message, "10 minutes", 1, true) ~= nil).to.equal(
					true
				)
			end)

			it("ne donne jamais de délai négatif", function()
				for now = 0, 2 * PERIOD, 997 do
					expect(WorldBossSchedule.announce(now, C).leadSeconds >= 0).to.equal(true)
				end
			end)
		end)

		describe("classement des dégâts", function()
			-- Dix joueurs à 1000 dégâts chacun : part de 10 % chacun, tous au-dessus du seuil.
			local function evenTable(count, damage)
				local table_ = {}
				for i = 1, count do
					table_[`joueur{i}`] = damage
				end
				return table_
			end

			it("renvoie une liste vide sans dégâts", function()
				expect(#WorldBossSchedule.rank({})).to.equal(0)
			end)

			it("classe du plus fort au plus faible", function()
				local ranked = WorldBossSchedule.rank({ marc = 500, lea = 2000, tom = 1000 })
				expect(ranked[1].id).to.equal("lea")
				expect(ranked[2].id).to.equal("tom")
				expect(ranked[3].id).to.equal("marc")
			end)

			it("numérote les rangs à partir de 1", function()
				local ranked = WorldBossSchedule.rank({ a = 300, b = 200 })
				expect(ranked[1].rank).to.equal(1)
				expect(ranked[2].rank).to.equal(2)
			end)

			it("donne le palier légendaire au premier", function()
				expect(WorldBossSchedule.rank({ a = 300, b = 200 })[1].tier).to.equal("legendaire")
			end)

			it("donne le palier épique aux rangs 2 et 3", function()
				local ranked = WorldBossSchedule.rank(evenTable(3, 1000))
				expect(ranked[2].tier).to.equal("epique")
				expect(ranked[3].tier).to.equal("epique")
			end)

			it("donne le palier rare aux rangs 4 à 10 et commun au-delà", function()
				local ranked = WorldBossSchedule.rank(evenTable(12, 1000))
				expect(ranked[4].tier).to.equal("rare")
				expect(ranked[10].tier).to.equal("rare")
				expect(ranked[11].tier).to.equal("commun")
			end)

			it("exclut un joueur sous le plancher de dégâts absolus", function()
				local ranked = WorldBossSchedule.rank({ gros = 5000, petit = 50 })
				expect(#ranked).to.equal(1)
				expect(ranked[1].id).to.equal("gros")
			end)

			it("exclut un joueur sous la part minimale des dégâts totaux", function()
				-- 150 dégâts sur 10 000 : 1,5 %, sous le seuil de 2 % malgré le plancher de 100.
				local ranked = WorldBossSchedule.rank({ gros = 9850, mini = 150 })
				expect(#ranked).to.equal(1)
				expect(ranked[1].id).to.equal("gros")
			end)

			it("ignore les valeurs non numériques, négatives ou non finies", function()
				local ranked = WorldBossSchedule.rank({
					bon = 1000,
					neg = -500,
					nan = 0 / 0,
					inf = math.huge,
					txt = "9999",
				})
				expect(#ranked).to.equal(1)
				expect(ranked[1].id).to.equal("bon")
			end)

			it("limite le classement aux n premiers rangs", function()
				local ranked = WorldBossSchedule.rank(evenTable(8, 1000), 2)
				expect(#ranked).to.equal(2)
			end)

			it("renvoie une liste vide pour n = 0", function()
				expect(#WorldBossSchedule.rank(evenTable(5, 1000), 0)).to.equal(0)
			end)

			it("renvoie tous les classés quand n est absent", function()
				expect(#WorldBossSchedule.rank(evenTable(7, 1000))).to.equal(7)
			end)

			it("départage les ex æquo de façon déterministe", function()
				local ranked = WorldBossSchedule.rank({ zoe = 1000, ada = 1000 })
				expect(ranked[1].id).to.equal("ada")
				expect(ranked[2].id).to.equal("zoe")
			end)
		end)

		describe("délais des messages", function()
			it("viennent des réglages, pas du texte", function()
				local config = WorldBossSchedule.config
				local pre, alerte = config.prealertSeconds, config.alertSeconds
				config.prealertSeconds, config.alertSeconds = 300, 120
				local ok, erreur = pcall(function()
					expect(WorldBossSchedule.announce(3600 - 400, B).message).to.equal(
						B.name .. " apparaîtra dans 5 minutes."
					)
					expect(WorldBossSchedule.announce(3600 - 150, B).message).to.equal(
						B.name .. " apparaîtra dans 2 minutes !"
					)
				end)
				config.prealertSeconds, config.alertSeconds = pre, alerte
				assert(ok, erreur)
			end)
		end)
	end)
end
