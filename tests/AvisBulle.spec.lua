--!nocheck
-- La vraie bulle d'avis et la vraie roue dans le Roblox simulé (tools/interface), sur le plus petit téléphone, tous
-- les drapeaux des autres joueurs allumés. Lune seulement.
return function()
	if game ~= nil then
		return
	end
	local Avis = (require :: any)("../tools/interface/scene_avis")
	local Controle = (require :: any)("../tools/interface/controle")
	local Faux = (require :: any)("../tools/interface/faux_roblox")
	local Scenes = (require :: any)("../tools/interface/scenes")

	local function bouton(w, name)
		return Scenes.trouve(w, function(node)
			return node.Name == name and node:IsA("GuiButton")
		end)
	end

	local function visible(w)
		return w.player:GetAttribute("AvisVisible") == true
	end

	describe("bulle d'avis en 640x360", function()
		local w = Avis.ouvre(Scenes.ecrans[1], "fr")
		local envois = {}
		w.reponses.TradeRespond = function(...)
			table.insert(envois, { ... })
			return { ok = true }
		end

		it("ne chevauche rien, ni au repos ni roues et page ouvertes", function()
			for _, scene in Avis.liste do
				Scenes.repos(w)
				w.avance(9, 0.15)
				scene.run(w)
				expect(table.concat(Controle.fautes(w, scene, Faux), "\n")).to.equal("")
			end
			expect(table.concat(w.errors, "\n")).to.equal("")
		end)

		it("disparaît seule, sans rien envoyer", function()
			Scenes.repos(w)
			w.avance(70, 0.5)
			w.envoie("MentorOffered", { userId = 21, name = "Ana" })
			w.avance(0.6)
			expect(visible(w)).to.equal(true)
			w.avance(9, 0.2)
			expect(visible(w)).to.equal(false)
			expect(bouton(w, "Yes")).to.equal(nil)
		end)

		it("refuser répond au serveur et passe à la demande suivante", function()
			w.envoie("TradeState", {
				incoming = {
					{ requestId = "r1", fromUserId = 2, fromName = "Ana" },
					{ requestId = "r2", fromUserId = 3, fromName = "Bo" },
				},
			})
			w.avance(0.6)
			w.fire(bouton(w, "No"), "Activated")
			w.avance(0.6)
			expect(envois[1][1]).to.equal("r1")
			expect(envois[1][2]).to.equal(false)
			expect(visible(w)).to.equal(true)
			w.fire(bouton(w, "Yes"), "Activated")
			w.avance(0.6)
			expect(envois[2][1]).to.equal("r2")
			expect(envois[2][2]).to.equal(true)
			expect(visible(w)).to.equal(false)
		end)
	end)
end
