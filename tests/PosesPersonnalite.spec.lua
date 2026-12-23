--!nocheck
-- Personnalité de chaque squelette : la gelée rebondit, le colosse est lent puis lourd, le rongeur est nerveux.
local Poses
if game ~= nil then
	Poses =
		require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").logic.monstres.Poses)
else
	Poses = require("../src/shared/logic/monstres/Poses")
end

local function params(morphotype: string, extra: any?)
	local p = Poses.params(morphotype, { vitesse = 1, amplitude = 1, posture = 0 }, 0)
	for k, v in extra or {} do
		p[k] = v
	end
	return p
end

local function maxi(liste: { number }): number
	local m = -math.huge
	for _, v in liste do
		m = math.max(m, v)
	end
	return m
end

return function()
	describe("gelée : s'écrase et rebondit", function()
		it("dépasse sa hauteur de repos après l'écrasement du coup, puis s'y pose", function()
			local p = params("Amorphe", { duree = 0.3, style = "ecrasement" })
			local _, repos = Poses.compute("Amorphe", "repos", 0, p)
			local hauteurRepos = repos.y
			local apres = {}
			-- Le coup est à prep + 0,12 s, le retour dure 0,3 s.
			for i = 0, 30 do
				local _, e = Poses.compute("Amorphe", "m1", 0.42 + i * 0.01, p)
				table.insert(apres, e.y)
			end
			expect(maxi(apres) > hauteurRepos + 0.03).to.equal(true)
			expect(apres[#apres]).to.be.near(hauteurRepos, 0.01)
		end)

		it("s'écrase au coup reçu au lieu d'un frémissement", function()
			local p = params("Amorphe")
			local _, repos = Poses.compute("Amorphe", "repos", 0, p)
			local _, touche = Poses.compute("Amorphe", "reaction", 0.0, p)
			expect(touche.y < repos.y * 0.8).to.equal(true)
			expect(touche.x > repos.x * 1.1).to.equal(true)
			-- Fin de la réaction : retour au repos.
			local _, fin = Poses.compute("Amorphe", "reaction", 0.4, p)
			expect(fin.y).to.be.near(repos.y, 0.02)
		end)

		it("la frappe écrasée reste plus basse que le repos à l'impact", function()
			local p = params("Amorphe", { duree = 0.3, style = "ecrasement" })
			local _, repos = Poses.compute("Amorphe", "repos", 0, p)
			local _, impact = Poses.compute("Amorphe", "m1", 0.42, p)
			expect(impact.y < repos.y * 0.85).to.equal(true)
			expect(impact.x > repos.x * 1.2).to.equal(true)
		end)
	end)

	describe("colosse : lent puis lourd", function()
		local d = 0.55
		local function bras(allure: string?, t: number)
			local p = params("Massif", { duree = d, style = "coup_poing", allure = allure })
			return (Poses.compute("Massif", "m1", t, p))
		end

		it("tient l'impact au lieu de relever tout de suite le bras", function()
			local impact, tenu = bras("lourd", 0.65 * d), bras("lourd", 0.78 * d)
			expect(tenu.EpauleD.rx).to.be.near(impact.EpauleD.rx, 1e-6)
			-- Un bipède ordinaire relève déjà le bras au même instant.
			local normalImpact, normalTard = bras(nil, 0.65 * d), bras(nil, 0.78 * d)
			expect(math.abs(normalTard.EpauleD.rx - normalImpact.EpauleD.rx) > 0.2).to.equal(true)
		end)

		it(
			"n'accélère sa frappe qu'à la fin : à mi-course le bras est loin d'avoir fini",
			function()
				-- Part de la course du bras (de la montée à l'impact) accomplie à 0,58 d.
				local function avancement(allure: string?): number
					local debut, mi, fin =
						bras(allure, 0.4 * d), bras(allure, 0.58 * d), bras(allure, 0.65 * d)
					return (mi.EpauleD.rx - debut.EpauleD.rx) / (fin.EpauleD.rx - debut.EpauleD.rx)
				end
				expect(avancement("lourd") < 0.45).to.equal(true)
				expect(avancement(nil) > 0.6).to.equal(true)
			end
		)

		it(
			"annonce : recule et renverse le buste ; impact : s'enfonce, fend vers l'avant, plonge le buste",
			function()
				local annonce = bras("lourd", 0.5 * d)
				expect(annonce.Racine.z > 0.02).to.equal(true) -- pas en arrière (+Z)
				expect(annonce.Poitrine.rx > 0.15).to.equal(true) -- buste renversé
				local impact = bras("lourd", 0.65 * d)
				expect(impact.Racine.y < -0.02).to.equal(true)
				expect(impact.Racine.z < -0.05).to.equal(true) -- tout le corps part vers l'avant (-Z)
				expect(impact.Poitrine.rx < -0.15).to.equal(true) -- buste plongé
				local normal = bras(nil, 0.65 * d)
				expect((normal.Racine and normal.Racine.y or 0) > -0.02).to.equal(true)
			end
		)

		it("encaisse un coup reçu en bougeant moins qu'un bipède ordinaire", function()
			local function recul(allure: string?)
				local p = params("Massif", { allure = allure })
				local pose = Poses.compute("Massif", "reaction", 0.175, p)
				return pose.Poitrine.rx
			end
			expect(recul("lourd") < recul(nil) * 0.7).to.equal(true)
		end)

		it("le coup reste calé à 0,65 d : le geste est fini quand l'impact est tenu", function()
			local _, coup = Poses.decoupeM1("Massif", 0.3, d)
			expect(coup).to.be.near(0.65 * d, 1e-9)
		end)
	end)

	describe("rongeur : nerveux au repos", function()
		-- Vitesse maximale de rotation de la tête (rad/s) sur 12 s de repos.
		local function viteTete(allure: string?): (number, number)
			local p = params("Quadrupede", { allure = allure })
			local vmax, amplitudeMax, dernier = 0, 0, nil
			for i = 0, 12 * 60 do
				local pose = Poses.compute("Quadrupede", "repos", i / 60, p)
				local ry = (pose.Tete.ry or 0) + (pose.Cou.ry or 0)
				if dernier ~= nil then
					vmax = math.max(vmax, math.abs(ry - dernier) * 60)
				end
				amplitudeMax = math.max(amplitudeMax, math.abs(ry))
				dernier = ry
			end
			return vmax, amplitudeMax
		end

		it("tourne la tête bien plus vite qu'un quadrupède ordinaire", function()
			local nerveux = viteTete("furtif")
			local calme = viteTete(nil)
			expect(nerveux > 3 * calme).to.equal(true)
		end)

		it("garde un regard borné (pas de torsion excessive du cou)", function()
			local _, amplitude = viteTete("furtif")
			expect(amplitude < 1.1).to.equal(true)
		end)

		it("renifle : le nez bouge par rafales", function()
			local p = params("Quadrupede", { allure = "furtif" })
			local mini, maxiCou = math.huge, -math.huge
			for i = 0, 6 * 60 do
				local pose = Poses.compute("Quadrupede", "repos", i / 60, p)
				mini = math.min(mini, pose.Cou.rx or 0)
				maxiCou = math.max(maxiCou, pose.Cou.rx or 0)
			end
			local pCalme = params("Quadrupede")
			local miniC, maxiC = math.huge, -math.huge
			for i = 0, 6 * 60 do
				local pose = Poses.compute("Quadrupede", "repos", i / 60, pCalme)
				miniC = math.min(miniC, pose.Cou.rx or 0)
				maxiC = math.max(maxiC, pose.Cou.rx or 0)
			end
			expect((maxiCou - mini) > (maxiC - miniC) + 0.05).to.equal(true)
		end)
	end)
	describe("Volant : coup de queue du corps entier", function()
		local function corps(t: number)
			local p = { amplitude = 1, posture = 1, phase = 0, duree = 0.7, style = "coup_queue" }
			local pose = Poses.compute("Volant", "m1", t, p)
			return pose.Corps
		end

		it("annonce : se cabre et recule ; coup : plonge vers l'avant et part en avant", function()
			local annonce = corps(0.7 * 0.4)
			expect(annonce.rx > 0.1).to.equal(true)
			expect(annonce.z > 0.02).to.equal(true)
			local coup = corps(0.7 * 0.65)
			expect(coup.rx < -0.15).to.equal(true)
			expect(coup.z < -0.08).to.equal(true)
		end)
	end)
end
