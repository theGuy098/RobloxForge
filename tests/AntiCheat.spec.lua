--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local AntiCheat = Loader.load("logic", "AntiCheat")

local PLAYER = 1
local DT = 0.25

-- Horloge simulée : chaque pas avance le temps de `dt` et déplace le personnage de (dx, dy, dz).
local function newClock()
	return { t = 0, x = 0, y = 0, z = 0 }
end

local function step(detector, clock, dt, dx, dy, dz, grounded)
	clock.t += dt
	clock.x += dx
	clock.y += dy
	clock.z += dz
	return detector:check(PLAYER, clock.t, { x = clock.x, y = clock.y, z = clock.z }, grounded, dt)
end

-- Marche à vitesse constante (studs/s) pendant `count` échantillons de DT secondes.
local function run(detector, clock, count, vx, vy, vz, grounded)
	local last = nil
	local actions = {}
	local reasons = {}
	for _ = 1, count do
		last = step(detector, clock, DT, vx * DT, vy * DT, vz * DT, grounded)
		table.insert(actions, last.action)
		if last.reason ~= nil then
			table.insert(reasons, last.reason)
		end
	end
	return last, actions, reasons
end

local function contains(list, value)
	return table.find(list, value) ~= nil
end

-- Ramène la simulation sur la dernière position valide, comme le ferait le service après un snapback.
local function applySnapback(detector, clock)
	local valid = detector:lastValid(PLAYER)
	if valid ~= nil then
		clock.x, clock.y, clock.z = valid.x, valid.y, valid.z
	end
end

return function()
	describe("détection de mouvement", function()
		it("accepte le premier échantillon sans verdict de faute", function()
			local detector = AntiCheat.new()
			local verdict = detector:check(PLAYER, 0, { x = 0, y = 0, z = 0 }, true, DT)
			expect(verdict.ok).to.equal(true)
			expect(verdict.action).to.equal("none")
			expect(verdict.suspicion).to.equal(0)
		end)

		it("accepte la marche normale à 16 studs/s", function()
			local detector = AntiCheat.new()
			local clock = newClock()
			local _, actions, reasons = run(detector, clock, 40, 16, 0, 0, true)
			expect(#reasons).to.equal(0)
			expect(contains(actions, "snapback")).to.equal(false)
		end)

		it("[faux positif] accepte la course à 26 studs/s soutenue 10 s", function()
			local detector = AntiCheat.new()
			local clock = newClock()
			local _, actions, reasons = run(detector, clock, 40, 26, 0, 0, true)
			expect(#reasons).to.equal(0)
			expect(contains(actions, "snapback")).to.equal(false)
		end)

		it("[faux positif] accepte une esquive (16 studs en 0,2 s) pendant la course", function()
			local detector = AntiCheat.new()
			local clock = newClock()
			run(detector, clock, 8, 26, 0, 0, true)
			local verdict = step(detector, clock, DT, 16, 0, 0, true)
			expect(verdict.ok).to.equal(true)
			local after = run(detector, clock, 8, 26, 0, 0, true)
			expect(after.action).to.equal("none")
		end)

		it("[faux positif] accepte un lag de 0,5 s (rafale de positions après coupure)", function()
			local detector = AntiCheat.new()
			local clock = newClock()
			run(detector, clock, 12, 26, 0, 0, true)
			-- Le serveur reçoit 0,75 s de déplacement d'un coup : l'échantillon est long, pas triché.
			local burst = step(detector, clock, 0.75, 26 * 0.75, 0, 0, true)
			expect(burst.ok).to.equal(true)
			local after = run(detector, clock, 12, 26, 0, 0, true)
			expect(after.action).to.equal("none")
		end)

		it("[faux positif] accepte un lag de 0,5 s à l'arrêt", function()
			local detector = AntiCheat.new()
			local clock = newClock()
			run(detector, clock, 8, 0, 0, 0, true)
			local verdict = step(detector, clock, 0.5, 0, 0, 0, true)
			expect(verdict.ok).to.equal(true)
			expect(verdict.action).to.equal("none")
		end)

		it("[faux positif] accepte la chute libre verticale", function()
			local detector = AntiCheat.new()
			local clock = newClock()
			local _, actions, reasons = run(detector, clock, 8, 0, -75, 0, false)
			expect(#reasons).to.equal(0)
			expect(contains(actions, "snapback")).to.equal(false)
		end)

		it("[faux positif] accepte la chute suivie d'un atterrissage au sol", function()
			local detector = AntiCheat.new()
			local clock = newClock()
			run(detector, clock, 4, 0, -90, 0, false)
			local landing = run(detector, clock, 8, 16, 0, 0, true)
			expect(landing.action).to.equal("none")
		end)

		it("[faux positif] accepte un ascenseur qui monte à 20 studs/s au sol", function()
			local detector = AntiCheat.new()
			local clock = newClock()
			local _, actions, reasons = run(detector, clock, 40, 0, 20, 0, true)
			expect(#reasons).to.equal(0)
			expect(contains(actions, "snapback")).to.equal(false)
		end)

		it("[faux positif] accepte un saut simple sans toucher le sol", function()
			local detector = AntiCheat.new()
			local clock = newClock()
			run(detector, clock, 4, 0, 0, 0, true)
			local _, actions, reasons = run(detector, clock, 4, 0, 14, 0, false)
			expect(#reasons).to.equal(0)
			local down = run(detector, clock, 4, 0, -14, 0, false)
			expect(contains(actions, "snapback")).to.equal(false)
			expect(down.action).to.equal("none")
		end)

		it("[faux positif] accepte une réapparition accordée par le serveur", function()
			local detector = AntiCheat.new()
			local clock = newClock()
			run(detector, clock, 4, 0, 0, 0, true)
			expect(detector:grantGrace(PLAYER, 2)).to.equal(true)
			local verdict = step(detector, clock, DT, 400, 900, 0, true)
			expect(verdict.ok).to.equal(true)
			expect(verdict.action).to.equal("none")
		end)

		it("[faux positif] accepte la course qui suit une téléportation légitime", function()
			local detector = AntiCheat.new()
			local clock = newClock()
			run(detector, clock, 4, 0, 0, 0, true)
			detector:grantGrace(PLAYER, 1)
			step(detector, clock, DT, 500, 0, 0, true)
			local after = run(detector, clock, 20, 26, 0, 0, true)
			expect(after.action).to.equal("none")
			expect(detector:suspicion(PLAYER)).to.equal(0)
		end)

		it("[faux positif] un seul échantillon de vitesse n'entraîne aucune sanction", function()
			local detector = AntiCheat.new()
			local clock = newClock()
			run(detector, clock, 8, 26, 0, 0, true)
			local verdict = step(detector, clock, DT, 33, 0, 0, true)
			expect(verdict.ok).to.equal(false)
			expect(verdict.reason).to.equal("speed")
			expect(verdict.action).to.equal("none")
			local calm = run(detector, clock, 8, 26, 0, 0, true)
			expect(calm.action).to.equal("none")
		end)

		it("signale une vitesse soutenue au-dessus du seuil", function()
			local detector = AntiCheat.new()
			local clock = newClock()
			local _, actions, reasons = run(detector, clock, 12, 60, 0, 0, true)
			expect(contains(reasons, "speed")).to.equal(true)
			expect(contains(actions, "snapback")).to.equal(true)
		end)

		it(
			"rejette une téléportation sans grâce et revient à la dernière position valide",
			function()
				local detector = AntiCheat.new()
				local clock = newClock()
				run(detector, clock, 4, 0, 0, 0, true)
				local before = detector:lastValid(PLAYER)
				local verdict = step(detector, clock, DT, 200, 0, 0, true)
				expect(verdict.reason).to.equal("teleport")
				expect(verdict.action).to.equal("snapback")
				local valid = detector:lastValid(PLAYER)
				expect(valid.x).to.equal(before.x)
				expect(valid.z).to.equal(before.z)
			end
		)

		it("détecte une téléportation verticale hors de toute chute physique", function()
			local detector = AntiCheat.new()
			local clock = newClock()
			run(detector, clock, 4, 0, 0, 0, true)
			local verdict = step(detector, clock, DT, 0, 900, 0, false)
			expect(verdict.reason).to.equal("teleport")
		end)

		it("accorde la grâce pour une téléportation légitime", function()
			local detector = AntiCheat.new()
			local clock = newClock()
			run(detector, clock, 4, 0, 0, 0, true)
			detector:grantGrace(PLAYER, 2)
			local verdict = step(detector, clock, DT, 200, 0, 0, true)
			expect(verdict.ok).to.equal(true)
		end)

		it("plafonne la grâce à maxGraceSeconds", function()
			local detector = AntiCheat.new({ maxGraceSeconds = 1 })
			local clock = newClock()
			run(detector, clock, 4, 0, 0, 0, true)
			detector:grantGrace(PLAYER, 30)
			-- Après 1 s de grâce consommée (4 échantillons), la téléportation est de nouveau fautive.
			run(detector, clock, 6, 0, 0, 0, true)
			local verdict = step(detector, clock, DT, 200, 0, 0, true)
			expect(verdict.reason).to.equal("teleport")
		end)

		it("refuse une grâce non valide", function()
			local detector = AntiCheat.new()
			expect(detector:grantGrace(PLAYER, 0)).to.equal(false)
			expect(detector:grantGrace(PLAYER, -2)).to.equal(false)
			expect(detector:grantGrace(PLAYER, 0 / 0)).to.equal(false)
		end)

		it("signale un vol soutenu puis ramène le joueur au sol", function()
			local detector = AntiCheat.new()
			local clock = newClock()
			run(detector, clock, 4, 0, 0, 0, true)
			local _, actions, reasons = run(detector, clock, 20, 0, 20, 0, false)
			expect(contains(reasons, "flight")).to.equal(true)
			expect(contains(actions, "snapback")).to.equal(true)
		end)

		it("ne signale jamais le vol tant que le joueur touche le sol", function()
			local detector = AntiCheat.new()
			local clock = newClock()
			local _, actions, reasons = run(detector, clock, 40, 0, 20, 0, true)
			expect(contains(reasons, "flight")).to.equal(false)
			expect(contains(actions, "kick")).to.equal(false)
		end)

		it("expulse après une récidive forte de téléportations", function()
			local detector = AntiCheat.new()
			local clock = newClock()
			run(detector, clock, 4, 0, 0, 0, true)
			local actions = {}
			for _ = 1, 3 do
				local verdict = step(detector, clock, DT, 200, 0, 0, true)
				table.insert(actions, verdict.action)
				applySnapback(detector, clock)
			end
			expect(actions[1]).to.equal("snapback")
			expect(actions[3]).to.equal("kick")
		end)

		it("fait décroître la suspicion avec le temps", function()
			local detector = AntiCheat.new()
			local clock = newClock()
			run(detector, clock, 4, 0, 0, 0, true)
			step(detector, clock, DT, 200, 0, 0, true)
			applySnapback(detector, clock)
			local before = detector:suspicion(PLAYER)
			expect(before).to.be.greaterThan(0)
			-- Poids 3, décroissance de 0,5 point par seconde : 7,5 s suffisent à tout effacer.
			run(detector, clock, 30, 0, 0, 0, true)
			expect(detector:suspicion(PLAYER)).to.equal(0)
		end)

		it("isole les joueurs les uns des autres", function()
			local detector = AntiCheat.new()
			detector:check(1, 0, { x = 0, y = 0, z = 0 }, true, DT)
			detector:check(2, 0, { x = 0, y = 0, z = 0 }, true, DT)
			detector:check(1, DT, { x = 300, y = 0, z = 0 }, true, DT)
			expect(detector:suspicion(1)).to.be.greaterThan(0)
			expect(detector:suspicion(2)).to.equal(0)
		end)

		it("rejette les entrées invalides sans modifier l'état", function()
			local detector = AntiCheat.new()
			local clock = newClock()
			run(detector, clock, 4, 0, 0, 0, true)
			local nan = detector:check(PLAYER, clock.t + DT, { x = 0 / 0, y = 0, z = 0 }, true, DT)
			expect(nan.ok).to.equal(false)
			expect(nan.reason).to.equal("invalid_input")
			expect(nan.action).to.equal("none")
			local noTime = detector:check(PLAYER, clock.t + DT, { x = 0, y = 0, z = 0 }, true, 0)
			expect(noTime.reason).to.equal("invalid_input")
			local badGround =
				detector:check(PLAYER, clock.t + DT, { x = 0, y = 0, z = 0 }, "oui" :: any, DT)
			expect(badGround.reason).to.equal("invalid_input")
			expect(detector:suspicion(PLAYER)).to.equal(0)
		end)

		it("renvoie une copie de la dernière position valide", function()
			local detector = AntiCheat.new()
			detector:check(PLAYER, 0, { x = 5, y = 1, z = 7 }, true, DT)
			local copy = detector:lastValid(PLAYER)
			copy.x = 999
			expect(detector:lastValid(PLAYER).x).to.equal(5)
		end)

		it(
			"conserve le score après une réapparition mais efface la position de référence",
			function()
				local detector = AntiCheat.new()
				local clock = newClock()
				run(detector, clock, 4, 0, 0, 0, true)
				step(detector, clock, DT, 200, 0, 0, true)
				applySnapback(detector, clock)
				local score = detector:suspicion(PLAYER)
				detector:reset(PLAYER)
				expect(detector:suspicion(PLAYER)).to.equal(score)
				expect(detector:lastValid(PLAYER)).to.equal(nil)
			end
		)

		it("efface tout l'état d'un joueur parti", function()
			local detector = AntiCheat.new()
			local clock = newClock()
			run(detector, clock, 4, 0, 0, 0, true)
			step(detector, clock, DT, 200, 0, 0, true)
			detector:forget(PLAYER)
			expect(detector:suspicion(PLAYER)).to.equal(0)
			expect(detector:lastValid(PLAYER)).to.equal(nil)
		end)

		it("produit les mêmes verdicts pour la même suite d'échantillons", function()
			local first = AntiCheat.new()
			local second = AntiCheat.new()
			local clockA = newClock()
			local clockB = newClock()
			local _, actionsA = run(first, clockA, 30, 30, 0, 0, true)
			local _, actionsB = run(second, clockB, 30, 30, 0, 0, true)
			expect(table.concat(actionsA, ",")).to.equal(table.concat(actionsB, ","))
		end)

		it("refuse une option inconnue, invalide ou incohérente", function()
			expect(function()
				AntiCheat.new({ vitesseMax = 10 } :: any)
			end).to.throw("option anti-triche inconnue")
			expect(function()
				AntiCheat.new({ maxSpeed = 0 })
			end).to.throw("maxSpeed")
			expect(function()
				AntiCheat.new({ snapbackAt = 9, kickAt = 3 })
			end).to.throw("snapbackAt")
		end)

		it("applique les réglages partiels en gardant les valeurs par défaut", function()
			-- Avec maxSpeed à 10, une vitesse de 30 studs/s dépasse la fenêtre autorisée.
			local detector = AntiCheat.new({ maxSpeed = 10 })
			local clock = newClock()
			local _, _, reasons = run(detector, clock, 12, 30, 0, 0, true)
			expect(contains(reasons, "speed")).to.equal(true)
		end)
	end)

	describe("plafond de vitesse par joueur", function()
		-- Pas simulés avec un plafond explicite, comme le transmet le service pour un joueur donné.
		local function stepCapped(detector, clock, dt, dx, grounded, cap)
			clock.t += dt
			clock.x += dx
			return detector:check(
				PLAYER,
				clock.t,
				{ x = clock.x, y = clock.y, z = clock.z },
				grounded,
				dt,
				cap
			)
		end

		local function runCapped(detector, clock, count, vx, grounded, cap)
			local reasons = {}
			local actions = {}
			local last = nil
			for _ = 1, count do
				last = stepCapped(detector, clock, DT, vx * DT, grounded, cap)
				table.insert(actions, last.action)
				if last.reason ~= nil then
					table.insert(reasons, last.reason)
				end
			end
			return last, actions, reasons
		end

		it("garde le plafond de base sans information sur le joueur", function()
			expect(AntiCheat.speedCapFor(nil)).to.equal(26)
			expect(AntiCheat.speedCapFor({})).to.equal(26)
			expect(AntiCheat.speedCapFor({ gliding = false, speedBoost = nil })).to.equal(26)
		end)

		it("relève le plafond à la vitesse de la monture montée", function()
			expect(AntiCheat.speedCapFor({ mountSpeed = 38.4 })).to.equal(38.4)
		end)

		it("ne descend jamais sous le plafond de base pour une monture plus lente", function()
			-- La mule (24 studs/s) est plus lente que la course : le plafond reste celui de la course.
			expect(AntiCheat.speedCapFor({ mountSpeed = 24 })).to.equal(26)
		end)

		it("relève le plafond au planeur sans le réduire pour une monture plus lente", function()
			expect(AntiCheat.speedCapFor({ gliding = true })).to.equal(40)
			expect(AntiCheat.speedCapFor({ gliding = true, mountSpeed = 35.2 })).to.equal(40)
		end)

		it("multiplie le plafond par un boost et borne ce boost", function()
			expect(AntiCheat.speedCapFor({ speedBoost = 1.25 })).to.equal(32.5)
			-- Un boost demandé à 10 ne dépasse jamais 1,5 fois le plafond de base.
			expect(AntiCheat.speedCapFor({ speedBoost = 10 })).to.equal(39)
			-- Un ralentissement (boost inférieur à 1) ne fait pas baisser le plafond.
			expect(AntiCheat.speedCapFor({ speedBoost = 0.5 })).to.equal(26)
		end)

		it("ignore les valeurs aberrantes sans ouvrir la détection", function()
			expect(AntiCheat.speedCapFor({ mountSpeed = -5 })).to.equal(26)
			expect(AntiCheat.speedCapFor({ mountSpeed = 0 })).to.equal(26)
			expect(AntiCheat.speedCapFor({ mountSpeed = 0 / 0 })).to.equal(26)
			expect(AntiCheat.speedCapFor({ mountSpeed = math.huge })).to.equal(26)
			expect(AntiCheat.speedCapFor({ speedBoost = 0 / 0 })).to.equal(26)
			-- Une monture absurde (1e9 studs/s) est bornée à 50 studs/s, jamais illimitée.
			expect(AntiCheat.speedCapFor({ mountSpeed = 1e9 })).to.equal(50)
		end)

		it("accepte à cheval un galop qui serait signalé au plafond de base", function()
			local mounted = AntiCheat.new()
			local clockMounted = newClock()
			local _, _, mountedReasons = runCapped(mounted, clockMounted, 40, 60, true, 38.4)
			expect(#mountedReasons).to.equal(0)

			local base = AntiCheat.new()
			local clockBase = newClock()
			local _, _, baseReasons = runCapped(base, clockBase, 40, 60, true, nil)
			expect(contains(baseReasons, "speed")).to.equal(true)
		end)

		it("accepte au planeur une vitesse qui serait signalée au plafond de base", function()
			local gliding = AntiCheat.new()
			local clockGliding = newClock()
			local _, _, glideReasons = runCapped(gliding, clockGliding, 40, 70, false, 40)
			expect(#glideReasons).to.equal(0)

			local base = AntiCheat.new()
			local clockBase = newClock()
			local _, _, baseReasons = runCapped(base, clockBase, 40, 70, false, nil)
			expect(contains(baseReasons, "speed")).to.equal(true)
		end)

		it("signale quand même une vitesse au-delà du plafond du joueur", function()
			-- Au planeur, le seuil effectif est près de 80 studs/s : 95 studs/s est une triche.
			local detector = AntiCheat.new()
			local clock = newClock()
			local _, actions, reasons = runCapped(detector, clock, 40, 95, true, 40)
			expect(contains(reasons, "speed")).to.equal(true)
			expect(contains(actions, "snapback")).to.equal(true)
		end)

		it("ne fait confiance à aucun plafond invalide passé en argument", function()
			-- Un plafond nul, négatif ou non fini retombe sur le plafond de base (seuil près de 52 studs/s).
			for _, badCap in ipairs({ 0, -10, 0 / 0, math.huge }) do
				local detector = AntiCheat.new()
				local clock = newClock()
				local _, _, reasons = runCapped(detector, clock, 40, 60, true, badCap)
				expect(contains(reasons, "speed")).to.equal(true)
			end
		end)

		it("accorde la grâce à une téléportation légitime d'un joueur monté", function()
			local detector = AntiCheat.new()
			local clock = newClock()
			runCapped(detector, clock, 4, 0, true, 38.4)
			detector:grantGrace(PLAYER, 2)
			local verdict = stepCapped(detector, clock, DT, 200, true, 38.4)
			expect(verdict.ok).to.equal(true)
			expect(verdict.action).to.equal("none")
		end)

		it("garde la course normale après une téléportation légitime en monture", function()
			local detector = AntiCheat.new()
			local clock = newClock()
			runCapped(detector, clock, 4, 0, true, 38.4)
			detector:grantGrace(PLAYER, 1)
			stepCapped(detector, clock, DT, 500, true, 38.4)
			local after = runCapped(detector, clock, 20, 38.4, true, 38.4)
			expect(after.action).to.equal("none")
			expect(detector:suspicion(PLAYER)).to.equal(0)
		end)

		it("rejette une téléportation sans grâce, même avec un plafond relevé", function()
			local detector = AntiCheat.new()
			local clock = newClock()
			runCapped(detector, clock, 4, 0, true, 40)
			local verdict = stepCapped(detector, clock, DT, 200, true, 40)
			expect(verdict.reason).to.equal("teleport")
			expect(verdict.action).to.equal("snapback")
		end)

		it(
			"garde l'équivalence avec l'appel sans plafond quand il vaut le plafond de base",
			function()
				local explicit = AntiCheat.new()
				local implicit = AntiCheat.new()
				local clockA = newClock()
				local clockB = newClock()
				local _, actionsA =
					runCapped(explicit, clockA, 30, 30, true, AntiCheat.DEFAULTS.maxSpeed)
				local _, actionsB = runCapped(implicit, clockB, 30, 30, true, nil)
				expect(table.concat(actionsA, ",")).to.equal(table.concat(actionsB, ","))
			end
		)
	end)

	describe("garde de cadence", function()
		it("accepte la première action", function()
			local guard = AntiCheat.cooldownGuard(2)
			expect(guard:check(10)).to.equal(true)
		end)

		it("refuse une action trop rapprochée", function()
			local guard = AntiCheat.cooldownGuard(2)
			guard:check(10)
			expect(guard:check(11.5)).to.equal(false)
		end)

		it("accepte une action dès que l'intervalle est écoulé", function()
			local guard = AntiCheat.cooldownGuard(2)
			guard:check(10)
			expect(guard:check(12)).to.equal(true)
		end)

		it("ne repousse pas le délai avec une action refusée", function()
			local guard = AntiCheat.cooldownGuard(2)
			guard:check(10)
			expect(guard:check(11)).to.equal(false)
			expect(guard:check(12)).to.equal(true)
		end)

		it("accepte tout avec un intervalle nul", function()
			local guard = AntiCheat.cooldownGuard(0)
			expect(guard:check(5)).to.equal(true)
			expect(guard:check(5)).to.equal(true)
		end)

		it("refuse un horodatage invalide", function()
			local guard = AntiCheat.cooldownGuard(1)
			expect(guard:check(0 / 0)).to.equal(false)
		end)

		it("repart de zéro après reset", function()
			local guard = AntiCheat.cooldownGuard(5)
			guard:check(10)
			guard:reset()
			expect(guard:check(10.5)).to.equal(true)
		end)

		it("refuse un intervalle négatif", function()
			expect(function()
				AntiCheat.cooldownGuard(-1)
			end).to.throw("minInterval")
		end)
	end)
end
