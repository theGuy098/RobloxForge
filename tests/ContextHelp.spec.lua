--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local ContextHelp = Loader.load("logic", "ContextHelp")

return function()
	describe("ContextHelp : registre", function()
		it("couvre les huit systèmes prévus, triés", function()
			local ids = ContextHelp.ids()
			expect(#ids).to.equal(8)
			local expected =
				{ "chests", "destiny", "forge", "harvest", "inventory", "map", "market", "skills" }
			for index, id in expected do
				expect(ids[index]).to.equal(id)
			end
		end)

		it("donne un texte tactile et un texte PC non vides pour chaque déclencheur", function()
			for _, id in ContextHelp.ids() do
				expect(#(ContextHelp.text(id, true) or "")).to.be.greaterThan(0)
				expect(#(ContextHelp.text(id, false) or "")).to.be.greaterThan(0)
			end
		end)

		it("garde chaque aide sous 90 caractères, dans les deux modes", function()
			for _, id in ContextHelp.ids() do
				expect(utf8.len(ContextHelp.text(id, true) :: string)).to.be.lessThan(91)
				expect(utf8.len(ContextHelp.text(id, false) :: string)).to.be.lessThan(91)
			end
		end)

		it("commence la version tactile par « Touchez »", function()
			for _, id in ContextHelp.ids() do
				expect(string.sub(ContextHelp.text(id, true) :: string, 1, 7)).to.equal("Touchez")
			end
		end)

		it("ne parle jamais de clic ou de touche dans la version tactile", function()
			for _, id in ContextHelp.ids() do
				local text = ContextHelp.text(id, true) :: string
				expect(string.find(text, "Cliquez", 1, true)).to.equal(nil)
				expect(string.find(text, "Appuyez", 1, true)).to.equal(nil)
			end
		end)

		it("donne à la version PC un texte « Cliquez » ou « Appuyez »", function()
			for _, id in ContextHelp.ids() do
				local text = ContextHelp.text(id, false) :: string
				local clickOrPress = string.sub(text, 1, 8) == "Cliquez "
					or string.sub(text, 1, 8) == "Appuyez "
				expect(clickOrPress).to.equal(true)
			end
		end)

		it("renvoie nil pour un déclencheur inconnu", function()
			expect(ContextHelp.text("inconnu", true)).to.equal(nil)
		end)
	end)

	describe("ContextHelp.next : affichage unique", function()
		it("renvoie l'aide tactile la première fois en mode tactile", function()
			local text = ContextHelp.next({}, "forge", true)
			expect(text).to.equal(ContextHelp.text("forge", true))
		end)

		it("renvoie l'aide PC la première fois en mode PC", function()
			local text = ContextHelp.next({}, "forge", false)
			expect(text).to.equal(ContextHelp.text("forge", false))
		end)

		it("ne renvoie plus rien une fois l'aide vue", function()
			local firstText, seen = ContextHelp.next({}, "market", true)
			expect(firstText ~= nil).to.equal(true)
			local secondText = ContextHelp.next(seen, "market", true)
			expect(secondText).to.equal(nil)
		end)

		it("marque le déclencheur comme vu dans le nouvel état", function()
			local _, seen = ContextHelp.next({}, "chests", false)
			expect(seen.chests).to.equal(true)
		end)

		it("ne modifie pas l'état reçu", function()
			local before = { destiny = true }
			local snapshot = table.clone(before)
			ContextHelp.next(before, "forge", true)
			expect(before.forge).to.equal(nil)
			expect(before.destiny).to.equal(snapshot.destiny)
		end)

		it("garde les aides déjà vues dans le nouvel état", function()
			local _, seen = ContextHelp.next({ destiny = true }, "forge", true)
			expect(seen.destiny).to.equal(true)
			expect(seen.forge).to.equal(true)
		end)

		it("traite chaque déclencheur indépendamment", function()
			local _, seen = ContextHelp.next({}, "forge", true)
			local text = ContextHelp.next(seen, "market", true)
			expect(text).to.equal(ContextHelp.text("market", true))
		end)

		it("ne renvoie rien et ne change rien pour un déclencheur inconnu", function()
			local text, seen = ContextHelp.next({ forge = true }, "inconnu", true)
			expect(text).to.equal(nil)
			expect(seen.inconnu).to.equal(nil)
			expect(seen.forge).to.equal(true)
		end)

		it("est déterministe pour des entrées identiques", function()
			local firstText, firstSeen = ContextHelp.next({ map = false }, "skills", true)
			local secondText, secondSeen = ContextHelp.next({ map = false }, "skills", true)
			expect(firstText).to.equal(secondText)
			expect(firstSeen.skills).to.equal(secondSeen.skills)
		end)
	end)
end
