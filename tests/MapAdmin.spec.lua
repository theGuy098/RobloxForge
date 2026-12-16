--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local MapAdmin = Loader.load("logic", "MapAdmin")

return function()
	describe("isAdmin", function()
		it("reconnaît Rip_azeri098 quelle que soit la casse", function()
			expect(MapAdmin.isAdmin("Rip_azeri098", 1)).to.equal(true)
			expect(MapAdmin.isAdmin("RIP_AZERI098", 1)).to.equal(true)
			expect(MapAdmin.isAdmin("rip_azeri098", 1)).to.equal(true)
		end)

		it("refuse un nom proche mais différent", function()
			expect(MapAdmin.isAdmin("azeri098765", 1)).to.equal(false)
		end)

		it("refuse un nom vide", function()
			expect(MapAdmin.isAdmin("", 1)).to.equal(false)
		end)

		it("accepte le créateur du studio via studioCreatorId", function()
			expect(MapAdmin.isAdmin("Joueur", 42, { studioCreatorId = 42 })).to.equal(true)
		end)

		it("refuse un autre studioCreatorId", function()
			expect(MapAdmin.isAdmin("Joueur", 42, { studioCreatorId = 7 })).to.equal(false)
		end)

		it("refuse un joueur ordinaire sans options", function()
			expect(MapAdmin.isAdmin("Joueur", 42)).to.equal(false)
		end)

		it("ne lance pas d'erreur sur un nom nil et renvoie false", function()
			local ok, result = pcall(MapAdmin.isAdmin, nil :: any, 1)
			expect(ok).to.equal(true)
			expect(result).to.equal(false)
		end)
	end)

	describe("adminNames", function()
		it("contient rip_azeri098", function()
			expect(table.find(MapAdmin.adminNames, "rip_azeri098") ~= nil).to.equal(true)
		end)

		it("ne contient aucun nom avec une majuscule", function()
			for _, name in MapAdmin.adminNames do
				expect(string.find(name, "%u") == nil).to.equal(true)
			end
		end)
	end)
end
