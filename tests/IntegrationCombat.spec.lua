--!nocheck
-- Tests d'intégration « combat » : chaînent BalanceSim (dégâts, TTK, temps avant mort) sur les VRAIS
-- monstres du Bestiary et les VRAIES classes, puis BossPhases, BossScaling, StatusEffects,
-- DeathPenalty et Durability. Déterministe : aucune horloge ni hasard réels.
-- Les anomalies d'équilibrage relevées par BalanceSim sont des constats de DONNÉES (documentés dans
-- docs/tests_integration.md, section « Bugs trouvés ») : elles sont testées telles qu'elles sont
-- aujourd'hui, marquées « BUG CONNU », et non masquées.

local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local BalanceSim = Loader.load("logic", "BalanceSim")
local BossPhases = Loader.load("logic", "BossPhases")
local BossScaling = Loader.load("logic", "BossScaling")
local StatusEffects = Loader.load("logic", "StatusEffects")
local DeathPenalty = Loader.load("logic", "DeathPenalty")
local Durability = Loader.load("logic", "Durability")
local WeaponCatalog = Loader.load("data", "WeaponCatalog")
local Bestiary = Loader.load("data", "Bestiary")
local BossPhaseData = Loader.load("data", "BossPhaseData")

local BOSS_LEVEL_OFFSET = Bestiary.bossLevelOffset
local MAX_TTK = BalanceSim.MAX_TTK
local PLAYER_LEVELS = { 1, 10, 30, 60, 100, 199 }

-- Vrai si x est un nombre fini strictement positif (ni NaN, ni infini, ni zéro, ni négatif).
local function isPositiveFinite(x)
	return type(x) == "number" and x == x and x > 0 and x < math.huge
end

-- Vrai si x est un nombre fini (négatif accepté).
local function isFinite(x)
	return type(x) == "number" and x == x and x > -math.huge and x < math.huge
end

-- Classes de combat réelles : toutes les classes de ClassData (la sim les accepte toutes).
local function allClasses()
	return BalanceSim.classIds()
end

-- Premier boss de chaque zone de chasse, avec la zone qui le contient.
local function zoneBosses()
	local list = {}
	for _, zone in Bestiary.zones do
		for _, boss in zone.bosses do
			table.insert(list, { boss = boss, zone = zone })
		end
	end
	return list
end

-- Arme réelle de catégorie donnée, premier modèle du catalogue.
local function firstWeapon()
	return WeaponCatalog.weapons[1]
end

-- Simule un combat boss contre un joueur seul à dps constant, pas de temps `dt`. Le boss ne prend
-- aucun dégât pendant ses transitions (invulnérable), comme dans le jeu. Renvoie le temps de mort du
-- boss, la liste des phases entrées et les instants d'invulnérabilité.
local function simulateBossKill(def, bossHp, dps, dt, maxTime, addsCap)
	local machine = BossPhases.new(def)
	local dealt = 0
	local time = 0
	local phasesSeen = {}
	local invulnerableTime = 0
	local summons = 0
	local hp = 1
	machine:onTick(0, 0)
	while time < maxTime do
		time += dt
		local events = machine:onTick(time, 0)
		for _, event in events do
			if event.kind == "summon" then
				summons += event.count
				expect(event.count <= addsCap).to.equal(true)
			end
		end
		local modifiers = machine:modifiers(time)
		if modifiers.damageTaken > 0 then
			dealt += dps * dt
		else
			invulnerableTime += dt
		end
		hp = math.max(0, 1 - dealt / bossHp)
		for _, event in machine:onHealth(hp, time) do
			if event.kind == "phase" then
				table.insert(phasesSeen, event.phase)
			end
		end
		if hp <= 0 then
			return time, phasesSeen, invulnerableTime, summons
		end
	end
	return nil, phasesSeen, invulnerableTime, summons
end

return function()
	describe("BalanceSim sur les vraies données : monstres, classes, niveaux", function()
		it(
			"chaque espèce du bestiaire donne une vie et des dégâts finis et strictement positifs",
			function()
				local count = 0
				for _, zone in Bestiary.zones do
					for _, species in zone.species do
						local monster = BalanceSim.monsterProfile(species.id)
						expect(isPositiveFinite(monster.hp)).to.equal(true)
						expect(monster.level).to.equal(zone.minLevel)
						expect(monster.boss).to.equal(false)
						count += 1
					end
				end
				for _, entry in zoneBosses() do
					local boss = BalanceSim.monsterProfile(entry.boss.id)
					expect(isPositiveFinite(boss.hp)).to.equal(true)
					expect(boss.level).to.equal(entry.zone.maxLevel + BOSS_LEVEL_OFFSET)
					expect(boss.boss).to.equal(true)
					count += 1
				end
				expect(count > 90).to.equal(true)
			end
		)

		it(
			"aucun profil de joueur n'a de dps, de vie ou de cadence invalide, pour toutes les classes et 6 niveaux",
			function()
				for _, classId in allClasses() do
					for _, level in PLAYER_LEVELS do
						local player =
							BalanceSim.playerProfile(level, classId, firstWeapon().id, "cuir")
						expect(isPositiveFinite(player.dps)).to.equal(true)
						expect(isPositiveFinite(player.hp)).to.equal(true)
						expect(isPositiveFinite(player.cooldown)).to.equal(true)
						expect(isPositiveFinite(player.damage)).to.equal(true)
					end
				end
			end
		)

		it(
			"un niveau ou une classe invalide est refusé par une erreur explicite, jamais silencieusement",
			function()
				expect(function()
					BalanceSim.playerProfile(0, "epeiste")
				end).to.throw("niveau")
				expect(function()
					BalanceSim.playerProfile(5, "classe_inventee")
				end).to.throw("classe inconnue")
				expect(function()
					BalanceSim.monsterProfile("monstre_inexistant")
				end).to.throw("espèce inconnue")
				expect(function()
					BalanceSim.playerProfile(5, "epeiste", "arme_inventee")
				end).to.throw("arme inconnue")
			end
		)

		it(
			"au niveau recommandé de chaque zone, chaque classe tue le boss en un temps borné (TTK <= 60 s)",
			function()
				local slowest, fastest = 0, math.huge
				for _, entry in zoneBosses() do
					local bossLevel = entry.zone.maxLevel + BOSS_LEVEL_OFFSET
					for _, classId in allClasses() do
						local ev = BalanceSim.evaluate(entry.zone.maxLevel, classId, {
							bossId = entry.boss.id,
							bossLevel = bossLevel,
						})
						local ttk = ev.boss.ttk.realistic
						expect(isPositiveFinite(ttk)).to.equal(true)
						expect(ttk <= MAX_TTK).to.equal(true)
						expect(isPositiveFinite(ev.boss.timeToDie)).to.equal(true)
						expect(isFinite(ev.boss.ratio)).to.equal(true)
						slowest = math.max(slowest, ttk)
						fastest = math.min(fastest, ttk)
					end
				end
				expect(fastest > 0).to.equal(true)
				expect(slowest <= MAX_TTK).to.equal(true)
			end
		)

		it(
			"BUG CONNU : à niveau égal, les classes les plus fortes sont signalées « boss non dangereux » (anomalie d'équilibrage, pas de crash)",
			function()
				-- Constat : à niveau 30 contre le boss de référence (sans espèce), les classes à dps élevé
				-- dépassent le rapport de sécurité. La sim le signale proprement : on vérifie le format et la liste.
				local flagged = {}
				for _, classId in allClasses() do
					local ev = BalanceSim.evaluate(30, classId, {})
					for _, anomaly in ev.anomalies do
						expect(
							anomaly.severity == "grave"
								or anomaly.severity == "moyenne"
								or anomaly.severity == "faible"
						).to.equal(true)
						expect(type(anomaly.message)).to.equal("string")
						expect(string.find(anomaly.message, "boss non dangereux", 1, true) ~= nil).to.equal(
							true
						)
						flagged[classId] = true
					end
				end
				-- Le constat est réel (au moins une classe), et les classes les moins fortes ne sont pas signalées.
				expect(flagged.epeiste).to.equal(true)
				expect(flagged.assassin == nil).to.equal(true)
			end
		)

		it(
			"BUG CONNU : 91 espèces normales sont plus faibles que la référence de 10 niveaux plus bas",
			function()
				-- Anomalie de DONNÉES (Bestiary) relevée par BalanceSim.speciesAnomalies : elle reste visible tant
				-- que l'équilibrage n'est pas corrigé. Chaque entrée doit décrire un ratio sous 1.
				local anomalies = BalanceSim.speciesAnomalies()
				expect(#anomalies).to.equal(91)
				for _, anomaly in anomalies do
					expect(anomaly.ratio < 1).to.equal(true)
					expect(anomaly.severity == "grave" or anomaly.severity == "moyenne").to.equal(
						true
					)
				end
			end
		)

		it(
			"la courbe de dps, de vie et d'XP ne décroît jamais avec le niveau, pour chaque classe",
			function()
				-- Monotonie sur les 199 niveaux, pour les 63 classes réelles.
				for _, classId in allClasses() do
					expect(#BalanceSim.monotonyAnomalies(classId)).to.equal(0)
				end
			end
		)
	end)

	describe("Boss multi-phases : données, machine d'état et mise à l'échelle", function()
		it(
			"les 12 boss ont des phases valides, et leur espèce d'add existe dans la même zone",
			function()
				expect(#BossPhaseData.order).to.equal(12)
				for _, bossId in BossPhaseData.order do
					local def = BossPhaseData.bosses[bossId]
					expect(#BossPhases.problems(def)).to.equal(0)
					-- Recherche de la zone du boss, puis vérification de l'espèce d'add dans cette zone.
					local zoneOfBoss = nil
					for _, zone in Bestiary.zones do
						for _, boss in zone.bosses do
							if boss.id == bossId then
								zoneOfBoss = zone
							end
						end
					end
					expect(zoneOfBoss ~= nil).to.equal(true)
					local adds = def.phases[#def.phases].adds
					if adds ~= nil then
						local found = false
						for _, species in zoneOfBoss.species do
							if species.id == adds.species then
								found = true
							end
						end
						expect(found).to.equal(true)
					end
				end
			end
		)

		it(
			"un combat réel contre le boss : le boss passe ses phases une fois, dans l'ordre, et tombe",
			function()
				local bossId = "vieux_crabe_roi"
				local def = BossPhaseData.bosses[bossId]
				local zone = nil
				for _, z in Bestiary.zones do
					for _, boss in z.bosses do
						if boss.id == bossId then
							zone = z
						end
					end
				end
				local level = zone.maxLevel
				local player = BalanceSim.playerProfile(level, "epeiste", firstWeapon().id)
				local monster = BalanceSim.monsterProfile(bossId, level + BOSS_LEVEL_OFFSET)
				local ideal = BalanceSim.timeToKill(player, monster).ideal
				local killedAt, phases, invulnerable =
					simulateBossKill(def, monster.hp, player.dps, 0.25, 600, 12)
				expect(killedAt ~= nil).to.equal(true)
				-- Phases 2 et 3 entrées une seule fois, dans l'ordre.
				expect(#phases).to.equal(#def.phases - 1)
				for index = 1, #phases do
					expect(phases[index]).to.equal(index + 1)
				end
				-- Le temps total = temps idéal + invulnérabilité des transitions (à un pas près).
				expect(killedAt >= ideal - 0.25).to.equal(true)
				expect(killedAt <= ideal + invulnerable + 0.5).to.equal(true)
				expect(invulnerable <= BossPhaseData.transition * #phases + 0.5).to.equal(true)
			end
		)

		it(
			"l'état d'un boss se sauvegarde et se restaure à l'identique, et un état corrompu est refusé",
			function()
				local def = BossPhaseData.bosses.meunier_fendu
				local machine = BossPhases.new(def)
				machine:onTick(10, 0)
				machine:onHealth(0.5, 20)
				local saved = machine:serialize()
				local restored, reason = BossPhases.restore(def, saved)
				expect(reason).to.equal(nil)
				expect(restored.index).to.equal(machine.index)
				expect(restored.hp).to.equal(machine.hp)
				expect(restored.transitionEnd).to.equal(machine.transitionEnd)
				local broken, why = BossPhases.restore(def, {
					index = 99,
					phaseStart = 0,
					transitionEnd = 0,
					enraged = false,
					lastNow = 0,
					hp = 1,
				})
				expect(broken).to.equal(nil)
				expect(why).to.equal("phase inexistante pour ce boss")
			end
		)

		it(
			"une chute de PV qui fait sauter deux seuils d'un coup ne passe qu'à la phase la plus basse",
			function()
				local def = BossPhaseData.bosses.vieux_crabe_roi
				local machine = BossPhases.new(def)
				local events = machine:onHealth(0.2, 5)
				local phaseEvents = 0
				for _, event in events do
					if event.kind == "phase" then
						phaseEvents += 1
						expect(event.phase).to.equal(#def.phases)
					end
				end
				expect(phaseEvents).to.equal(1)
				expect(machine.index).to.equal(#def.phases)
			end
		)

		it(
			"pendant la transition le boss est invulnérable, puis il subit à nouveau les dégâts",
			function()
				local def = BossPhaseData.bosses.cerf_blanc_des_brumes
				local machine = BossPhases.new(def)
				machine:onHealth(0.6, 100)
				expect(machine.index).to.equal(2)
				expect(machine:modifiers(100 + BossPhaseData.transition - 0.1).damageTaken).to.equal(
					0
				)
				expect(machine:modifiers(100 + BossPhaseData.transition + 0.1).damageTaken).to.equal(
					1
				)
			end
		)

		it(
			"BossScaling : 1, 3 et 5 joueurs donnent des multiplicateurs croissants et bornés",
			function()
				local solo = BossScaling.factors(1)
				local trio = BossScaling.factors(3)
				local quintet = BossScaling.factors(5)
				expect(solo.hpMul).to.equal(1)
				expect(solo.damageMul).to.equal(1)
				expect(solo.addsMul).to.equal(1)
				expect(quintet.hpMul).to.be.near(3.2, 1e-9)
				expect(trio.hpMul > 1 and trio.hpMul < quintet.hpMul).to.equal(true)
				-- Un joueur de plus ajoute moins de PV que le précédent : pas de saut.
				expect(trio.hpMul / 3 > quintet.hpMul / 5).to.equal(true)
				-- Au-delà du maximum, le boss ne grossit plus.
				local huge = BossScaling.factors(500)
				expect(huge.hpMul).to.equal(BossScaling.factors(BossScaling.MAX_PLAYERS).hpMul)
				-- Entrées absurdes : traitées comme un joueur seul.
				expect(BossScaling.factors(0 / 0).hpMul).to.equal(1)
				expect(BossScaling.factors(nil).hpMul).to.equal(1)
			end
		)

		it(
			"à plusieurs joueurs, le temps de mort du boss baisse, mais moins vite que le nombre de joueurs",
			function()
				local bossId = "cerf_blanc_des_brumes"
				local level = 69
				local classes = { "epeiste", "archer", "clerc", "massier", "assassin" }
				local dpsList = {}
				for _, classId in classes do
					local player = BalanceSim.playerProfile(level, classId, firstWeapon().id)
					table.insert(dpsList, player.dps)
				end
				local monster = BalanceSim.monsterProfile(bossId, level + BOSS_LEVEL_OFFSET)
				local previousTime = math.huge
				for count = 1, 5 do
					local sumDps = 0
					for index = 1, count do
						sumDps += dpsList[index]
					end
					local factors = BossScaling.factors(count)
					local timeToKill = monster.hp * factors.hpMul / sumDps
					expect(isPositiveFinite(timeToKill)).to.equal(true)
					expect(timeToKill < previousTime).to.equal(true)
					previousTime = timeToKill
				end
			end
		)

		it(
			"le butin d'un boss se répartit entre les participants éligibles (au moins 5 % des dégâts), en fractions sommant à 1",
			function()
				local participants = { "a", "b", "c", "d", "e" }
				local damage = { a = 5000, b = 3000, c = 1500, d = 200, e = 0 }
				local shares = BossScaling.lootShare(participants, damage)
				local total = 0
				for id, share in shares do
					total += share
					expect(damage[id] >= 0.05 * 9700).to.equal(true)
				end
				expect(math.abs(total - 1) < 1e-9).to.equal(true)
				expect(shares.e).to.equal(nil)
				expect(shares.d).to.equal(nil)
				-- 25 joueurs à dégâts égaux : aucun n'atteint 5 % (1/25 = 4 %). Le premier présent reçoit tout.
				local crowd, crowdDamage = {}, {}
				for index = 1, 25 do
					local id = "p" .. index
					table.insert(crowd, id)
					crowdDamage[id] = 10
				end
				local crowdShares = BossScaling.lootShare(crowd, crowdDamage)
				expect(crowdShares.p1).to.equal(1)
				expect(crowdShares.p2).to.equal(nil)
			end
		)
	end)

	describe("Statuts, mort et durabilité", function()
		it(
			"brûlure : trois charges au plus, dégâts proportionnels, puis plus aucun tick une fois expirée",
			function()
				local container = StatusEffects.new({})
				for index = 1, 4 do
					local ok = StatusEffects.apply(container, "brulure", "monstre", index * 0.1)
					expect(ok).to.equal(true)
				end
				local listed = StatusEffects.list(container, 0.5)
				expect(listed[1].stacks).to.equal(3)
				local events = StatusEffects.tick(container, 3)
				expect(#events > 0).to.equal(true)
				local maxFraction = 0
				for _, event in events do
					expect(event.kind).to.equal("degats")
					expect(isPositiveFinite(event.fraction)).to.equal(true)
					maxFraction = math.max(maxFraction, event.fraction)
				end
				expect(maxFraction).to.be.near(0.015 * 3, 1e-9)
				-- Après l'expiration (durée de base 6 s) : rien de nouveau, et le statut disparaît.
				local later = StatusEffects.tick(container, 60)
				expect(#StatusEffects.list(container, 60)).to.equal(0)
				local idle = StatusEffects.tick(container, 61)
				expect(#idle).to.equal(0)
				expect(#later >= 0).to.equal(true)
			end
		)

		it(
			"un boss est immunisé au gel, et l'étourdissement répété perd en durée puis devient immunisé",
			function()
				local container = StatusEffects.new({})
				local ok, reason =
					StatusEffects.apply(container, "gel", "joueur", 0, { boss = true })
				expect(ok).to.equal(false)
				expect(reason).to.equal("boss_immune")

				-- Étourdissements enchaînés : 100 %, 50 %, puis 25 % de durée ; le 3e rend immunisé pour un temps.
				local chainContainer = StatusEffects.new({})
				local results = {}
				for _, time in { 0, 2, 3, 4 } do
					local _, why =
						StatusEffects.apply(chainContainer, "etourdissement", "monstre", time)
					table.insert(results, why or "ok")
				end
				expect(results[1]).to.equal("ok")
				expect(results[2]).to.equal("ok")
				expect(results[3]).to.equal("ok")
				expect(results[4]).to.equal("immune_dr")
			end
		)

		it("une résistance ne dépasse jamais 75 %, et ne touche pas les bénéfiques", function()
			local container = StatusEffects.new({ feu = 0.99, soutien = 0.99 })
			expect(container.resistances.feu).to.equal(StatusEffects.RESISTANCE_CAP)
			local burnDuration = StatusEffects.definition("brulure").duration
			local ok = StatusEffects.apply(container, "brulure", "x", 0)
			expect(ok).to.equal(true)
			-- Durée réduite de 75 % seulement : il reste 25 % de la durée de base.
			local burning = StatusEffects.list(container, 0.1)
			expect(burning[1].remaining).to.be.near(
				burnDuration * (1 - StatusEffects.RESISTANCE_CAP) - 0.1,
				1e-9
			)
			-- Un bénéfique (protection, école soutien) n'est jamais résisté.
			local okBuff = StatusEffects.apply(container, "protection", "allie", 0)
			expect(okBuff).to.equal(true)
			local buffs = StatusEffects.list(container, 0.1)
			local protection = nil
			for _, entry in buffs do
				if entry.id == "protection" then
					protection = entry
				end
			end
			expect(protection.remaining).to.be.near(
				StatusEffects.definition("protection").duration - 0.1,
				1e-9
			)
		end)

		it(
			"mort : aucune pénalité en zone de départ, une perte d'écus plafonnée ensuite, et une tombe récupérable par son propriétaire seulement",
			function()
				expect(DeathPenalty.compute(5, 100000, 0).ecusLost).to.equal(0)
				local normal = DeathPenalty.compute(30, 10000, 0)
				expect(normal.ecusLost).to.equal(200)
				local repeated = DeathPenalty.compute(30, 10000, 10)
				expect(
					repeated.ecusLost <= math.floor(10000 * DeathPenalty.DEFAULT_CONFIG.ecusPctCap)
				).to.equal(true)
				expect(
					DeathPenalty.compute(30, 1e12, 0).ecusLost
						<= DeathPenalty.DEFAULT_CONFIG.ecusCeiling
				).to.equal(true)
				expect(normal.xpDebt > 0).to.equal(true)
				local grave =
					DeathPenalty.graveReward(normal.ecusLost, { x = 1, y = 2, z = 3 }, 1000)
				expect(grave.ecus).to.equal(200)
				local claimed, reason = DeathPenalty.claimGrave(grave, 1100, 42, 42)
				expect(claimed).to.equal(200)
				expect(reason).to.equal(nil)
				local _, stranger = DeathPenalty.claimGrave(grave, 1100, 7, 42)
				expect(stranger).to.equal("not_owner")
				local _, late = DeathPenalty.claimGrave(
					grave,
					1000 + DeathPenalty.DEFAULT_CONFIG.graveSeconds,
					42,
					42
				)
				expect(late).to.equal("expired")
			end
		)

		it(
			"durabilité : usure en combat sans jamais passer sous zéro, alertes monotones, réparation qui ne dépasse pas le max",
			function()
				local state = Durability.new(100)
				local rng = 12345
				local lastAlert = "normal"
				local order = { normal = 0, alerte = 1, critique = 2, epuise = 3 }
				for _ = 1, 2000 do
					rng = (rng * 48271) % 2147483647
					local role = if rng % 2 == 0 then "dealt" else "taken"
					Durability.wear(state, role)
					expect(state.current >= 0).to.equal(true)
					expect(state.current <= state.max).to.equal(true)
					local alert = Durability.alert(state)
					expect(order[alert] >= order[lastAlert]).to.equal(true)
					lastAlert = alert
					local efficiency = Durability.efficiency(state)
					expect(efficiency >= 0.6 - 1e-9 and efficiency <= 1).to.equal(true)
				end
				expect(state.current).to.equal(0)
				expect(Durability.alert(state)).to.equal("epuise")
				local restored = Durability.repair(state, 250)
				expect(restored).to.equal(100)
				expect(state.current).to.equal(100)
			end
		)

		it(
			"la réparation coûte davantage pour un objet rare de haut niveau, et moins chez un forgeron expérimenté",
			function()
				local common = { itemLevel = 5, rarity = "commun", maxDurability = 100 }
				local legendary = { itemLevel = 25, rarity = "legendaire", maxDurability = 100 }
				local base, _ = Durability.repairCost(common, 50, 0)
				local pricey, _ = Durability.repairCost(legendary, 50, 0)
				expect(pricey > base).to.equal(true)
				local veteran, _ = Durability.repairCost(legendary, 50, 30)
				expect(veteran < pricey).to.equal(true)
				local nothing, _ = Durability.repairCost(common, 0, 0)
				expect(nothing).to.equal(0)
				local bad, reason = Durability.repairCost(
					{ itemLevel = 5, rarity = "commun", maxDurability = 0 / 0 },
					50,
					0
				)
				expect(bad).to.equal(0)
				expect(reason).to.equal("invalid_input")
			end
		)

		it(
			"entrées absurdes sur les statuts, la mort et la durabilité : refus ou valeur sûre, jamais de NaN",
			function()
				local container = StatusEffects.new({})
				local ok, reason = StatusEffects.apply(container, "brulure", "x", 0 / 0)
				expect(ok).to.equal(false)
				expect(reason).to.equal("invalid_input")
				expect(#StatusEffects.tick(container, 0 / 0)).to.equal(0)
				local penalty = DeathPenalty.compute(30, -50, -3)
				expect(penalty.ecusLost).to.equal(0)
				expect(penalty.xpDebt > 0).to.equal(true)
				local state, why = Durability.new(0)
				expect(state).to.equal(nil)
				expect(why).to.equal("invalid_max")
			end
		)
	end)
end
