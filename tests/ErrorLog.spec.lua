--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local ErrorLog = Loader.load("logic", "ErrorLog")

local T0 = 1_000_000

return function()
	describe("ErrorLog", function()
		it("renvoie un identifiant pour une nouvelle erreur", function()
			local log = ErrorLog.new(10)
			local id = log:record("server", "Clé absente", nil, T0)
			expect(id).to.be.ok()
			expect(log:summary(5)[1].id).to.equal(id)
		end)

		it("refuse une source inconnue ou une horloge invalide", function()
			local log = ErrorLog.new(10)
			expect(log:record("joueur", "x", nil, T0)).to.equal(nil)
			expect(log:record("server", "x", nil, 0 / 0)).to.equal(nil)
			expect(log:record("server", "x", nil, -1)).to.equal(nil)
			expect(log:record("server", "x", nil, math.huge)).to.equal(nil)
			expect(log:record("server", "x", nil, "midi")).to.equal(nil)
			expect(#log:summary(10)).to.equal(0)
		end)

		it("dédoublonne une même erreur et compte ses occurrences", function()
			local log = ErrorLog.new(10)
			local first = log:record("server", "Échec du remote", nil, T0)
			local second = log:record("server", "Échec du remote", nil, T0 + 5)
			expect(second).to.equal(first)
			local top = log:summary(1)[1]
			expect(top.count).to.equal(2)
			expect(top.firstSeen).to.equal(T0)
			expect(top.lastSeen).to.equal(T0 + 5)
		end)

		it("normalise les nombres : deux valeurs différentes forment une seule erreur", function()
			local log = ErrorLog.new(10)
			local a = log:record("server", "PV insuffisants : 12", nil, T0)
			local b = log:record("server", "PV insuffisants : 47", nil, T0 + 1)
			expect(b).to.equal(a)
			expect(log:summary(1)[1].count).to.equal(2)
		end)

		it("normalise les adresses mémoire en X", function()
			local log = ErrorLog.new(10)
			local a = log:record("client", "table: 0x1A2B3C", nil, T0)
			local b = log:record("client", "table: 0xFF", nil, T0 + 1)
			expect(b).to.equal(a)
		end)

		it(
			"conserve les chemins d'instance : des parties numérotées restent distinctes",
			function()
				local log = ErrorLog.new(10)
				local a = log:record("server", "Workspace.Monster_12 introuvable", nil, T0)
				local b = log:record("server", "Workspace.Monster_13 introuvable", nil, T0)
				local c = log:record("server", "Workspace.Map.Part3 introuvable", nil, T0)
				expect(a).to.never.equal(b)
				expect(a).to.never.equal(c)
			end
		)

		it("sépare une même erreur venant du serveur et du client", function()
			local log = ErrorLog.new(10)
			local server = log:record("server", "Même texte", nil, T0)
			local client = log:record("client", "Même texte", nil, T0)
			expect(server).to.never.equal(client)
		end)

		it("tronque le message à 300 caractères, points de suspension compris", function()
			local log = ErrorLog.new(10)
			log:record("server", string.rep("é", 400), nil, T0)
			local message = log:summary(1)[1].message
			expect(utf8.len(message)).to.equal(300)
			expect(string.sub(message, -3)).to.equal("...")
		end)

		it("tronque la trace à 800 caractères", function()
			local log = ErrorLog.new(10)
			log:record("server", "avec trace", string.rep("a", 1000), T0)
			expect(utf8.len(log:summary(1)[1].trace)).to.equal(800)
		end)

		it("garde une trace vide quand elle n'est pas une chaîne", function()
			local log = ErrorLog.new(10)
			log:record("server", "sans trace", { "pas", "du", "texte" }, T0)
			expect(log:summary(1)[1].trace).to.equal("")
		end)

		it("remplace un message vide ou non textuel par un libellé", function()
			local log = ErrorLog.new(10)
			log:record("server", "", nil, T0)
			log:record("server", 42, nil, T0)
			local messages = {}
			for _, entry in log:summary(10) do
				table.insert(messages, entry.message)
			end
			expect(table.find(messages, "<message vide>")).to.be.ok()
			expect(table.find(messages, "<message non textuel>")).to.be.ok()
		end)

		it("limite à 20 nouveaux messages distincts par minute", function()
			local log = ErrorLog.new(100)
			for i = 1, 20 do
				expect(log:record("client", "erreur distincte " .. string.rep("x", i), nil, T0)).to.be.ok()
			end
			expect(log:record("client", "erreur de trop", nil, T0)).to.equal(nil)
			expect(log:dropped()).to.equal(1)
		end)

		it(
			"compte toujours les répétitions d'une erreur connue, même au-delà de la limite",
			function()
				local log = ErrorLog.new(100)
				local known = log:record("server", "connue", nil, T0)
				for i = 1, 19 do
					log:record("client", "remplissage " .. string.rep("y", i), nil, T0)
				end
				expect(log:record("server", "connue", nil, T0 + 1)).to.equal(known)
				expect(log:summary(1)[1].count).to.equal(2)
			end
		)

		it("rouvre la limite de débit une minute plus tard", function()
			local log = ErrorLog.new(100)
			for i = 1, 20 do
				log:record("client", "salve " .. string.rep("z", i), nil, T0)
			end
			expect(log:record("client", "après la salve", nil, T0 + 30)).to.equal(nil)
			expect(log:record("client", "après la salve", nil, T0 + 60)).to.be.ok()
		end)

		it("recycle l'emplacement le plus ancien quand le tampon est plein", function()
			local log = ErrorLog.new(3)
			log:record("server", "premier", nil, T0)
			log:record("server", "deuxième", nil, T0)
			log:record("server", "troisième", nil, T0)
			log:record("server", "quatrième", nil, T0)
			local messages = {}
			for _, entry in log:summary(10) do
				table.insert(messages, entry.message)
			end
			expect(#messages).to.equal(3)
			expect(table.find(messages, "premier")).to.equal(nil)
			expect(table.find(messages, "quatrième")).to.be.ok()
		end)

		it("ne fait pas remonter une horloge reculée dans lastSeen", function()
			local log = ErrorLog.new(10)
			log:record("server", "horloge", nil, T0 + 100)
			log:record("server", "horloge", nil, T0)
			expect(log:summary(1)[1].lastSeen).to.equal(T0 + 100)
		end)

		it("trie summary par nombre d'occurrences et renvoie des copies", function()
			local log = ErrorLog.new(10)
			log:record("server", "rare", nil, T0)
			log:record("server", "fréquente", nil, T0)
			log:record("server", "fréquente", nil, T0)
			local top = log:summary(1)
			expect(#top).to.equal(1)
			expect(top[1].message).to.equal("fréquente")
			top[1].count = 999
			expect(log:summary(1)[1].count).to.equal(2)
		end)

		it("fait respecter topN, y compris 0 et les valeurs invalides", function()
			local log = ErrorLog.new(10)
			log:record("server", "a", nil, T0)
			log:record("server", "b", nil, T0)
			expect(#log:summary(1)).to.equal(1)
			expect(#log:summary(0)).to.equal(0)
			expect(#log:summary(0 / 0)).to.equal(0)
			expect(#log:summary(50)).to.equal(2)
		end)

		it("borne la capacité entre 1 et 1000, et utilise 100 par défaut", function()
			expect(ErrorLog.new(0).capacity).to.equal(1)
			expect(ErrorLog.new(5000).capacity).to.equal(1000)
			expect(ErrorLog.new().capacity).to.equal(100)
			expect(ErrorLog.new(0 / 0).capacity).to.equal(100)
		end)

		it("sérialise au plus 50 entrées, les plus fréquentes d'abord", function()
			local log = ErrorLog.new(100)
			for i = 1, 60 do
				-- Une erreur par minute : la limite de débit ne s'applique pas à ce scénario.
				log:record("server", "erreur numéro " .. string.rep("w", i), nil, T0 + i * 60)
			end
			local data = log:serialize()
			expect(#data).to.equal(50)
			expect(data[1].count).to.equal(1)
			expect(data[1].source).to.equal("server")
		end)

		it(
			"restaure un journal depuis sa sérialisation et ignore les entrées malformées",
			function()
				local log = ErrorLog.new(10)
				log:record("client", "Module introuvable", "trace", T0)
				log:record("client", "Module introuvable", "trace", T0 + 1)
				local data = log:serialize()
				table.insert(data, {
					source = "inconnu",
					message = "x",
					trace = "",
					count = 1,
					firstSeen = T0,
					lastSeen = T0,
				})
				table.insert(data, {
					source = "server",
					message = "",
					trace = "",
					count = 1,
					firstSeen = T0,
					lastSeen = T0,
				})
				table.insert(data, {
					source = "server",
					message = "x",
					trace = "",
					count = 0.5,
					firstSeen = T0,
					lastSeen = T0,
				})
				table.insert(data, "pas une table")

				local restored = ErrorLog.deserialize(data, 10)
				local top = restored:summary(10)
				expect(#top).to.equal(1)
				expect(top[1].message).to.equal("Module introuvable")
				expect(top[1].count).to.equal(2)
				expect(top[1].trace).to.equal("trace")
			end
		)

		it("dédoublonne une erreur restaurée lorsqu'elle se reproduit", function()
			local original = ErrorLog.new(10)
			local id = original:record("server", "Restauré : 3 fois", nil, T0)
			local restored = ErrorLog.deserialize(original:serialize(), 10)
			expect(restored:record("server", "Restauré : 9 fois", nil, T0 + 1)).to.be.ok()
			expect(restored:summary(1)[1].count).to.equal(2)
			-- Les identifiants sont propres à chaque journal : seule la signature compte.
			expect(id).to.be.ok()
		end)

		it("renvoie un journal vide quand la donnée restaurée n'est pas une liste", function()
			expect(#ErrorLog.deserialize("corrompu"):summary(10)).to.equal(0)
			expect(#ErrorLog.deserialize(nil):summary(10)).to.equal(0)
		end)

		it("corrige une fin antérieure au début à la restauration", function()
			local data = {
				{
					source = "server",
					message = "chronologie",
					trace = "",
					count = 3,
					firstSeen = T0 + 10,
					lastSeen = T0,
				},
			}
			local top = ErrorLog.deserialize(data, 10):summary(1)[1]
			expect(top.lastSeen).to.equal(T0 + 10)
		end)

		it("est déterministe : mêmes appels, même journal", function()
			local function build(): { any }
				local log = ErrorLog.new(10)
				log:record("server", "même", nil, T0)
				log:record("client", "autre : 7", nil, T0 + 2)
				log:record("client", "autre : 8", nil, T0 + 3)
				return log:serialize()
			end
			expect(#build()).to.equal(2)
			expect(build()[1].message).to.equal(build()[1].message)
			expect(build()[1].count).to.equal(build()[1].count)
		end)
	end)
end
