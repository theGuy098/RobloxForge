--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local SkillTargeting = Loader.load("logic", "SkillTargeting")
local Skills = Loader.load("logic", "Skills")
local SkillData = Loader.load("data", "SkillData")

local skills = Skills.new(SkillData)
local tolerance = SkillData.rangeTolerance
local origin = { x = 0, z = 0 }
local facing = { x = 0, z = -1 }

local function plan(skillId, foes, allies)
	return SkillTargeting.plan(
		skills,
		skills.get(skillId),
		tolerance,
		origin,
		facing,
		foes,
		allies or { { index = 1, x = 0, z = 0, ratio = 1, self = true } }
	)
end

return function()
	it("vise l'ennemi de face plutôt que celui du dos", function()
		local result = plan("epeiste.taille", {
			{ index = 1, x = 0, z = 6 },
			{ index = 2, x = 0, z = -8 },
		})
		expect(result.foes[1]).to.equal(2)
		expect(#result.foes).to.equal(1)
	end)

	it("ne donne aucune distance sans cible à portée", function()
		local result = plan("epeiste.taille", { { index = 1, x = 0, z = -80 } })
		expect(result.distance).to.equal(nil)
		expect(#result.foes).to.equal(0)
	end)

	it("touche tous les ennemis du cône", function()
		local result = plan("epeiste.moulinet", {
			{ index = 1, x = 0, z = -8 },
			{ index = 2, x = 3, z = -8 },
			{ index = 3, x = 0, z = 8 },
		})
		expect(#result.foes).to.equal(2)
	end)

	it("lance une zone devant soi quand il n'y a personne", function()
		local result = plan("archer.volee", {})
		expect(result.aim.z < 0).to.equal(true)
		expect(result.distance > 0).to.equal(true)
	end)

	it("soigne l'allié le plus blessé, soi-même à égalité", function()
		local allies = {
			{ index = 1, x = 0, z = 0, ratio = 1, self = true },
			{ index = 2, x = 5, z = 0, ratio = 0.3, self = false },
		}
		expect(plan("clerc.baume", {}, allies).allies[1]).to.equal(2)
		allies[2].ratio = 1
		expect(plan("clerc.baume", {}, allies).allies[1]).to.equal(1)
	end)

	it("applique un renfort au lanceur seulement", function()
		local result = plan("epeiste.garde", {}, {
			{ index = 1, x = 2, z = 0, ratio = 1, self = false },
			{ index = 2, x = 0, z = 0, ratio = 1, self = true },
		})
		expect(#result.allies).to.equal(1)
		expect(result.allies[1]).to.equal(2)
	end)

	it("convertit les unités en points de vie et inversement", function()
		expect(SkillTargeting.toHealth(200, 800, 100)).to.equal(25)
		expect(SkillTargeting.toUnits(25, 800, 100)).to.equal(200)
		expect(SkillTargeting.toHealth(5, 0, 100)).to.equal(0)
	end)
end
