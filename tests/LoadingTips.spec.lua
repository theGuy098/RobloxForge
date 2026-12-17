--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local LoadingTips = Loader.load("logic", "LoadingTips")
local Data = Loader.load("data", "LoadingTips")

local VALID_PLATFORMS = { all = true, pc = true, touch = true }

-- Renvoie une liste d'indices distincts, de taille `count`, produite par pick avec des graines
-- consécutives : permet de vérifier la variété sans dépendre d'un hasard réel.
local function sequence(count: number, isTouch: boolean): { number }
	local indices = {}
	local last = nil
	for seed = 1, count do
		local index = LoadingTips.pick(seed, last, isTouch)
		table.insert(indices, index)
		last = index
	end
	return indices
end

return function()
	describe("Données LoadingTips", function()
		it("contient au moins 40 astuces", function()
			expect(#Data >= 40).to.be.ok()
		end)

		it("respecte 110 caractères au plus par astuce", function()
			for _, tip in Data do
				expect(utf8.len(tip.text) <= 110).to.be.ok()
			end
		end)

		it("n'a aucune astuce vide ni avec des espaces en bordure", function()
			for _, tip in Data do
				expect(tip.text).to.never.equal("")
				expect(string.match(tip.text, "^%s") == nil).to.be.ok()
				expect(string.match(tip.text, "%s$") == nil).to.be.ok()
			end
		end)

		it("n'a pas deux fois la même astuce", function()
			local seen = {}
			for _, tip in Data do
				expect(seen[tip.text]).to.equal(nil)
				seen[tip.text] = true
			end
		end)

		it(
			"ne donne à chaque astuce qu'une plateforme connue, et couvre PC comme mobile",
			function()
				local counts = { pc = 0, touch = 0 }
				for _, tip in Data do
					expect(VALID_PLATFORMS[tip.platform]).to.be.ok()
					if tip.platform ~= "all" then
						counts[tip.platform] += 1
					end
				end
				expect(counts.pc >= 2).to.be.ok()
				expect(counts.touch >= 2).to.be.ok()
			end
		)
	end)

	describe("LoadingTips.pick", function()
		it("renvoie l'indice et le texte correspondant", function()
			local index, text = LoadingTips.pick(3, nil, false)
			expect(index >= 1 and index <= #Data).to.be.ok()
			expect(text).to.equal(Data[index].text)
		end)

		it("ne renvoie jamais la même astuce deux fois de suite", function()
			local indices = sequence(200, false)
			for position = 2, #indices do
				expect(indices[position]).to.never.equal(indices[position - 1])
			end
		end)

		it("exclut l'indice précédent quand une autre astuce est disponible", function()
			for seed = 0, 50 do
				local index = LoadingTips.pick(seed, 5, false)
				expect(index).to.never.equal(5)
			end
		end)

		it("est déterministe : même graine et même précédent, même astuce", function()
			local first = LoadingTips.pick(42, 7, true)
			local second = LoadingTips.pick(42, 7, true)
			expect(first).to.equal(second)
		end)

		it("ne montre sur mobile que les astuces « all » ou « touch »", function()
			for _, index in sequence(120, true) do
				expect(Data[index].platform ~= "pc").to.be.ok()
			end
		end)

		it("ne montre sur PC que les astuces « all » ou « pc »", function()
			for _, index in sequence(120, false) do
				expect(Data[index].platform ~= "touch").to.be.ok()
			end
		end)

		it("couvre plusieurs astuces différentes sur une série", function()
			local seen = {}
			local distinct = 0
			for _, index in sequence(120, false) do
				if not seen[index] then
					seen[index] = true
					distinct += 1
				end
			end
			expect(distinct >= 20).to.be.ok()
		end)

		it("tolère une graine négative, fractionnaire, NaN ou infinie sans erreur", function()
			for _, seed in { -7, 2.5, 0 / 0, math.huge, -math.huge } do
				local index, text = LoadingTips.pick(seed, nil, false)
				expect(index >= 1 and index <= #Data).to.be.ok()
				expect(text).to.be.a("string")
			end
		end)

		it("accepte un indice précédent invalide sans l'exclure à tort", function()
			local index = LoadingTips.pick(1, 9999, false)
			expect(index >= 1 and index <= #Data).to.be.ok()
		end)

		it(
			"fonctionne avec une liste injectée et renvoie une chaîne vide si elle est vide",
			function()
				local custom = {
					{ text = "Seule astuce.", platform = "all" },
				}
				local index, text = LoadingTips.pick(1, nil, false, custom)
				expect(index).to.equal(1)
				expect(text).to.equal("Seule astuce.")

				local emptyIndex, emptyText = LoadingTips.pick(1, nil, false, {})
				expect(emptyIndex).to.equal(0)
				expect(emptyText).to.equal("")
			end
		)

		it("répète faute de mieux quand une seule astuce existe pour l'appareil", function()
			local custom = {
				{ text = "Seule pour PC.", platform = "pc" },
				{ text = "Seule pour mobile.", platform = "touch" },
			}
			local index, text = LoadingTips.pick(1, 1, false, custom)
			expect(index).to.equal(1)
			expect(text).to.equal("Seule pour PC.")
		end)
	end)
end
