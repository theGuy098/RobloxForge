--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local QualityProfile = Loader.load("logic", "QualityProfile")

-- Une mesure de FPS par seconde : `count` valeurs identiques.
local function fps(value: number, count: number): { number }
	local list = {}
	for i = 1, count do
		list[i] = value
	end
	return list
end

-- Une étape de l'adaptation : renvoie l'identifiant et l'état suivants.
local function step(id: string, samples: { number }, now: number, state: any): (string, any)
	return QualityProfile.adapt(id, samples, now, state)
end

-- Info d'appareil complète, à modifier champ par champ dans les tests.
local function device(overrides: { [string]: any }): any
	local info = { touch = false, screenW = 1920, screenH = 1080 }
	for key, value in overrides do
		info[key] = value
	end
	return info
end

return function()
	describe("QualityProfile.detect", function()
		it("respecte un choix explicite de l'utilisateur, même sur un appareil tactile", function()
			expect(QualityProfile.detect(device({ touch = true, userChoice = "haut" }))).to.equal(
				"haut"
			)
		end)

		it("respecte un choix explicite de « tres_bas » sur PC", function()
			expect(QualityProfile.detect(device({ userChoice = "tres_bas" }))).to.equal("tres_bas")
		end)

		it("ignore un choix inconnu et applique la détection automatique", function()
			expect(QualityProfile.detect(device({ userChoice = "ultra" }))).to.equal("haut")
		end)

		it("traite « auto » comme l'absence de choix", function()
			expect(QualityProfile.detect(device({ touch = true, userChoice = "auto" }))).to.equal(
				"bas"
			)
		end)

		it("choisit « haut » sur un PC sans autre information", function()
			expect(QualityProfile.detect(device({}))).to.equal("haut")
		end)

		it("choisit « bas » sur un appareil tactile", function()
			expect(QualityProfile.detect(device({ touch = true }))).to.equal("bas")
		end)

		it("descend d'un cran sur un PC qui a moins de 2 Go de mémoire", function()
			expect(QualityProfile.detect(device({ memoryMb = 1536 }))).to.equal("moyen")
		end)

		it("garde « haut » sur un PC qui a 2 Go de mémoire ou plus", function()
			expect(QualityProfile.detect(device({ memoryMb = 2048 }))).to.equal("haut")
		end)

		it("descend à « tres_bas » sur un tactile peu doté en mémoire", function()
			expect(QualityProfile.detect(device({ touch = true, memoryMb = 1024 }))).to.equal(
				"tres_bas"
			)
		end)

		it("garde « bas » sur un tactile doté d'assez de mémoire", function()
			expect(QualityProfile.detect(device({ touch = true, memoryMb = 4096 }))).to.equal("bas")
		end)

		it("choisit « tres_bas » sur petit écran lorsque les FPS moyens sont sous 20", function()
			local info = device({ screenW = 800, screenH = 400, avgFps = 15 })
			expect(QualityProfile.detect(info)).to.equal("tres_bas")
		end)

		it("ne passe pas en « tres_bas » sur petit écran si les FPS sont corrects", function()
			local info = device({ touch = true, screenW = 800, screenH = 400, avgFps = 30 })
			expect(QualityProfile.detect(info)).to.equal("bas")
		end)

		it("ne passe pas en « tres_bas » sans mesure de FPS", function()
			local info = device({ touch = true, screenW = 800, screenH = 400 })
			expect(QualityProfile.detect(info)).to.equal("bas")
		end)

		it("ne considère pas « petit écran » un grand écran, même très lent", function()
			local info = device({ touch = true, screenW = 1920, screenH = 1080, avgFps = 5 })
			expect(QualityProfile.detect(info)).to.equal("bas")
		end)

		it("ignore une dimension d'écran invalide (NaN ou négative)", function()
			local nan = 0 / 0
			expect(QualityProfile.detect(device({ touch = true, screenW = nan, avgFps = 5 }))).to.equal(
				"bas"
			)
			expect(
				QualityProfile.detect(
					device({ touch = true, screenW = -800, screenH = 400, avgFps = 5 })
				)
			).to.equal("bas")
		end)

		it("traite un champ touch absent ou non booléen comme un PC", function()
			expect(QualityProfile.detect(device({ touch = "oui" }))).to.equal("haut")
		end)
	end)

	describe("QualityProfile.isPreset et threshold", function()
		it("reconnaît les quatre préréglages", function()
			for _, id in { "tres_bas", "bas", "moyen", "haut" } do
				expect(QualityProfile.isPreset(id)).to.equal(true)
			end
		end)

		it("rejette les identifiants inconnus, vides ou non textuels", function()
			expect(QualityProfile.isPreset("ultra")).to.equal(false)
			expect(QualityProfile.isPreset("")).to.equal(false)
			expect(QualityProfile.isPreset(3)).to.equal(false)
			expect(QualityProfile.isPreset(nil)).to.equal(false)
		end)

		it("fixe le seuil à 24 FPS sur mobile et 40 FPS sur PC", function()
			expect(QualityProfile.threshold(true)).to.equal(24)
			expect(QualityProfile.threshold(false)).to.equal(40)
		end)
	end)

	describe("QualityProfile.adapt", function()
		it("ne change rien tant qu'il n'y a pas une moyenne de 5 mesures", function()
			local state = QualityProfile.newState(false)
			local id = step("haut", fps(5, 4), 100, state)
			expect(id).to.equal("haut")
		end)

		it("descend d'un cran quand la moyenne de 5 s passe sous le seuil", function()
			local id, state = step("haut", fps(30, 5), 100, QualityProfile.newState(false))
			expect(id).to.equal("moyen")
			expect(state.lastChange).to.equal(100)
		end)

		it("ne descend jamais plus d'un cran à la fois, même très lent", function()
			local id = step("haut", fps(1, 5), 100, QualityProfile.newState(false))
			expect(id).to.equal("moyen")
		end)

		it("reste au cran le plus bas quand il ne peut plus descendre", function()
			local id = step("tres_bas", fps(1, 5), 100, QualityProfile.newState(true))
			expect(id).to.equal("tres_bas")
		end)

		it("n'applique pas une deuxième descente dans les 20 s qui suivent", function()
			local id, state = step("haut", fps(30, 5), 100, QualityProfile.newState(false))
			id, state = step(id, fps(30, 5), 110, state)
			expect(id).to.equal("moyen")
			id = step(id, fps(30, 5), 121, state)
			expect(id).to.equal("bas")
		end)

		it("ne change rien dans la zone morte, entre le seuil et le seuil plus la marge", function()
			-- Sur mobile : seuil 24, zone morte jusqu'à 36. Une moyenne de 30 ne doit rien déclencher.
			local id = step("bas", fps(30, 5), 120, QualityProfile.newState(true))
			expect(id).to.equal("bas")
		end)

		it("reste stable dans la zone morte pendant longtemps, sans oscillation", function()
			local id, state = "bas", QualityProfile.newState(true)
			for now = 0, 180 do
				id, state = step(id, fps(30, 5), now, state)
			end
			expect(id).to.equal("bas")
			expect(state.lastChange).to.equal(-math.huge)
		end)

		it("ne remonte pas avant 30 s stables au-dessus de seuil plus marge", function()
			local id, state = step("tres_bas", fps(40, 5), 0, QualityProfile.newState(true))
			expect(id).to.equal("tres_bas")
			id, state = step(id, fps(40, 5), 29.9, state)
			expect(id).to.equal("tres_bas")
		end)

		it("remonte d'un cran après 30 s stables au-dessus de seuil plus marge", function()
			local id, state = step("tres_bas", fps(40, 5), 0, QualityProfile.newState(true))
			id, state = step(id, fps(40, 5), 30, state)
			expect(id).to.equal("bas")
		end)

		it("exige une nouvelle période stable complète après chaque remontée", function()
			local id, state = step("tres_bas", fps(40, 5), 0, QualityProfile.newState(true))
			id, state = step(id, fps(40, 5), 30, state)
			expect(id).to.equal("bas")
			id, state = step(id, fps(40, 5), 45, state)
			expect(id).to.equal("bas")
			id, state = step(id, fps(40, 5), 60, state)
			expect(id).to.equal("moyen")
		end)

		it(
			"repart de zéro si une mesure retombe dans la zone morte pendant la période stable",
			function()
				local id, state = step("tres_bas", fps(40, 5), 0, QualityProfile.newState(true))
				id, state = step(id, fps(30, 5), 20, state)
				expect(state.stableSince).to.equal(nil)
				id, state = step(id, fps(40, 5), 25, state)
				id, state = step(id, fps(40, 5), 54, state)
				expect(id).to.equal("tres_bas")
				id, state = step(id, fps(40, 5), 55, state)
				expect(id).to.equal("bas")
			end
		)

		it(
			"ne remonte pas après une descente tant que la période stable n'est pas écoulée",
			function()
				local id, state = step("haut", fps(30, 5), 100, QualityProfile.newState(false))
				expect(id).to.equal("moyen")
				id, state = step(id, fps(60, 5), 101, state)
				id, state = step(id, fps(60, 5), 130, state)
				expect(id).to.equal("moyen")
				id, state = step(id, fps(60, 5), 131, state)
				expect(id).to.equal("haut")
			end
		)

		it(
			"n'absorbe pas une chute brève juste après une remontée (anti-oscillation)",
			function()
				local id, state = step("moyen", fps(60, 5), 0, QualityProfile.newState(false))
				id, state = step(id, fps(60, 5), 30, state)
				expect(id).to.equal("haut")
				-- Une chute sous 40 FPS, moins de 20 s après la remontée : rien ne doit changer.
				id, state = step(id, fps(30, 5), 35, state)
				expect(id).to.equal("haut")
				-- Une fois l'intervalle minimal écoulé, la chute est confirmée et on redescend d'un cran.
				id, state = step(id, fps(30, 5), 51, state)
				expect(id).to.equal("moyen")
			end
		)

		it("ne dépasse jamais « haut »", function()
			local id, state = "haut", QualityProfile.newState(false)
			for now = 0, 200, 5 do
				id, state = step(id, fps(100, 5), now, state)
			end
			expect(id).to.equal("haut")
		end)

		it("ne change pas un identifiant de préréglage inconnu", function()
			local id = step("ultra", fps(1, 5), 100, QualityProfile.newState(false))
			expect(id).to.equal("ultra")
		end)

		it("ignore une mesure invalide sans rien décider", function()
			local samples = fps(30, 5)
			samples[3] = 0 / 0
			local id, state = step("haut", samples, 100, QualityProfile.newState(false))
			expect(id).to.equal("haut")
			expect(state.lastChange).to.equal(-math.huge)
		end)

		it("ignore une mesure négative sans rien décider", function()
			local samples = fps(30, 5)
			samples[5] = -1
			local id = step("haut", samples, 100, QualityProfile.newState(false))
			expect(id).to.equal("haut")
		end)

		it("n'altère ni les mesures ni l'état reçus", function()
			local samples = fps(30, 5)
			local state = QualityProfile.newState(false)
			local before = state.lastChange
			step("haut", samples, 100, state)
			expect(#samples).to.equal(5)
			expect(samples[1]).to.equal(30)
			expect(state.lastChange).to.equal(before)
			expect(state.stableSince).to.equal(nil)
		end)

		it("est déterministe : mêmes entrées, mêmes sorties", function()
			local id1, state1 = step("haut", fps(30, 5), 100, QualityProfile.newState(false))
			local id2, state2 = step("haut", fps(30, 5), 100, QualityProfile.newState(false))
			expect(id1).to.equal(id2)
			expect(state1.lastChange).to.equal(state2.lastChange)
		end)

		it("ne prend que les 5 dernières mesures pour la moyenne", function()
			-- Les anciennes mesures lentes ne comptent plus une fois remplacées par des rapides.
			local samples = fps(10, 10)
			for i = 6, 10 do
				samples[i] = 60
			end
			local id = step("haut", samples, 100, QualityProfile.newState(false))
			expect(id).to.equal("haut")
		end)

		it("ne réagit pas à un NaN dans le temps reçu", function()
			local id = step("haut", fps(30, 5), 0 / 0, QualityProfile.newState(false))
			expect(id).to.equal("haut")
		end)
	end)
end
