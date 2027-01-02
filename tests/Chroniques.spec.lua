--!nocheck
-- Salle des Chroniques : la logique, puis le vrai ChroniquesService avec un état du monde en mémoire.
return function()
	if game ~= nil then
		return
	end
	local fs = require("@lune/fs")
	local Faux = (require :: any)("./support/FauxServeur")
	local ServerConfig = require("../src/shared/data/ServerConfig")
	local Data = require("../src/shared/data/ChroniquesData")
	local Logic = require("../src/shared/logic/Chroniques")
	local Validators = require("../src/shared/logic/Validators")
	local definitions = require("../src/shared/data/remotes/Chroniques")(Validators)
	local Textes = require("../src/shared/data/textes/Chroniques")

	local function essai(run)
		local features = ServerConfig.features :: any
		local before = features.chroniques
		features.chroniques = true
		local ok, err = pcall(function()
			local stored = {}
			local world = {
				once = function(_, id)
					return stored[id]
				end,
				setOnce = function(_, id, value)
					if stored[id] ~= nil then
						return false
					end
					stored[id] = value
					return true
				end,
				refresh = function() end,
				flush = function() end,
			}
			local filtre = { refuse = false }
			local m = Faux.monde({})
			m.service("ChroniquesService").start({
				world = world,
				filter = function(text)
					return if filtre.refuse then "####" else text
				end,
			})
			run(m, stored, filtre)
		end)
		features.chroniques = before
		assert(ok, tostring(err))
	end

	local function finir(profile, quest)
		profile.mainQuest = profile.mainQuest or { index = 1, count = 0, done = {} }
		profile.mainQuest.done[quest] = true
	end

	describe("Chroniques", function()
		it(
			"textes dans les deux langues ; chaque quête finale existe et ferme son chapitre",
			function()
				for key in Textes.fr do
					expect(Textes.en[key]).to.be.ok()
				end
				expect(#definitions).to.equal(1)
				local sources = fs.readFile("src/shared/data/histoire/Chapitre1.lua")
				for chapter = 2, 8 do
					sources ..= fs.readFile(`src/server/histoire/Chapitre{chapter}.lua`)
				end
				for _, fait in Data.faits do
					if fait.kind == "chapitre" then
						expect(string.find(sources, `id = "{fait.quest}"`, 1, true)).to.be.ok()
						local nxt = string.format(
							"c%d_%02d",
							fait.value,
							tonumber(string.sub(fait.quest, 4)) + 1
						)
						expect(string.find(sources, `id = "{nxt}"`, 1, true)).to.equal(nil)
					end
				end
			end
		)

		it("un chapitre non fini reste scellé : ni numéro ni nom", function()
			local view = Logic.view({ level = 60 }, function()
				return { n = "Quelqu'un", j = 20000 }
			end)
			local hidden, shown = 0, 0
			for _, fait in view.server do
				if fait.hidden then
					hidden += 1
					expect(fait.name).to.equal(nil)
					expect(fait.value).to.equal(nil)
					expect(fait.id).to.equal(nil)
				else
					shown += 1
				end
			end
			expect(hidden).to.equal(8)
			expect(shown).to.equal(4)
			expect(#view.mine).to.equal(1)
		end)

		it("le premier reste ; un nom refusé par le filtre n'est pas écrit", function()
			essai(function(m, stored, filtre)
				local first = Faux.profil(1)
				finir(first, "c1_08")
				local a = m.joueur(1, first, 0, 0, 0)
				a.DisplayName = "Aline"
				filtre.refuse = true
				m.appelle(a, "ChroniquesEtat")
				expect(stored.chapitre_1).to.equal(nil)
				filtre.refuse = false
				local answer = m.appelle(a, "ChroniquesEtat")
				expect(stored.chapitre_1.n).to.equal("Aline")
				expect(answer.vue.server[1].name).to.equal("Aline")
				local second = Faux.profil(2)
				finir(second, "c1_08")
				local b = m.joueur(2, second, 0, 0, 0)
				b.DisplayName = "Bo"
				expect(m.appelle(b, "ChroniquesEtat").vue.server[1].name).to.equal("Aline")
			end)
		end)
	end)
end
