--!nocheck
-- Contrôle de l'interface sur téléphone (docs/refonte/INTERFACE_MOBILE.md) : les vrais modules de src/client tournent
-- dans un Roblox simulé (tools/interface), et les rectangles réels sont comparés deux à deux. Aucune version avec
-- interface n'est publiée si ce test échoue ; chaque faute nomme les éléments.
--
-- Ici : le plus petit téléphone, celui du créateur et celui aux plus grandes encoches, le petit et le grand dans une
-- langue chacun, pour rester court. Avant une publication, toutes les tailles et tous les boutons :
--   FOUILLE=1 lune run tools/interface/controler tout tout
return function()
	if game ~= nil then
		return
	end
	local Audit = (require :: any)("../tools/interface/audit")
	local Controle = (require :: any)("../tools/interface/controle")
	local Faux = (require :: any)("../tools/interface/faux_roblox")

	local function report(size: string, language: string): string
		local lines = {}
		for _, row in Audit.lance(size, language, nil) do
			for _, line in row.fautes do
				table.insert(lines, `{row.ecran} {row.langue} {row.scene} : {line}`)
			end
		end
		return table.concat(lines, "\n")
	end

	describe("interface réelle, tous les états", function()
		for _, case in { { "640x360", "fr" }, { "844x390", "en" }, { "1280x720", "fr" } } do
			it(`aucune faute sur {case[1]} en {case[2]}`, function()
				expect(report(case[1], case[2])).to.equal("")
			end)
		end
	end)

	-- Le contrôle doit savoir trouver une faute : écran fabriqué, une faute de chaque genre.
	describe("le contrôle détecte", function()
		local world = Faux.monde({
			width = 640,
			height = 360,
			touch = true,
			insets = { top = 58, bottom = 0, left = 0, right = 0 },
		})
		local env = world.env
		local function screen(build)
			world.playerGui:ClearAllChildren()
			local gui = env.Instance.new("ScreenGui")
			gui.Parent = world.playerGui
			build(gui)
			return table.concat(Controle.fautes(world, { name = "essai" }, Faux), "\n")
		end
		local function label(parent, name, text, x, y, w, h)
			local item = env.Instance.new("TextLabel")
			item.Name, item.Text, item.TextSize = name, text, 14
			item.Position = env.UDim2.fromOffset(x, y)
			item.Size = env.UDim2.fromOffset(w, h)
			item.Parent = parent
			return item
		end
		local function has(found: string, wanted: string)
			expect(string.find(found, wanted, 1, true) ~= nil).to.equal(true)
		end

		it("un chevauchement, en nommant les deux éléments", function()
			local found = screen(function(gui)
				label(gui, "Vie", "Vie 100", 300, 100, 80, 20)
				label(gui, "Energie", "Énergie", 340, 105, 80, 20)
			end)
			has(found, "chevauchement")
			has(found, "Vie")
			has(found, "Energie")
		end)
		it("un calque voulu ne couvre que les éléments de son propre parent", function()
			local found = screen(function(gui)
				local disque = env.Instance.new("Frame")
				disque.Name, disque.BackgroundTransparency = "Disque", 1
				disque.Size = env.UDim2.fromScale(1, 1)
				disque.Parent = gui
				local fond = label(disque, "Fond", "fond", 300, 100, 100, 40)
				fond.BackgroundTransparency = 0.2
				fond:SetAttribute("CalqueVoulu", true)
				label(disque, "Nord", "N", 310, 105, 40, 20)
				label(disque, "Joueur", "moi", 320, 105, 40, 20)
				label(gui, "Dehors", "Dehors", 360, 110, 80, 20)
			end)
			-- Deux éléments ordinaires du même disque et un élément du dehors restent signalés ; rien d'autre.
			has(found, "Disque/Nord « N » [310,163 40x20] et ScreenGui/Disque/Joueur")
			has(found, "Disque/Fond « fond » [300,158 100x40] et ScreenGui/Dehors")
			expect(select(2, string.gsub(found, "chevauchement", ""))).to.equal(2)
		end)
		it("un débordement de l'écran", function()
			has(
				screen(function(gui)
					label(gui, "Or", "98 765 432 écus", 600, 100, 120, 20)
				end),
				"débordement"
			)
		end)
		it("une cible sous 44 pixels et deux cibles collées", function()
			local found = screen(function(gui)
				for index = 1, 2 do
					local button = env.Instance.new("TextButton")
					button.Name = "Bouton" .. index
					button.Size = env.UDim2.fromOffset(40, 40)
					button.Position = env.UDim2.fromOffset(250 + index * 43, 60)
					button.Parent = gui
				end
			end)
			has(found, "cible trop petite")
			has(found, "cibles trop proches")
		end)
		it("un texte coupé et un texte trop petit", function()
			local found = screen(function(gui)
				label(gui, "Long", "Un titre bien trop long pour son cadre", 300, 60, 60, 20)
				label(gui, "Mini", "petit", 300, 120, 80, 20).TextSize = 10
			end)
			has(found, "texte coupé")
			has(found, "texte trop petit")
		end)
		it("un élément sur le joystick de Roblox", function()
			has(
				screen(function(gui)
					label(gui, "Butin", "+12 Fer", 40, 200, 100, 20)
				end),
				"joystick"
			)
		end)
	end)
end
