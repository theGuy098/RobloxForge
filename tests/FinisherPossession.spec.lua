--!nocheck
-- Le vrai FinisherService avec le faux serveur : une finition ne s'équipe pas sans la posséder.
-- Ne tourne que sous Lune.
return function()
	if game ~= nil then
		return
	end
	local Faux = (require :: any)("./support/FauxServeur")

	local function serveur(studio)
		local monde = Faux.monde({
			services = {
				Debris = { AddItem = function() end },
				RunService = {
					IsStudio = function()
						return studio
					end,
				},
			},
		})
		local Finitions = monde.service("FinisherService")
		Finitions.start()
		return monde, Finitions, monde.joueur(7, (Faux.profil(1)))
	end

	describe("FinisherPossession", function()
		it("refuse une finition non possédée et accepte celle gagnée", function()
			local monde, Finitions, joueur = serveur(false)
			expect(monde.appelle(joueur, "SetFinisher", "givre").ok).to.equal(true)
			expect(monde.appelle(joueur, "SetFinisher", "prisme").ok).to.equal(false)
			expect(joueur:GetAttribute("Finisher")).to.equal("givre")
			expect(Finitions.grant(joueur, "inconnue")).to.equal(false)
			expect(Finitions.grant(joueur, "prisme")).to.equal(true)
			expect(monde.appelle(joueur, "SetFinisher", "prisme").ok).to.equal(true)
			expect(joueur:GetAttribute("Finisher")).to.equal("prisme")
		end)

		it("laisse tout essayer dans Studio", function()
			local monde, _, joueur = serveur(true)
			expect(monde.appelle(joueur, "SetFinisher", "etoile").ok).to.equal(true)
		end)
	end)
end
