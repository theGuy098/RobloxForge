--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local CityAttackData = Loader.load("data", "CityAttackData")
local CityAttack = Loader.load("logic", "CityAttack")
local _Region = Loader.load("logic", "Region")
local Seeded = Loader.load("logic", "Seeded")

local WEEK = CityAttackData.WEEK

-- Joue un assaut : chaque joueur tient son rôle, avec la probabilité `diligence` d'agir quand il le peut.
local function play(players, roles, diligence, seed)
	local random = Seeded.new(seed)
	local battle = CityAttack.newBattle()
	while not CityAttack.over(battle) do
		CityAttack.tick(battle, 1, players)
		for i = 1, players do
			if random() < diligence then
				local role = roles[1 + (i - 1) % #roles]
				if not CityAttack.act(battle, tostring(i), role) and role ~= "combat" then
					CityAttack.act(battle, tostring(i), "combat")
				end
			end
		end
		assert(
			battle.gate >= 0 and battle.gate <= CityAttackData.GATE_HEALTH,
			"donnée attendue absente ou fausse"
		)
		assert(
			battle.monsters >= 0 and battle.wounded >= 0 and battle.fires >= 0,
			"donnée attendue absente ou fausse"
		)
	end
	return battle
end

local function holds(players, roles, diligence)
	local held = 0
	for run = 1, 30 do
		if not play(players, roles, diligence, `bataille-{run}-{players}`).lost then
			held += 1
		end
	end
	return held
end

return function()
	describe("CityAttack", function()
		it("tombe une fois par semaine, à la même heure partout, dans une ville", function()
			local services = {}
			for week = 2900, 3100 do
				local a, b = CityAttack.ofWeek(week), CityAttack.ofWeek(week)
				expect(a.start).to.equal(b.start)
				expect(a.town).to.equal(b.town)
				assert(
					a.start >= week * WEEK and a.start + CityAttackData.DURATION < (week + 1) * WEEK,
					"donnée attendue absente ou fausse"
				)
				assert(a.town ~= "dernier_feu", "donnée attendue absente ou fausse")
				services[a.service] = true
			end
			expect(services.forge and services.coffre and services.marche).to.equal(true)
		end)

		it("donne ses signes 24 h avant, puis l'assaut et le règlement", function()
			local attack = CityAttack.ofWeek(3000)
			expect(CityAttack.phase(attack, attack.start - 90000)).to.equal("calme")
			expect(#CityAttack.signs(attack, attack.start - 90000)).to.equal(0)
			expect(CityAttack.phase(attack, attack.start - 86400)).to.equal("signes")
			expect(CityAttack.signs(attack, attack.start - 86400)[1]).to.equal("oiseaux")
			expect(#CityAttack.signs(attack, attack.start - 60)).to.equal(4)
			expect(CityAttack.phase(attack, attack.start)).to.equal("assaut")
			expect(CityAttack.canSettle(attack, attack.start + 1000)).to.equal(false)
			expect(CityAttack.canSettle(attack, attack.start + 1200)).to.equal(true)
			expect(CityAttack.canSettle(attack, attack.start + 4500)).to.equal(false)
			expect(CityAttack.current(attack.start + 1200).id).to.equal(attack.id)
			expect(CityAttack.current(attack.start + 900000).start > attack.start).to.equal(true)
		end)

		it("tient à 60 % des serveurs, et ferme un service 3 jours sinon", function()
			local attack = CityAttack.ofWeek(3000)
			expect(CityAttack.verdict(attack, 6, 10).held).to.equal(true)
			expect(CityAttack.verdict(attack, 59, 100).held).to.equal(false)
			expect(CityAttack.verdict(attack, 0, 0).held).to.equal(true)
			local lost = CityAttack.verdict(attack, 0, 1)
			local town, service = attack.town, attack.service
			expect(CityAttack.isClosed(lost, town, service, lost.untilTime - 1)).to.equal(true)
			expect(CityAttack.isClosed(lost, town, service, lost.untilTime)).to.equal(false)
			expect(CityAttack.isClosed(lost, "ailleurs", service, 0)).to.equal(false)
			expect(CityAttack.isClosed(nil, town, service, 0)).to.equal(false)
		end)

		it("refuse les gestes trop rapprochés, inconnus ou inutiles", function()
			local battle = CityAttack.newBattle()
			expect(CityAttack.act(battle, "1", "voler")).to.equal(false)
			expect(CityAttack.act(battle, "1", "combat")).to.equal(false)
			expect(CityAttack.act(battle, "1", "reparer")).to.equal(false)
			CityAttack.tick(battle, 1, 3)
			expect(CityAttack.act(battle, "1", "combat")).to.equal(true)
			expect(CityAttack.act(battle, "1", "soigner")).to.equal(false)
			CityAttack.tick(battle, 100, 3)
			expect(battle.elapsed).to.equal(1)
		end)

		it("simulation : une ville défendue tient, une ville abandonnée tombe", function()
			local mixed = { "combat", "combat", "combat", "reparer", "cuisiner", "soigner" }
			for _, players in { 1, 5, 20 } do
				expect(holds(players, { "evacuer" }, 1)).to.equal(0)
				local organised = holds(players, if players >= 5 then mixed else { "combat" }, 0.9)
				assert(organised >= 27, `{players} joueurs organisés : {organised}/30`)
				assert(holds(players, { "combat" }, 0.05) <= 3, `{players} joueurs distraits`)
			end
		end)

		it("simulation : les métiers comptent", function()
			local without, with = 0, 0
			for run = 1, 30 do
				without += play(12, { "combat", "evacuer", "evacuer" }, 0.6, `m{run}`).gate
				with += play(12, { "combat", "reparer", "cuisiner" }, 0.6, `m{run}`).gate
			end
			assert(with > without, `{with} <= {without}`)
		end)
	end)
end
