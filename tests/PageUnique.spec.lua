--!nocheck
-- Drapeau pageUnique : la logique du modèle de page, puis le vrai sac dans le Roblox simulé (tools/interface),
-- contrôlé comme InterfaceMobile (aucun chevauchement, cibles de 44 px, textes de 12 au moins). Ce test allume
-- le drapeau lui-même ; InterfaceMobile parcourra la page dès qu'il sera allumé dans ServerConfig.
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)

return function()
	local PageListe = Loader.load("logic", "PageListe")

	describe("modèle de page : logique", function()
		it("deux temps sous 700 px", function()
			expect(PageListe.twoStep(699)).to.equal(true)
			expect(PageListe.twoStep(700)).to.equal(false)
		end)
		it("dit ce qui bloque l'équipement", function()
			local state = PageListe.equipState(100, 50, false)
			expect(state.blocked).to.equal("level")
			expect(state.need).to.equal(80)
			expect(state.missing).to.equal(30)
			expect(PageListe.equipState(70, 50, false).blocked).to.equal(nil)
			expect(PageListe.equipState(100, 50, true).action).to.equal("remove")
		end)
		it("juge un objet contre celui porté, amélioration comprise", function()
			local id = Loader.load("data", "WeaponCatalog").weapons[1].id
			local function item(level, upgrade)
				return {
					kind = "weapon",
					id = id,
					itemLevel = level,
					rarity = "commun",
					upgrade = upgrade,
				}
			end
			expect(PageListe.compare(item(10), item(20), 50).verdict).to.equal("better")
			expect(PageListe.compare(item(20), item(10), 50).verdict).to.equal("worse")
			expect(PageListe.compare(item(10), item(10), 50).verdict).to.equal("same")
			expect(PageListe.compare(item(10, 0), item(10, 3), 50).verdict).to.equal("better")
			expect(PageListe.compare(nil, item(10), 50).verdict).to.equal("empty")
		end)
		it("range : meilleur, porté, autre, bloqué", function()
			local function entry(worn, blocked, better, key)
				return { worn = worn, blocked = blocked, better = better, score = 0, key = key }
			end
			local list = {
				entry(false, true, true, "a"),
				entry(false, false, false, "b"),
				entry(false, false, true, "c"),
				entry(true, false, false, "d"),
			}
			table.sort(list, PageListe.before)
			expect(list[1].key .. list[2].key .. list[3].key .. list[4].key).to.equal("cdba")
		end)
	end)

	if game ~= nil then
		return
	end
	local Controle = (require :: any)("../tools/interface/controle")
	local Faux = (require :: any)("../tools/interface/faux_roblox")
	local Scenes = (require :: any)("../tools/interface/scenes")
	local scene = { name = "sac", fenetre = true, page = "inventory" }

	local function open(size, language)
		for _, ecran in Scenes.ecrans do
			if ecran.name == size then
				local world = Scenes.ouvre(ecran, language)
				world.module("src/shared/data/ServerConfig.lua").features.pageUnique = true
				Scenes.repos(world)
				world.fait(function()
					world.pages.open("inventory")
				end)
				world.avance(0.8)
				return world
			end
		end
		error("écran inconnu " .. size)
	end

	-- Fautes de l'écran courant, en faisant défiler jusqu'au bout.
	local function faults(world, step, out)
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

	local function find(world, test)
		return Scenes.trouve(world, test)
	end
	local function press(world, node)
		assert(node ~= nil, "bouton introuvable")
		world.fire(node, "Activated")
		world.avance(0.5)
	end
	local function button(world, caption)
		return find(world, function(node)
			return node:IsA("TextButton") and node.Text == caption
		end)
	end
	-- Ligne de la liste dont un des textes est `text`.
	local function row(world, text)
		return find(world, function(node)
			if node.Name ~= "Row" then
				return false
			end
			for _, child in node:GetDescendants() do
				if child:IsA("TextLabel") and string.find(child.Text, text, 1, true) then
					return true
				end
			end
			return false
		end)
	end
	local function action(world)
		return find(world, function(node)
			return node.Name == "Action"
		end)
	end
	local function back(world)
		local node = find(world, function(found)
			return found.Name == "Back"
		end)
		if node then
			press(world, node)
		end
	end
	local function filter(world, label, show)
		press(
			world,
			find(world, function(node)
				return node:IsA("TextButton") and string.find(node.Text, show, 1, true) == 1
			end)
		)
		press(world, button(world, label))
	end

	-- Liste, tiroir, fiche d'un objet de chaque genre, « Voir plus ».
	local function tour(size, language)
		local world = open(size, language)
		local fr = language == "fr"
		local out = {}
		faults(world, "liste", out)
		press(
			world,
			find(world, function(node)
				return node:IsA("TextButton")
					and string.find(node.Text, if fr then "Afficher" else "Show", 1, true) == 1
			end)
		)
		faults(world, "tiroir", out)
		press(world, button(world, if fr then "Tout" else "All"))
		local filters = if fr
			then { "Équipement", "Consommables", "Matériaux", "Livres" }
			else { "Gear", "Consumables", "Materials", "Books" }
		for _, label in filters do
			filter(world, label, if fr then "Afficher" else "Show")
			faults(world, label, out)
			press(
				world,
				find(world, function(node)
					return node.Name == "Row"
				end)
			)
			faults(world, label .. " fiche", out)
			local more = button(world, if fr then "Voir plus" else "See more")
			if more then
				press(world, more)
				faults(world, label .. " voir plus", out)
				press(world, button(world, if fr then "Voir moins" else "See less"))
			end
			back(world)
		end
		return table.concat(out, "\n")
	end

	describe("sac en page unique, sur téléphone", function()
		for _, case in { { "640x360", "fr" }, { "844x390", "en" }, { "1280x720", "fr" } } do
			it(`aucune faute sur {case[1]} en {case[2]}`, function()
				expect(tour(case[1], case[2])).to.equal("")
			end)
		end
		it("un objet trop fort : bouton grisé qui dit pourquoi, sans effet", function()
			local world = open("640x360", "fr")
			local low = table.clone(world.donnees.forge)
			low.playerLevel = 1
			low.items = table.clone(low.items)
			low.items[1] = table.clone(low.items[1])
			low.items[1].itemLevel = 128
			low.items[1].givenName = "Lame d'essai"
			low.equippedWeaponId = nil
			local sent = 0
			world.reponses.EquipWeapon = function()
				sent += 1
				return { ok = true }
			end
			world.envoie("ForgeChanged", low)
			world.fait(function()
				world.pages.refresh()
			end)
			press(world, row(world, "Lame d'essai"))
			local node = action(world)
			expect(node.Text).to.equal("Niveau 108 requis")
			press(world, node)
			expect(sent).to.equal(0)
			local out = {}
			faults(world, "bloqué", out)
			expect(table.concat(out, "\n")).to.equal("")
		end)
		it("un objet équipable : un bouton, qui envoie l'intention", function()
			local world = open("640x360", "fr")
			local forge = table.clone(world.donnees.forge)
			forge.items = table.clone(forge.items)
			forge.items[2] = table.clone(forge.items[2])
			forge.items[2].givenName = "Lame d'essai"
			local got = nil
			world.reponses.EquipWeapon = function(id)
				got = id
				return { ok = false, reason = "level_too_low" }
			end
			world.envoie("ForgeChanged", forge)
			world.fait(function()
				world.pages.refresh()
			end)
			press(world, row(world, "Lame d'essai"))
			expect(action(world).Text).to.equal("Équiper")
			press(world, action(world))
			expect(got).to.equal(forge.items[2].id)
			-- Le refus du serveur s'affiche près du bouton.
			local out = {}
			faults(world, "refus", out)
			expect(table.concat(out, "\n")).to.equal("")
		end)
		it("sac vide", function()
			local world = open("640x360", "fr")
			local forge = table.clone(world.donnees.forge)
			forge.items, forge.equipment, forge.equippedWeaponId = {}, {}, nil
			local classes = table.clone(world.donnees.classes)
			classes.books = {}
			world.envoie("CraftingChanged", { consumables = {}, materials = {} })
			world.envoie("ClassChanged", classes)
			world.envoie("ForgeChanged", forge)
			world.fait(function()
				world.pages.refresh()
			end)
			local out = {}
			faults(world, "vide", out)
			expect(table.concat(out, "\n")).to.equal("")
		end)
		it("appui maintenu : rien avant 0,6 s, ni si le doigt part", function()
			local world = open("640x360", "fr")
			local Page = world.module("src/client/ui/PageListeFiche.lua")
			local ran = 0
			local host = world.env.Instance.new("Frame")
			host.Parent = world.playerGui
			local node
			world.fait(function()
				node = Page.actionButton(host, {
					caption = "Détruire",
					hold = true,
					run = function()
						ran += 1
					end,
				})
			end)
			local touch = { UserInputType = world.env.Enum.UserInputType.Touch }
			world.fire(node, "InputBegan", touch)
			world.avance(0.3)
			world.fire(node, "InputEnded", touch)
			world.avance(0.6)
			expect(ran).to.equal(0)
			world.fire(node, "InputBegan", touch)
			world.avance(0.8)
			expect(ran).to.equal(1)
		end)
	end)
end
