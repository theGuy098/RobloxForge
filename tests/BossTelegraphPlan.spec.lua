--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local BossTelegraphPlan = Loader.load("logic", "BossTelegraphPlan")
local Telegraph = Loader.load("logic", "Telegraph")
local BossPhaseData = Loader.load("data", "BossPhaseData")

local function near(a: number, b: number): boolean
	return math.abs(a - b) < 1e-6
end

local ANCHORS = {
	boss = { x = 10, z = 20 },
	target = { x = -4, z = 5 },
	forward = { x = 0, z = 1 },
}

local function attaque(shapes: { any }, windup: number?)
	return { id = "test", name = "Test", kind = "lourd", windup = windup or 1.2, shapes = shapes }
end

return function()
	describe("affichage du préavis", function()
		it("garde un préavis déjà au-dessus du plancher tactile", function()
			expect(BossTelegraphPlan.displayDuration(1.2)).to.equal(1.2)
		end)

		it("relève un préavis trop court jusqu'au plancher de 0,9 s", function()
			expect(BossTelegraphPlan.displayDuration(0.5)).to.equal(0.9)
		end)

		it("accepte exactement le plancher sans le modifier", function()
			expect(BossTelegraphPlan.displayDuration(0.9)).to.equal(0.9)
		end)

		it("refuse un préavis absent, nul, négatif ou non fini", function()
			for _, valeur in { 0, -1, 0 / 0, math.huge } do
				local duree, raison = BossTelegraphPlan.displayDuration(valeur)
				expect(duree).to.never.be.ok()
				expect(raison).to.be.ok()
			end
		end)
	end)

	describe("niveau de danger", function()
		it("suit la phase : jaune, orange, rouge", function()
			expect(BossTelegraphPlan.dangerForPhase(1)).to.equal("jaune")
			expect(BossTelegraphPlan.dangerForPhase(2)).to.equal("orange")
			expect(BossTelegraphPlan.dangerForPhase(3)).to.equal("rouge")
		end)

		it("reste sur rouge au-delà de la dernière phase connue", function()
			expect(BossTelegraphPlan.dangerForPhase(4)).to.equal("rouge")
		end)

		it("refuse les numéros de phase non entiers ou inférieurs à 1", function()
			expect(BossTelegraphPlan.dangerForPhase(0)).to.never.be.ok()
			expect(BossTelegraphPlan.dangerForPhase(1.5)).to.never.be.ok()
		end)
	end)

	describe("construction du plan", function()
		it("place une zone ancrée sur le joueur à sa position visée", function()
			local plan = BossTelegraphPlan.build(
				attaque({ { kind = "circle", x = 0, z = 0, radius = 11, ancre = "joueur" } }),
				1,
				ANCHORS,
				100
			)
			expect(plan).to.be.ok()
			expect(plan.zones[1].shape.x).to.equal(-4)
			expect(plan.zones[1].shape.z).to.equal(5)
		end)

		it("décale une forme ancrée sur le boss vers l'avant du boss", function()
			local plan = BossTelegraphPlan.build(
				attaque({ { kind = "circle", x = 0, z = 14, radius = 11, ancre = "boss" } }),
				2,
				ANCHORS,
				0
			)
			expect(near(plan.zones[1].shape.x, 10)).to.be.ok()
			expect(near(plan.zones[1].shape.z, 34)).to.be.ok()
		end)

		it("tourne les formes avec le devant du boss", function()
			local anchors =
				{ boss = { x = 0, z = 0 }, target = { x = 0, z = 0 }, forward = { x = 1, z = 0 } }
			local plan = BossTelegraphPlan.build(
				attaque({ { kind = "circle", x = 0, z = 14, radius = 11, ancre = "boss" } }),
				1,
				anchors,
				0
			)
			expect(near(plan.zones[1].shape.x, 14)).to.be.ok()
			expect(near(plan.zones[1].shape.z, 0)).to.be.ok()
		end)

		it("oriente une bande selon le devant du boss", function()
			local anchors =
				{ boss = { x = 0, z = 0 }, target = { x = 0, z = 0 }, forward = { x = 1, z = 0 } }
			local plan = BossTelegraphPlan.build(
				attaque({
					{
						kind = "line",
						x = 0,
						z = 0,
						dirX = 0,
						dirZ = 1,
						width = 4,
						length = 12,
						ancre = "boss",
					},
				}),
				1,
				anchors,
				0
			)
			local shape = plan.zones[1].shape
			expect(near(shape.dirX, 1)).to.be.ok()
			expect(near(shape.dirZ, 0)).to.be.ok()
			expect(shape.length).to.equal(12)
			expect(shape.width).to.equal(4)
		end)

		it("ne modifie pas la compétence d'origine", function()
			local formes =
				{ { kind = "circle", x = 0, z = 14, radius = 11, ancre = "boss", delay = 0.35 } }
			BossTelegraphPlan.build(attaque(formes), 1, ANCHORS, 0)
			expect(formes[1].ancre).to.equal("boss")
			expect(formes[1].delay).to.equal(0.35)
			expect(formes[1].z).to.equal(14)
		end)

		it("décale le début de chaque zone selon son délai", function()
			local plan = BossTelegraphPlan.build(
				attaque({
					{ kind = "circle", x = 0, z = 0, radius = 11, ancre = "joueur", delay = 0 },
					{ kind = "circle", x = 0, z = 14, radius = 16, ancre = "boss", delay = 0.35 },
				}),
				1,
				ANCHORS,
				50
			)
			expect(plan.zones[1].startedAt).to.equal(50)
			expect(plan.zones[2].startedAt).to.equal(50.35)
			expect(near(plan.endsAt, 50.35 + 1.2)).to.be.ok()
		end)

		it("applique le préavis affiché à chaque zone", function()
			local plan = BossTelegraphPlan.build(
				attaque({ { kind = "circle", x = 0, z = 0, radius = 11, ancre = "joueur" } }, 0.5),
				1,
				ANCHORS,
				0
			)
			expect(plan.duration).to.equal(0.9)
			expect(plan.zones[1].windup).to.equal(0.9)
		end)

		it("prend le niveau de danger de la phase, sauf s'il est imposé", function()
			local formes = { { kind = "circle", x = 0, z = 0, radius = 11, ancre = "joueur" } }
			local parPhase = BossTelegraphPlan.build(attaque(formes), 3, ANCHORS, 0)
			local impose = BossTelegraphPlan.build(attaque(formes), 3, ANCHORS, 0, "jaune")
			expect(parPhase.danger).to.equal("rouge")
			expect(impose.danger).to.equal("jaune")
			expect(impose.zones[1].pattern).to.equal("dotted")
		end)

		it("ramène un vecteur devant nul à l'axe z sans erreur", function()
			local anchors =
				{ boss = { x = 0, z = 0 }, target = { x = 0, z = 0 }, forward = { x = 0, z = 0 } }
			local plan = BossTelegraphPlan.build(
				attaque({ { kind = "circle", x = 0, z = 5, radius = 3, ancre = "boss" } }),
				1,
				anchors,
				0
			)
			expect(near(plan.zones[1].shape.z, 5)).to.be.ok()
		end)

		it("est déterministe : mêmes entrées, même plan", function()
			local formes = {
				{
					kind = "cone",
					x = 0,
					z = 0,
					dirX = 0,
					dirZ = 1,
					radius = 20,
					angle = 90,
					ancre = "boss",
				},
			}
			local premier = BossTelegraphPlan.build(attaque(formes), 2, ANCHORS, 7)
			local second = BossTelegraphPlan.build(attaque(formes), 2, ANCHORS, 7)
			expect(premier.endsAt).to.equal(second.endsAt)
			expect(premier.zones[1].shape.x).to.equal(second.zones[1].shape.x)
			expect(premier.zones[1].shape.z).to.equal(second.zones[1].shape.z)
		end)
	end)

	describe("refus des entrées invalides", function()
		it("refuse une ancre inconnue en donnant la raison", function()
			local plan, raison = BossTelegraphPlan.build(
				attaque({ { kind = "circle", x = 0, z = 0, radius = 11, ancre = "ailleurs" } }),
				1,
				ANCHORS,
				0
			)
			expect(plan).to.never.be.ok()
			expect(raison).to.be.ok()
		end)

		it("refuse une compétence sans forme", function()
			local plan, raison = BossTelegraphPlan.build(attaque({}), 1, ANCHORS, 0)
			expect(plan).to.never.be.ok()
			expect(raison).to.be.ok()
		end)

		it("refuse une forme géométriquement invalide", function()
			local plan, raison = BossTelegraphPlan.build(
				attaque({ { kind = "circle", x = 0, z = 0, radius = 0, ancre = "joueur" } }),
				1,
				ANCHORS,
				0
			)
			expect(plan).to.never.be.ok()
			expect(string.find(raison, "forme 1", 1, true)).to.be.ok()
		end)

		it("refuse des ancres manquantes ou une phase invalide", function()
			local formes = { { kind = "circle", x = 0, z = 0, radius = 11, ancre = "joueur" } }
			expect(BossTelegraphPlan.build(attaque(formes), 1, { boss = ANCHORS.boss }, 0)).to.never.be.ok()
			expect(BossTelegraphPlan.build(attaque(formes), 0, ANCHORS, 0)).to.never.be.ok()
		end)
	end)

	describe("données réelles des boss", function()
		it(
			"rend jouable chaque compétence nommée, en tactile, sans modifier les données",
			function()
				for _, bossId in BossPhaseData.order do
					local boss = BossPhaseData.bosses[bossId]
					for _, skill in boss.skills do
						local plan, raison = BossTelegraphPlan.build(skill, 2, ANCHORS, 0)
						expect(raison).to.never.be.ok()
						expect(plan).to.be.ok()
						local problems = Telegraph.validate(skill, true)
						expect(#problems).to.equal(0)
					end
				end
			end
		)
	end)
end
