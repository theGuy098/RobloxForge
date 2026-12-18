--!nocheck
-- Vérifications statiques des remotes déclarés pour les services récents (groupes, chat, tutoriel, quêtes,
-- récompenses, cinématiques, dialogues, boss). Elles ne prouvent ni la logique des services ni la cadence
-- réelle sous charge : elles garantissent seulement que chaque entrée client est bornée et validée.

local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Validators = Loader.load("logic", "Validators")
local DialogueTree = Loader.load("logic", "DialogueTree")
local RemoteDefinitions = Loader.load("data", "RemoteDefinitions")
local PlayerDefaults = Loader.load("data", "PlayerDefaults")
local SocialConfig = Loader.load("data", "SocialConfig")
local CinematicData = Loader.load("data", "CinematicData")

-- Liste complète, construite comme au démarrage : les modules de data/remotes sont inclus via RemoteDefinitionsExtra.
local definitions =
	RemoteDefinitions.build(Validators, PlayerDefaults.statNames, PlayerDefaults.classIds)

-- Longueur qui doit être refusée par toute chaîne déclarée : bien au-delà des bornes de chat (800 octets)
-- et des identifiants (64 caractères).
local OVERSIZED_LENGTH = 10000

local function definitionNamed(name: string): any?
	for _, definition in definitions do
		if definition.name == name then
			return definition
		end
	end
	return nil
end

-- Remotes que le client peut envoyer au serveur (filtrés par RemoteGuard).
local function clientToServer(): { any }
	local list = {}
	for _, definition in definitions do
		if definition.kind == "event" or definition.kind == "function" then
			table.insert(list, definition)
		end
	end
	return list
end

-- Premier validateur d'un remote, ou erreur explicite si le remote n'existe pas.
local function validatorOf(name: string, position: number): any
	local definition = definitionNamed(name)
	assert(definition ~= nil, "remote absent : " .. name)
	return definition.args[position]
end

return function()
	describe("déclaration des remotes récents", function()
		it("déclare chaque remote des nouveaux services une seule fois", function()
			local seen: { [string]: number } = {}
			for _, definition in definitions do
				seen[definition.name] = (seen[definition.name] or 0) + 1
			end
			for name, count in seen do
				expect(count).to.equal(1)
				expect(name ~= "").to.equal(true)
			end
		end)

		it("expose les remotes de groupe, chat, tutoriel, quêtes et récompenses", function()
			local expected = {
				"PartyInvite",
				"PartyRespond",
				"PartyLeave",
				"PartyKick",
				"PartyState",
				"ChatSend",
				"ChatMessage",
				"TutorialSkip",
				"QuestTrack",
				"QuestState",
				"DailyRewardClaim",
				"DailyRewardState",
				"AchievementUnlocked",
				"AchievementProgress",
				"BossPhaseChanged",
				"BossTelegraph",
				"CinematicPlay",
				"CinematicSeen",
				"DialogueOpen",
				"DialogueChoose",
				"DialogueNode",
			}
			for _, name in expected do
				expect(definitionNamed(name) ~= nil).to.equal(true)
			end
		end)

		-- Correctif W15 (M6) : montures et maison doivent être déclarées, sinon leurs gestionnaires sont orphelins.
		it("déclare les remotes des montures et de la maison", function()
			local expected = {
				"MountSummon",
				"MountDismiss",
				"GliderToggle",
				"MountChanged",
				"HousePlace",
				"HouseRemove",
				"StorageDeposit",
				"StorageWithdraw",
				"HouseState",
			}
			for _, name in expected do
				expect(definitionNamed(name) ~= nil).to.equal(true)
			end
		end)

		it("donne à chaque remote un type connu et une cadence positive", function()
			for _, definition in definitions do
				local kindOk = definition.kind == "event"
					or definition.kind == "function"
					or definition.kind == "serverEvent"
				expect(kindOk).to.equal(true)
				expect(type(definition.rate.capacity)).to.equal("number")
				expect(type(definition.rate.refill)).to.equal("number")
				expect(definition.rate.capacity > 0).to.equal(true)
				expect(definition.rate.refill >= 0).to.equal(true)
			end
		end)

		it("ne déclare aucun argument pour un remote serveur vers client", function()
			for _, definition in definitions do
				if definition.kind == "serverEvent" then
					expect(#definition.args).to.equal(0)
				end
			end
		end)

		it(
			"donne un validateur fonctionnel à chaque argument d'un remote client vers serveur",
			function()
				for _, definition in clientToServer() do
					for position = 1, #definition.args do
						expect(type(definition.args[position])).to.equal("function")
					end
				end
			end
		)
	end)

	describe("bornes des entrées client", function()
		it("aucun validateur client vers serveur n'accepte une chaîne démesurée", function()
			local oversized = string.rep("a", OVERSIZED_LENGTH)
			for _, definition in clientToServer() do
				for position = 1, #definition.args do
					local ok = definition.args[position](oversized)
					expect(ok).to.equal(false)
				end
			end
		end)

		it("aucun validateur client vers serveur n'accepte une table", function()
			-- Exceptions volontaires : une liste d'objets vide est une offre légitime (« rien »), le serveur
			-- vérifie le reste (TradeOffer, position 1).
			local emptyTableAllowed = { TradeOffer = { [1] = true } }
			for _, definition in clientToServer() do
				for position = 1, #definition.args do
					local ok = definition.args[position]({})
					local allowed = emptyTableAllowed[definition.name] ~= nil
						and emptyTableAllowed[definition.name][position] == true
					expect(ok).to.equal(allowed)
				end
			end
		end)

		it(
			"ChatSend refuse un message vide et un message au-delà de la limite en octets",
			function()
				local validator = validatorOf("ChatSend", 1)
				-- Un caractère UTF-8 pèse jusqu'à 4 octets : la limite de SocialConfig est convertie en octets.
				local limit = SocialConfig.chat.maxLength * 4
				expect((validator("")) :: boolean).to.equal(false)
				expect((validator("a")) :: boolean).to.equal(true)
				expect((validator(string.rep("a", limit))) :: boolean).to.equal(true)
				expect((validator(string.rep("a", limit + 1))) :: boolean).to.equal(false)
			end
		)

		it(
			"QuestTrack accepte la chaîne vide (ne plus suivre) et refuse plus de 64 caractères",
			function()
				local validator = validatorOf("QuestTrack", 1)
				expect((validator("")) :: boolean).to.equal(true)
				expect((validator(string.rep("q", 64))) :: boolean).to.equal(true)
				expect((validator(string.rep("q", 65))) :: boolean).to.equal(false)
			end
		)

		it("TutorialSkip n'accepte que « step » ou « tutorial »", function()
			local validator = validatorOf("TutorialSkip", 1)
			expect((validator("step")) :: boolean).to.equal(true)
			expect((validator("tutorial")) :: boolean).to.equal(true)
			expect((validator("skip")) :: boolean).to.equal(false)
			expect((validator("")) :: boolean).to.equal(false)
		end)

		it("DialogueChoose borne l'index entre 0 et MAX_CHOICES", function()
			local validator = validatorOf("DialogueChoose", 1)
			local max = DialogueTree.MAX_CHOICES
			expect((validator(0)) :: boolean).to.equal(true)
			expect((validator(max)) :: boolean).to.equal(true)
			expect((validator(max + 1)) :: boolean).to.equal(false)
			expect((validator(-1)) :: boolean).to.equal(false)
			expect((validator(1.5)) :: boolean).to.equal(false)
		end)

		it("CinematicSeen n'accepte que l'identifiant d'une cinématique livrée", function()
			local validator = validatorOf("CinematicSeen", 1)
			expect((validator("identifiant_inconnu")) :: boolean).to.equal(false)
			expect((validator("")) :: boolean).to.equal(false)
			if #CinematicData.list > 0 then
				expect((validator(CinematicData.list[1].id)) :: boolean).to.equal(true)
			end
		end)

		it("PartyRespond n'accepte qu'un booléen", function()
			local validator = validatorOf("PartyRespond", 1)
			expect((validator(true)) :: boolean).to.equal(true)
			expect((validator(false)) :: boolean).to.equal(true)
			expect((validator("true")) :: boolean).to.equal(false)
			expect((validator(1)) :: boolean).to.equal(false)
		end)

		it(
			"PartyInvite et PartyKick n'acceptent qu'un identifiant utilisateur entier positif",
			function()
				for _, name in { "PartyInvite", "PartyKick" } do
					local validator = validatorOf(name, 1)
					expect((validator(1)) :: boolean).to.equal(true)
					expect((validator(0)) :: boolean).to.equal(false)
					expect((validator(-1)) :: boolean).to.equal(false)
					expect((validator(2.5)) :: boolean).to.equal(false)
					expect((validator("12")) :: boolean).to.equal(false)
				end
			end
		)

		it(
			"DailyRewardClaim n'a aucun argument : le montant et le jour sont décidés par le serveur",
			function()
				local definition = definitionNamed("DailyRewardClaim")
				expect(definition ~= nil).to.equal(true)
				expect(#definition.args).to.equal(0)
			end
		)
	end)
end
