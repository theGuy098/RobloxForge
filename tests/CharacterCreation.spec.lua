--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local CharacterCreation = Loader.load("logic", "CharacterCreation")

local function has(list, value)
	return table.find(list, value) ~= nil
end

local function validChoices(overrides)
	local choices = {
		name = "Mira",
		classId = "epeiste",
		look = { material = "tissu", theme = "braise" },
	}
	for key, value in overrides or {} do
		choices[key] = value
	end
	return choices
end

local function codesFor(name)
	return CharacterCreation.validateName(name)
end

return function()
	describe("CharacterCreation : nom", function()
		it("accepte un nom simple", function()
			expect(#codesFor("Mira")).to.equal(0)
		end)
		it("accepte les lettres accentuées du français", function()
			expect(#codesFor("Élodie")).to.equal(0)
			expect(#codesFor("Zoé Ménard")).to.equal(0)
		end)
		it("accepte le trait d'union et l'apostrophe", function()
			expect(#codesFor("Jean-Luc")).to.equal(0)
			expect(#codesFor("D'Arc")).to.equal(0)
		end)
		it("accepte un espace simple entre deux mots", function()
			expect(#codesFor("Anne Marie")).to.equal(0)
		end)
		it("refuse un nom de moins de 3 caractères", function()
			expect(has(codesFor("Al"), "name_length")).to.equal(true)
		end)
		it("refuse un nom de plus de 20 caractères", function()
			expect(has(codesFor("aaaaaaaaaaaaaaaaaaaaa"), "name_length")).to.equal(true)
		end)
		it("accepte exactement 3 et 20 caractères", function()
			expect(#codesFor("abc")).to.equal(0)
			expect(#codesFor("abcdefghijklmnopqrst")).to.equal(0)
		end)
		it("compte les caractères et non les octets", function()
			-- « Élodie » fait 6 caractères mais 7 octets : la règle parle de caractères.
			expect(#codesFor("Élodie")).to.equal(0)
			expect(has(codesFor("ÉÉÉ"), "name_length")).to.equal(false)
		end)
		it("refuse deux espaces de suite", function()
			expect(has(codesFor("Anne  Marie"), "name_double_space")).to.equal(true)
		end)
		it("refuse un caractère hors liste", function()
			expect(has(codesFor("Mi@ra"), "name_chars")).to.equal(true)
			expect(has(codesFor("Mira!"), "name_chars")).to.equal(true)
		end)
		it("refuse une tabulation ou un retour à la ligne", function()
			expect(has(codesFor("Mi\tra"), "name_chars")).to.equal(true)
		end)
		it("exige une lettre au début et à la fin", function()
			expect(has(codesFor("1Mira"), "name_edge")).to.equal(true)
			expect(has(codesFor("Mira-"), "name_edge")).to.equal(true)
		end)
		it("refuse deux séparateurs collés", function()
			expect(has(codesFor("Ma--ra"), "name_separator")).to.equal(true)
			expect(has(codesFor("Ma-'ra"), "name_separator")).to.equal(true)
		end)
		it("refuse les noms réservés, sans tenir compte de la casse", function()
			expect(has(codesFor("Admin"), "name_reserved")).to.equal(true)
			expect(has(codesFor("ADMIN"), "name_reserved")).to.equal(true)
			expect(has(codesFor("Roblox Fan"), "name_reserved")).to.equal(true)
		end)
		it("accepte une liste de mots réservés supplémentaire", function()
			expect(has(CharacterCreation.validateName("Zorglub", { "zorglub" }), "name_reserved")).to.equal(
				true
			)
			expect(#CharacterCreation.validateName("Zorglub")).to.equal(0)
		end)
		it("normalise les espaces de début et de fin", function()
			expect(CharacterCreation.normalizeName("  Mira  ")).to.equal("Mira")
			expect(#codesFor("  Mira  ")).to.equal(0)
		end)
		it("ramène l'apostrophe typographique à l'apostrophe droite", function()
			expect(CharacterCreation.normalizeName("D\u{2019}Arc")).to.equal("D'Arc")
		end)
		it("traite une valeur non textuelle comme un nom vide", function()
			expect(CharacterCreation.normalizeName(nil)).to.equal("")
			expect(has(CharacterCreation.validateName(nil), "name_length")).to.equal(true)
		end)
		it("refuse un texte UTF-8 invalide", function()
			local codes = CharacterCreation.validateName("\255\254abc")
			expect(codes[1]).to.equal("name_chars")
		end)
		it("ne répète jamais un code d'erreur", function()
			local codes = codesFor("a!!b!!c")
			local seen = {}
			local duplicate = false
			for _, code in codes do
				if seen[code] then
					duplicate = true
				end
				seen[code] = true
			end
			expect(duplicate).to.equal(false)
		end)
	end)

	describe("CharacterCreation : choix", function()
		it("valide un personnage complet correct", function()
			local ok, errors = CharacterCreation.validate(validChoices())
			expect(ok).to.equal(true)
			expect(#errors).to.equal(0)
		end)
		it("refuse une classe rare au départ", function()
			local ok, errors =
				CharacterCreation.validate(validChoices({ classId = "maitre_d_armes" }))
			expect(ok).to.equal(false)
			expect(errors[1].code).to.equal("class_not_startable")
		end)
		it("refuse une classe inconnue", function()
			local _, errors = CharacterCreation.validate(validChoices({ classId = "inconnue" }))
			expect(errors[1].code).to.equal("class_unknown")
		end)
		it("refuse une matière de tenue inconnue", function()
			local _, errors = CharacterCreation.validate(
				validChoices({ look = { material = "soie", theme = "braise" } })
			)
			expect(errors[1].field).to.equal("look.material")
		end)
		it("refuse un thème de tenue inconnu", function()
			local _, errors = CharacterCreation.validate(
				validChoices({ look = { material = "cuir", theme = "inconnu" } })
			)
			expect(errors[1].field).to.equal("look.theme")
		end)
		it("refuse des choix qui ne sont pas une table", function()
			local ok, errors = CharacterCreation.validate("bonjour")
			expect(ok).to.equal(false)
			expect(errors[1].code).to.equal("invalid")
		end)
		it("donne un texte français à chaque erreur", function()
			local _, errors = CharacterCreation.validate(validChoices({ name = "A" }))
			expect(errors[1].message).to.never.equal(nil)
			expect(errors[1].message).to.never.equal("name_length")
		end)
		it("ne propose au départ que des classes communes", function()
			local list = CharacterCreation.startableClasses()
			expect(#list).to.equal(30)
			for _, id in list do
				local ok = CharacterCreation.validate(validChoices({ classId = id }))
				expect(ok).to.equal(true)
			end
		end)
		it("renvoie une copie de la liste des classes", function()
			local list = CharacterCreation.startableClasses()
			table.clear(list)
			expect(#CharacterCreation.startableClasses()).to.equal(30)
		end)
	end)

	describe("CharacterCreation : valeurs et tirages", function()
		it("donne le même personnage pour la même graine", function()
			local first = CharacterCreation.defaults(42)
			local second = CharacterCreation.defaults(42)
			expect(first.classId).to.equal(second.classId)
			expect(first.look.material).to.equal(second.look.material)
			expect(first.look.theme).to.equal(second.look.theme)
		end)
		it("donne des valeurs par défaut valides pour de nombreuses graines", function()
			for seed = 1, 200 do
				local ok = CharacterCreation.validate(CharacterCreation.defaults(seed))
				expect(ok).to.equal(true)
			end
		end)
		it("donne un tirage aléatoire valide pour de nombreuses graines", function()
			for seed = 1, 200 do
				local choices = CharacterCreation.randomize(seed)
				expect(CharacterCreation.validate(choices)).to.equal(true)
				expect(#CharacterCreation.validateName(choices.name)).to.equal(0)
			end
		end)
		it("varie les classes selon la graine", function()
			local seen = {}
			local count = 0
			for seed = 1, 50 do
				local id = CharacterCreation.randomize(seed).classId
				if not seen[id] then
					seen[id] = true
					count += 1
				end
			end
			expect(count > 5).to.equal(true)
		end)
		it("accepte une graine absente ou invalide sans erreur", function()
			expect(CharacterCreation.validate(CharacterCreation.defaults(nil))).to.equal(true)
			expect(CharacterCreation.validate(CharacterCreation.defaults(0 / 0))).to.equal(true)
			expect(CharacterCreation.validate(CharacterCreation.randomize(-5))).to.equal(true)
		end)
		it("garde le nom par défaut dans les valeurs par défaut", function()
			expect(CharacterCreation.defaults(7).name).to.equal(CharacterCreation.DEFAULT_NAME)
		end)
	end)

	describe("CharacterCreation : récapitulatif", function()
		it("affiche le nom, la classe et la tenue", function()
			local text = CharacterCreation.summary(validChoices())
			expect(string.find(text, "Nom : Mira", 1, true) ~= nil).to.equal(true)
			expect(string.find(text, "Classe : Épéiste", 1, true) ~= nil).to.equal(true)
			expect(string.find(text, "Tenue : ", 1, true) ~= nil).to.equal(true)
		end)
		it("donne les stats favorisées de la classe avec leur bonus réel", function()
			local text = CharacterCreation.summary(validChoices({ classId = "epeiste" }))
			-- L'épéiste favorise Force et Agilité, à +5 % (bonus de rareté commune).
			expect(string.find(text, "Force (+5 %)", 1, true) ~= nil).to.equal(true)
			expect(string.find(text, "Agilité (+5 %)", 1, true) ~= nil).to.equal(true)
		end)
		it("annonce les points de départ", function()
			local text = CharacterCreation.summary(validChoices())
			expect(string.find(text, "Points de départ : 10", 1, true) ~= nil).to.equal(true)
		end)
		it("signale une classe inconnue sans planter", function()
			local text = CharacterCreation.summary(validChoices({ classId = "inconnue" }))
			expect(string.find(text, "Classe : inconnue", 1, true) ~= nil).to.equal(true)
		end)
		it("répond avec un message si les choix sont mal formés", function()
			local text = CharacterCreation.summary(nil)
			expect(string.find(text, "mal formés", 1, true) ~= nil).to.equal(true)
		end)
	end)
end
