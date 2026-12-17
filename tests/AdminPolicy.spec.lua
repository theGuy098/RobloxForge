--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local AdminPolicy = Loader.load("logic", "AdminPolicy")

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
end
