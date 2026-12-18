--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local AdminPolicy = Loader.load("logic", "AdminPolicy")
local AdminConfig = Loader.load("data", "AdminConfig")

local config = { userIds = { 1001, 2002 }, studioOnlyDebug = true }

return function()
	describe("administration par UserId", function()
		it("reconnaît un administrateur par son UserId", function()
			expect(AdminPolicy.isAdmin(1001, config)).to.equal(true)
			expect(AdminPolicy.isAdmin(2002, config)).to.equal(true)
		end)

		it("refuse un joueur qui n'est pas dans la liste", function()
			expect(AdminPolicy.isAdmin(3003, config)).to.equal(false)
		end)

		it("ne décide jamais à partir d'un nom", function()
			expect(AdminPolicy.isAdmin("Admin" :: any, config)).to.equal(false)
			expect(AdminPolicy.isAdmin("1001" :: any, config)).to.equal(false)
		end)

		it("refuse un UserId non entier, nul ou négatif", function()
			expect(AdminPolicy.isAdmin(1001.5, config)).to.equal(false)
			expect(AdminPolicy.isAdmin(0, { userIds = { 0 }, studioOnlyDebug = true })).to.equal(
				false
			)
			expect(AdminPolicy.isAdmin(-1, { userIds = { -1 }, studioOnlyDebug = true })).to.equal(
				false
			)
			expect(AdminPolicy.isAdmin(0 / 0, config)).to.equal(false)
		end)

		it("refuse tout accès sans configuration", function()
			expect(AdminPolicy.isAdmin(1001, nil)).to.equal(false)
			expect(AdminPolicy.isAdmin(1001, AdminPolicy.EMPTY)).to.equal(false)
		end)

		it("autorise les remotes de test à Studio sans administrateur", function()
			expect(AdminPolicy.canUseDebug(3003, config, true)).to.equal(true)
		end)

		it("autorise les remotes de test à un administrateur hors Studio", function()
			expect(AdminPolicy.canUseDebug(1001, config, false)).to.equal(true)
		end)

		it("refuse les remotes de test à un joueur ordinaire hors Studio", function()
			expect(AdminPolicy.canUseDebug(3003, config, false)).to.equal(false)
			expect(AdminPolicy.canUseDebug("Admin" :: any, config, false)).to.equal(false)
		end)

		it(
			"ne crée les remotes de test hors Studio que si studioOnlyDebug est désactivé",
			function()
				expect(AdminPolicy.debugRemotesCreated(config, false)).to.equal(false)
				expect(AdminPolicy.debugRemotesCreated(config, true)).to.equal(true)
				local open = { userIds = {}, studioOnlyDebug = false }
				expect(AdminPolicy.debugRemotesCreated(open, false)).to.equal(true)
			end
		)

		it("migre les noms en gardant uniquement les UserId", function()
			local migration = AdminPolicy.fromLegacy({ "ancien_nom" }, { 1001, 1001, 2002 })
			expect(#migration.config.userIds).to.equal(2)
			expect(AdminPolicy.isAdmin(1001, migration.config)).to.equal(true)
			expect(AdminPolicy.isAdmin(2002, migration.config)).to.equal(true)
			expect(#migration.unmappedNames).to.equal(1)
			expect(migration.unmappedNames[1]).to.equal("ancien_nom")
		end)

		it("ne transforme jamais un nom en administrateur lors de la migration", function()
			local migration = AdminPolicy.fromLegacy({ "ancien_nom" }, nil)
			expect(#migration.config.userIds).to.equal(0)
			expect(AdminPolicy.isAdmin("ancien_nom" :: any, migration.config)).to.equal(false)
			expect(#migration.unmappedNames).to.equal(1)
		end)

		it("ignore les UserId invalides lors de la migration", function()
			local migration = AdminPolicy.fromLegacy(nil, { 1001, -4, 0, 2.5, 0 / 0, 3003 })
			expect(#migration.config.userIds).to.equal(2)
			expect(AdminPolicy.isAdmin(-4, migration.config)).to.equal(false)
			expect(AdminPolicy.isAdmin(3003, migration.config)).to.equal(true)
		end)

		it("garde le mode Studio seul par défaut après migration", function()
			local migration = AdminPolicy.fromLegacy({}, { 1001 })
			expect(migration.config.studioOnlyDebug).to.equal(true)
			expect(#migration.unmappedNames).to.equal(0)
		end)

		it("ignore les noms vides ou non textuels lors de la migration", function()
			local migration = AdminPolicy.fromLegacy({ "", "valide", 42 } :: any, nil)
			expect(#migration.unmappedNames).to.equal(1)
			expect(migration.unmappedNames[1]).to.equal("valide")
		end)
	end)

	describe("configuration d'administration livrée vide", function()
		it("ne contient aucun administrateur au départ", function()
			expect(#AdminConfig.adminUserIds).to.equal(0)
		end)

		it("n'active aucune commande tant que la liste est vide", function()
			expect(AdminPolicy.commandsEnabled(AdminConfig)).to.equal(false)
		end)

		it("ne reconnaît aucun administrateur depuis la configuration vide", function()
			local policy = AdminPolicy.fromAdminConfig(AdminConfig)
			expect(AdminPolicy.isAdmin(1, policy)).to.equal(false)
			expect(AdminPolicy.isAdmin(1001, policy)).to.equal(false)
			expect(AdminPolicy.isAdmin(2002, policy)).to.equal(false)
		end)

		it("garde les remotes de test à Studio seul tant que la liste est vide", function()
			local policy = AdminPolicy.fromAdminConfig(AdminConfig)
			expect(AdminPolicy.canUseDebug(1001, policy, false)).to.equal(false)
			expect(AdminPolicy.canUseDebug(1001, policy, true)).to.equal(true)
		end)
	end)

	describe("configuration d'administration renseignée", function()
		local adminConfig = { adminUserIds = { 1001, 2002 } }

		it("active les commandes dès qu'un UserId valide est configuré", function()
			expect(AdminPolicy.commandsEnabled(adminConfig)).to.equal(true)
		end)

		it("n'active rien avec seulement des entrées invalides", function()
			expect(AdminPolicy.commandsEnabled({ adminUserIds = { "Admin", 0, -3, 2.5 } })).to.equal(
				false
			)
		end)

		it("garde les UserId valides, sans doublon, dans l'ordre", function()
			local ids = AdminPolicy.adminIdsFrom({
				adminUserIds = { 1001, 1001, "Admin", 0, -3, 2.5, 0 / 0, 2002 },
			})
			expect(#ids).to.equal(2)
			expect(ids[1]).to.equal(1001)
			expect(ids[2]).to.equal(2002)
		end)

		it("renvoie une liste vide pour une configuration absente ou mal formée", function()
			expect(#AdminPolicy.adminIdsFrom(nil)).to.equal(0)
			expect(#AdminPolicy.adminIdsFrom({})).to.equal(0)
			expect(#AdminPolicy.adminIdsFrom({ adminUserIds = "1001" })).to.equal(0)
		end)

		it("reconnaît les administrateurs configurés et refuse les autres", function()
			local policy = AdminPolicy.fromAdminConfig(adminConfig)
			expect(AdminPolicy.isAdmin(1001, policy)).to.equal(true)
			expect(AdminPolicy.isAdmin(3003, policy)).to.equal(false)
		end)

		it("ne donne jamais de droit à un nom de compte, même configuré", function()
			local policy = AdminPolicy.fromAdminConfig({ adminUserIds = { "Admin" } })
			expect(AdminPolicy.commandsEnabled({ adminUserIds = { "Admin" } })).to.equal(false)
			expect(AdminPolicy.isAdmin("Admin" :: any, policy)).to.equal(false)
		end)

		it("ouvre les remotes de test à un administrateur hors Studio seulement", function()
			local policy = AdminPolicy.fromAdminConfig(adminConfig)
			expect(AdminPolicy.canUseDebug(1001, policy, false)).to.equal(true)
			expect(AdminPolicy.canUseDebug(3003, policy, false)).to.equal(false)
			expect(AdminPolicy.canUseDebug(3003, policy, true)).to.equal(true)
		end)
	end)
end
