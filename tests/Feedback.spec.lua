--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Feedback = Loader.load("logic", "Feedback")

-- Un jour UTC commence à un multiple de 86400 : on se place au milieu d'un jour.
local DAY_START = 20000 * 86400
local NOON = DAY_START + 12 * 3600

local function submission(text: string, category: string?)
	return { category = category or "bug", text = text }
end

local function hasError(errors, fragment: string): boolean
	for _, message in errors do
		if string.find(message, fragment, 1, true) ~= nil then
			return true
		end
	end
	return false
end

return function()
	describe("Feedback.normalize", function()
		it("réduit les espaces multiples et rogne les bords", function()
			local clean = Feedback.normalize(submission("   Le   bouton  ne marche pas   "))
			expect(clean.text).to.equal("Le bouton ne marche pas")
		end)

		it("remplace les retours à la ligne et tabulations par un espace", function()
			local clean = Feedback.normalize(submission("ligne un\nligne\tdeux"))
			expect(clean.text).to.equal("ligne un ligne deux")
		end)

		it("ne modifie pas le retour fourni", function()
			local original = submission("  texte   avec espaces  ")
			Feedback.normalize(original)
			expect(original.text).to.equal("  texte   avec espaces  ")
		end)

		it("conserve les lettres accentuées", function()
			local clean = Feedback.normalize(submission("  Équilibrage à revoir  "))
			expect(clean.text).to.equal("Équilibrage à revoir")
		end)
	end)

	describe("Feedback.validate", function()
		it("accepte un retour correct", function()
			local ok, errors =
				Feedback.validate(submission("Le menu se ferme tout seul après un clic."))
			expect(ok).to.equal(true)
			expect(#errors).to.equal(0)
		end)

		it("accepte chacune des quatre catégories", function()
			for _, category in { "bug", "idée", "équilibrage", "autre" } do
				local ok =
					Feedback.validate(submission("Un retour de test suffisamment long", category))
				expect(ok).to.equal(true)
			end
		end)

		it("refuse une catégorie inconnue", function()
			local ok, errors =
				Feedback.validate(submission("Un retour de test suffisamment long", "plainte"))
			expect(ok).to.equal(false)
			expect(hasError(errors, "Catégorie inconnue")).to.equal(true)
		end)

		it("refuse un texte de moins de 10 caractères après nettoyage", function()
			local ok, errors = Feedback.validate(submission("   bref    "))
			expect(ok).to.equal(false)
			expect(hasError(errors, "trop court")).to.equal(true)
		end)

		it("accepte un texte de exactement 10 caractères", function()
			expect((Feedback.validate(submission("0123456789")))).to.equal(true)
		end)

		it("compte les caractères et non les octets pour la longueur minimale", function()
			-- 9 lettres accentuées = 18 octets mais 9 caractères : refusé.
			local ok, errors = Feedback.validate(submission("éééééééée"))
			expect(ok).to.equal(false)
			expect(hasError(errors, "trop court")).to.equal(true)
		end)

		it("accepte un texte de exactement 500 caractères et refuse 501", function()
			expect((Feedback.validate(submission(string.rep("a", 500))))).to.equal(true)
			local ok, errors = Feedback.validate(submission(string.rep("a", 501)))
			expect(ok).to.equal(false)
			expect(hasError(errors, "trop long")).to.equal(true)
		end)

		it("refuse un lien http ou https", function()
			local ok, errors =
				Feedback.validate(submission("Regarde https://exemple-retour.test pour voir"))
			expect(ok).to.equal(false)
			expect(hasError(errors, "liens")).to.equal(true)
		end)

		it("refuse un lien commençant par www.", function()
			local ok = Feedback.validate(submission("Voir www.quelque-chose pour le detail"))
			expect(ok).to.equal(false)
		end)

		it("refuse un nom de domaine en .com, quelle que soit la casse", function()
			local ok = Feedback.validate(submission("Le site Exemple.COM est cassé"))
			expect(ok).to.equal(false)
		end)

		it("refuse un texte qui n'est pas une chaîne", function()
			local ok, errors = Feedback.validate({ category = "bug", text = 42 } :: any)
			expect(ok).to.equal(false)
			expect(hasError(errors, "manquant")).to.equal(true)
		end)

		it("refuse un texte aux octets UTF-8 invalides", function()
			local ok, errors = Feedback.validate(submission("abc\255\254def ghi"))
			expect(ok).to.equal(false)
			expect(hasError(errors, "illisibles")).to.equal(true)
		end)

		it("refuse un retour qui n'est pas une table", function()
			local ok, errors = Feedback.validate(nil :: any)
			expect(ok).to.equal(false)
			expect(errors[1]).to.equal("Retour invalide.")
		end)

		it("signale plusieurs problèmes à la fois", function()
			local ok, errors = Feedback.validate(submission("www.x", "plainte"))
			expect(ok).to.equal(false)
			expect(#errors >= 3).to.equal(true)
		end)
	end)

	describe("Feedback.canSubmit", function()
		it("autorise le tout premier retour", function()
			local ok, reason = Feedback.canSubmit(Feedback.newState(), NOON)
			expect(ok).to.equal(true)
			expect(reason).to.never.be.ok()
		end)

		it("refuse un second retour dans les 2 minutes", function()
			local state = Feedback.recordSubmission(Feedback.newState(), NOON)
			local ok, reason = Feedback.canSubmit(state, NOON + 119)
			expect(ok).to.equal(false)
			expect(reason).to.equal("tooSoon")
		end)

		it("autorise un retour exactement 2 minutes après le précédent", function()
			local state = Feedback.recordSubmission(Feedback.newState(), NOON)
			expect((Feedback.canSubmit(state, NOON + 120))).to.equal(true)
		end)

		it("refuse un retour quand l'horloge recule", function()
			local state = Feedback.recordSubmission(Feedback.newState(), NOON)
			local ok, reason = Feedback.canSubmit(state, NOON - 5)
			expect(ok).to.equal(false)
			expect(reason).to.equal("clockBackwards")
		end)

		it("refuse une horloge invalide", function()
			local ok, reason = Feedback.canSubmit(Feedback.newState(), 0 / 0)
			expect(ok).to.equal(false)
			expect(reason).to.equal("invalidTime")
		end)

		it("plafonne à 10 retours par jour", function()
			local state = Feedback.newState()
			local now = NOON
			for _ = 1, 10 do
				expect((Feedback.canSubmit(state, now))).to.equal(true)
				state = Feedback.recordSubmission(state, now)
				now += Feedback.COOLDOWN_SECONDS
			end
			local ok, reason = Feedback.canSubmit(state, now)
			expect(ok).to.equal(false)
			expect(reason).to.equal("dailyLimit")
		end)

		it("remet le compteur à zéro au jour suivant", function()
			local state = Feedback.newState()
			local now = NOON
			for _ = 1, 10 do
				state = Feedback.recordSubmission(state, now)
				now += Feedback.COOLDOWN_SECONDS
			end
			local nextDay = DAY_START + 86400 + 60
			expect((Feedback.canSubmit(state, nextDay))).to.equal(true)
		end)

		it("ne modifie pas l'état fourni", function()
			local state = Feedback.newState()
			Feedback.recordSubmission(state, NOON)
			expect(state.lastAt).to.never.be.ok()
			expect(state.countToday).to.equal(0)
		end)
	end)

	describe("Feedback.recordSubmission", function()
		it("mémorise l'instant du dernier retour et compte le retour du jour", function()
			local state = Feedback.recordSubmission(Feedback.newState(), NOON)
			expect(state.lastAt).to.equal(NOON)
			expect(state.countToday).to.equal(1)
		end)
	end)

	describe("Feedback.attachContext", function()
		it("copie la version, la zone, le niveau, le préréglage et les fps", function()
			local withContext = Feedback.attachContext(submission("Texte assez long ici"), {
				version = "0.1.0",
				zone = "brechemoulin",
				level = 12,
				graphicsPreset = "moyen",
				fps = 58,
			})
			expect(withContext.context.version).to.equal("0.1.0")
			expect(withContext.context.zone).to.equal("brechemoulin")
			expect(withContext.context.level).to.equal(12)
			expect(withContext.context.graphicsPreset).to.equal("moyen")
			expect(withContext.context.fps).to.equal(58)
		end)

		it("ne copie jamais un nom, un UserId ou un autre champ", function()
			local withContext = Feedback.attachContext(submission("Texte assez long ici"), {
				version = "0.1.0",
				userId = 123456,
				name = "Joueur",
				displayName = "Joueur",
				sessionKey = "abc",
			})
			expect(withContext.context.userId).to.never.be.ok()
			expect(withContext.context.name).to.never.be.ok()
			expect(withContext.context.displayName).to.never.be.ok()
			expect(withContext.context.sessionKey).to.never.be.ok()
		end)

		it("omet un niveau hors bornes ou non entier", function()
			local tooHigh =
				Feedback.attachContext(submission("Texte assez long ici"), { level = 1001 })
			local zero = Feedback.attachContext(submission("Texte assez long ici"), { level = 0 })
			local fraction =
				Feedback.attachContext(submission("Texte assez long ici"), { level = 3.5 })
			expect(tooHigh.context.level).to.never.be.ok()
			expect(zero.context.level).to.never.be.ok()
			expect(fraction.context.level).to.never.be.ok()
		end)

		it("arrondit les fps à l'entier et omet une valeur négative", function()
			local rounded =
				Feedback.attachContext(submission("Texte assez long ici"), { fps = 59.7 })
			local negative =
				Feedback.attachContext(submission("Texte assez long ici"), { fps = -1 })
			expect(rounded.context.fps).to.equal(59)
			expect(negative.context.fps).to.never.be.ok()
		end)

		it("omet une chaîne vide ou trop longue", function()
			local result = Feedback.attachContext(submission("Texte assez long ici"), {
				version = string.rep("v", 21),
				zone = "",
			})
			expect(result.context.version).to.never.be.ok()
			expect(result.context.zone).to.never.be.ok()
		end)

		it("produit un contexte vide sans données de contexte", function()
			local result = Feedback.attachContext(submission("Texte assez long ici"), nil)
			expect(result.context.level).to.never.be.ok()
			expect(result.category).to.equal("bug")
		end)

		it("ne modifie pas le retour fourni", function()
			local original = submission("Texte assez long ici")
			Feedback.attachContext(original, { version = "0.1.0" })
			expect(original.context).to.never.be.ok()
		end)
	end)
end
