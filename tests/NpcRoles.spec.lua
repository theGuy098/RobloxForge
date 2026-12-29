--!nocheck
-- Les quatre grands rôles que la réputation, les factions et l'amitié cherchent : présents, au sec, bilingues.
local Loader = (require :: any)("./support/Loader")

return function()
	if game ~= nil then
		return
	end
	local Data = Loader.load("data", "NpcRolesData")
	local Textes = (require :: any)("../src/shared/data/textes/NpcRoles")
	local Factions = Loader.load("data", "FactionsData")
	local RegionMap = Loader.load("data", "RegionMap")

	local byId = {}
	for _, role in Data.roles do
		byId[role.id] = role
	end

	describe("Grands rôles de la réputation", function()
		it("fournit les quatre identifiants attendus, avec leurs noms du plan", function()
			expect(byId.tour_commandante.name).to.equal("Commandante Brune Estoc")
			expect(byId.tour_cuisinier.name).to.equal("Cuisinier Gaspard")
			expect(byId.aureval_personne.name).to.equal("Personne")
			expect(byId.port_de_mareval_passeur.name).to.equal("Capitaine Orsa Venn")
			expect(byId[Factions.byId.lames.npc]).to.be.ok()
		end)

		it("salue en français et en anglais", function()
			for _, role in Data.roles do
				expect(Textes.fr["role_salut_" .. role.id]).to.be.ok()
				expect(Textes.en["role_salut_" .. role.id]).to.be.ok()
			end
		end)

		it("les tient au sec, près du sol, dans leur ville", function()
			local relief = Loader.load("logic", "CarteRelief")
				.new((require :: any)("../src/shared/data/carte"))
			for _, role in Data.roles do
				local hauteur, eau = relief.sample(role.x, role.z)
				expect(eau).to.equal(nil)
				if role.id ~= "port_de_mareval_passeur" then
					expect(math.abs(role.y - hauteur) < 12).to.equal(true)
				end
				local dedans = false
				for _, ville in RegionMap.towns do
					dedans = dedans
						or (
							ville.name == role.nomLieu
							and (role.x - ville.x) ^ 2 + (role.z - ville.z) ^ 2 <= ville.radius ^ 2
						)
				end
				expect(dedans).to.equal(true)
			end
		end)
	end)
end
