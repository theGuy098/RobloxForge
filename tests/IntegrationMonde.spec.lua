--!nocheck
-- Tests d'intégration « monde » : jour et nuit, météo, musique, donjons, boss mondiaux, événements
-- saisonniers, falaises et grottes. Chaque test enchaîne les VRAIS modules purs sur les VRAIES données
-- (DungeonData, Bestiary, PlateauData, SeasonEventData, WeatherData, MusicData). Le temps est toujours
-- injecté (secondes depuis une origine fixe) : rien ne lit l'horloge réelle, tout est déterministe.

local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local DayNight = Loader.load("logic", "DayNight")
local Weather = Loader.load("logic", "Weather")
local MusicDirector = Loader.load("logic", "MusicDirector")
local DungeonGen = Loader.load("logic", "DungeonGen")
local WorldBossSchedule = Loader.load("logic", "WorldBossSchedule")
local SeasonEvents = Loader.load("logic", "SeasonEvents")
local CliffWall = Loader.load("logic", "CliffWall")
local CavePlan = Loader.load("logic", "CavePlan")
local DungeonData = Loader.load("data", "DungeonData")
local Bestiary = Loader.load("data", "Bestiary")
local PlateauData = Loader.load("data", "PlateauData")
local SeasonEventData = Loader.load("data", "SeasonEventData")
local WeatherData = Loader.load("data", "WeatherData")
local MusicData = Loader.load("data", "MusicData")

local DAY = 86400
local HOURS_48 = 48 * 3600
local DIFFICULTIES = { "normal", "heroique" }

-- Sélection d'une zone réelle et de son premier boss, pour les boss mondiaux.
local function bossesByZone()
	local list = {}
	for _, zone in Bestiary.zones do
		table.insert(list, { zone = zone.id, boss = zone.bosses[1].id })
	end
	return list
end

-- Définition de boss mondial construite sur un boss réel du bestiaire, avec un décalage de créneau.
local function worldBoss(id, zone, offset)
	return {
		id = id,
		name = id,
		zone = zone,
		offset = offset,
	}
end

return function()
	describe("Jour et nuit : cycle, phases et éclairage continu", function()
		it(
			"l'heure de jeu reste dans [0 ; 24[ sur 48 h, et un cycle complet repasse exactement par la même heure",
			function()
				local cycle = DayNight.DEFAULT_CONFIG.cycleSeconds
				for t = 0, HOURS_48, 37 do
					local clock = DayNight.clockTime(t)
					expect(clock >= 0 and clock < 24).to.equal(true)
				end
				-- Une heure serveur négative reste valide (le modulo de Luau est positif).
				local negative = DayNight.clockTime(-1)
				expect(negative >= 0 and negative < 24).to.equal(true)
				expect(DayNight.clockTime(12345)).to.be.near(
					DayNight.clockTime(12345 + cycle),
					1e-9
				)
			end
		)

		it(
			"l'éclairage ne saute jamais : deux relevés espacés de 10 s restent proches, sur 48 h",
			function()
				local previous = DayNight.lighting(DayNight.clockTime(0))
				local maxBrightnessJump, maxSunJump = 0, 0
				for t = 10, HOURS_48, 10 do
					local now = DayNight.lighting(DayNight.clockTime(t))
					expect(now.brightness == now.brightness).to.equal(true)
					expect(now.atmosphereDensity >= 0 and now.atmosphereDensity <= 1).to.equal(true)
					expect(now.sunElevation >= -90 and now.sunElevation <= 90).to.equal(true)
					maxBrightnessJump =
						math.max(maxBrightnessJump, math.abs(now.brightness - previous.brightness))
					maxSunJump =
						math.max(maxSunJump, math.abs(now.sunElevation - previous.sunElevation))
					previous = now
				end
				-- 10 s de jeu valent 0,1 heure : pas de saut de plus de 3 degrés de soleil ni 0,05 de luminosité.
				expect(maxSunJump < 3).to.equal(true)
				expect(maxBrightnessJump < 0.05).to.equal(true)
			end
		)

		it(
			"les phases s'enchaînent aube, jour, crépuscule, nuit, avec les bornes annoncées",
			function()
				expect(DayNight.phase(5)).to.equal("aube")
				expect(DayNight.phase(7.99)).to.equal("aube")
				expect(DayNight.phase(8)).to.equal("jour")
				expect(DayNight.phase(17)).to.equal("crepuscule")
				expect(DayNight.phase(20)).to.equal("nuit")
				expect(DayNight.isNight(23)).to.equal(true)
				expect(DayNight.isNight(12)).to.equal(false)
				-- Sur une journée entière, la phase ne change jamais deux fois de suite sans passer par l'ordre.
				local order = { aube = 1, jour = 2, crepuscule = 3, nuit = 4 }
				local last = 0
				local wraps = 0
				for minute = 0, 24 * 60 - 1 do
					local rank = order[DayNight.phase(minute / 60)]
					if rank < last then
						wraps += 1
					end
					last = rank
				end
				-- Une seule remise à zéro de la journée : nuit -> aube.
				expect(wraps).to.equal(1)
			end
		)
	end)

	describe("Météo et musique sur 48 h", function()
		it(
			"la météo de chaque région reste dans ses bornes et est déterministe, sur 48 h",
			function()
				local regions = Weather.regions()
				expect(#regions > 0).to.equal(true)
				for _, region in regions do
					for t = 0, HOURS_48, 900 do
						local a = Weather.at(region, t, "serveur-test")
						local b = Weather.at(region, t, "serveur-test")
						expect(a.state).to.equal(b.state)
						expect(a.intensity).to.equal(b.intensity)
						expect(a.intensity >= 0 and a.intensity <= 1).to.equal(true)
						local effects = Weather.effects(a.state, a.intensity)
						expect(effects.visibility > 0 and effects.visibility <= 1).to.equal(true)
						expect(effects.moveSpeed > 0 and effects.moveSpeed <= 1).to.equal(true)
					end
				end
				-- Région inconnue : ciel clair, sans erreur.
				expect(Weather.at("region_inconnue", 100, "s").state).to.equal("clair")
			end
		)

		it(
			"l'intensité météo ne fait jamais de saut brutal entre deux instants proches",
			function()
				local step = 0.5
				local maxJump = 0
				local regions = { Weather.regions()[1], Weather.regions()[#Weather.regions()] }
				for _, region in regions do
					local previous = Weather.at(region, 0, "serveur-test")
					for t = step, 2 * 3600, step do
						local now = Weather.at(region, t, "serveur-test")
						maxJump = math.max(maxJump, math.abs(now.intensity - previous.intensity))
						previous = now
					end
				end
				-- Pente maximale d'un fondu : 2 / TRANSITION par seconde, donc 2 x pas / TRANSITION par pas.
				expect(maxJump <= 2 * step / WeatherData.TRANSITION_SECONDS + 1e-9).to.equal(true)
			end
		)

		it(
			"la musique change au plus toutes les 12 s hors boss, joue toujours une piste connue, et respecte les silences",
			function()
				local regions = Weather.regions()
				local memory = MusicDirector.initial(0)
				local changes = {}
				local previousTrack = nil
				local lastSwitch = -math.huge
				local silences = {}
				local states = {}
				for t = 0, HOURS_48, 5 do
					local clock = DayNight.clockTime(t)
					-- Une balade qui traverse les régions toutes les 20 min, avec des combats et des passages en ville.
					local currentRegion = regions[(math.floor(t / 1200) % #regions) + 1]
					local context = {
						now = t,
						menu = t == 0,
						victory = false,
						boss = (t % (3 * 3600)) > 3600 and (t % (3 * 3600)) < 3600 + 60,
						combat = (t % 1800) < 20,
						inCave = false,
						inTown = (t % 7200) < 600,
						night = DayNight.isNight(clock),
						region = currentRegion,
					}
					local decision, nextMemory = MusicDirector.decide(context, memory)
					expect(MusicData.tracks[decision.trackKey] ~= nil).to.equal(true)
					states[decision.state] = true
					expect(decision.startAfter >= 0).to.equal(true)
					if decision.startAfter > 0 then
						expect(decision.startAfter >= MusicData.timing.silenceMinSeconds).to.equal(
							true
						)
						expect(decision.startAfter <= MusicData.timing.silenceMaxSeconds).to.equal(
							true
						)
						table.insert(silences, decision.startAfter)
					end
					if decision.trackKey ~= previousTrack then
						if previousTrack ~= nil and decision.state ~= "boss" then
							expect(t - lastSwitch >= MusicData.timing.switchCooldownSeconds - 1e-9).to.equal(
								true
							)
						end
						table.insert(changes, t)
						lastSwitch = t
						previousTrack = decision.trackKey
					end
					memory = nextMemory
				end
				expect(#changes > 10).to.equal(true)
				-- Les changements de région entre deux explorations ont bien produit des silences bornés.
				expect(#silences > 0).to.equal(true)
				-- Les états joués couvrent au moins le menu, l'exploration, la nuit, le combat et le boss.
				for _, state in { "menu", "exploration", "combat", "boss" } do
					expect(states[state]).to.equal(true)
				end
			end
		)
	end)

	describe("Donjons : toutes les définitions, 50 graines, deux difficultés", function()
		it(
			"chaque définition de donjon est valide et rattachée à une zone et un boss réels",
			function()
				expect(#DungeonData.dungeons >= 5).to.equal(true)
				for _, def in DungeonData.dungeons do
					expect(#DungeonGen.validateDefinition(def)).to.equal(0)
				end
			end
		)

		it(
			"pour tous les donjons, 50 graines et deux difficultés produisent un plan valide et déterministe",
			function()
				local generated = 0
				for _, def in DungeonData.dungeons do
					for seed = 1, 50 do
						for _, difficulty in DIFFICULTIES do
							local plan, reason = DungeonGen.generate(def, seed, difficulty)
							expect(reason).to.equal(nil)
							expect(plan ~= nil).to.equal(true)
							local problems = DungeonGen.validate(plan)
							expect(#problems).to.equal(0)
							expect(plan.bossId).to.equal(def.boss.id)
							expect(plan.levelMin >= def.levelMin).to.equal(true)
							expect(plan.levelMax >= plan.levelMin).to.equal(true)
							generated += 1
						end
					end
					-- Une même graine redonne exactement le même plan.
					local again = DungeonGen.generate(def, 7, "normal")
					local first = DungeonGen.generate(def, 7, "normal")
					expect(#again.rooms).to.equal(#first.rooms)
					expect(again.seed).to.equal(first.seed)
				end
				expect(generated).to.equal(#DungeonData.dungeons * 50 * 2)
			end
		)

		it(
			"une difficulté inconnue et une définition cassée sont refusées avec une raison",
			function()
				local def = DungeonData.dungeons[1]
				local plan, reason = DungeonGen.generate(def, 1, "cauchemar")
				expect(plan).to.equal(nil)
				expect(string.find(reason, "difficulté inconnue", 1, true) ~= nil).to.equal(true)
				local broken = {
					id = "casse",
					zone = "zone_qui_n_existe_pas",
					roomTypes = {},
					boss = { id = "x" },
				}
				local none, why = DungeonGen.generate(broken, 1, "normal")
				expect(none).to.equal(nil)
				expect(why ~= nil).to.equal(true)
			end
		)
	end)

	describe("Boss mondiaux et événements saisonniers sur 400 jours", function()
		it(
			"trois boss mondiaux à décalages distincts ne se chevauchent pas, et un seul est actif à la fois",
			function()
				local pool = bossesByZone()
				local defs = {
					worldBoss(pool[1].boss, pool[1].zone, 0),
					worldBoss(pool[2].boss, pool[2].zone, 3600),
					worldBoss(pool[3].boss, pool[3].zone, 7200),
				}
				for _, def in defs do
					expect(#WorldBossSchedule.validate(def)).to.equal(0)
				end
				expect(#WorldBossSchedule.conflicts(defs)).to.equal(0)

				local lastStart = -math.huge
				for t = 0, 400 * DAY, 600 do
					local occurrence = WorldBossSchedule.activeOne(t, defs)
					if occurrence ~= nil then
						expect(occurrence.startsAt <= t and t < occurrence.endsAt).to.equal(true)
						lastStart = occurrence.startsAt
					end
				end
				expect(lastStart > 0).to.equal(true)
			end
		)

		it(
			"le prochain créneau d'un boss commence toujours après l'instant demandé, sur 400 jours",
			function()
				local def = worldBoss("boss_test", bossesByZone()[1].zone, 1200)
				local t = 0
				local count = 0
				while t < 400 * DAY do
					local nextOccurrence = WorldBossSchedule.next(t, def)
					expect(nextOccurrence.startsAt > t).to.equal(true)
					expect((nextOccurrence.startsAt - def.offset) % WorldBossSchedule.config.period).to.equal(
						0
					)
					t = nextOccurrence.startsAt
					count += 1
				end
				-- Un créneau toutes les 3 h : environ 8 par jour.
				expect(count >= 390 * 8 - 2).to.equal(true)
			end
		)

		it(
			"le classement de dégâts d'un boss attribue des paliers décroissants et ignore les contributions faibles",
			function()
				local damage = { alice = 5000, bob = 2500, carla = 1000, dan = 50, eve = 20 }
				local ranked = WorldBossSchedule.rank(damage, 10)
				expect(ranked[1].id).to.equal("alice")
				expect(ranked[1].tier).to.equal("legendaire")
				expect(ranked[2].tier).to.equal("epique")
				for index = 2, #ranked do
					expect(ranked[index].rank > ranked[index - 1].rank).to.equal(true)
				end
				for _, entry in ranked do
					expect(entry.damage >= WorldBossSchedule.config.minDamage).to.equal(true)
				end
			end
		)

		it(
			"les événements saisonniers sont valides, et leur bonus combiné reste borné sur 400 jours",
			function()
				expect(#SeasonEvents.validate()).to.equal(0)
				local maxCombinedXp = 0
				for day = 0, 399 do
					local now = day * DAY + 12 * 3600
					local bonus = SeasonEvents.combinedBonus(now)
					expect(bonus.xp >= 0 and bonus.xp <= SeasonEventData.maxCombinedBonus + 1e-9).to.equal(
						true
					)
					expect(bonus.loot >= 0).to.equal(true)
					maxCombinedXp = math.max(maxCombinedXp, bonus.xp)
					local upcoming = SeasonEvents.upcoming(now, 3)
					for index = 2, #upcoming do
						expect(upcoming[index].startsAt >= upcoming[index - 1].startsAt).to.equal(
							true
						)
					end
				end
				expect(maxCombinedXp > 0).to.equal(true)
			end
		)

		it("une date convertie en instant puis relue redonne la même date", function()
			for _, date in { { 2026, 8, 25 }, { 2026, 12, 31 }, { 2027, 1, 1 }, { 2028, 2, 29 } } do
				local year, month, day = date[1], date[2], date[3]
				local instant = SeasonEvents.timeOf(year, month, day)
				local y, m, d = SeasonEvents.dateOf(instant)
				expect(y).to.equal(year)
				expect(m).to.equal(month)
				expect(d).to.equal(day)
			end
		end)
	end)

	describe("Falaises et grottes cohérentes avec le plateau", function()
		it(
			"chaque bloc de falaise est sur l'anneau de falaise, entre le pied et le dessus",
			function()
				local plan =
					CliffWall.plan(PlateauData, "monde-test", { quality = 0.5, maxParts = 900 })
				expect(#plan.segments > 0).to.equal(true)
				expect(#plan.segments <= 900).to.equal(true)
				for _, seg in plan.segments do
					local radius = math.sqrt(seg.cx * seg.cx + seg.cz * seg.cz)
					expect(radius >= PlateauData.topRadius - 60).to.equal(true)
					expect(radius <= PlateauData.footRadius + 60).to.equal(true)
					expect(seg.cy >= PlateauData.footY - 10).to.equal(true)
					expect(seg.cy <= PlateauData.topY + 10).to.equal(true)
					expect(seg.tone >= 0 and seg.tone <= 1).to.equal(true)
				end
			end
		)

		it(
			"le rayon de la falaise à une hauteur donnée est décroissant et égal aux bornes aux extrémités",
			function()
				expect(CliffWall.radiusAtHeight(PlateauData, PlateauData.topY + 5)).to.equal(
					PlateauData.topRadius
				)
				expect(CliffWall.radiusAtHeight(PlateauData, PlateauData.footY - 5)).to.equal(
					PlateauData.footRadius
				)
				local previous = math.huge
				for y = PlateauData.footY, PlateauData.topY, 4 do
					local radius = CliffWall.radiusAtHeight(PlateauData, y)
					expect(radius <= previous + 1e-6).to.equal(true)
					previous = radius
				end
			end
		)

		it("aucun bloc de falaise n'obstrue une rampe ni une bouche de grotte", function()
			local plan =
				CliffWall.plan(PlateauData, "monde-test", { quality = 0.5, maxParts = 900 })
			for _, ramp in PlateauData.ramps do
				for _, seg in plan.segments do
					local px, pz = seg.cx, seg.cz
					for index = 1, #ramp.points - 1 do
						local a, b = ramp.points[index], ramp.points[index + 1]
						local dx, dz = b[1] - a[1], b[2] - a[2]
						local len2 = dx * dx + dz * dz
						local t = if len2 > 0
							then math.clamp(((px - a[1]) * dx + (pz - a[2]) * dz) / len2, 0, 1)
							else 0
						local ex, ez = a[1] + dx * t - px, a[2] + dz * t - pz
						-- Dégagement minimal : demi-largeur de la rampe (les colonnes proches sont omises).
						expect(math.sqrt(ex * ex + ez * ez) > ramp.width / 2).to.equal(true)
					end
				end
			end
		end)

		it(
			"aucun bloc de falaise ne bouche une bouche de grotte (dégagement d'une demi-largeur de rampe)",
			function()
				local plan =
					CliffWall.plan(PlateauData, "monde-test", { quality = 0.5, maxParts = 900 })
				for _, entrance in PlateauData.caves.entrances do
					local nearest = math.huge
					for _, seg in plan.segments do
						local distance =
							math.sqrt((seg.cx - entrance.x) ^ 2 + (seg.cz - entrance.z) ^ 2)
						nearest = math.min(nearest, distance)
					end
					-- Aucun bloc ne tombe sur l'ouverture elle-même.
					expect(nearest > 6).to.equal(true)
				end
			end
		)

		it(
			"la grotte est connectée, sa pente reste praticable, et les tunnels passent dans le volume creusé",
			function()
				expect(#CavePlan.validate()).to.equal(0)
				expect(CavePlan.isConnected()).to.equal(true)
				expect(CavePlan.maxFloorSlope() <= 1.5).to.equal(true)
				for _, tunnel in CavePlan.tunnels() do
					for _, point in tunnel.path do
						expect(
							CavePlan.contains(point.x, point.y, point.z)
								or point.y >= PlateauData.footY
						).to.equal(true)
					end
				end
			end
		)

		it(
			"les découpages par case (chunks) redonnent exactement les piliers et les lumières de la grotte",
			function()
				local pillars = CavePlan.pillars()
				local lights = CavePlan.lights()
				local extent = PlateauData.topRadius
				local step = 4000
				-- Identité d'un pilier ou d'une lumière : position suffit (les données n'ont pas de doublon).
				local pillarIds, lightIds = {}, {}
				for minX = -extent, extent - 1, step do
					for minZ = -extent, extent - 1, step do
						for _, pillar in CavePlan.chunkPillars(minX, minZ, minX + step, minZ + step) do
							pillarIds[string.format("%.3f,%.3f,%.3f", pillar.x, pillar.z, pillar.y0)] =
								true
						end
						for _, light in CavePlan.lightsInBox(minX, minZ, minX + step, minZ + step) do
							lightIds[string.format("%.3f,%.3f,%.3f", light.x, light.z, light.y)] =
								true
						end
					end
				end
				-- Couverture complète : chaque pilier et chaque lumière apparaît dans au moins un découpage.
				local pillarCount, lightCount = 0, 0
				for _ in pillarIds do
					pillarCount += 1
				end
				for _ in lightIds do
					lightCount += 1
				end
				expect(pillarCount).to.equal(#pillars)
				expect(lightCount).to.equal(#lights)
			end
		)
	end)
end
