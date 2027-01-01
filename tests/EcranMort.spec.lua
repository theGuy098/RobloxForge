--!nocheck
-- Le vrai écran de mort dans le Roblox simulé (tools/interface). Lune seulement.
return function()
	if game ~= nil then
		return
	end
	local Scene = (require :: any)("../tools/interface/scene_mort_donjon")
	local Controle = (require :: any)("../tools/interface/controle")
	local Faux = (require :: any)("../tools/interface/faux_roblox")
	local Scenes = (require :: any)("../tools/interface/scenes")

	local ETAT = { name = "mort", fenetre = true }

	local function nommes(w, name)
		local found = {}
		local gui = w.player.PlayerGui:FindFirstChild("EcranMort")
		for _, node in if gui then gui:GetDescendants() else {} do
			if node.Name == name then
				table.insert(found, node)
			end
		end
		return found
	end

	local function meurt(w, resume)
		w.humanoid.Health = 0
		w.envoie("DeathState", resume)
		w.avance(1.5)
	end

	local function gris(w)
		local count = 0
		for _, child in w.env.game:GetService("Lighting"):GetChildren() do
			if child.Name == "MondeGris" then
				count += 1
			end
		end
		return count
	end

	for _, taille in { "640x360", "844x390", "1280x720" } do
		for _, langue in { "fr", "en" } do
			describe(`écran de mort {taille} {langue}`, function()
				it("tient sans chevauchement, mort puis revenu", function()
					local ecran
					for _, candidat in Scenes.ecrans do
						if candidat.name == taille then
							ecran = candidat
						end
					end
					expect(ecran).to.be.ok()
					local w = Scene.ouvre(ecran, langue)
					meurt(w, Scene.resume)
					expect(table.concat(Controle.fautes(w, ETAT, Faux), "\n")).to.equal("")
					w.humanoid.Health = 100
					w.avance(1)
					expect(table.concat(Controle.fautes(w, ETAT, Faux), "\n")).to.equal("")
					expect(table.concat(w.errors, "\n")).to.equal("")
				end)
			end)
		end
	end

	describe("écran de mort : règles", function()
		it("attend la réapparition, puis le bouton ramène et rend les couleurs", function()
			local w = Scene.ouvre(Scenes.ecrans[1], "fr")
			meurt(w, Scene.resume)
			local bouton = nommes(w, "Revenir")[1]
			expect(bouton.Size.Y.Offset >= 44).to.equal(true)
			w.fire(bouton, "Activated")
			w.avance(0.5)
			expect(#nommes(w, "Revenir")).to.equal(1)
			w.humanoid.Health = 100
			w.avance(0.5)
			w.fire(bouton, "Activated")
			w.avance(0.5)
			expect(w.player.PlayerGui:FindFirstChild("EcranMort")).never.to.be.ok()
			expect(gris(w)).to.equal(0)
		end)

		it("deux morts de suite : un seul écran, avec les derniers chiffres", function()
			local w = Scene.ouvre(Scenes.ecrans[1], "fr")
			meurt(w, Scene.resume)
			local rien = table.clone(Scene.resume)
			for _, key in { "xpLost", "levelsLost", "damagedItems", "brokenItems", "droppedItems" } do
				rien[key] = 0
			end
			meurt(w, rien)
			expect(#nommes(w, "Revenir")).to.equal(1)
			expect(#nommes(w, "Perte")).to.equal(1)
			expect(gris(w)).to.equal(1)
			expect(table.concat(w.errors, "\n")).to.equal("")
		end)

		it("se déconnecter mort : rien à l'arrivée suivante", function()
			local w = Scene.ouvre(Scenes.ecrans[1], "fr")
			meurt(w, Scene.resume)
			-- Le joueur part : l'interface disparaît avec lui, sans erreur.
			w.player.PlayerGui:FindFirstChild("EcranMort"):Destroy()
			w.avance(1)
			expect(table.concat(w.errors, "\n")).to.equal("")
			local retour = Scene.ouvre(Scenes.ecrans[1], "fr")
			retour.avance(2)
			expect(retour.player.PlayerGui:FindFirstChild("EcranMort")).never.to.be.ok()
			expect(gris(retour)).to.equal(0)
		end)

		it("drapeau éteint : aucun écran", function()
			local w = Scene.ouvre(Scenes.ecrans[1], "fr", false)
			meurt(w, Scene.resume)
			expect(w.player.PlayerGui:FindFirstChild("EcranMort")).never.to.be.ok()
		end)
	end)
end
