--!nocheck
local VieStatique
if game ~= nil then
	local shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	VieStatique = require(shared.logic.monstres.VieStatique)
else
	VieStatique = require("../src/shared/logic/monstres/VieStatique")
end

local function entree(cle, extra)
	local e = {
		morphotype = "Quadrupede",
		cle = cle,
		horloge = 1.3,
		cycles = 0.25,
		vitesse = 0,
		depuisCoup = nil,
		phase = 0.4,
	}
	for k, v in extra or {} do
		e[k] = v
	end
	return e
end

return function()
	describe("VieStatique.ajouter", function()
		it(
			"fait respirer un modèle immobile (échelle en hauteur différente de 1, bornée)",
			function()
				local mini, maxi = 2, 0
				for i = 0, 100 do
					local _, ech =
						VieStatique.ajouter({}, nil, entree("repos", { horloge = i * 0.1 }))
					mini, maxi = math.min(mini, ech.y), math.max(maxi, ech.y)
					expect(ech.y > 0.9 and ech.y < 1.1).to.equal(true)
				end
				expect(maxi - mini > 0.04).to.equal(true)
			end
		)

		it(
			"incline le modèle vers l'avant (rx négatif) en marche rapide et le fait rouler",
			function()
				local pose = VieStatique.ajouter({}, nil, entree("course", { vitesse = 12 }))
				expect(pose.Racine.rx < 0).to.equal(true)
				expect(pose.Racine.rz ~= 0).to.equal(true)
			end
		)

		it("recule au coup reçu (rx positif) puis s'arrête", function()
			local pose = VieStatique.ajouter({}, nil, entree("reaction1", { depuisCoup = 0.17 }))
			expect(pose.Racine.rx > 0).to.equal(true)
			local apres, ech = VieStatique.ajouter({}, nil, entree("repos", { depuisCoup = 2 }))
			expect(math.abs(apres.Racine.rx) < 1e-9).to.equal(true)
			expect(math.abs(ech.y - 1) < 0.04).to.equal(true)
		end)

		it("ne touche pas un monstre mort", function()
			local pose = { Racine = { y = 0.2 } }
			local sortie, ech = VieStatique.ajouter(pose, { x = 1, y = 0.5, z = 1 }, entree("mort"))
			expect(sortie).to.equal(pose)
			expect(ech.y).to.equal(0.5)
		end)

		it("n'ajoute pas de respiration à un flottant (déjà animé)", function()
			local _, ech =
				VieStatique.ajouter({}, nil, entree("repos", { morphotype = "Flottant" }))
			expect(ech.y).to.equal(1)
		end)

		it("la gélatine fait un petit rebond à l'attente, puis frémit", function()
			-- phase 0 : le rebond occupe les 0,8 premières secondes de chaque période de 4,6 s.
			local plusHaut, plusBas, saut = 0, math.huge, 0
			for i = 0, 79 do
				local pose, ech = VieStatique.ajouter(
					{},
					nil,
					entree("repos", { morphotype = "Amorphe", horloge = i * 0.01, phase = 0 })
				)
				plusHaut = math.max(plusHaut, ech.y)
				plusBas = math.min(plusBas, ech.y)
				saut = math.max(saut, pose.Racine.y)
			end
			expect(plusHaut > 1.1).to.equal(true) -- étirement en l'air
			expect(plusBas < 0.92).to.equal(true) -- accroupi
			expect(saut > 0.04 and saut <= 0.061).to.equal(true) -- saut de 6 % de la hauteur au plus
			-- Pas de saut d'image à image (0,01 s) : le rebond reste lisse.
			local avant = VieStatique.ajouter(
				{},
				nil,
				entree("repos", { morphotype = "Amorphe", horloge = 0.4, phase = 0 })
			)
			local apres = VieStatique.ajouter(
				{},
				nil,
				entree("repos", { morphotype = "Amorphe", horloge = 0.41, phase = 0 })
			)
			expect(math.abs(apres.Racine.y - avant.Racine.y) < 0.01).to.equal(true)
			-- Le frémissement s'éteint : 3 s après le rebond, plus de déformation.
			local _, ech = VieStatique.ajouter(
				{},
				nil,
				entree("repos", { morphotype = "Amorphe", horloge = 4.0, phase = 0 })
			)
			expect(math.abs(ech.y - 1) < 0.001).to.equal(true)
		end)

		it(
			"un crabe sans pattes articulées trotte : lacet et rebond rapides en marche, rien à l'arrêt",
			function()
				local lacetCrabe, lacetLoup = 0, 0
				local rebonds = 0
				local precedent = 0
				for i = 0, 60 do
					local cycles = i * 0.02
					local c = VieStatique.ajouter(
						{},
						nil,
						entree("marche", { morphotype = "Crustace", vitesse = 5, cycles = cycles })
					)
					local l = VieStatique.ajouter(
						{},
						nil,
						entree("marche", { vitesse = 5, cycles = cycles })
					)
					lacetCrabe = math.max(lacetCrabe, math.abs(c.Racine.ry or 0))
					lacetLoup = math.max(lacetLoup, math.abs(l.Racine.ry or 0))
					if i > 0 and (c.Racine.y - precedent) * (c.Racine.y - precedent) > 0 then
						rebonds += 1
					end
					precedent = c.Racine.y
					expect(math.abs(c.Racine.ry or 0) < 0.1).to.equal(true)
				end
				expect(lacetCrabe > 0.03).to.equal(true)
				expect(lacetLoup).to.equal(0)
				expect(rebonds > 30).to.equal(true)
				local repos =
					VieStatique.ajouter({}, nil, entree("repos", { morphotype = "Crustace" }))
				expect(repos.Racine.ry).to.equal(0)
			end
		)

		it("additionne à la pose Racine du morphotype sans modifier la table reçue", function()
			local pose = { Racine = { y = 0.05, rx = 0.1, x = 0.2 }, Tete = { rx = 1 } }
			local sortie = VieStatique.ajouter(pose, nil, entree("marche", { vitesse = 5 }))
			expect(pose.Racine.y).to.equal(0.05)
			expect(sortie.Racine.x).to.equal(0.2)
			expect(sortie.Racine.y > 0.05).to.equal(true)
			expect(sortie.Tete).to.equal(pose.Tete)
		end)
	end)
end
