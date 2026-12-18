--!nocheck
-- Test statique du câblage : lit les points d'entrée et les remotes du dépôt, sans lancer Roblox.
-- Ne tourne que sous Lune (accès disque). Sous Studio, le test ne fait rien.
-- La logique vit dans tools/lune/check_wiring.luau ; ce fichier vérifie à la fois le dépôt réel et
-- le comportement de chaque règle sur des entrées fabriquées, pour prouver qu'elle détecte bien une faute.
return function()
	if game ~= nil then
		return
	end
	local Wiring = (require :: any)("../tools/lune/check_wiring")

	-- Analyse du dépôt : calculée une fois, partagée par les tests de cette section.
	local report = Wiring.audit()

	local function messagesFor(rule: string): string
		local lines = {}
		for _, problem in report.problems do
			if problem.rule == rule then
				table.insert(lines, problem.message)
			end
		end
		return table.concat(lines, "\n")
	end

	describe("câblage du dépôt réel", function()
		it(
			"trouve un nombre plausible de require(script...) dans les deux points d'entrée",
			function()
				expect(report.counts.requires).to.be.greaterThan(60)
			end
		)

		it("(a) chaque require(script...) pointe vers un fichier existant", function()
			expect(messagesFor("a")).to.equal("")
		end)

		it(
			"(b) remotes : chaque builder déclaré existe, et aucun ne manque dans la liste",
			function()
				expect(report.counts.remotes).to.be.greaterThan(5)
				expect(messagesFor("b")).to.equal("")
			end
		)

		it("(c) chaque drapeau utilisé existe dans ServerConfig.features", function()
			expect(report.counts.flags).to.be.greaterThan(20)
			expect(messagesFor("c")).to.equal("")
		end)

		it("(d) chaque module démarré définit une fonction start", function()
			expect(report.counts.starts).to.be.greaterThan(20)
			expect(messagesFor("d")).to.equal("")
		end)

		it("(e) aucun fichier de src/ n'est vide ni ne contient de motif de secret", function()
			expect(report.counts.files).to.be.greaterThan(100)
			expect(messagesFor("e")).to.equal("")
		end)
	end)

	describe("règles sur entrées fabriquées", function()
		it("(a) détecte un require(script.services.X) sans fichier correspondant", function()
			local text =
				"local A = require(script.services.Present)\nlocal B = require(script.services.Absent)"
			local exists = function(path: string): boolean
				return path == "src/server/services/Present.lua"
			end
			local messages = Wiring.missingScriptRequires("E", "server", text, exists)
			expect(#messages).to.equal(1)
			expect(string.find(messages[1], "E:2", 1, true)).to.be.ok()
		end)

		it(
			"(a) résout les sous-dossiers : controllers.combat.X vers src/<côté>/controllers/combat/X.lua",
			function()
				expect(Wiring.sourcePathOf("client", "controllers.combat.CombatController")).to.equal(
					"src/client/controllers/combat/CombatController.lua"
				)
			end
		)

		it("(b) signale un remote déclaré sans fichier builder", function()
			local extra =
				'local b = {\n\trequire("./remotes/Social") :: any,\n\trequire("./remotes/Manquant") :: any,\n}'
			local messages = Wiring.remoteProblems(extra, { "src/shared/data/remotes/Social.lua" })
			expect(#messages).to.equal(1)
			expect(string.find(messages[1], "Manquant", 1, true)).to.be.ok()
		end)

		it("(b) signale un builder présent mais jamais référencé", function()
			local extra = 'local b = { require("./remotes/Social") :: any }'
			local messages = Wiring.remoteProblems(extra, {
				"src/shared/data/remotes/Social.lua",
				"src/shared/data/remotes/Oublie.lua",
			})
			expect(#messages).to.equal(1)
			expect(string.find(messages[1], "Oublie", 1, true)).to.be.ok()
		end)

		it("(c) lit les clés de ServerConfig.features et ignore les lignes commentées", function()
			local config = table.concat({
				"local ServerConfig = {",
				"\tfeatures = {",
				"\t\tcliffWalls = true, -- commentaire",
				"\t\t-- lootTuning = false,",
				"\t\tsocial = false,",
				"\t},",
				'\tkickMessages = { sessionEnded = "x" },',
				"}",
			}, "\n")
			local keys = Wiring.featureKeys(config)
			expect(keys.cliffWalls).to.be.ok()
			expect(keys.social).to.be.ok()
			expect(keys.lootTuning).to.equal(nil)
			expect(keys.kickMessages).to.equal(nil)
		end)

		it(
			"(c) reconnaît startFeature, startOptional et les lectures directes du drapeau",
			function()
				local text = table.concat({
					'startFeature("social", "PartyService", function()',
					'startOptional("music", "MusicController", function()',
					"if ServerConfig.features.rewards then",
				}, "\n")
				local uses = Wiring.flagUses(text)
				expect(#uses).to.equal(3)
				expect(uses[1].kind).to.equal("startFeature")
				expect(uses[1].name).to.equal("PartyService")
				expect(uses[2].kind).to.equal("startOptional")
				expect(uses[3].flag).to.equal("rewards")
			end
		)

		it("(c) signale un drapeau absent de ServerConfig", function()
			local uses = Wiring.flagUses('startFeature("fantome", "XService", function()')
			local messages = Wiring.flagProblems("E", uses, { social = true })
			expect(#messages).to.equal(1)
			expect(string.find(messages[1], "fantome", 1, true)).to.be.ok()
		end)

		it("(d) repère X.start(...) mais pas loader().start()", function()
			local names = Wiring.startedModules(
				"PurchaseService.start({\nreturn loader().start()\nNpcService.start()"
			)
			expect(names.PurchaseService).to.be.ok()
			expect(names.NpcService).to.be.ok()
			expect(names.loader).to.equal(nil)
		end)

		it("(d) définit « function X.start » en excluant les noms qui le contiennent", function()
			local source = "function FooBar.start()\nend\nfunction Foo.start(opts)\nend"
			expect(Wiring.definesStart(source, "Foo")).to.be.ok()
			expect(Wiring.definesStart("function FooBar.start()", "Foo")).to.equal(false)
		end)

		it(
			"(e) signale une clé collée et ignore les alphabets base64 et les identifiants courts",
			function()
				local key = "Xk3pQz9LmR7vBn2TcW8yHd4JfGa6Ue1SoIrPl0NtZbYq"
				local alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
				local text = 'local a = "'
					.. key
					.. '"\nlocal b = "'
					.. alphabet
					.. '"\nlocal ServerConfig = 1'
				local hits = Wiring.secretLikeTokens(text)
				expect(#hits).to.equal(1)
				expect(hits[1].line).to.equal(1)
			end
		)

		it("(e) détecte un fichier vide ou ne contenant que des espaces", function()
			expect(Wiring.isBlank("  \n\t\n")).to.be.ok()
			expect(Wiring.isBlank("return {}")).to.equal(false)
		end)
	end)
end
