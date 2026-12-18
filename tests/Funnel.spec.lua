--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Funnel = Loader.load("logic", "Funnel")
local TutorialData = Loader.load("data", "TutorialData")

-- Instant de référence (secondes Unix) : toutes les durées des tests s'y rapportent.
local T0 = 1000000

-- Entonnoir à trois étapes, pratique pour la plupart des cas.
local function threeSteps()
	local funnel = Funnel.new({ "a", "b", "c" })
	return funnel
end

-- Compte les étapes réelles de l'entonnoir (sans la liste par défaut) pour les tests de rapport.
local function lineCount(lines)
	return #lines
end

-- Somme d'un histogramme de délais.
local function gapTotal(histogram)
	local total = 0
	for _, count in histogram do
		total += count
	end
	return total
end

return function()
	describe("Funnel.new", function()
		it("accepte une liste d'étapes valide", function()
			local funnel, reason = Funnel.new({ "a", "b" })
			expect(funnel).to.be.ok()
			expect(reason).to.never.be.ok()
		end)

		it("refuse une liste vide", function()
			local funnel, reason = Funnel.new({})
			expect(funnel).to.never.be.ok()
			expect(reason).to.equal("invalidSteps")
		end)

		it("refuse une étape en double", function()
			local funnel, reason = Funnel.new({ "a", "b", "a" })
			expect(funnel).to.never.be.ok()
			expect(reason).to.equal("duplicateStep")
		end)

		it("refuse un nom d'étape vide", function()
			local funnel, reason = Funnel.new({ "a", "" })
			expect(funnel).to.never.be.ok()
			expect(reason).to.equal("invalidStepName")
		end)

		it("refuse un nom contenant un caractère réservé au format sérialisé", function()
			for _, bad in { "a|b", "a,b", "a;b" } do
				local funnel, reason = Funnel.new({ bad })
				expect(funnel).to.never.be.ok()
				expect(reason).to.equal("invalidStepName")
			end
		end)

		it("refuse un nom de plus de 64 caractères et accepte exactement 64", function()
			local long = string.rep("x", 65)
			local exact = string.rep("y", 64)
			expect((Funnel.new({ long }))).to.never.be.ok()
			expect((Funnel.new({ exact }))).to.be.ok()
		end)

		it("refuse plus de 64 étapes", function()
			local steps = {}
			for i = 1, 65 do
				steps[i] = "etape" .. i
			end
			local funnel, reason = Funnel.new(steps)
			expect(funnel).to.never.be.ok()
			expect(reason).to.equal("invalidSteps")
		end)
	end)

	describe("Funnel.defaultSteps", function()
		it("commence par joined et termine par day2Return", function()
			local steps = Funnel.defaultSteps(3)
			expect(steps[1]).to.equal("joined")
			expect(steps[#steps]).to.equal("day2Return")
		end)

		it("place characterCreated juste après joined", function()
			expect(Funnel.defaultSteps(3)[2]).to.equal("characterCreated")
		end)

		it("ajoute une étape tutorialStep:n par étape du tutoriel, dans l'ordre", function()
			local steps = Funnel.defaultSteps(3)
			expect(steps[3]).to.equal("tutorialStep:1")
			expect(steps[4]).to.equal("tutorialStep:2")
			expect(steps[5]).to.equal("tutorialStep:3")
		end)

		it("ne compte aucune étape de tutoriel pour une valeur invalide", function()
			expect(#Funnel.defaultSteps(-1)).to.equal(8)
			expect(#Funnel.defaultSteps(0 / 0)).to.equal(8)
			expect(#Funnel.defaultSteps(1.5)).to.equal(8)
		end)

		it("couvre toutes les étapes du tutoriel réel", function()
			local tutorialCount = #TutorialData.steps
			local steps = Funnel.defaultSteps(tutorialCount)
			expect(#steps).to.equal(tutorialCount + 8)
			-- Après la dernière étape de tutoriel viennent les 6 étapes fixes (firstKill... day2Return).
			expect(steps[#steps - 6]).to.equal("tutorialStep:" .. tutorialCount)
		end)

		it("produit une liste acceptée par Funnel.new", function()
			local funnel = Funnel.new(Funnel.defaultSteps(#TutorialData.steps))
			expect(funnel).to.be.ok()
		end)
	end)

	describe("Funnel:record", function()
		it("compte une session une seule fois pour une même étape", function()
			local funnel = threeSteps()
			local first = funnel:record("s1", "a", T0)
			local second, reason = funnel:record("s1", "a", T0 + 10)
			expect(first).to.equal(true)
			expect(second).to.equal(false)
			expect(reason).to.equal("alreadyCounted")
			expect(funnel:aggregate().reached["a"]).to.equal(1)
		end)

		it("compte deux sessions différentes séparément", function()
			local funnel = threeSteps()
			funnel:record("s1", "a", T0)
			funnel:record("s2", "a", T0)
			expect(funnel:aggregate().reached["a"]).to.equal(2)
			expect(funnel:aggregate().sessions).to.equal(2)
		end)

		it("accepte les étapes dans un ordre quelconque", function()
			local funnel = threeSteps()
			funnel:record("s1", "c", T0)
			funnel:record("s1", "a", T0 + 5)
			local agg = funnel:aggregate()
			expect(agg.reached["a"]).to.equal(1)
			expect(agg.reached["c"]).to.equal(1)
		end)

		it("refuse une étape inconnue sans rien compter", function()
			local funnel = threeSteps()
			local ok, reason = funnel:record("s1", "zzz", T0)
			expect(ok).to.equal(false)
			expect(reason).to.equal("unknownStep")
			expect(funnel:aggregate().sessions).to.equal(0)
		end)

		it("refuse une clé de session vide ou trop longue, et accepte 64 caractères", function()
			local funnel = threeSteps()
			expect((funnel:record("", "a", T0))).to.equal(false)
			local ok, reason = funnel:record(string.rep("k", 65), "a", T0)
			expect(ok).to.equal(false)
			expect(reason).to.equal("invalidKey")
			expect((funnel:record(string.rep("k", 64), "a", T0))).to.equal(true)
		end)

		it("refuse un temps invalide (NaN, négatif, infini)", function()
			local funnel = threeSteps()
			local _, nanReason = funnel:record("s1", "a", 0 / 0)
			local _, negReason = funnel:record("s1", "a", -1)
			local _, infReason = funnel:record("s1", "a", math.huge)
			expect(nanReason).to.equal("invalidTime")
			expect(negReason).to.equal("invalidTime")
			expect(infReason).to.equal("invalidTime")
			expect(funnel:aggregate().sessions).to.equal(0)
		end)

		it("ne laisse pas une clé refusée occuper de la place en mémoire", function()
			local funnel = threeSteps()
			funnel:record("s1", "nope", T0)
			expect(funnel:sessionCount()).to.equal(0)
		end)
	end)

	describe("Funnel taux et délais", function()
		it("calcule le taux de passage depuis l'étape précédente", function()
			local funnel = threeSteps()
			for i = 1, 4 do
				funnel:record("s" .. i, "a", T0)
			end
			for i = 1, 2 do
				funnel:record("s" .. i, "b", T0 + 30)
			end
			local rows = Funnel.summarize(funnel:aggregate())
			expect(rows[2].rateFromPrevious).near(0.5, 1e-9)
		end)

		it("donne un taux nil quand l'étape précédente est vide", function()
			local funnel = threeSteps()
			funnel:record("s1", "b", T0)
			local rows = Funnel.summarize(funnel:aggregate())
			expect(rows[2].rateFromPrevious).to.never.be.ok()
		end)

		it("plafonne le taux à 100 % quand l'ordre est inversé", function()
			local funnel = threeSteps()
			funnel:record("s1", "a", T0)
			funnel:record("s2", "b", T0)
			funnel:record("s3", "b", T0)
			local rows = Funnel.summarize(funnel:aggregate())
			expect(rows[2].rateFromPrevious).near(1, 1e-9)
		end)

		it("range le délai entre deux étapes dans la bonne tranche", function()
			local funnel = threeSteps()
			funnel:record("s1", "a", T0)
			funnel:record("s1", "b", T0 + 30)
			local gap = funnel:aggregate().gaps["b"]
			-- 30 s : tranche « ≤ 1 min » (index 1).
			expect(gap[1]).to.equal(1)
			expect(gapTotal(gap)).to.equal(1)
		end)

		it("compte un délai une seule fois par paire d'étapes consécutives", function()
			local funnel = threeSteps()
			funnel:record("s1", "a", T0)
			funnel:record("s1", "b", T0 + 100)
			funnel:record("s1", "c", T0 + 150)
			local agg = funnel:aggregate()
			expect(gapTotal(agg.gaps["b"])).to.equal(1)
			expect(gapTotal(agg.gaps["c"])).to.equal(1)
			-- 100 s : « ≤ 5 min » (index 2), 50 s : « ≤ 1 min » (index 1) pour c.
			expect(agg.gaps["b"][2]).to.equal(1)
			expect(agg.gaps["c"][1]).to.equal(1)
		end)

		it("ignore un délai négatif quand l'étape suivante est antérieure", function()
			local funnel = threeSteps()
			funnel:record("s1", "a", T0 + 100)
			funnel:record("s1", "b", T0)
			expect(gapTotal(funnel:aggregate().gaps["b"])).to.equal(0)
		end)

		it("place un délai de plus d'un jour dans la dernière tranche", function()
			local funnel = threeSteps()
			funnel:record("s1", "a", T0)
			funnel:record("s1", "b", T0 + 2 * 86400)
			expect(funnel:aggregate().gaps["b"][7]).to.equal(1)
		end)

		it("donne la tranche médiane d'après l'histogramme", function()
			local funnel = threeSteps()
			-- Trois sessions : délais de 30 s, 200 s, 2 h. La médiane (200 s) est dans « ≤ 5 min ».
			funnel:record("s1", "a", T0)
			funnel:record("s1", "b", T0 + 30)
			funnel:record("s2", "a", T0)
			funnel:record("s2", "b", T0 + 200)
			funnel:record("s3", "a", T0)
			funnel:record("s3", "b", T0 + 7200)
			local rows = Funnel.summarize(funnel:aggregate())
			expect(rows[2].medianBucket).to.equal(2)
		end)

		it("ne donne aucune médiane sans échantillon", function()
			local funnel = threeSteps()
			funnel:record("s1", "a", T0)
			local rows = Funnel.summarize(funnel:aggregate())
			expect(rows[2].medianBucket).to.never.be.ok()
			expect(rows[1].rateFromPrevious).to.never.be.ok()
		end)

		it("donne une ligne par étape, dans l'ordre de l'entonnoir", function()
			local rows = Funnel.summarize(threeSteps():aggregate())
			expect(#rows).to.equal(3)
			expect(rows[1].step).to.equal("a")
			expect(rows[3].step).to.equal("c")
		end)
	end)

	describe("Funnel mémoire et copie", function()
		it(
			"oublie la session la plus ancienne quand la mémoire est pleine, sans perdre ses compteurs",
			function()
				local previous = Funnel.MAX_SESSIONS
				Funnel.MAX_SESSIONS = 2
				local funnel = threeSteps()
				funnel:record("s1", "a", T0)
				funnel:record("s2", "a", T0)
				funnel:record("s3", "a", T0)
				expect(funnel:sessionCount()).to.equal(2)
				expect(funnel:aggregate().reached["a"]).to.equal(3)
				Funnel.MAX_SESSIONS = previous
			end
		)

		it("recompte une session évincée qui revient (limite documentée)", function()
			local previous = Funnel.MAX_SESSIONS
			Funnel.MAX_SESSIONS = 2
			local funnel = threeSteps()
			funnel:record("s1", "a", T0)
			funnel:record("s2", "a", T0)
			funnel:record("s3", "a", T0)
			local ok = funnel:record("s1", "a", T0 + 5)
			expect(ok).to.equal(true)
			Funnel.MAX_SESSIONS = previous
		end)

		it("borne la mémoire au plafond de sessions", function()
			local previous = Funnel.MAX_SESSIONS
			Funnel.MAX_SESSIONS = 50
			local funnel = threeSteps()
			for i = 1, 200 do
				funnel:record("s" .. i, "a", T0)
			end
			expect(funnel:sessionCount()).to.equal(50)
			expect(funnel:aggregate().sessions).to.equal(200)
			Funnel.MAX_SESSIONS = previous
		end)

		it("renvoie une copie de l'agrégat, jamais l'état interne", function()
			local funnel = threeSteps()
			funnel:record("s1", "a", T0)
			local agg = funnel:aggregate()
			agg.reached["a"] = 999
			expect(funnel:aggregate().reached["a"]).to.equal(1)
		end)
	end)

	describe("Funnel.merge", function()
		it("additionne les compteurs de deux serveurs", function()
			local one = threeSteps()
			local two = threeSteps()
			one:record("s1", "a", T0)
			one:record("s1", "b", T0 + 20)
			two:record("s2", "a", T0)
			local merged, reason = Funnel.merge(one:aggregate(), two:aggregate())
			expect(reason).to.never.be.ok()
			expect(merged.reached["a"]).to.equal(2)
			expect(merged.reached["b"]).to.equal(1)
			expect(merged.sessions).to.equal(2)
		end)

		it("refuse de fusionner des entonnoirs aux étapes différentes", function()
			local merged, reason =
				Funnel.merge(threeSteps():aggregate(), Funnel.new({ "a", "x" }):aggregate())
			expect(merged).to.never.be.ok()
			expect(reason).to.equal("stepsMismatch")
		end)

		it("ne dépend pas de l'ordre des arguments", function()
			local one = threeSteps()
			local two = threeSteps()
			one:record("s1", "a", T0)
			two:record("s2", "a", T0)
			two:record("s2", "b", T0 + 400)
			local ab = Funnel.serialize((Funnel.merge(one:aggregate(), two:aggregate())))
			local ba = Funnel.serialize((Funnel.merge(two:aggregate(), one:aggregate())))
			expect(ab).to.equal(ba)
		end)

		it("ne modifie pas les agrégats fournis", function()
			local one = threeSteps()
			one:record("s1", "a", T0)
			local before = one:aggregate().reached["a"]
			Funnel.merge(one:aggregate(), one:aggregate())
			expect(one:aggregate().reached["a"]).to.equal(before)
		end)

		it("refuse un argument qui n'est pas un agrégat", function()
			local merged, reason = Funnel.merge(nil :: any, threeSteps():aggregate())
			expect(merged).to.never.be.ok()
			expect(reason).to.equal("invalidAggregate")
		end)
	end)

	describe("Funnel.serialize et deserialize", function()
		it("relit à l'identique une forme sérialisée", function()
			local funnel = threeSteps()
			funnel:record("s1", "a", T0)
			funnel:record("s1", "b", T0 + 90)
			local text = Funnel.serialize(funnel:aggregate())
			local agg, reason = Funnel.deserialize(text)
			expect(reason).to.never.be.ok()
			expect(Funnel.serialize(agg)).to.equal(text)
		end)

		it("garde le même rapport après un aller-retour", function()
			local funnel = threeSteps()
			funnel:record("s1", "a", T0)
			funnel:record("s1", "b", T0 + 40)
			local agg = Funnel.deserialize(Funnel.serialize(funnel:aggregate()))
			local before = table.concat(Funnel.report(funnel:aggregate()), "\n")
			local after = table.concat(Funnel.report(agg), "\n")
			expect(after).to.equal(before)
		end)

		it("reste sous 4 Ko avec les étapes par défaut et des compteurs élevés", function()
			local steps = Funnel.defaultSteps(#TutorialData.steps)
			local funnel = Funnel.new(steps)
			for i = 1, 300 do
				for step = 1, #steps do
					funnel:record("s" .. i, steps[step], T0 + step * 60)
				end
			end
			local text = Funnel.serialize(funnel:aggregate())
			expect(#text < 4096).to.equal(true)
		end)

		it("refuse un en-tête inconnu", function()
			local agg, reason = Funnel.deserialize("F9|a|0|0:0,0,0,0,0,0,0")
			expect(agg).to.never.be.ok()
			expect(reason).to.equal("invalidFormat")
		end)

		it("refuse un nombre de segments différent du nombre d'étapes", function()
			local agg, reason = Funnel.deserialize("F1|a,b|0|0:0,0,0,0,0,0,0")
			expect(agg).to.never.be.ok()
			expect(reason).to.equal("invalidFormat")
		end)

		it("refuse un histogramme au mauvais nombre de tranches", function()
			local agg = Funnel.deserialize("F1|a|1|1:1,2,3")
			expect(agg).to.never.be.ok()
		end)

		it("refuse un compteur négatif ou non entier", function()
			local agg = Funnel.deserialize("F1|a|-1|0:0,0,0,0,0,0,0")
			expect(agg).to.never.be.ok()
		end)

		it("refuse un texte qui n'est pas une chaîne", function()
			local agg, reason = Funnel.deserialize(nil :: any)
			expect(agg).to.never.be.ok()
			expect(reason).to.equal("invalidText")
		end)
	end)

	describe("Funnel.report", function()
		it("annonce l'absence de session quand l'entonnoir est vide", function()
			local lines = Funnel.report(threeSteps():aggregate())
			expect(lineCount(lines)).to.equal(1)
			expect(lines[1]).to.equal("Aucune session enregistrée pour cet entonnoir.")
		end)

		it("signale un goulot quand la chute dépasse 35 %", function()
			local funnel = Funnel.new({ "a", "b" })
			for i = 1, 10 do
				funnel:record("s" .. i, "a", T0)
			end
			for i = 1, 5 do
				funnel:record("s" .. i, "b", T0 + 60)
			end
			local text = table.concat(Funnel.report(funnel:aggregate()), "\n")
			expect(string.find(text, "GOULOT") ~= nil).to.equal(true)
		end)

		it("ne signale aucun goulot quand la chute reste sous 35 %", function()
			local funnel = Funnel.new({ "a", "b" })
			for i = 1, 10 do
				funnel:record("s" .. i, "a", T0)
			end
			for i = 1, 8 do
				funnel:record("s" .. i, "b", T0 + 60)
			end
			local text = table.concat(Funnel.report(funnel:aggregate()), "\n")
			expect(string.find(text, "GOULOT") == nil).to.equal(true)
		end)

		it("écrit en français et commence par le nombre de sessions suivies", function()
			local funnel = threeSteps()
			funnel:record("s1", "a", T0)
			local lines = Funnel.report(funnel:aggregate())
			expect(lines[1]).to.equal("Entonnoir : 1 session(s) suivie(s).")
		end)

		it(
			"donne une ligne par étape et une ligne de passage pour chaque étape suivante",
			function()
				local funnel = Funnel.new({ "a", "b" })
				funnel:record("s1", "a", T0)
				funnel:record("s1", "b", T0 + 30)
				local lines = Funnel.report(funnel:aggregate())
				-- 1 ligne de titre, 2 lignes d'étapes, 1 ligne de passage : aucune chute, donc pas de goulot.
				expect(lineCount(lines)).to.equal(4)
			end
		)

		it("signale un goulot pour une étape que personne n'atteint", function()
			local funnel = threeSteps()
			funnel:record("s1", "a", T0)
			local lines = Funnel.report(funnel:aggregate())
			local text = table.concat(lines, "\n")
			expect(string.find(text, "GOULOT : chute de 100 %", 1, true) ~= nil).to.equal(true)
		end)
	end)
end
