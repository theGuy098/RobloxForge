--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local WorldEventFlow = Loader.load("logic", "WorldEventFlow")
local WorldBossSchedule = Loader.load("logic", "WorldBossSchedule")
local SeasonEvents = Loader.load("logic", "SeasonEvents")

local PERIOD = WorldBossSchedule.config.period
local WINDOW = WorldBossSchedule.config.windowSeconds
local PREALERT = WorldBossSchedule.config.prealertSeconds

-- Instant aligné sur le début d'un créneau du premier boss (décalage 0) : base = 170 000 périodes.
local BASE = PERIOD * 170000

local function boss(id, offset)
	return { id = id, name = `Boss {id}`, zone = "zone_rives", offset = offset }
end

-- Le premier boss de la liste par défaut décale son créneau à 0 : c'est lui qu'on suit dans la plupart des tests.
local CRABE = WorldEventFlow.bosses[1]

local function seasonIds(snapshot)
	local ids = {}
	for _, season in snapshot.seasons do
		table.insert(ids, season.id)
	end
	return ids
end

local function contains(list, value)
	for _, item in list do
		if item == value then
			return true
		end
	end
	return false
end

return function()
	describe("WorldEventFlow", function()
		describe("boss mondial", function()
			it("n'annonce rien loin de toute fenêtre", function()
				-- 15 min après la fin d'une fenêtre : le prochain créneau est à plus de 2 h 30.
				local snapshot = WorldEventFlow.snapshot(BASE + WINDOW + 900, { CRABE })
				expect(snapshot.boss).to.never.be.ok()
			end)

			it("passe en pré-alerte exactement 10 min avant l'apparition", function()
				local snapshot = WorldEventFlow.snapshot(BASE + PERIOD - PREALERT, { CRABE })
				expect(snapshot.boss).to.be.ok()
				expect(snapshot.boss.phase).to.equal("prealerte")
				expect(snapshot.boss.minutesLeft).to.equal(10)
			end)

			it("n'annonce pas encore une seconde avant la pré-alerte", function()
				local snapshot = WorldEventFlow.snapshot(BASE + PERIOD - PREALERT - 1, { CRABE })
				expect(snapshot.boss).to.never.be.ok()
			end)

			it("passe en alerte à moins de 1 min de l'apparition", function()
				local snapshot = WorldEventFlow.snapshot(BASE + PERIOD - 60, { CRABE })
				expect(snapshot.boss.phase).to.equal("alerte")
				expect(snapshot.boss.minutesLeft).to.equal(1)
			end)

			it("reste en pré-alerte juste au-dessus d'une minute", function()
				local snapshot = WorldEventFlow.snapshot(BASE + PERIOD - 61, { CRABE })
				expect(snapshot.boss.phase).to.equal("prealerte")
				expect(snapshot.boss.minutesLeft).to.equal(2)
			end)

			it("montre l'apparition pendant toute la fenêtre, avec le temps restant", function()
				local snapshot = WorldEventFlow.snapshot(BASE + 600, { CRABE })
				expect(snapshot.boss.phase).to.equal("apparition")
				expect(snapshot.boss.startsAt).to.equal(BASE)
				expect(snapshot.boss.endsAt).to.equal(BASE + WINDOW)
				expect(snapshot.boss.minutesLeft).to.equal(15)
			end)

			it("ne montre plus rien à l'instant exact de fin de fenêtre", function()
				local snapshot = WorldEventFlow.snapshot(BASE + WINDOW, { CRABE })
				expect(snapshot.boss).to.never.be.ok()
			end)

			it("passe en « mort » si le boss tombe pendant sa fenêtre", function()
				local snapshot = WorldEventFlow.snapshot(
					BASE + 600,
					{ CRABE },
					{ [CRABE.id] = BASE + 300 }
				)
				expect(snapshot.boss.phase).to.equal("mort")
				expect(snapshot.boss.minutesLeft).to.equal(15)
			end)

			it("ignore une mort survenue pendant un créneau précédent", function()
				local killed = { [CRABE.id] = BASE - 300 }
				local snapshot = WorldEventFlow.snapshot(BASE + 600, { CRABE }, killed)
				expect(snapshot.boss.phase).to.equal("apparition")
			end)

			it(
				"annonce le boss suivant d'un autre décalage après la fin du précédent",
				function()
					-- Meunier apparaît 1 h après Crabe : 5 min avant lui, la pré-alerte le désigne.
					local defs = { CRABE, boss("meunier", 3600) }
					local snapshot = WorldEventFlow.snapshot(BASE + 3600 - 300, defs)
					expect(snapshot.boss.id).to.equal("meunier")
					expect(snapshot.boss.phase).to.equal("prealerte")
					expect(snapshot.boss.minutesLeft).to.equal(5)
				end
			)

			it("privilégie une fenêtre ouverte sur une pré-alerte d'un autre boss", function()
				-- Crabe est ouvert ; Meunier a une pré-alerte, mais c'est Crabe qui doit être montré.
				local defs = { boss("meunier", 600), CRABE }
				local snapshot = WorldEventFlow.snapshot(BASE + 300, defs)
				expect(snapshot.boss.id).to.equal(CRABE.id)
				expect(snapshot.boss.phase).to.equal("apparition")
			end)

			it("ne retient que le premier de deux boss dont les fenêtres se recouvrent", function()
				local defs = { boss("tard", 600), boss("tot", 0) }
				local snapshot = WorldEventFlow.snapshot(BASE + 900, defs)
				expect(snapshot.boss.id).to.equal("tot")
			end)

			it("départage deux boss au même créneau par l'ordre de la liste", function()
				local defs = { boss("premier", 0), boss("second", 0) }
				local snapshot = WorldEventFlow.snapshot(BASE + 100, defs)
				expect(snapshot.boss.id).to.equal("premier")
			end)

			it("ignore une définition invalide sans perdre les autres", function()
				local broken = { id = "casse", name = "Cassé", zone = "z", offset = -5 }
				local snapshot = WorldEventFlow.snapshot(BASE + 100, { broken, CRABE })
				expect(snapshot.boss.id).to.equal(CRABE.id)
			end)

			it("utilise les boss proposés par défaut quand aucune liste n'est donnée", function()
				local snapshot = WorldEventFlow.snapshot(BASE + 100)
				expect(snapshot.boss.id).to.equal(CRABE.id)
			end)

			it(
				"propose un planning par défaut sans recouvrement ni définition invalide",
				function()
					expect(#WorldBossSchedule.conflicts(WorldEventFlow.bosses)).to.equal(0)
					for _, def in WorldEventFlow.bosses do
						expect(#WorldBossSchedule.validate(def)).to.equal(0)
					end
				end
			)
		end)

		describe("saisons", function()
			it("signale la saison en cours à une date couverte", function()
				local now = SeasonEvents.timeOf(2026, 10, 5) + 3600
				local snapshot = WorldEventFlow.snapshot(now, {})
				expect(contains(seasonIds(snapshot), "grande_chasse")).to.equal(true)
			end)

			it("retire la saison à la minute où elle se termine", function()
				-- La fin est incluse : le 15 octobre à 23 h 59 on est encore dans la grande chasse.
				local lastMoment = SeasonEvents.timeOf(2026, 10, 15) + 86399
				local after = SeasonEvents.timeOf(2026, 10, 16)
				expect(
					contains(seasonIds(WorldEventFlow.snapshot(lastMoment, {})), "grande_chasse")
				).to.equal(true)
				expect(contains(seasonIds(WorldEventFlow.snapshot(after, {})), "grande_chasse")).to.equal(
					false
				)
			end)

			it("signale deux saisons qui se chevauchent", function()
				local now = SeasonEvents.timeOf(2026, 8, 31)
				local ids = seasonIds(WorldEventFlow.snapshot(now, {}))
				expect(contains(ids, "fete_moisson_aureval")).to.equal(true)
				expect(contains(ids, "marche_des_brumes")).to.equal(true)
			end)

			it(
				"garde une saison à cheval sur le nouvel an pendant la nuit du 2 janvier",
				function()
					local now = SeasonEvents.timeOf(2027, 1, 2)
					expect(
						contains(seasonIds(WorldEventFlow.snapshot(now, {})), "solstice_de_glace")
					).to.equal(true)
				end
			)

			it("annonce la prochaine saison après une fin", function()
				local now = SeasonEvents.timeOf(2026, 10, 16)
				local snapshot = WorldEventFlow.snapshot(now, {})
				expect(snapshot.nextSeason).to.be.ok()
				expect(snapshot.nextSeason.id).to.equal("nuit_des_cendres")
				expect(snapshot.nextSeason.startsAt).to.equal(SeasonEvents.timeOf(2026, 10, 25))
			end)

			it("montre un boss et une saison en même temps", function()
				local now = SeasonEvents.timeOf(2026, 10, 5)
				local snapshot = WorldEventFlow.snapshot(now, { CRABE })
				expect(snapshot.boss.phase).to.equal("apparition")
				expect(contains(seasonIds(snapshot), "grande_chasse")).to.equal(true)
			end)
		end)

		describe("horloge", function()
			it("garde le créneau à 01 h UTC le jour du passage à l'heure d'été", function()
				-- 29 mars 2026 : changement d'heure en Europe. Les créneaux restent calés sur l'UTC.
				local dayStart = SeasonEvents.timeOf(2026, 3, 29)
				local meunier = boss("meunier", 3600)
				local before = WorldEventFlow.snapshot(dayStart + 3600 - 1, { meunier })
				local at = WorldEventFlow.snapshot(dayStart + 3600, { meunier })
				expect(before.boss.phase).to.equal("alerte")
				expect(at.boss.phase).to.equal("apparition")
				expect(at.boss.startsAt).to.equal(dayStart + 3600)
			end)

			it(
				"produit le même résultat à un instant donné, quelle que soit la séquence d'appels",
				function()
					local first =
						WorldEventFlow.keyOf(WorldEventFlow.snapshot(BASE + 600, { CRABE }))
					WorldEventFlow.snapshot(BASE + PERIOD - 30, { CRABE })
					local again =
						WorldEventFlow.keyOf(WorldEventFlow.snapshot(BASE + 600, { CRABE }))
					expect(again).to.equal(first)
				end
			)

			it("recalcule correctement quand l'horloge recule", function()
				local during = WorldEventFlow.keyOf(WorldEventFlow.snapshot(BASE + 600, { CRABE }))
				local earlier = WorldEventFlow.snapshot(BASE + PERIOD - 600, { CRABE })
				expect(earlier.boss.phase).to.equal("prealerte")
				expect(WorldEventFlow.keyOf(earlier)).to.never.equal(during)
				-- Retour au même instant : la même empreinte, donc pas de nouvel envoi inutile.
				local back = WorldEventFlow.keyOf(WorldEventFlow.snapshot(BASE + 600, { CRABE }))
				expect(back).to.equal(during)
			end)

			it("garde la mort si l'horloge recule avant l'instant de la mort", function()
				-- Un boss vaincu ne doit pas réapparaître à l'écran parce que l'horloge a reculé.
				local killed = { [CRABE.id] = BASE + 300 }
				local snapshot = WorldEventFlow.snapshot(BASE + 100, { CRABE }, killed)
				expect(snapshot.boss.phase).to.equal("mort")
			end)

			it("renvoie un instantané vide pour un instant non fini", function()
				for _, now in { 0 / 0, math.huge, -math.huge, "10" } do
					local snapshot = WorldEventFlow.snapshot(now :: any, { CRABE })
					expect(snapshot.boss).to.never.be.ok()
					expect(#snapshot.seasons).to.equal(0)
					expect(snapshot.nextSeason).to.never.be.ok()
				end
			end)
		end)

		describe("mort de boss enregistrée", function()
			it(
				"donne le même instantané et la même empreinte à chaque appel identique",
				function()
					local killed = { [CRABE.id] = BASE + 100 }
					local first = WorldEventFlow.snapshot(BASE + 200, { CRABE }, killed)
					local second = WorldEventFlow.snapshot(BASE + 200, { CRABE }, killed)
					expect(first.boss.phase).to.equal("mort")
					expect(second.boss.phase).to.equal("mort")
					expect(WorldEventFlow.keyOf(first)).to.equal(WorldEventFlow.keyOf(second))
				end
			)

			it("ne compte pas une mort à l'instant exact de fin de fenêtre", function()
				local killed = { [CRABE.id] = BASE + WINDOW }
				local snapshot = WorldEventFlow.snapshot(BASE + 100, { CRABE }, killed)
				expect(snapshot.boss.phase).to.equal("apparition")
			end)

			it("ne compte pas une mort survenue avant le début du créneau", function()
				local killed = { [CRABE.id] = BASE - 1 }
				local snapshot = WorldEventFlow.snapshot(BASE + 100, { CRABE }, killed)
				expect(snapshot.boss.phase).to.equal("apparition")
			end)

			it("ignore la mort d'un autre boss que celui affiché", function()
				local killed = { meunier_fendu_inconnu = BASE + 100 }
				local snapshot = WorldEventFlow.snapshot(BASE + 100, { CRABE }, killed)
				expect(snapshot.boss.phase).to.equal("apparition")
			end)

			it("une mort enregistrée à l'instant de début de fenêtre compte", function()
				local killed = { [CRABE.id] = BASE }
				local snapshot = WorldEventFlow.snapshot(BASE + 100, { CRABE }, killed)
				expect(snapshot.boss.phase).to.equal("mort")
			end)
		end)

		describe("empreinte", function()
			it(
				"reste identique tant que l'affichage ne change pas d'une minute entière",
				function()
					local a = WorldEventFlow.keyOf(WorldEventFlow.snapshot(BASE + 600, { CRABE }))
					local b = WorldEventFlow.keyOf(WorldEventFlow.snapshot(BASE + 601, { CRABE }))
					expect(a).to.equal(b)
				end
			)

			it("change quand la minute affichée change", function()
				local a = WorldEventFlow.keyOf(WorldEventFlow.snapshot(BASE + 600, { CRABE }))
				local b = WorldEventFlow.keyOf(WorldEventFlow.snapshot(BASE + 660, { CRABE }))
				expect(a).to.never.equal(b)
			end)

			it("change quand la phase passe de pré-alerte à alerte", function()
				local a =
					WorldEventFlow.keyOf(WorldEventFlow.snapshot(BASE + PERIOD - 120, { CRABE }))
				local b =
					WorldEventFlow.keyOf(WorldEventFlow.snapshot(BASE + PERIOD - 60, { CRABE }))
				expect(a).to.never.equal(b)
			end)
		end)
	end)
end
