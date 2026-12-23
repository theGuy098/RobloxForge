--!nocheck
-- Créatures rares : les 38 modèles ont un nom, un niveau, un butin réel et des animations, et ne se cachent plus
-- derrière une autre espèce.
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Rares = Loader.load("data", "monstres/creatures_rares")
local RigsFiches = Loader.load("data", "monstres/rigs_fiches")
local Catalogue = Loader.load("data", "monstres/catalogue")
local Strings = Loader.load("data", "Strings")
local StringsEn = Loader.load("data", "StringsEn")
local MaterialData = Loader.load("data", "MaterialData")

return function()
	describe("créatures rares", function()
		it("couvre exactement les 38 modèles des fiches, une seule fois", function()
			local seen, count = {}, 0
			for _, item in Rares.list do
				expect(RigsFiches[item.id] ~= nil).to.equal(true)
				expect(seen[item.id]).to.equal(nil)
				seen[item.id] = true
				count += 1
			end
			expect(count).to.equal(38)
			for id in RigsFiches do
				assert(seen[id], id .. " n'a pas d'identité")
			end
		end)
		it("chacune a son nom dans les deux langues et ses animations", function()
			local names = {}
			for _, item in Rares.list do
				local key = Rares.nameKey(item.id)
				expect(Strings.has(key)).to.equal(true)
				expect(type((StringsEn.list or StringsEn.strings or StringsEn)[key])).to.equal(
					"string"
				)
				local name = Strings.get(key)
				assert(names[name] == nil, "nom en double : " .. name)
				names[name] = true
				expect(Catalogue[item.id].morphotype).to.equal(RigsFiches[item.id].morphotype)
			end
		end)
		it("les niveaux vont de 2 à 44 sans trou de plus de deux niveaux", function()
			local last = 0
			for _, item in Rares.list do
				expect(item.level >= last and item.level <= last + 2).to.equal(true)
				last = item.level
			end
		end)
		it("chacune peut lâcher au moins un matériau à son niveau", function()
			for _, item in Rares.list do
				local tier = math.clamp(math.ceil(item.level / 25), 1, 8)
				local found = false
				for _, material in MaterialData.materials do
					if
						material.source == "monstre"
						and material.animal == item.silhouette
						and material.level <= tier * 2
						and material.level >= tier * 2 - 3
					then
						found = true
					end
				end
				assert(found, item.id .. " ne lâche rien (" .. item.silhouette .. ")")
			end
		end)
	end)
end
