--!nocheck
-- Cohérence des remotes déclarés dans src/shared/data/remotes/*.lua (un module par fonction, branchés
-- dans RemoteDefinitionsExtra). Ces tests attrapent un remote mal formé avant qu'il n'atteigne Studio :
-- nom en double, type inconnu, argument non validé, cadence nulle.
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Validators = Loader.load("logic", "Validators")
local RemoteDefinitions = Loader.load("data", "RemoteDefinitions")
local ProgressionData = Loader.load("data", "ProgressionData")
local PlayerDefaults = Loader.load("data", "PlayerDefaults")
local CinematicData = Loader.load("data", "CinematicData")

-- Modules « builder » de src/shared/data/remotes/, dans l'ordre de RemoteDefinitionsExtra.
local BUILDER_NAMES = {
	"Social",
	"BossPhases",
	"Rewards",
	"Quests",
	"Cinematics",
	"Dialogue",
	"LiveOps",
	"WorldEvents",
}

-- Types de remote reconnus par RemoteDefinitions : client vers serveur (filtrés), serveur vers client.
local VALID_KINDS = { ["function"] = true, event = true, serverEvent = true }

-- Remotes client vers serveur qui n'ont vraiment aucun argument. Toute autre remote client vers serveur doit
-- déclarer au moins un validateur. Toute modification de cette liste doit être volontaire.
local NO_ARGUMENT_REMOTES = { "DailyRewardClaim", "PartyLeave", "PatchNotesRequest" }

-- Charge un builder. Dans Studio les modules sont sous data/remotes, Lune lit le fichier directement.
local function loadBuilder(name: string): any
	if game ~= nil then
		local shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
		return require(shared:WaitForChild("data"):WaitForChild("remotes"):WaitForChild(name))
	end
	return require("../src/shared/data/remotes/" .. name)
end

-- Tous les remotes des builders, avec le nom du builder d'origine pour les messages d'erreur.
local function extraDefinitions(): { { source: string, def: any } }
	local all = {}
	for _, builderName in BUILDER_NAMES do
		local build = loadBuilder(builderName)
		for _, def in build(Validators) do
			table.insert(all, { source = builderName, def = def })
		end
	end
	return all
end

-- Liste complète du jeu (base + extras), telle que le serveur la construit.
local function fullDefinitions()
	return RemoteDefinitions.build(Validators, ProgressionData.stats.names, PlayerDefaults.classIds)
end

local function isClientToServer(def: any): boolean
	return def.kind == "event" or def.kind == "function"
end

local function setOf(list: { string }): { [string]: boolean }
	local set = {}
	for _, value in list do
		set[value] = true
	end
	return set
end

return function()
	describe("modules de remotes", function()
		it("chaque module se charge et renvoie un builder", function()
			for _, builderName in BUILDER_NAMES do
				expect(type(loadBuilder(builderName))).to.equal("function")
			end
		end)

		it("chaque builder déclare au moins un remote", function()
			for _, builderName in BUILDER_NAMES do
				local defs = loadBuilder(builderName)(Validators)
				expect(#defs).to.be.greaterThan(0)
			end
		end)

		it("les noms sont uniques entre tous les modules d'extras", function()
			local seen = {}
			for _, entry in extraDefinitions() do
				expect(seen[entry.def.name]).to.equal(nil)
				seen[entry.def.name] = entry.source
			end
		end)

		it("les noms ne collisionnent pas avec RemoteDefinitions", function()
			-- RemoteDefinitions.build inclut déjà les extras : une collision avec la base apparaît
			-- comme un nom en double dans la liste complète.
			local count = {}
			for _, def in fullDefinitions() do
				count[def.name] = (count[def.name] or 0) + 1
			end
			for _, entry in extraDefinitions() do
				expect(count[entry.def.name]).to.equal(1)
			end
		end)

		it("chaque nom est en PascalCase, sans espace ni tiret", function()
			for _, entry in extraDefinitions() do
				expect(string.match(entry.def.name, "^%u%w*$")).to.be.ok()
			end
		end)
	end)

	describe("types, arguments et cadence", function()
		it("chaque kind est un type de remote reconnu", function()
			for _, entry in extraDefinitions() do
				expect(VALID_KINDS[entry.def.kind]).to.equal(true)
			end
		end)

		it("args est une liste de validateurs (fonctions)", function()
			for _, entry in extraDefinitions() do
				expect(type(entry.def.args)).to.equal("table")
				for _, validator in entry.def.args do
					expect(type(validator)).to.equal("function")
				end
			end
		end)

		it("la cadence est strictement positive", function()
			for _, entry in extraDefinitions() do
				expect(entry.def.rate.capacity > 0).to.equal(true)
				expect(entry.def.rate.refill > 0).to.equal(true)
			end
		end)

		it("un remote client vers serveur sans argument figure dans la liste explicite", function()
			local allowed = setOf(NO_ARGUMENT_REMOTES)
			for _, entry in extraDefinitions() do
				local def = entry.def
				if isClientToServer(def) and #def.args == 0 then
					expect(allowed[def.name]).to.equal(true)
				end
			end
		end)

		it(
			"chaque remote de la liste sans argument existe bien et n'a pas de validateur",
			function()
				local byName = {}
				for _, entry in extraDefinitions() do
					byName[entry.def.name] = entry.def
				end
				for _, name in NO_ARGUMENT_REMOTES do
					local def = byName[name]
					expect(def).to.be.ok()
					expect(isClientToServer(def)).to.equal(true)
					expect(#def.args).to.equal(0)
				end
			end
		)

		it("un remote serveur vers client n'attend aucun argument du client", function()
			for _, entry in extraDefinitions() do
				if entry.def.kind == "serverEvent" then
					expect(#entry.def.args).to.equal(0)
				end
			end
		end)
	end)

	describe("validateurs des remotes entrants", function()
		local function findDef(name: string): any
			for _, entry in extraDefinitions() do
				if entry.def.name == name then
					return entry.def
				end
			end
			error("remote introuvable : " .. name)
		end

		it("DialogueChoose accepte 0 à MAX_CHOICES et refuse le reste", function()
			local validator = findDef("DialogueChoose").args[1]
			local DialogueTree = Loader.load("logic", "DialogueTree")
			expect((validator(0))).to.equal(true)
			expect((validator(DialogueTree.MAX_CHOICES))).to.equal(true)
			expect((validator(DialogueTree.MAX_CHOICES + 1))).to.equal(false)
			expect((validator(-1))).to.equal(false)
			expect((validator(1.5))).to.equal(false)
		end)

		it("CinematicSeen n'accepte que les identifiants livrés", function()
			local validator = findDef("CinematicSeen").args[1]
			expect((validator(CinematicData.list[1].id))).to.equal(true)
			expect((validator("cinematique_inventee"))).to.equal(false)
			expect((validator(""))).to.equal(false)
		end)

		it("DialogueOpen refuse un identifiant de PNJ sans arbre", function()
			local validator = findDef("DialogueOpen").args[1]
			expect((validator("pnj_inexistant"))).to.equal(false)
		end)

		it(
			"QuestTrack accepte la chaîne vide (ne plus suivre) et refuse un identifiant trop long",
			function()
				local validator = findDef("QuestTrack").args[1]
				expect((validator(""))).to.equal(true)
				expect((validator(string.rep("q", 64)))).to.equal(true)
				expect((validator(string.rep("q", 65)))).to.equal(false)
			end
		)

		it("TutorialSkip n'accepte que « step » ou « tutorial »", function()
			local validator = findDef("TutorialSkip").args[1]
			expect((validator("step"))).to.equal(true)
			expect((validator("tutorial"))).to.equal(true)
			expect((validator("tout"))).to.equal(false)
		end)

		it(
			"TutorialSignal n'accepte que les trois gestes d'interface, à fréquence limitée",
			function()
				local definition = findDef("TutorialSignal")
				local validator = definition.args[1]
				for _, name in { "cameraMoved", "inventoryOpened", "mapOpened" } do
					expect((validator(name))).to.equal(true)
				end
				for _, name in { "moved", "attacked", "kill", "", "level" } do
					expect((validator(name))).to.equal(false)
				end
				expect(definition.rate.capacity <= 3).to.equal(true)
			end
		)

		it("ChatSend refuse un message vide et accepte un message court", function()
			local validator = findDef("ChatSend").args[1]
			expect((validator(""))).to.equal(false)
			expect((validator("bonjour"))).to.equal(true)
		end)

		it(
			"PartyInvite et PartyKick n'acceptent qu'un identifiant utilisateur entier positif",
			function()
				for _, name in { "PartyInvite", "PartyKick" } do
					local validator = findDef(name).args[1]
					expect((validator(1))).to.equal(true)
					expect((validator(0))).to.equal(false)
					expect((validator(1.5))).to.equal(false)
					expect((validator("1"))).to.equal(false)
				end
			end
		)

		it("PartyRespond n'accepte qu'un booléen", function()
			local validator = findDef("PartyRespond").args[1]
			expect((validator(true))).to.equal(true)
			expect((validator(false))).to.equal(true)
			expect((validator("oui"))).to.equal(false)
		end)
	end)
end
