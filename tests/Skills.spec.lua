--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Skills = Loader.load("logic", "Skills")
local SkillData = Loader.load("data", "SkillData")
local ClassData = Loader.load("data", "ClassData")

local skills = Skills.new(SkillData)
local VALUES = {
	Force = 100,
	Agilite = 100,
	Intelligence = 100,
	Endurance = 100,
	Esprit = 100,
	Concentration = 100,
}
local NAN = 0 / 0

local function request(skillId, overrides)
	local def = skills.get(skillId)
	local result = {
		classId = if def then def.classId else "epeiste",
		level = 100,
		skillId = skillId,
		now = 10,
		distance = 5,
	}
	for key, value in overrides or {} do
		result[key] = value
	end
	return result
end

return function()
	describe("données", function()
		it("donne 3 à 4 compétences à chaque classe de combat, et à elles seules", function()
			local combat = 0
			for _, def in ClassData.classes do
				local list = skills.forClass(def.id)
				if def.domain == "combat" then
					combat += 1
					expect(#list >= 3 and #list <= 4).to.equal(true)
					expect(list[1].level).to.equal(1)
				else
					expect(#list).to.equal(0)
				end
			end
			local described = 0
			for _ in SkillData.classes do
				described += 1
			end
			expect(described).to.equal(combat)
		end)

		it(
			"a des noms uniques, une description, une animation et une stat de la classe ou de soutien",
			function()
				local names = {}
				for _, def in ClassData.classes do
					local usesClassStat = false
					for _, skill in skills.forClass(def.id) do
						expect(names[skill.name]).to.equal(nil)
						names[skill.name] = true
						expect(#skill.description > 0).to.equal(true)
						expect(skill.animation.pose).to.be.a("string")
						expect(#skill.animation.color).to.equal(3)
						expect(VALUES[skill.stat]).to.be.ok()
						if table.find(def.stats, skill.stat) then
							usesClassStat = true
						end
					end
					if def.domain == "combat" then
						expect(usesClassStat).to.equal(true)
					end
				end
			end
		)

		it("ne permet pas d'étourdir en permanence", function()
			for _, list in SkillData.classes do
				for _, skill in list do
					for _, effect in skill.effects do
						if effect.type == "stun" then
							expect(effect.duration < skill.cooldown / 2).to.equal(true)
						end
					end
				end
			end
		end)

		it("refuse un effet hors combat", function()
			local skill = table.clone(skills.get("epeiste.taille"))
			skill.effects = { { type = "craft_bonus", magnitude = 1 } }
			expect(function()
				Skills.new({
					resource = SkillData.resource,
					rangeTolerance = 4,
					classes = { epeiste = { skill } },
				})
			end).to.throw("unknown effect")
		end)
	end)

	describe("déblocage", function()
		it("débloque selon le niveau", function()
			expect(#skills.unlocked("epeiste", 1)).to.equal(1)
			expect(#skills.unlocked("epeiste", 10)).to.equal(2)
			expect(#skills.unlocked("epeiste", 25)).to.equal(3)
			expect(#skills.unlocked("champion_de_la_couronne", 45)).to.equal(4)
		end)

		it("ne débloque rien pour une entrée invalide ou une classe de métier", function()
			expect(#skills.unlocked("forgeron", 100)).to.equal(0)
			expect(#skills.unlocked(nil, 100)).to.equal(0)
			expect(#skills.unlocked(42, 100)).to.equal(0)
			expect(#skills.unlocked("epeiste", -1)).to.equal(0)
			expect(#skills.unlocked("epeiste", NAN)).to.equal(0)
			expect(#skills.unlocked("epeiste", "10")).to.equal(0)
		end)
	end)

	describe("utilisation", function()
		it("débite l'énergie et lance la recharge", function()
			local caster = skills.newCaster(10)
			expect(skills.use(caster, request("epeiste.taille"))).to.equal(true)
			expect(caster.resource).to.equal(85)
			local ok, reason = skills.use(caster, request("epeiste.taille", { now = 13.9 }))
			expect(ok).to.equal(false)
			expect(reason).to.equal("cooldown")
			expect(skills.cooldownRemaining(caster, "epeiste.taille", 12)).to.equal(2)
			expect(skills.use(caster, request("epeiste.taille", { now = 14 }))).to.equal(true)
		end)

		it("régénère l'énergie sans dépasser le maximum", function()
			local caster = skills.newCaster(0)
			caster.resource = 0
			local ok, reason = skills.canUse(caster, request("epeiste.taille", { now = 1 }))
			expect(ok).to.equal(false)
			expect(reason).to.equal("not_enough_resource")
			expect(skills.canUse(caster, request("epeiste.taille", { now = 3 }))).to.equal(true)
			skills.regen(caster, 1000)
			expect(caster.resource).to.equal(100)
		end)

		it("vérifie la portée avec la tolérance", function()
			local caster = skills.newCaster(0)
			expect(skills.canUse(caster, request("epeiste.taille", { distance = 18 }))).to.equal(
				true
			)
			local _, far = skills.canUse(caster, request("epeiste.taille", { distance = 18.1 }))
			expect(far).to.equal("out_of_range")
			local blind = request("epeiste.taille")
			blind.distance = nil
			local _, none = skills.canUse(caster, blind)
			expect(none).to.equal("no_target")
			local cone = request("epeiste.moulinet")
			cone.distance = nil
			expect(skills.canUse(caster, cone)).to.equal(true)
		end)

		it("refuse sans rien modifier", function()
			local cases = {
				{ request("inconnue"), "unknown_skill" },
				{ request("epeiste.taille", { classId = "archer" }), "wrong_class" },
				{ request("epeiste.moulinet", { level = 9 }), "level_too_low" },
				{ request("epeiste.taille", { now = NAN }), "invalid_input" },
				{ request("epeiste.taille", { now = -5 }), "invalid_input" },
				{ request("epeiste.taille", { level = math.huge }), "invalid_input" },
				{ request("epeiste.taille", { distance = -1 }), "invalid_input" },
				{ request("epeiste.taille", { distance = NAN }), "invalid_input" },
				{ request("epeiste.taille", { skillId = 12 }), "unknown_skill" },
				{ "pas une table", "invalid_input" },
			}
			local caster = skills.newCaster(0)
			for _, case in cases do
				local ok, reason = skills.use(caster, case[1])
				expect(ok).to.equal(false)
				expect(reason).to.equal(case[2])
			end
			expect(caster.resource).to.equal(100)
			expect(next(caster.readyAt)).to.equal(nil)
		end)

		it("bloque un lanceur étourdi jusqu'à l'expiration", function()
			local victim = {}
			skills.resolve("hacheur.abattage", VALUES, {}, victim, 10)
			local caster = skills.newCaster(0)
			local _, reason = skills.canUse(caster, request("epeiste.taille", { now = 11 }), victim)
			expect(reason).to.equal("stunned")
			expect(skills.canUse(caster, request("epeiste.taille", { now = 11.5 }), victim)).to.equal(
				true
			)
		end)
	end)

	describe("zones", function()
		local origin = { x = 0, z = 0 }
		local ahead = { x = 0, z = 10 }

		it("cône : devant oui, derrière non", function()
			expect(skills.inArea("epeiste.moulinet", origin, ahead, { x = 5, z = 8 })).to.equal(
				true
			)
			expect(skills.inArea("epeiste.moulinet", origin, ahead, { x = 0, z = -5 })).to.equal(
				false
			)
			expect(skills.inArea("epeiste.moulinet", origin, ahead, { x = 0, z = 30 })).to.equal(
				false
			)
		end)

		it("ligne : respecte la largeur et la longueur", function()
			expect(skills.inArea("lancier.charge", origin, ahead, { x = 2.9, z = 20 })).to.equal(
				true
			)
			expect(skills.inArea("lancier.charge", origin, ahead, { x = 3.1, z = 20 })).to.equal(
				false
			)
			expect(skills.inArea("lancier.charge", origin, ahead, { x = 0, z = -1 })).to.equal(
				false
			)
		end)

		it("cercle : centré sur soi ou sur le point visé", function()
			expect(skills.inArea("pyromancien.deflagration", origin, origin, { x = 13, z = 0 })).to.equal(
				true
			)
			local aim = { x = 40, z = 0 }
			expect(skills.inArea("archer.volee", origin, aim, { x = 45, z = 0 })).to.equal(true)
			expect(skills.inArea("archer.volee", origin, aim, { x = 10, z = 0 })).to.equal(false)
			local tooFar = { x = 200, z = 0 }
			expect(skills.inArea("archer.volee", origin, tooFar, tooFar)).to.equal(false)
		end)

		it("refuse des positions invalides", function()
			expect(skills.inArea("epeiste.taille", origin, ahead, { x = NAN, z = 0 })).to.equal(
				false
			)
			expect(skills.inArea("epeiste.taille", nil, ahead, ahead)).to.equal(false)
			expect(skills.inArea("inconnue", origin, ahead, ahead)).to.equal(false)
		end)
	end)

	describe("dégâts et soins", function()
		it("multiplie la stat de la compétence", function()
			expect(skills.damage("epeiste.taille", VALUES, nil, 0)).to.be.near(180)
		end)

		it("ajoute le bonus de puissance tant qu'il dure", function()
			local own = {}
			skills.resolve("assassin.affut", VALUES, own, own, 0)
			expect(skills.damage("assassin.piqure", VALUES, own, 1)).to.be.near(180 * 1.35)
			expect(skills.damage("assassin.piqure", VALUES, own, 6)).to.be.near(180)
		end)

		it("borne le soin aux points de vie manquants", function()
			expect(skills.healing("clerc.baume", VALUES, 1000)).to.be.near(260)
			expect(skills.healing("clerc.baume", VALUES, 50)).to.equal(50)
			expect(skills.healing("clerc.rayon", VALUES, 50)).to.equal(0)
		end)

		it("rend de la vie avec le vol de vie", function()
			local outcome = skills.resolve("occultiste.siphon", VALUES, {}, {}, 0)
			expect(outcome.selfHealing).to.be.near(outcome.damage * 0.4)
		end)

		it("refuse des stats invalides", function()
			for _, values in { {}, { Force = -1 }, { Force = NAN }, { Force = "100" } } do
				local result, reason = skills.damage("epeiste.taille", values, nil, 0)
				expect(result).to.equal(nil)
				expect(reason).to.equal("invalid_input")
			end
			expect(skills.resolve("epeiste.taille", nil, {}, {}, 0)).to.equal(nil)
			expect(skills.healing("clerc.baume", VALUES, -1)).to.equal(nil)
		end)
	end)

	describe("effets temporaires", function()
		it("fait saigner une fois par seconde puis expire", function()
			local target = {}
			skills.resolve("hacheur.entaille", VALUES, {}, target, 0)
			expect(skills.tick(target, 0.5)).to.equal(0)
			expect(skills.tick(target, 2)).to.be.near(50)
			expect(skills.tick(target, 100)).to.be.near(50)
			expect(#target).to.equal(0)
		end)

		it("rafraîchit sans cumuler ni retarder la pulsation", function()
			local target = {}
			skills.resolve("hacheur.entaille", VALUES, {}, target, 0)
			skills.resolve("hacheur.entaille", VALUES, {}, target, 0.9)
			expect(#target).to.equal(1)
			expect(skills.tick(target, 1)).to.be.near(25)
		end)

		it("ralentit puis rend la vitesse normale", function()
			local target = {}
			skills.resolve("lancier.hampe", VALUES, {}, target, 0)
			expect(skills.speedMultiplier(target, 1)).to.be.near(0.6)
			expect(skills.speedMultiplier(target, 4)).to.equal(1)
		end)

		it("absorbe avec le bouclier jusqu'à épuisement", function()
			local own = {}
			skills.resolve("cryomancien.carapace", VALUES, own, own, 0)
			expect(skills.mitigate(own, 200, 1)).to.equal(0)
			expect(skills.mitigate(own, 200, 2)).to.be.near(100)
			skills.tick(own, 2)
			expect(#own).to.equal(0)
		end)

		it("réduit les dégâts avec la garde, et ignore un montant invalide", function()
			local own = {}
			skills.resolve("epeiste.garde", VALUES, own, own, 0)
			expect(skills.mitigate(own, 100, 1)).to.be.near(70)
			expect(skills.mitigate(own, 100, 6)).to.equal(100)
			expect(skills.mitigate(own, -5, 1)).to.equal(0)
			expect(skills.mitigate(own, NAN, 1)).to.equal(0)
		end)

		it("place les bienfaits d'un soin sur la cible soignée", function()
			local own, ally = {}, {}
			skills.resolve("oracle_d_aube.presage", VALUES, own, ally, 0)
			expect(#own).to.equal(0)
			local _, healed = skills.tick(ally, 1)
			expect(healed).to.be.near(25)
		end)
	end)
end
