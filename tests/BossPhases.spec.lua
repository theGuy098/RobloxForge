--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local BossPhases = Loader.load("logic", "BossPhases")
local Telegraph = Loader.load("logic", "Telegraph")
local BossPhaseData = Loader.load("data", "BossPhaseData")
local Bestiary = Loader.load("data", "Bestiary")

-- Définition de test : trois phases (100 %, 66 %, 33 %), adds et enrage sur la dernière.
local function definition()
	return {
		id = "essai",
		phases = {
			{ from = 1, attacks = { "m1" }, attackSpeed = 1, transition = 0 },
			{
				from = 0.66,
				attacks = { "m1", "x" },
				attackSpeed = 1.2,
				transition = 2,
				adds = { species = "gelee", count = 2, cap = 3, every = 10 },
				announce = "Phase 2",
			},
			{
				from = 0.33,
				attacks = { "m1", "y" },
				attackSpeed = 1.5,
				transition = 2,
				enrageAfter = 30,
				enrageDamage = 1.25,
				adds = { species = "gelee", count = 3, cap = 4, every = 5 },
				announce = "Phase 3",
			},
		},
	}
end

-- Nombre d'événements d'un genre donné ("phase", "enrage" ou "summon").
local function countOf(events, kind)
	local total = 0
	for _, event in events do
		if event.kind == kind then
			total += 1
		end
	end
	return total
end

-- Renvoie la machine amenée à la phase 2 à l'instant t = 10.
local function enPhase2()
	local boss = BossPhases.new(definition())
	boss:onHealth(0.6, 10)
	return boss
end

return function()
	describe("état initial", function()
		it("démarre à la phase 1 avec ses attaques", function()
			local boss = BossPhases.new(definition())
			expect(boss.index).to.equal(1)
			expect(boss:currentAttacks()[2]).to.equal(nil)
			expect(boss:currentAttacks()[1]).to.equal("m1")
		end)

		it("refuse une définition invalide", function()
			local bad = definition()
			bad.phases[1].from = 0.9
			expect(function()
				BossPhases.new(bad)
			end).to.throw("100 %")
		end)
	end)

	describe("onHealth : seuils", function()
		it("ne produit aucun événement au-dessus du premier seuil", function()
			local boss = BossPhases.new(definition())
			expect(#boss:onHealth(0.9, 1)).to.equal(0)
		end)

		it("passe en phase 2 au seuil de 66 % avec son annonce et son invulnérabilité", function()
			local boss = BossPhases.new(definition())
			local events = boss:onHealth(0.6, 10)
			expect(#events).to.equal(1)
			expect(events[1].kind).to.equal("phase")
			expect(events[1].phase).to.equal(2)
			expect(events[1].text).to.equal("Phase 2")
			expect(events[1].endsAt).to.equal(12)
		end)

		it("ne rejoue pas une phase déjà atteinte (idempotence)", function()
			local boss = enPhase2()
			expect(#boss:onHealth(0.6, 11)).to.equal(0)
			expect(#boss:onHealth(0.6, 12)).to.equal(0)
		end)

		it("ne revient jamais en arrière, même après un soin", function()
			local boss = enPhase2()
			expect(#boss:onHealth(0.9, 20)).to.equal(0)
			expect(boss.index).to.equal(2)
		end)

		it("saute directement à la phase 3 si les dégâts franchissent deux seuils", function()
			local boss = BossPhases.new(definition())
			local events = boss:onHealth(0.2, 5)
			expect(boss.index).to.equal(3)
			expect(#events).to.equal(1)
			expect(events[1].phase).to.equal(3)
			expect(events[1].text).to.equal("Phase 3")
		end)

		it("n'annonce pas les phases sautées", function()
			local boss = BossPhases.new(definition())
			local texts = {}
			for _, event in boss:onHealth(0, 5) do
				table.insert(texts, event.text)
			end
			expect(#texts).to.equal(1)
			expect(texts[1]).to.equal("Phase 3")
		end)

		it("ignore une valeur de PV non finie", function()
			local boss = BossPhases.new(definition())
			expect(#boss:onHealth(0 / 0, 1)).to.equal(0)
			expect(boss.index).to.equal(1)
		end)

		it("borne les PV au-dessus de 1 sans changer de phase", function()
			local boss = BossPhases.new(definition())
			boss:onHealth(3, 1)
			expect(boss.hp).to.equal(1)
			expect(boss.index).to.equal(1)
		end)
	end)

	describe("modifiers : cadence, transition, enrage", function()
		it("applique la cadence de la phase courante", function()
			local boss = enPhase2()
			expect(boss:modifiers(20).attackSpeed).to.equal(1.2)
		end)

		it("rend le boss invulnérable pendant la transition", function()
			local boss = enPhase2()
			expect(boss:modifiers(11).damageTaken).to.equal(0)
		end)

		it("redevient vulnérable à la fin de la transition", function()
			local boss = enPhase2()
			expect(boss:modifiers(12).damageTaken).to.equal(1)
		end)

		it("utilise le dernier instant connu quand aucun temps n'est donné", function()
			local boss = enPhase2()
			boss:onTick(11.5)
			expect(boss:modifiers().damageTaken).to.equal(0)
		end)

		it("ne multiplie pas les dégâts infligés avant l'enrage", function()
			local boss = enPhase2()
			boss:onHealth(0.2, 50)
			expect(boss:modifiers(60).damageDealt).to.equal(1)
		end)

		it("ajoute le bonus de dégâts une fois enragé", function()
			local boss = BossPhases.new(definition())
			boss:onHealth(0.2, 100)
			boss:onTick(131)
			expect(boss:modifiers(131).damageDealt).to.equal(1.25)
		end)
	end)

	describe("onTick : enrage", function()
		-- Le plafond d'adds (4) est atteint dans ces tests : seules les vagues ne parasitent pas la lecture.
		it("ne s'enrage pas avant le délai de la phase", function()
			local boss = BossPhases.new(definition())
			boss:onHealth(0.2, 100)
			expect(countOf(boss:onTick(129.9, 4), "enrage")).to.equal(0)
		end)

		it("s'enrage une seule fois au bout du délai", function()
			local boss = BossPhases.new(definition())
			boss:onHealth(0.2, 100)
			expect(countOf(boss:onTick(130, 4), "enrage")).to.equal(1)
			expect(countOf(boss:onTick(140, 4), "enrage")).to.equal(0)
		end)

		it("compte le délai d'enrage depuis l'entrée dans la phase", function()
			local boss = BossPhases.new(definition())
			boss:onHealth(0.6, 10)
			boss:onHealth(0.2, 200)
			boss:onTick(229.9, 4)
			expect(boss.enraged).to.equal(false)
			boss:onTick(230, 4)
			expect(boss.enraged).to.equal(true)
		end)
	end)

	describe("onTick : invocations d'adds", function()
		it("ne convoque rien avant le premier délai de la phase", function()
			local boss = enPhase2()
			expect(#boss:onTick(21.9)).to.equal(0)
		end)

		it("convoque la vague au premier délai après la transition", function()
			local boss = enPhase2()
			local events = boss:onTick(22)
			expect(events[1].kind).to.equal("summon")
			expect(events[1].species).to.equal("gelee")
			expect(events[1].count).to.equal(2)
		end)

		it("respecte le plafond d'adds encore vivants", function()
			local boss = enPhase2()
			local events = boss:onTick(22, 2)
			expect(events[1].count).to.equal(1)
		end)

		it("ne convoque plus quand le plafond est atteint", function()
			local boss = enPhase2()
			expect(#boss:onTick(22, 3)).to.equal(0)
		end)

		it("ne rattrape pas les vagues manquées : une seule vague après un long trou", function()
			local boss = enPhase2()
			local events = boss:onTick(100)
			expect(#events).to.equal(1)
			expect(#boss:onTick(101)).to.equal(0)
			expect(#boss:onTick(110)).to.equal(1)
		end)
	end)

	describe("reset", function()
		it("remet le boss en phase 1 avec des PV pleins", function()
			local boss = BossPhases.new(definition())
			boss:onHealth(0.2, 10)
			boss:reset()
			expect(boss.index).to.equal(1)
			expect(boss.hp).to.equal(1)
			expect(boss:currentAttacks()[1]).to.equal("m1")
		end)

		it("rejoue les annonces après un reset", function()
			local boss = BossPhases.new(definition())
			boss:onHealth(0.2, 10)
			boss:reset()
			local events = boss:onHealth(0.6, 50)
			expect(events[1].phase).to.equal(2)
		end)
	end)

	describe("sérialisation", function()
		it("produit un état sans référence à la machine", function()
			local data = enPhase2():serialize()
			expect(type(data.index)).to.equal("number")
			expect(type(data.enraged)).to.equal("boolean")
		end)

		it("restaure une machine identique", function()
			local original = enPhase2()
			local copy = BossPhases.restore(definition(), original:serialize())
			expect(copy ~= nil).to.equal(true)
			expect(copy.index).to.equal(2)
			expect(copy:currentAttacks()[2]).to.equal("x")
		end)

		it("une machine restaurée continue la même séquence", function()
			local copy = BossPhases.restore(definition(), enPhase2():serialize())
			local events = copy:onHealth(0.1, 60)
			expect(events[1].phase).to.equal(3)
		end)

		it("refuse une phase inexistante", function()
			local data = enPhase2():serialize()
			data.index = 9
			local machine, reason = BossPhases.restore(definition(), data)
			expect(machine == nil).to.equal(true)
			expect(reason).to.be.a("string")
		end)

		it("refuse des PV hors de [0 ; 1]", function()
			local data = enPhase2():serialize()
			data.hp = 2
			local machine = BossPhases.restore(definition(), data)
			expect(machine == nil).to.equal(true)
		end)
	end)

	describe("validation de la définition", function()
		it("accepte la définition de test", function()
			expect(#BossPhases.problems(definition())).to.equal(0)
		end)

		it("signale des seuils qui ne décroissent pas", function()
			local bad = definition()
			bad.phases[3].from = 0.66
			expect(#BossPhases.problems(bad) > 0).to.equal(true)
		end)

		it("signale une cadence nulle", function()
			local bad = definition()
			bad.phases[2].attackSpeed = 0
			expect(#BossPhases.problems(bad) > 0).to.equal(true)
		end)

		it("signale un plafond d'adds inférieur à une vague", function()
			local bad = definition()
			bad.phases[2].adds.cap = 1
			expect(#BossPhases.problems(bad) > 0).to.equal(true)
		end)
	end)

	describe("données réelles des boss", function()
		local bossesOfBestiary = {}
		for _, zone in Bestiary.zones do
			for _, boss in zone.bosses do
				bossesOfBestiary[boss.id] = zone
			end
		end

		it("définit exactement les boss du bestiaire, sans oubli ni ajout", function()
			local count = 0
			for id in bossesOfBestiary do
				count += 1
				expect(BossPhaseData.bosses[id] ~= nil).to.equal(true)
			end
			expect(count).to.equal(12)
			expect(#BossPhaseData.order).to.equal(12)
		end)

		it("donne à chaque boss entre 2 et 4 phases valides", function()
			for id in bossesOfBestiary do
				local def = BossPhaseData.bosses[id]
				expect(#def.phases >= 2 and #def.phases <= 4).to.equal(true)
				expect(BossPhases.problems(def)[1]).to.equal(nil)
			end
		end)

		it("ne propose que des adds de la même zone que le boss", function()
			for id, zone in bossesOfBestiary do
				local species = {}
				for _, entry in zone.species do
					species[entry.id] = true
				end
				for _, phase in BossPhaseData.bosses[id].phases do
					if phase.adds then
						expect(species[phase.adds.species] == true).to.equal(true)
					end
				end
			end
		end)

		it("donne une signature distincte à chaque boss, présente en phase 2", function()
			local seen = {}
			for id in bossesOfBestiary do
				local def = BossPhaseData.bosses[id]
				expect(seen[def.signature]).to.equal(nil)
				seen[def.signature] = true
				local phase2 = def.phases[2].attacks
				local found = false
				for _, attack in phase2 do
					if attack == def.signature then
						found = true
					end
				end
				expect(found).to.equal(true)
			end
		end)

		it("donne des identifiants de compétence uniques dans chaque boss", function()
			for id in bossesOfBestiary do
				local def = BossPhaseData.bosses[id]
				local seen = {}
				for _, skill in def.skills do
					expect(seen[skill.id]).to.equal(nil)
					seen[skill.id] = true
				end
			end
		end)

		it("donne des formes au sol valides, sur clavier comme sur tactile", function()
			for id in bossesOfBestiary do
				for _, skill in BossPhaseData.bosses[id].skills do
					local attack =
						{ kind = skill.kind, windup = skill.windup, shapes = skill.shapes }
					expect(#Telegraph.validate(attack, false)).to.equal(0)
					expect(#Telegraph.validate(attack, true)).to.equal(0)
				end
			end
		end)

		it("a des annonces non vides en phase 2 et 3 pour chaque boss", function()
			for id in bossesOfBestiary do
				local phases = BossPhaseData.bosses[id].phases
				expect(type(phases[2].announce)).to.equal("string")
				expect(type(phases[3].announce)).to.equal("string")
			end
		end)
	end)
end
