--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Locale = Loader.load("logic", "Locale")
local StringsEn = Loader.load("data", "StringsEn")
local MarketStringsEn = Loader.load("data", "MarketStringsEn")

-- Lit un fichier source du dépôt. Seul Lune peut lire les fichiers : dans Studio, renvoie nil et
-- les tests qui comparent au français sont alors passés ; tools/lune/verifier_traductions.luau
-- fait la même comparaison complète sous Lune.
local function lireSource(chemin: string): string?
	if game ~= nil then
		return nil
	end
	local fs = require("@lune/fs")
	return fs.readFile(chemin)
end

return function()
	describe("Locale.resolve : choix de la langue", function()
		it("le français est la langue par défaut", function()
			expect(Locale.DEFAULT).to.equal("fr")
		end)

		it("retient la préférence explicite du joueur quand elle est disponible", function()
			expect(Locale.resolve("en", { "fr", "en" }, "fr_fr")).to.equal("en")
		end)

		it("ignore une préférence explicite non disponible et suit la locale Roblox", function()
			expect(Locale.resolve("de", { "fr", "en" }, "en_us")).to.equal("en")
		end)

		it("compare la préférence sans tenir compte de la casse", function()
			expect(Locale.resolve("EN", { "fr", "en" })).to.equal("en")
		end)

		it(
			"reconnaît la langue d'une locale Roblox à partir de ses deux premières lettres",
			function()
				expect(Locale.resolve(nil, { "fr", "en" }, "fr_fr")).to.equal("fr")
				expect(Locale.resolve(nil, { "fr", "en" }, "en_us")).to.equal("en")
				expect(Locale.resolve(nil, { "fr", "en" }, "EN-gb")).to.equal("en")
			end
		)

		it("accepte aussi un séparateur tiret dans la locale Roblox", function()
			expect(Locale.resolve(nil, { "fr", "en" }, "fr-FR")).to.equal("fr")
		end)

		it("revient au français pour une locale Roblox non disponible", function()
			expect(Locale.resolve(nil, { "fr", "en" }, "de_de")).to.equal("fr")
			expect(Locale.resolve(nil, { "en" }, "de_de")).to.equal("fr")
		end)

		it("revient au français sans préférence ni locale", function()
			expect(Locale.resolve(nil, { "fr", "en" }, nil)).to.equal("fr")
			expect(Locale.resolve(nil, { "fr", "en" })).to.equal("fr")
		end)

		it("ignore une préférence vide et utilise la locale Roblox", function()
			expect(Locale.resolve("", { "fr", "en" }, "en_us")).to.equal("en")
		end)

		it("ignore une locale trop courte pour contenir une langue", function()
			expect(Locale.resolve(nil, { "fr", "en" }, "e")).to.equal("fr")
		end)

		it("renvoie le défaut même si aucune langue disponible ne correspond", function()
			expect(Locale.resolve(nil, { "en" }, nil)).to.equal("fr")
		end)

		it(
			"donne la préférence explicite avant la locale Roblox, même si elle est en français",
			function()
				expect(Locale.resolve("fr", { "fr", "en" }, "en_us")).to.equal("fr")
			end
		)
	end)

	describe("Locale.get : textes, replis et formats", function()
		local tables = {
			fr = { salut = "Bonjour %s", seul = "Seulement en français", pct = "%.1f %%" },
			en = { salut = "Hello %s" },
		}

		it("renvoie le texte dans la langue demandée", function()
			expect(Locale.get(tables, "en", "salut", "Ana")).to.equal("Hello Ana")
		end)

		it("se replie sur le français quand la clé manque dans la langue demandée", function()
			expect(Locale.get(tables, "en", "seul")).to.equal("Seulement en français")
		end)

		it("se replie sur le français pour une langue inconnue", function()
			expect(Locale.get(tables, "de", "salut", "Ana")).to.equal("Bonjour Ana")
		end)

		it("affiche la clé entre crochets quand elle est absente partout", function()
			expect(Locale.get(tables, "en", "inconnue")).to.equal("[inconnue]")
		end)

		it("ne plante jamais quand une table de langue manque", function()
			expect(Locale.get({}, "en", "salut")).to.equal("[salut]")
		end)

		it("renvoie le gabarit brut sans argument", function()
			expect(Locale.get(tables, "fr", "salut")).to.equal("Bonjour %s")
		end)

		it("renvoie le gabarit brut quand les arguments ne correspondent pas au format", function()
			expect(Locale.get(tables, "fr", "salut", 12, 13)).to.equal("Bonjour 12")
			expect(Locale.get({ fr = { n = "Total %d" } }, "fr", "n", "abc")).to.equal("Total %d")
		end)

		it("renvoie le gabarit brut quand il manque un argument", function()
			expect(Locale.get({ fr = { n = "%d et %d" } }, "fr", "n", 1)).to.equal("%d et %d")
		end)

		it("traite %% comme un pour-cent littéral lors du formatage", function()
			expect(Locale.get(tables, "fr", "pct", 2.5)).to.equal("2.5 %")
		end)

		it("ne mélange pas les clés de langues différentes", function()
			expect(Locale.get(tables, "fr", "salut", "X")).never.to.equal(
				Locale.get(tables, "en", "salut", "X")
			)
		end)
	end)

	describe("Locale.specifiers : spécificateurs de format", function()
		it("liste les spécificateurs dans l'ordre d'apparition", function()
			local liste = Locale.specifiers("%s : %d (%.1f)")
			expect(#liste).to.equal(3)
			expect(liste[1]).to.equal("%s")
			expect(liste[2]).to.equal("%d")
			expect(liste[3]).to.equal("%.1f")
		end)

		it("ignore les %% littéraux", function()
			local liste = Locale.specifiers("60 %% de %d")
			expect(#liste).to.equal(1)
			expect(liste[1]).to.equal("%d")
		end)

		it("renvoie une liste vide pour un texte sans format", function()
			expect(#Locale.specifiers("Pas de format ici")).to.equal(0)
		end)
	end)

	describe("Locale.verify : écarts entre langues", function()
		it("ne signale aucun écart entre deux tables identiques", function()
			local report = Locale.verify({ a = "%d", b = "texte" }, { a = "%d", b = "autre" })
			expect(Locale.countEcarts(report)).to.equal(0)
		end)

		it("signale une clé absente de l'autre table", function()
			local report = Locale.verify({ a = "x", b = "y" }, { a = "x" })
			expect(#report.missing).to.equal(1)
			expect(report.missing[1]).to.equal("b")
		end)

		it("signale une clé en trop dans l'autre table", function()
			local report = Locale.verify({ a = "x" }, { a = "x", z = "z" })
			expect(#report.extra).to.equal(1)
			expect(report.extra[1]).to.equal("z")
		end)

		it("signale un changement de spécificateur de format", function()
			local report = Locale.verify({ a = "%d points" }, { a = "%s points" })
			expect(#report.formatMismatch).to.equal(1)
		end)

		it("signale un changement d'ordre des spécificateurs", function()
			local report = Locale.verify({ a = "%s %d" }, { a = "%d %s" })
			expect(#report.formatMismatch).to.equal(1)
		end)

		it("ignore le format des clés listées dans les exceptions", function()
			local report = Locale.verify({ a = "40 % d" }, { a = "lose 40 % of" }, { a = true })
			expect(Locale.countEcarts(report)).to.equal(0)
		end)

		it("ne compte pas les %% littéraux comme des spécificateurs", function()
			local report = Locale.verify({ a = "%d %%" }, { a = "%d %%" })
			expect(Locale.countEcarts(report)).to.equal(0)
		end)

		it("trie les listes d'écarts pour un résultat déterministe", function()
			local report = Locale.verify({ c = "x", a = "x", b = "x" }, {})
			expect(report.missing[1]).to.equal("a")
			expect(report.missing[2]).to.equal("b")
			expect(report.missing[3]).to.equal("c")
		end)

		it("compte la somme de tous les types d'écarts", function()
			local report = Locale.verify({ a = "%d", b = "x" }, { a = "%s", c = "y" })
			expect(Locale.countEcarts(report)).to.equal(3)
		end)
	end)

	describe("Locale.parseTable : lecture d'une table source", function()
		local source = table.concat({
			"--!strict",
			"-- Commentaire : ignoré",
			"local Strings: { [string]: string } = {",
			'	hud_level = "Niveau %d",',
			'	hud_ecus = "Écus : %d",',
			'	maitre = "Maître d\'armes",',
			"}",
		}, "\n")

		it('lit chaque entrée clé = "texte"', function()
			local entrees = Locale.parseTable(source)
			expect(entrees.hud_level).to.equal("Niveau %d")
			expect(entrees.hud_ecus).to.equal("Écus : %d")
		end)

		it("conserve les accents et les apostrophes du texte", function()
			expect(Locale.parseTable(source).maitre).to.equal("Maître d'armes")
		end)

		it("ignore les lignes qui ne sont pas des entrées", function()
			local entrees = Locale.parseTable(source)
			local count = 0
			for _ in entrees do
				count += 1
			end
			expect(count).to.equal(3)
		end)
	end)

	describe("Textes réels : français contre anglais", function()
		local strings = lireSource("src/shared/data/Strings.lua")
		local marketStrings = lireSource("src/shared/data/MarketStrings.lua")

		it("lit au moins 300 entrées dans Strings.lua", function()
			if strings == nil then
				return
			end
			local count = 0
			for _ in Locale.parseTable(strings) do
				count += 1
			end
			expect(count).to.be.greaterThan(299)
		end)

		it("StringsEn n'a aucune clé manquante, en trop, ni de format différent", function()
			if strings == nil then
				return
			end
			local report = Locale.verify(Locale.parseTable(strings), StringsEn)
			expect(Locale.countEcarts(report)).to.equal(0)
		end)

		it("MarketStringsEn n'a aucune clé manquante, en trop, ni de format différent", function()
			if marketStrings == nil then
				return
			end
			local report = Locale.verify(Locale.parseTable(marketStrings), MarketStringsEn)
			expect(Locale.countEcarts(report)).to.equal(0)
		end)

		it("aucun texte anglais n'est vide", function()
			for key, text in StringsEn do
				expect(key).to.be.ok()
				expect(#text).to.be.greaterThan(0)
			end
			for key, text in MarketStringsEn do
				expect(key).to.be.ok()
				expect(#text).to.be.greaterThan(0)
			end
		end)

		it("donne le texte anglais d'une clé réelle quand la langue est en", function()
			local tables = { fr = { stat_Force = "Force" }, en = StringsEn }
			expect(Locale.get(tables, "en", "stat_Force")).to.equal("Strength")
		end)

		it("garde les noms propres du monde en français dans la table anglaise", function()
			expect(StringsEn.intro_speaker).to.equal("Gélatin")
			expect(MarketStringsEn.city_brechemoulin).to.equal("Brèchemoulin")
		end)

		it("exclut de la comparaison de format uniquement les clés connues", function()
			local exceptions = Locale.FORMAT_EXCEPTIONS
			expect(exceptions.forge_failure_lose).to.equal(true)
			expect(exceptions.stat_Force).never.to.be.ok()
		end)
	end)

	describe("Locale.SUPPORTED et Locale.isSupported : langues affichables", function()
		it("prend en charge le français et l'anglais, dans cet ordre", function()
			expect(Locale.SUPPORTED[1]).to.equal("fr")
			expect(Locale.SUPPORTED[2]).to.equal("en")
			expect(#Locale.SUPPORTED).to.equal(2)
		end)

		it("accepte les langues prises en charge, sans tenir compte de la casse", function()
			expect(Locale.isSupported("fr")).to.equal(true)
			expect(Locale.isSupported("en")).to.equal(true)
			expect(Locale.isSupported("EN")).to.equal(true)
			expect(Locale.isSupported("Fr")).to.equal(true)
		end)

		it("refuse une langue non prise en charge ou vide", function()
			expect(Locale.isSupported("de")).to.equal(false)
			expect(Locale.isSupported("")).to.equal(false)
			expect(Locale.isSupported("en_us")).to.equal(false)
		end)

		it("donne le même résultat à chaque appel", function()
			expect(Locale.isSupported("en")).to.equal(Locale.isSupported("en"))
			expect(Locale.isSupported("de")).to.equal(Locale.isSupported("de"))
		end)
	end)
end
