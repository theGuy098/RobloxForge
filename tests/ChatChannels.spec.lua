--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local ChatChannels = Loader.load("logic", "ChatChannels")

local function message(text, sentAt, extra)
	local m = { senderId = 1, text = text, sentAt = sentAt or 0 }
	for key, value in extra or {} do
		m[key] = value
	end
	return m
end

-- Destinataires de test : position (distance), groupe, guilde, et blocages éventuels.
local function crowd()
	return {
		{ userId = 2, distance = 10, groupId = "G1", guildId = "L1" },
		{ userId = 3, distance = 120, groupId = "G1", guildId = "L2" },
		{ userId = 4, distance = 121, groupId = "G2", guildId = "L1" },
		{ userId = 5, groupId = nil, guildId = nil },
		{ userId = 6, distance = 50, groupId = "G2", guildId = "L2" },
	}
end

local function has(list, value)
	for _, item in list do
		if item == value then
			return true
		end
	end
	return false
end

return function()
	describe("normalisation", function()
		it("réduit les espaces multiples à un seul", function()
			expect(ChatChannels.normalize("bonjour    tout   le   monde")).to.equal(
				"bonjour tout le monde"
			)
		end)

		it("coupe les espaces de début et de fin", function()
			expect(ChatChannels.normalize("   salut  ")).to.equal("salut")
		end)

		it("remplace tabulations et retours à la ligne par des espaces", function()
			expect(ChatChannels.normalize("a\tb\nc")).to.equal("a b c")
		end)

		it("retire les caractères de contrôle", function()
			expect(ChatChannels.normalize("a\1b")).to.equal("ab")
		end)

		it("rend vide un message fait uniquement d'espaces", function()
			expect(ChatChannels.normalize(" \t \n ")).to.equal("")
		end)
	end)

	describe("commandes", function()
		it("reconnaît /g comme canal de guilde", function()
			local channel, body = ChatChannels.parse("/g on part ?")
			expect(channel).to.equal("guild")
			expect(body).to.equal(" on part ?")
		end)

		it("reconnaît /p comme canal de groupe", function()
			local channel = ChatChannels.parse("/p bonjour")
			expect(channel).to.equal("group")
		end)

		it("reconnaît /t comme canal commerce", function()
			local channel = ChatChannels.parse("/t vends fer")
			expect(channel).to.equal("trade")
		end)

		it("reconnaît /l comme canal local, même seule", function()
			local channel, body = ChatChannels.parse("/l")
			expect(channel).to.equal("local")
			expect(body).to.equal("")
		end)

		it("accepte une commande en majuscules", function()
			local channel = ChatChannels.parse("/G MAJ")
			expect(channel).to.equal("guild")
		end)

		it("ignore une commande inconnue et garde le texte", function()
			local channel, body = ChatChannels.parse("/z salut")
			expect(channel).to.equal(nil)
			expect(body).to.equal("/z salut")
		end)

		it("ne prend pas pour une commande un mot qui commence par une barre", function()
			local channel = ChatChannels.parse("/gg salut")
			expect(channel).to.equal(nil)
		end)
	end)

	describe("canal local", function()
		it("livre aux joueurs à 120 studs ou moins, sans l'émetteur", function()
			local delivered, reason =
				ChatChannels.route(message("salut"), ChatChannels.newState(0), crowd())
			expect(reason).to.equal(nil)
			expect(has(delivered, 2)).to.equal(true)
			expect(has(delivered, 3)).to.equal(true)
			expect(has(delivered, 1)).to.equal(false)
		end)

		it("n'envoie pas au-delà de 120 studs", function()
			local delivered =
				ChatChannels.route(message("salut"), ChatChannels.newState(0), crowd())
			expect(has(delivered, 4)).to.equal(false)
		end)

		it("ignore un joueur dont la distance est inconnue", function()
			local delivered =
				ChatChannels.route(message("salut"), ChatChannels.newState(0), crowd())
			expect(has(delivered, 5)).to.equal(false)
		end)

		it("exclut un destinataire qui a bloqué l'émetteur", function()
			local recipients = crowd()
			recipients[1].blockList = { [1] = true }
			local delivered =
				ChatChannels.route(message("salut"), ChatChannels.newState(0), recipients)
			expect(has(delivered, 2)).to.equal(false)
		end)
	end)

	describe("canal groupe", function()
		it("livre uniquement aux membres du même groupe", function()
			local m = message("/p en route", 0, { groupId = "G1" })
			local delivered = ChatChannels.route(m, ChatChannels.newState(0), crowd())
			expect(has(delivered, 2)).to.equal(true)
			expect(has(delivered, 3)).to.equal(true)
			expect(has(delivered, 6)).to.equal(false)
		end)

		it("refuse le message sans groupe", function()
			local _, reason =
				ChatChannels.route(message("/p salut"), ChatChannels.newState(0), crowd())
			expect(reason).to.equal("pas de groupe")
		end)
	end)

	describe("canal guilde", function()
		it("livre uniquement aux membres de la même guilde", function()
			local m = message("/g réunion", 0, { guildId = "L1" })
			local delivered = ChatChannels.route(m, ChatChannels.newState(0), crowd())
			expect(has(delivered, 2)).to.equal(true)
			expect(has(delivered, 4)).to.equal(true)
			expect(has(delivered, 3)).to.equal(false)
		end)

		it("refuse le message sans guilde", function()
			local _, reason =
				ChatChannels.route(message("/g salut"), ChatChannels.newState(0), crowd())
			expect(reason).to.equal("pas de guilde")
		end)
	end)

	describe("canal commerce et système", function()
		it("livre le commerce à tout le serveur, sans tenir compte de la distance", function()
			local delivered =
				ChatChannels.route(message("/t vends fer"), ChatChannels.newState(0), crowd())
			expect(has(delivered, 4)).to.equal(true)
			expect(has(delivered, 5)).to.equal(true)
		end)

		it(
			"atteint tous les joueurs connectés avec le canal système, sans distance ni groupe",
			function()
				local announcement = { senderId = 0, text = "maintenance", sentAt = 0 }
				expect(ChatChannels.reaches("system", announcement, { userId = 2, distance = 1 })).to.equal(
					true
				)
				expect(ChatChannels.reaches("system", announcement, { userId = 3, distance = 999 })).to.equal(
					true
				)
				expect(ChatChannels.reaches("system", announcement, { userId = 5 })).to.equal(true)
			end
		)

		it(
			"n'atteint pas le canal système par un message de joueur qui n'a pas de commande",
			function()
				-- Le texte d'un joueur part toujours sur le canal local : « système » n'est jamais atteint.
				local delivered =
					ChatChannels.route(message("/s annonce"), ChatChannels.newState(0), crowd())
				expect(has(delivered, 5)).to.equal(false)
			end
		)

		it("n'offre aucune commande vers le canal système", function()
			-- « /s » n'est pas une commande : le texte part sur le canal local, jamais sur « système ».
			local delivered, reason =
				ChatChannels.route(message("/s annonce"), ChatChannels.newState(0), crowd())
			expect(reason).to.equal(nil)
			expect(has(delivered, 2)).to.equal(true)
			-- Le destinataire 5 n'a pas de distance : un message diffusé à tout le serveur l'aurait reçu.
			expect(has(delivered, 5)).to.equal(false)
		end)
	end)

	describe("longueur", function()
		it("refuse un message vide", function()
			local _, reason = ChatChannels.route(message("   "), ChatChannels.newState(0), crowd())
			expect(reason).to.equal("message vide")
		end)

		it("accepte exactement 200 caractères et refuse le 201e", function()
			local ok =
				ChatChannels.route(message(string.rep("a", 200)), ChatChannels.newState(0), crowd())
			local _, reason =
				ChatChannels.route(message(string.rep("a", 201)), ChatChannels.newState(0), crowd())
			expect(ok).to.be.ok()
			expect(reason).to.equal("message trop long")
		end)

		it("compte les caractères accentués pour un seul caractère chacun", function()
			local _, reason = ChatChannels.route(
				message(string.rep("é", 200)),
				ChatChannels.newState(0),
				crowd()
			)
			expect(reason).to.equal(nil)
		end)

		it("ne compte pas les espaces superflus dans la longueur", function()
			local _, reason = ChatChannels.route(
				message("  " .. string.rep("a", 200) .. "   "),
				ChatChannels.newState(0),
				crowd()
			)
			expect(reason).to.equal(nil)
		end)
	end)

	describe("cadence", function()
		it("autorise une rafale de 4 messages puis refuse le 5e", function()
			local state = ChatChannels.newState(0)
			local reason
			for index = 1, 4 do
				_, reason, state = ChatChannels.route(message("msg " .. index, 0), state, crowd())
				expect(reason).to.equal(nil)
			end
			_, reason, state = ChatChannels.route(message("msg 5", 0), state, crowd())
			expect(reason).to.equal("envoi trop rapide")
		end)

		it(
			"autorise un message 1,5 s après le précédent quand la rafale est épuisée",
			function()
				local state = ChatChannels.newState(0)
				for index = 1, 4 do
					_, _, state = ChatChannels.route(message("msg " .. index, 0), state, crowd())
				end
				local _, reason = ChatChannels.route(message("encore", 1.5), state, crowd())
				expect(reason).to.equal(nil)
			end
		)

		it("ne consomme pas de jeton pour un refus de cadence", function()
			local state = ChatChannels.newState(0)
			for index = 1, 4 do
				_, _, state = ChatChannels.route(message("msg " .. index, 0), state, crowd())
			end
			_, _, state = ChatChannels.route(message("trop tôt", 0.5), state, crowd())
			local _, reason = ChatChannels.route(message("encore", 2), state, crowd())
			expect(reason).to.equal(nil)
		end)

		it("ne modifie jamais l'état reçu", function()
			local state = ChatChannels.newState(0)
			local before = state.tokens
			ChatChannels.route(message("salut", 0), state, crowd())
			expect(state.tokens).to.equal(before)
		end)
	end)

	describe("anti-spam et mute", function()
		it("refuse le troisième message identique d'affilée et met en sourdine", function()
			local state = ChatChannels.newState(0)
			local reason
			_, reason, state = ChatChannels.route(message("ola", 0), state, crowd())
			_, reason, state = ChatChannels.route(message("ola", 0), state, crowd())
			_, reason, state = ChatChannels.route(message("ola", 0), state, crowd())
			expect(string.find(reason, "répétés", 1, true)).to.be.ok()
			expect(state.mutedUntil).to.equal(30)
		end)

		it("refuse tout message pendant le mute", function()
			local state = ChatChannels.newState(0)
			for _ = 1, 3 do
				_, _, state = ChatChannels.route(message("ola", 0), state, crowd())
			end
			local _, reason = ChatChannels.route(message("autre", 10), state, crowd())
			expect(reason).to.equal("muet temporairement")
		end)

		it("autorise de nouveau les messages après le mute", function()
			local state = ChatChannels.newState(0)
			for _ = 1, 3 do
				_, _, state = ChatChannels.route(message("ola", 0), state, crowd())
			end
			local _, reason = ChatChannels.route(message("retour", 30), state, crowd())
			expect(reason).to.equal(nil)
		end)

		it("remet le compteur à zéro quand le message change", function()
			local state = ChatChannels.newState(0)
			_, _, state = ChatChannels.route(message("ola", 0), state, crowd())
			_, _, state = ChatChannels.route(message("ola", 0), state, crowd())
			_, _, state = ChatChannels.route(message("autre", 0), state, crowd())
			local _, reason = ChatChannels.route(message("ola", 0), state, crowd())
			expect(reason).to.equal(nil)
		end)

		it("considère « Ola » et « ola » comme le même message", function()
			local state = ChatChannels.newState(0)
			_, _, state = ChatChannels.route(message("Ola", 0), state, crowd())
			_, _, state = ChatChannels.route(message("ola", 0), state, crowd())
			local _, reason = ChatChannels.route(message("OLA", 0), state, crowd())
			expect(string.find(reason or "", "répétés", 1, true)).to.be.ok()
		end)
	end)

	describe("blocage et filtrage", function()
		it("ne bloque personne quand la liste est absente", function()
			expect(ChatChannels.isBlocked(nil, 1)).to.equal(false)
		end)

		it("bloque un identifiant présent dans la liste", function()
			expect(ChatChannels.isBlocked({ [7] = true }, 7)).to.equal(true)
			expect(ChatChannels.isBlocked({ [7] = true }, 8)).to.equal(false)
		end)

		it("exige toujours un filtrage serveur", function()
			expect(ChatChannels.needsFilter(message("salut"))).to.equal(true)
		end)

		it("rejette un message d'un émetteur invalide", function()
			local _, reason = ChatChannels.route(
				{ senderId = 0, text = "salut", sentAt = 0 },
				ChatChannels.newState(0),
				crowd()
			)
			expect(reason).to.equal("message invalide")
		end)
	end)
end
