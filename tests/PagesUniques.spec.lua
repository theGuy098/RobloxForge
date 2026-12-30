--!nocheck
-- Pages en « liste, fiche, un bouton » (drapeau pageUnique) : boutique, atelier, journal, marché, entrée du lieu.
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)

return function()
	local ItemCompare = Loader.load("logic", "ItemCompare")
	local ItemStats = Loader.load("logic", "ItemStats")
	local ArmorData = Loader.load("data", "ArmorData")

	describe("comparaison d'une armure", function()
		it("prend le même modèle que la forge et la fiche : le niveau de la pièce", function()
			local piece = ArmorData.byId["armure_tissu_casque_05"]
			local item = ItemCompare.resolve({ kind = "armor", id = piece.id })
			expect(item.variant).to.equal(piece.level)
			local result = ItemCompare.diff(nil, { kind = "armor", id = piece.id }, 60)
			expect(result.lines[1].to).to.equal(
				ItemStats.effectivePower(piece.level, "commun", piece.level, 60)
			)
		end)
	end)

	if game ~= nil then
		return
	end
	local Controle = (require :: any)("../tools/interface/controle")
	local Faux = (require :: any)("../tools/interface/faux_roblox")
	local Scenes = (require :: any)("../tools/interface/scenes")

	local ouvrir = {
		shop = function(world)
			world.module("src/client/ui/pages/ShopPage.lua").open(world.donnees.shop.npcId)
		end,
		workshop = function(world)
			world.pages.open("workshop")
		end,
		quests = function(world)
			world.pages.open("quests")
		end,
	}

	local only = require("@lune/process").env.ONLY
	local function open(page, size, language, flag)
		for _, ecran in Scenes.ecrans do
			if ecran.name == size then
				local world = Scenes.ouvre(ecran, language)
				world.module("src/shared/data/ServerConfig.lua").features.pageUnique = flag ~= false
				Scenes.repos(world)
				world.fait(function()
					ouvrir[page](world)
				end)
				world.avance(0.8)
				return world
			end
		end
		error("écran inconnu " .. size)
	end

	local function faults(world, page, step, out)
		local scene = { name = page, fenetre = true, page = page }
		for _, text in world.errors do
			table.insert(out, step .. " : erreur " .. string.sub(text, 1, 400))
		end
		for _, text in world.avertissements do
			table.insert(out, step .. " : avertissement " .. string.sub(text, 1, 300))
		end
		table.clear(world.errors)
		table.clear(world.avertissements)
		for turn = 0, 30 do
			if turn > 0 and not Controle.defile(world) then
				break
			end
			for _, line in Controle.fautes(world, scene, Faux) do
				table.insert(out, step .. " : " .. line)
			end
			if #out > 8 then
				break
			end
		end
	end

	local function press(world, node)
		assert(node ~= nil, "bouton introuvable")
		world.fire(node, "Activated")
		world.avance(0.5)
	end
	local function named(world, name)
		return Scenes.trouve(world, function(node)
			return node.Name == name
		end)
	end
	local function action(world)
		return named(world, "Action")
	end
	local function back(world)
		local node = named(world, "Back")
		if node then
			press(world, node)
		end
	end

	-- Chaque onglet : la liste, puis la fiche de la première ligne et « Voir plus ».
	local function tour(page, tabs, size, language)
		local world = open(page, size, language)
		local out = {}
		faults(world, page, "liste", out)
		for _, tab in tabs do
			back(world)
			press(world, named(world, "Tab_" .. tab))
			faults(world, page, tab, out)
			local row = named(world, "Row")
			if row then
				press(world, row)
				faults(world, page, tab .. " fiche", out)
				local more = Scenes.trouve(world, function(node)
					return node:IsA("TextButton")
						and (node.Text == "Voir plus" or node.Text == "See more")
				end)
				if more then
					press(world, more)
					faults(world, page, tab .. " voir plus", out)
				end
			end
		end
		return table.concat(out, "\n")
	end

	local PAGES = {
		shop = { "buy", "sell" },
		workshop = { "recipes", "conso", "skills" },
		quests = { "main", "side" },
	}
	local CASES =
		{ { "640x360", "fr" }, { "667x375", "en" }, { "844x390", "fr" }, { "1280x720", "en" } }
	if only then
		CASES = { CASES[1] }
	end

	describe("pages uniques sur téléphone et au bureau", function()
		for page, tabs in PAGES do
			if only and only ~= page then
				continue
			end
			for _, case in CASES do
				it(`{page} : aucune faute sur {case[1]} en {case[2]}`, function()
					expect(tour(page, tabs, case[1], case[2])).to.equal("")
				end)
			end
		end
	end)

	describe("boutique : un seul bouton", function()
		it("trop cher : grisé, dit ce qui manque et comment l'avoir, sans envoi", function()
			local world = open("shop", "640x360", "fr")
			local sent = 0
			world.reponses.ShopBuy = function()
				sent += 1
				return { ok = false, reason = "generic" }
			end
			world.module("src/client/controllers/State.lua").shop.ecus = 0
			for _, offer in world.module("src/client/controllers/State.lua").shop.offers do
				offer.bought = 0
			end
			world.fait(function()
				world.pages.refresh()
			end)
			press(world, named(world, "Row"))
			expect(string.find(action(world).Text, "Il manque", 1, true)).to.equal(1)
			press(world, action(world))
			expect(sent).to.equal(0)
			local out = {}
			faults(world, "shop", "bloqué", out)
			expect(table.concat(out, "\n")).to.equal("")
		end)
		it("vendre : seulement après un appui maintenu de 0,6 s", function()
			local world = open("shop", "640x360", "fr")
			local sent = {}
			world.reponses.SellMaterial = function(_, count)
				table.insert(sent, count)
				return { ok = true }
			end
			press(world, named(world, "Tab_sell"))
			press(world, named(world, "Row"))
			local node = action(world)
			press(world, node)
			local touch = { UserInputType = world.env.Enum.UserInputType.Touch }
			world.fire(node, "InputBegan", touch)
			world.avance(0.3)
			world.fire(node, "InputEnded", touch)
			world.avance(0.6)
			expect(#sent).to.equal(0)
			world.fire(node, "InputBegan", touch)
			world.avance(0.8)
			expect(#sent).to.equal(1)
		end)
	end)

	describe("atelier : la raison et le moyen", function()
		it("il manque un matériau : combien, lequel, et où le trouver", function()
			local world = open("workshop", "640x360", "fr")
			local state = table.clone(world.donnees.crafting)
			state.materials = {}
			local sent = 0
			world.reponses.CraftRecipe = function()
				sent += 1
				return { ok = true }
			end
			world.envoie("CraftingChanged", state)
			world.fait(function()
				world.pages.refresh()
			end)
			press(world, named(world, "Row"))
			expect(string.find(action(world).Text, "Il manque 2 × ", 1, true)).to.equal(1)
			expect(Scenes.trouve(world, function(node)
				return node:IsA("TextLabel") and string.find(node.Text, "Où : ", 1, true) == 1
			end)).to.be.ok()
			press(world, action(world))
			expect(sent).to.equal(0)
		end)
	end)

	describe("journal : suivre", function()
		it("une quête non suivie s'envoie au serveur", function()
			local world = open("quests", "640x360", "fr")
			local got = nil
			world.module("src/client/controllers/QuestController.lua").track = function(id)
				got = id
				return true
			end
			press(world, named(world, "Tab_side"))
			press(world, named(world, "Row"))
			press(world, action(world))
			expect(got).to.be.ok()
		end)
	end)

	describe("drapeau éteint : les pages d'aujourd'hui", function()
		for page in PAGES do
			it(`{page} : aucune page unique`, function()
				local world = open(page, "844x390", "fr", false)
				expect(named(world, "PageListeFiche")).to.equal(nil)
				expect(table.concat(world.errors, "\n")).to.equal("")
			end)
		end
	end)
end
