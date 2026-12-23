--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local VfxZone = Loader.load("logic", "VfxZone")
local Skills = Loader.load("logic", "Skills")
local SkillData = Loader.load("data", "SkillData")

-- Mêmes données, sans la tolérance serveur : c'est ce que l'indicateur doit montrer.
local exact = table.clone(SkillData)
exact.rangeTolerance = 0
local skills = Skills.new(exact)

return function()
	describe("zone au sol", function()
		it("correspond exactement à la zone touchée (cône, ligne, cercle)", function()
			local wrong = {}
			for _, list in SkillData.classes do
				for _, def in list do
					local kind = def.shape.kind
					if kind == "single" or kind == "self" then
						continue
					end
					local area = VfxZone.fromShape(def.shape)
					-- Le lanceur vise vers +z ; un cercle lancé est centré sur le point visé.
					local aim = { x = 0, z = if area.anchor == "aim" then 20 else 10 }
					if area.anchor == "caster" and kind == "circle" then
						aim = { x = 0, z = 0 }
					end
					local center = if area.anchor == "aim" then aim.z else 0
					for x = -27.3, 27.3, 2.1 do
						for z = -27.3, 51.3, 2.3 do
							local hit = skills.inArea(
								def.id,
								{ x = 0, z = 0 },
								aim,
								{ x = x, z = z }
							)
							if hit ~= VfxZone.contains(area, x, z - center) then
								table.insert(wrong, `{def.id} en {x};{z}`)
							end
						end
					end
				end
			end
			if #wrong > 0 then
				print(table.concat(wrong, "\n", 1, math.min(#wrong, 8)))
			end
			expect(#wrong).to.equal(0)
		end)

		it("garde le contour, le remplissage et le bord dans la zone", function()
			local outside = 0
			for _, shape in
				{
					{ kind = "cone", range = 14, angle = 120 },
					{ kind = "line", range = 24, width = 6 },
					{ kind = "circle", range = 0, radius = 14 },
					{ kind = "single", range = 14 },
					{ kind = "self" },
				}
			do
				local area = VfxZone.fromShape(shape)
				for _, list in
					{ VfxZone.outline(area, 3), VfxZone.scatter(area, 30), VfxZone.rim(area, 12) }
				do
					expect(#list > 3).to.equal(true)
					for _, point in list do
						if not VfxZone.contains(area, point.x, point.z) then
							outside += 1
						end
					end
				end
			end
			expect(outside).to.equal(0)
		end)

		it("centre la zone au bon endroit", function()
			expect(VfxZone.fromShape({ kind = "circle", range = 50, radius = 10 }).anchor).to.equal(
				"aim"
			)
			expect(VfxZone.fromShape({ kind = "circle", range = 0, radius = 14 }).anchor).to.equal(
				"caster"
			)
			expect(VfxZone.fromShape({ kind = "single", range = 14 }).anchor).to.equal("target")
		end)
	end)

	describe("nombre de pièces d'un télégraphe", function()
		local LOW, NORMAL = 0.5, 1
		local LOW_CAP, NORMAL_CAP = 40, 90
		local samples = {
			VfxZone.circle(8),
			VfxZone.circle(20),
			VfxZone.fromShape({ kind = "cone", range = 16, angle = 90 }),
			VfxZone.fromShape({ kind = "cone", range = 14, angle = 120 }),
			VfxZone.fromShape({ kind = "line", range = 24, width = 6 }),
			VfxZone.fromShape({ kind = "line", range = 22, width = 5 }),
		}

		it("reste sous 40 pièces en qualité basse et 90 en qualité normale", function()
			for _, area in samples do
				expect(VfxZone.plan(area, LOW).total <= LOW_CAP).to.equal(true)
				expect(VfxZone.plan(area, NORMAL).total <= NORMAL_CAP).to.equal(true)
				expect(VfxZone.plan(area, nil).total <= NORMAL_CAP).to.equal(true)
			end
		end)

		it("borne aussi toutes les zones réelles de SkillData", function()
			local worst = 0
			for _, list in SkillData.classes do
				for _, def in list do
					if def.shape.kind ~= "single" and def.shape.kind ~= "self" then
						local area = VfxZone.fromShape(def.shape)
						local plan = VfxZone.plan(area, LOW)
						worst = math.max(worst, plan.total)
						expect(plan.total <= LOW_CAP).to.equal(true)
						expect(VfxZone.plan(area, NORMAL).total <= NORMAL_CAP).to.equal(true)
					end
				end
			end
			expect(worst > 0).to.equal(true)
		end)

		it("a autant de contours sombres que de traits clairs, ou aucun", function()
			for _, area in samples do
				for _, density in { LOW, NORMAL } do
					local plan = VfxZone.plan(area, density)
					expect(plan.rimParts == 0 or plan.rimParts == plan.edgeParts).to.equal(true)
					expect(plan.rim).to.equal(plan.rimParts > 0)
					expect(plan.total).to.equal(plan.edgeParts + plan.rimParts + plan.surfaceParts)
				end
			end
		end)

		it("ne demande jamais plus de pièces en qualité basse qu'en qualité normale", function()
			for _, area in samples do
				expect(VfxZone.plan(area, LOW).total <= VfxZone.plan(area, NORMAL).total).to.equal(
					true
				)
			end
		end)

		it(
			"garde le contour fermé : au moins 12 points pour un cercle, 4 pour une ligne",
			function()
				expect(VfxZone.plan(VfxZone.circle(20), LOW).edgeParts >= 12).to.equal(true)
				expect(VfxZone.plan(samples[5], LOW).edgeParts >= 4).to.equal(true)
			end
		)
	end)
end
