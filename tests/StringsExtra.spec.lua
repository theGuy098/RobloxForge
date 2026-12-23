--!nocheck
-- Textes des chantiers : mêmes clés et mêmes formats en français et en anglais, aucune clé en double.
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local StringsExtra = Loader.load("data", "StringsExtra")
local Strings = Loader.load("data", "Strings")
local Locale = Loader.load("logic", "Locale")

return function()
	describe("StringsExtra", function()
		it("chaque module a les deux langues, avec les mêmes formats", function()
			for name, pack in StringsExtra.packs do
				local report = Locale.verify(pack.fr, pack.en)
				local problems = {}
				for kind, list in report do
					for _, key in list do
						table.insert(problems, kind .. ":" .. key)
					end
				end
				assert(#problems == 0, name .. " : " .. table.concat(problems, ", "))
			end
		end)

		it(
			"aucune clé n'appartient à deux modules, ni aux textes d'origine avec un autre sens",
			function()
				local owner = {}
				for name, pack in StringsExtra.packs do
					for key, text in pack.fr do
						assert(
							owner[key] == nil,
							key .. " : " .. name .. " et " .. tostring(owner[key])
						)
						owner[key] = name
						assert(Strings.get(key) == text, key .. " existe déjà dans Strings.lua")
					end
				end
			end
		)

		it("suit la langue choisie", function()
			expect(Strings.get("commun_fermer")).to.equal("Fermer")
			Strings.setLanguage("en")
			local english = Strings.get("commun_fermer")
			Strings.setLanguage("fr")
			expect(english).to.equal("Close")
		end)
	end)
end
