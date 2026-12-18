--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local DangerZones = Loader.load("logic", "DangerZones")

-- Zone de référence : niveaux 10 à 20, comme la Lisière grise de docs_studio/zones.txt.
local MIN, MAX = 10, 20

return function()
	describe("DangerZones.bandOf : bandes selon l'écart de niveaux", function()
		it(
			"classe une zone facile quand le joueur dépasse le maximum de 5 niveaux ou plus",
			function()
				expect(DangerZones.bandOf(MAX + 5, MIN, MAX)).to.equal("sure")
				expect(DangerZones.bandOf(MAX + 30, MIN, MAX)).to.equal("sure")
			end
		)

		it("classe une zone adaptée entre le minimum moins 2 et le maximum plus 4", function()
			expect(DangerZones.bandOf(MAX + 4, MIN, MAX)).to.equal("adaptee")
			expect(DangerZones.bandOf(MIN, MIN, MAX)).to.equal("adaptee")
			expect(DangerZones.bandOf(MIN - 2, MIN, MAX)).to.equal("adaptee")
		end)

		it("classe une zone risquée de 3 à 6 niveaux sous le minimum", function()
			expect(DangerZones.bandOf(MIN - 3, MIN, MAX)).to.equal("risquee")
			expect(DangerZones.bandOf(MIN - 6, MIN, MAX)).to.equal("risquee")
		end)

		it("classe une zone mortelle à plus de 6 niveaux sous le minimum", function()
			expect(DangerZones.bandOf(MIN - 7, MIN, MAX)).to.equal("mortelle")
			expect(DangerZones.bandOf(1, MIN, MAX)).to.equal("mortelle")
		end)

		it("respecte exactement les bornes des seuils", function()
			expect(DangerZones.bandOf(MAX + DangerZones.OVERLEVEL_MARGIN - 1, MIN, MAX)).to.equal(
				"adaptee"
			)
			expect(DangerZones.bandOf(MIN - DangerZones.TOLERANCE, MIN, MAX)).to.equal("adaptee")
			expect(DangerZones.bandOf(MIN - DangerZones.TOLERANCE - 1, MIN, MAX)).to.equal(
				"risquee"
			)
			expect(DangerZones.bandOf(MIN - DangerZones.RISKY_GAP - 1, MIN, MAX)).to.equal(
				"mortelle"
			)
		end)

		it("devient moins dangereuse à mesure que le niveau du joueur monte", function()
			-- Plus le joueur monte, moins la zone est dangereuse : le rang des bandes ne doit jamais baisser.
			local rank = { mortelle = 0, risquee = 1, adaptee = 2, sure = 3 }
			local previous = -1
			for level = 1, 40 do
				local current = rank[DangerZones.bandOf(level, MIN, MAX)]
				expect(current >= previous).to.be.ok()
				previous = current
			end
		end)

		it("échange minimum et maximum s'ils sont inversés", function()
			expect(DangerZones.bandOf(15, MAX, MIN)).to.equal(DangerZones.bandOf(15, MIN, MAX))
		end)

		it("ramène un niveau fractionnaire à l'entier inférieur", function()
			expect(DangerZones.bandOf(MIN - 3.9, MIN, MAX)).to.equal(
				DangerZones.bandOf(MIN - 4, MIN, MAX)
			)
		end)

		it("traite un niveau NaN ou infini comme le niveau 1", function()
			expect(DangerZones.bandOf(0 / 0, MIN, MAX)).to.equal(DangerZones.bandOf(1, MIN, MAX))
			expect(DangerZones.bandOf(math.huge, MIN, MAX)).to.equal(
				DangerZones.bandOf(1, MIN, MAX)
			)
		end)

		it("ramène un niveau négatif ou nul au niveau 1", function()
			expect(DangerZones.bandOf(-4, MIN, MAX)).to.equal(DangerZones.bandOf(1, MIN, MAX))
		end)
	end)

	describe("DangerZones.assess : verdict complet", function()
		it("ne demande pas d'avertissement pour une zone adaptée ou facile", function()
			local adapted = DangerZones.assess(MIN, MIN, MAX)
			expect(adapted.warn).to.never.be.ok()
			expect(adapted.warning).to.equal("")
			expect(DangerZones.assess(MAX + 10, MIN, MAX).warn).to.never.be.ok()
		end)

		it("affiche un avertissement en français pour une zone risquée ou mortelle", function()
			local risky = DangerZones.assess(MIN - 4, MIN, MAX)
			expect(risky.warn).to.be.ok()
			expect(risky.warning).to.never.equal("")
			local deadly = DangerZones.assess(1, MIN, MAX)
			expect(deadly.warn).to.be.ok()
			expect(deadly.warning).to.never.equal("")
		end)

		it("donne une icône identifiante pour le daltonisme, par bande", function()
			expect(DangerZones.assess(MIN, MIN, MAX).icon).to.equal("check")
			expect(DangerZones.assess(MIN - 4, MIN, MAX).icon).to.equal("warn1")
			expect(DangerZones.assess(1, MIN, MAX).icon).to.equal("skull")
		end)

		it("donne une couleur RGB à trois canaux entre 0 et 255", function()
			for level = 1, 40 do
				local color = DangerZones.assess(level, MIN, MAX).color
				expect(#color).to.equal(3)
				for i = 1, 3 do
					expect(color[i] >= 0 and color[i] <= 255).to.be.ok()
				end
			end
		end)

		it("donne des libellés différents pour chaque bande", function()
			local labels = {
				DangerZones.assess(MAX + 10, MIN, MAX).label,
				DangerZones.assess(MIN, MIN, MAX).label,
				DangerZones.assess(MIN - 4, MIN, MAX).label,
				DangerZones.assess(1, MIN, MAX).label,
			}
			for i = 1, 4 do
				for j = i + 1, 4 do
					expect(labels[i]).to.never.equal(labels[j])
				end
			end
		end)

		it("renvoie une table neuve à chaque appel (la couleur n'est pas partagée)", function()
			local first = DangerZones.assess(MIN, MIN, MAX)
			first.color[1] = 0
			expect(DangerZones.assess(MIN, MIN, MAX).color[1]).to.never.equal(0)
		end)

		it("est déterministe : mêmes entrées, même verdict", function()
			local first = DangerZones.assess(7, MIN, MAX)
			local again = DangerZones.assess(7, MIN, MAX)
			expect(again.band).to.equal(first.band)
			expect(again.label).to.equal(first.label)
		end)

		it("reste cohérent avec bandOf pour les niveaux 1 à 60", function()
			for level = 1, 60 do
				expect(DangerZones.assess(level, MIN, MAX).band).to.equal(
					DangerZones.bandOf(level, MIN, MAX)
				)
			end
		end)
	end)
end
