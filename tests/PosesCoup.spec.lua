--!nocheck
-- Calage du coup visuel sur l'impact du serveur (Poses.choisir) pour chaque morphotype.
local Poses
if game ~= nil then
	Poses =
		require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").logic.monstres.Poses)
else
	Poses = require("../src/shared/logic/monstres/Poses")
end

local MORPHOTYPES = {
	"Quadrupede",
	"Bipede",
	"Massif",
	"Amorphe",
	"Flottant",
	"Volant",
	"Crustace",
	"Serpentiforme",
}
local RECUPERATION = 0.25 -- Equilibrage.m1.recuperation
local INTERVALLE = 0.25 -- Equilibrage.m1.intervalle

local function attaque(prep: number, coups: number, depuis: number)
	return {
		etat = "idle",
		depuisEtat = 5,
		horloge = 5,
		cycles = 0,
		vitesse = 0,
		attaque = {
			genre = "m1",
			depuis = depuis,
			preparation = prep,
			duree = prep + (coups - 1) * INTERVALLE + RECUPERATION,
			numero = 1,
		},
	}
end

return function()
	describe("calage du coup visuel", function()
		it(
			"le coup du geste tombe quand le serveur frappe, quelle que soit la préparation",
			function()
				for _, morphotype in MORPHOTYPES do
					for _, prep in { 0.15, 0.25, 0.35 } do
						for _, coups in { 1, 2 } do
							local duree = prep + (coups - 1) * INTERVALLE + RECUPERATION
							local _, coup = Poses.decoupeM1(morphotype, prep, duree)
							-- La préparation n'est accélérée que de ×2 au plus : au-delà, le coup tombe un peu plus tard.
							local attendu = if coup > 2 * prep
								then prep + (coup - 2 * prep)
								else prep
							local choix = Poses.choisir(morphotype, attaque(prep, coups, attendu))
							expect(choix.anim).to.equal("m1")
							expect(choix.t).to.be.near(coup, 1e-6)
						end
					end
				end
			end
		)

		it("ne retarde plus la frappe de la gelée (coup à préparation + 0,12 s)", function()
			-- Avant : t = depuis, donc le coup visuel arrivait 0,12 s après les dégâts.
			local prep = 0.3
			local _, coup = Poses.decoupeM1("Amorphe", prep, prep)
			local choix = Poses.choisir("Amorphe", attaque(prep, 1, prep))
			expect(choix.t).to.be.near(coup, 1e-6)
			expect(coup > prep).to.equal(true)
		end)

		it("le temps du geste avance sans saut ni retour en arrière", function()
			for _, morphotype in MORPHOTYPES do
				for _, prep in { 0.15, 0.3 } do
					local precedent = nil
					local depuis = 0
					while depuis <= prep + 0.6 do
						local choix = Poses.choisir(morphotype, attaque(prep, 2, depuis))
						if choix.anim == "m1" then
							if precedent ~= nil then
								local pas = choix.t - precedent
								expect(pas >= -1e-9).to.equal(true)
								-- Pas de 1/60 s : jamais plus de ×2 de vitesse (bornée par ACCELERATION_PREPARATION_MAX).
								expect(pas <= 2 / 60 + 1e-9).to.equal(true)
							end
							precedent = choix.t
						else
							precedent = nil
						end
						depuis += 1 / 60
					end
				end
			end
		end)

		it("instantM1 retarde le départ d'un geste dont le coup vient avant l'impact", function()
			expect(Poses.instantM1(0.3, 0.2, 0.1)).to.be.near(0, 1e-9)
			expect(Poses.instantM1(0.3, 0.2, 0.3)).to.be.near(0.2, 1e-9)
			expect(Poses.instantM1(0.3, 0.2, 0.05) < 0).to.equal(true)
		end)
	end)
end
