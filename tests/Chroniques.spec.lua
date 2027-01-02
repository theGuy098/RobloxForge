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
				entries = function()
					return {}
				end,
			}
			local filtre = { refuse = false }
			local m = Faux.monde({})
			local boards = { docs = {}, writes = 0, guild = nil, now = 1800000000 }
			local store = {
				get = function(key)
					return true, boards.docs[key]
				end,
				update = function(key, transform)
					local doc = transform(boards.docs[key])
					if doc ~= nil then
						boards.docs[key] = doc
						boards.writes += 1
					end
					return true, boards.docs[key]
				end,
			}
			m.service("ChroniquesService").start({
				world = world,
				store = store,
				now = function()
					return boards.now
				end,
				guild = function()
					return boards.guild
				end,
				filter = function(text)
					return if filtre.refuse then "####" else text
				end,
			})
			run(m, stored, filtre, boards)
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

		it("boss : jamais rencontré, rien ne part ; vaincu, le premier est noté", function()
			local function boss(view)
				local found = {}
				for _, fait in view.server do
					if fait.kind == "boss" then
						table.insert(found, fait)
					end
				end
				return found
			end
			expect(#boss(Logic.view({ level = 1 }, function() end))).to.equal(0)
			essai(function(m, stored)
				local profile = Faux.profil(1)
				profile.storyFlags = { boss_vieux_crabe_roi = "0" }
				local a = m.joueur(1, profile, 0, 0, 0)
				local seen = boss(m.appelle(a, "ChroniquesEtat").vue)
				expect(#seen).to.equal(1)
				expect(seen[1].name).to.equal(nil)
				profile.storyFlags.boss_vieux_crabe_roi = "2"
				seen = boss(m.appelle(a, "ChroniquesEtat").vue)
				expect(seen[1].name).to.equal(a.DisplayName)
				expect(stored.boss_vieux_crabe_roi).to.be.ok()
			end)
		end)

		it("classements : écrits seulement quand ils changent, et pas à chaque minute", function()
			essai(function(m, _, _, boards)
				local profile = Faux.profil(1)
				profile.forgeLevel, profile.forgeXp = 20, 5
				profile.items = {
					x = {
						defId = "epees_001",
						givenName = "Aube",
						history = { "forge|1|A", "boss|2|b", "nom|3|Aube" },
					},
				}
				boards.guild = { id = "g1", name = "Les Braises", xp = 900 }
				local a = m.joueur(1, profile, 0, 0, 0)
				local records = m.appelle(a, "ChroniquesEtat").vue.records
				expect(records.forge.level).to.equal(20)
				expect(records.guilde.n).to.equal("Les Braises")
				expect(records.objet.g).to.equal("Aube")
				local writes = boards.writes
				expect(writes).to.equal(3)
				m.appelle(a, "ChroniquesEtat")
				profile.forgeXp = 50
				m.appelle(a, "ChroniquesEtat")
				expect(boards.writes).to.equal(writes)
				boards.now += Data.rewriteSeconds + 1
				m.appelle(a, "ChroniquesEtat")
				expect(boards.writes).to.equal(writes + 1)
				-- Un forgeron moins avancé ne touche à rien.
				local other = Faux.profil(2)
				other.forgeLevel = 12
				local b = m.joueur(2, other, 0, 0, 0)
				boards.guild = nil
				m.appelle(b, "ChroniquesEtat")
				expect(boards.writes).to.equal(writes + 1)
			end)
		end)
	end)
end
