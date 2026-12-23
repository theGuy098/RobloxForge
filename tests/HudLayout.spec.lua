--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local HudLayout = Loader.load("logic", "HudLayout")

-- Les positions viennent toutes de HudLayout.elements : aucune n'est recopiée ici.
local function inside(rect, area)
	return rect.x0 >= area.x0 and rect.y0 >= area.y0 and rect.x1 <= area.x1 and rect.y1 <= area.y1
end

return function()
	describe("disposition tactile permanente", function()
		it(
			"ne chevauche aucun élément permanent ni commande Roblox sur les trois écrans",
			function()
				for _, screen in HudLayout.screens do
					local conflicts = HudLayout.conflicts(screen)
					local text = {}
					for _, pair in conflicts do
						table.insert(text, pair[1] .. "/" .. pair[2])
					end
					expect(screen.name .. " : " .. table.concat(text, ", ")).to.equal(
						screen.name .. " : "
					)
				end
			end
		)

		it("garde chaque élément dans la zone utile de l'écran", function()
			for _, screen in HudLayout.screens do
				for _, element in HudLayout.elements do
					local rect = HudLayout.rect(screen, element)
					local area = HudLayout.areaOf(screen, element.inset)
					expect(screen.name .. " " .. element.id .. " " .. tostring(inside(rect, area))).to.equal(
						screen.name .. " " .. element.id .. " true"
					)
				end
			end
		end)

		it("donne 44 px au moins à chaque cible tactile", function()
			for _, element in HudLayout.elements do
				if element.interactive then
					expect(
						element.id
							.. " "
							.. tostring(math.min(element.w, element.h) >= HudLayout.MIN_TARGET)
					).to.equal(element.id .. " true")
				end
			end
		end)

		it(
			"couvre le téléphone réel 814 x 380 (barre du haut 58, bords 27, saut de 69)",
			function()
				local real = nil
				for _, screen in HudLayout.screens do
					if screen.name == "814x380" then
						real = screen
					end
				end
				expect(real).to.be.ok()
				expect(real.insets.top).to.equal(58)
				expect(real.insets.left).to.equal(27)
				expect(real.insets.right).to.equal(27)
				expect(#HudLayout.conflicts(real)).to.equal(0)
				-- Le saut mesuré sur la capture : 69 points de diamètre, à 52 du bord droit de l'écran, à 20 du bas.
				local jump = HudLayout.rect(real, HudLayout.get("jump"))
				expect(jump.x1 - jump.x0).to.equal(69)
				expect(real.width - jump.x1).to.equal(52)
				expect(real.height - jump.y1).to.equal(20)
				-- Hauteur utile restante sous la barre : environ 320 points.
				local area = HudLayout.areaOf(real, "core")
				expect(area.y1 - area.y0).to.equal(322)
			end
		)

		it("détecte un chevauchement réel", function()
			local a = { x0 = 0, y0 = 0, x1 = 10, y1 = 10 }
			expect(HudLayout.overlaps(a, { x0 = 9, y0 = 9, x1 = 20, y1 = 20 })).to.equal(true)
			-- Des bords qui se touchent ne comptent pas.
			expect(HudLayout.overlaps(a, { x0 = 10, y0 = 0, x1 = 20, y1 = 10 })).to.equal(false)
		end)

		it("place la minimap hors du coin haut droit", function()
			local minimap = HudLayout.get("minimap")
			expect(minimap.anchorX).to.equal(0)
			for _, screen in HudLayout.screens do
				local rect = HudLayout.rect(screen, minimap)
				expect(rect.x1 < screen.width / 2).to.equal(true)
			end
		end)

		it("laisse le guide à gauche des boutons de combat", function()
			for _, screen in HudLayout.screens do
				local guide = HudLayout.rect(screen, HudLayout.get("guide"))
				local skill2 = HudLayout.rect(screen, HudLayout.get("skill2"))
				-- 8 points de jeu au moins : un panneau qui frôle un bouton se lit comme posé dessus.
				expect(guide.x1 + 8 <= skill2.x0).to.equal(true)
			end
		end)

		it(
			"range la grappe de combat à droite : Ultime au-dessus d'Attaque, centre libre",
			function()
				for _, screen in HudLayout.screens do
					local attack = HudLayout.rect(screen, HudLayout.get("attack"))
					local ultimate = HudLayout.rect(screen, HudLayout.get("ultimate"))
					local area = HudLayout.areaOf(screen, "device")
					-- L'Ultime est dans la colonne d'Attaque (au moins la moitié de sa largeur en commun) et au-dessus.
					local shared = math.min(attack.x1, ultimate.x1)
						- math.max(attack.x0, ultimate.x0)
					expect(shared >= (attack.x1 - attack.x0) / 2).to.equal(true)
					expect(ultimate.y1 <= attack.y0).to.equal(true)
					-- Toute la grappe tient dans 210 points depuis le bord droit : le milieu de l'écran reste libre.
					for _, id in { "attack", "ultimate", "dodge", "guard", "skill1", "skill2" } do
						local rect = HudLayout.rect(screen, HudLayout.get(id))
						expect(id .. " " .. tostring(area.x1 - rect.x0 <= 210)).to.equal(
							id .. " true"
						)
						-- Sous la barre Roblox du haut.
						expect(rect.y0 >= screen.insets.top).to.equal(true)
					end
				end
			end
		)

		it("convertit un élément en ancre et décalages", function()
			local anchorX, anchorY, scaleX, offsetX, scaleY, offsetY =
				HudLayout.placement(HudLayout.get("attack"))
			expect(anchorX).to.equal(1)
			expect(anchorY).to.equal(1)
			expect(scaleX).to.equal(1)
			expect(offsetX).to.equal(-12)
			expect(scaleY).to.equal(1)
			expect(offsetY).to.equal(-130)
		end)
	end)

	describe("lisibilité des boutons tactiles", function()
		local style = HudLayout.style

		it("lit la légende sur ciel clair, nuage et herbe (bouton prêt)", function()
			for name, back in style.backgrounds do
				local face = HudLayout.composite(style.face, style.faceTransparency, back)
				local ratio = HudLayout.contrast(style.caption, face)
				expect(name .. " " .. tostring(ratio >= 4.5)).to.equal(name .. " true")
			end
		end)

		it("lit la légende sur un bouton pressé", function()
			for name, back in style.backgrounds do
				local face = HudLayout.composite(style.pressedFace, style.pressedTransparency, back)
				local ratio = HudLayout.contrast(style.caption, face)
				expect(name .. " " .. tostring(ratio >= 4.5)).to.equal(name .. " true")
			end
		end)

		it("lit le compteur sur un bouton en recharge", function()
			for name, back in style.backgrounds do
				local face = HudLayout.composite(style.face, style.faceTransparency, back)
				local shaded = HudLayout.composite(style.shade, style.shadeTransparency, face)
				local ratio = HudLayout.contrast(style.caption, shaded)
				expect(name .. " " .. tostring(ratio >= 4.5)).to.equal(name .. " true")
			end
		end)

		it("lit le nom d'une capacité indisponible (3:1 au moins, texte en gras)", function()
			for name, back in style.backgrounds do
				local face = HudLayout.composite(style.face, style.faceTransparency, back)
				local shaded = HudLayout.composite(style.shade, style.unavailableTransparency, face)
				local ratio = HudLayout.contrast(style.unavailableCaption, shaded)
				expect(name .. " " .. tostring(ratio >= 3)).to.equal(name .. " true")
			end
		end)

		it("distingue l'état indisponible de l'état prêt", function()
			expect(style.unavailableCaption[1] < style.caption[1]).to.equal(true)
			expect(style.unavailableTransparency < style.shadeTransparency + 0.2).to.equal(true)
		end)
	end)
end
