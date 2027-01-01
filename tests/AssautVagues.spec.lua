--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local AssautVagues = Loader.load("logic", "AssautVagues")
local CityAttack = Loader.load("logic", "CityAttack")
local CityAttackData = Loader.load("data", "CityAttackData")
local RegionMap = Loader.load("data", "RegionMap")

local READY = { "gelatin", "rainette_perlee", "mulot_meunier" }

-- Joue un assaut complet, seconde par seconde, avec `players` défenseurs qui ne tuent rien.
local function play(players)
	local battle, tracker = CityAttack.newBattle(), AssautVagues.newTracker()
	local spawned, alive, clears, waves = 0, 0, 0, 0
	for second = 1, CityAttackData.DURATION + 5 do
		CityAttack.tick(battle, 1, players)
		local shown = if second <= CityAttackData.DURATION then battle else nil
		local order = AssautVagues.follow(tracker, "atk1", shown)
		if order.clear then
			alive, clears = 0, clears + 1
		end
		if order.wave then
			local members =
				AssautVagues.members("atk1", order.wave, battle.players, 5, READY, tracker.spawned)
			tracker.spawned += #members
			spawned, alive, waves = spawned + #members, alive + #members, waves + 1
		end
	end
	return spawned, alive, clears, waves, battle
end

return function()
	describe("AssautVagues", function()
		it("ne pose jamais plus de 24 monstres, quel que soit le nombre de joueurs", function()
			for _, players in { 0, 1, 5, 12, 40, 200 } do
				local spawned = 0
				for wave = 1, 3 do
					spawned += #AssautVagues.members("a", wave, players, 5, READY, spawned)
				end
				assert(
					spawned >= 15 and spawned <= AssautVagues.MAX_MONSTERS,
					`{players} joueurs : {spawned}`
				)
			end
			expect(#AssautVagues.members("a", 3, 50, 5, READY, 23)).to.equal(1)
			expect(#AssautVagues.members("a", 1, 3, 5, {}, 0)).to.equal(0)
			expect(#AssautVagues.members("a", 4, 3, 5, READY, 0)).to.equal(0)
		end)

		it("tire les mêmes espèces et la même porte sur tous les serveurs", function()
			local a = AssautVagues.members("atk7", 2, 4, 9, READY, 0)
			local b = AssautVagues.members("atk7", 2, 4, 9, READY, 0)
			for index, member in a do
				expect(b[index].species).to.equal(member.species)
				assert(table.find(READY, member.species), "espèce sans modèle")
				expect(member.level).to.equal(9)
			end
			local town = RegionMap.towns[2]
			local gate = AssautVagues.gate("atk7", town.x, town.z, town.radius)
			expect(AssautVagues.gate("atk7", town.x, town.z, town.radius).id).to.equal(gate.id)
			local distance = math.sqrt((gate.x - town.x) ^ 2 + (gate.z - town.z) ^ 2)
			expect(distance).to.equal(town.radius + AssautVagues.GATE_OUT)
			assert(AssautVagues.GATE_OUT < CityAttackData.REACH_EXTRA, "porte hors de la ville")
			-- Porte en mer : la suivante est prise.
			local other = AssautVagues.gate("atk7", town.x, town.z, town.radius, function(x, z)
				return x ~= gate.x or z ~= gate.z
			end)
			assert(other.id ~= gate.id, "porte sans sol gardée")
		end)

		it("borne le niveau par la région", function()
			expect(AssautVagues.level(1, {}, 15, 40)).to.equal(15)
			expect(AssautVagues.level(2, { 200 }, 15, 40)).to.equal(41)
			expect(AssautVagues.level(3, { 20, 30 }, 15, 40)).to.equal(27)
		end)

		it("commence, finit et se nettoie même si personne ne vient", function()
			local spawned, alive, clears, waves, battle = play(0)
			assert(spawned > 0 and spawned <= 24, "vagues absentes")
			expect(alive).to.equal(0)
			expect(clears).to.equal(1)
			assert(waves >= 1, "aucune vague")
			expect(CityAttack.over(battle)).to.equal(true)
		end)

		it("retire les restes quand une autre attaque commence", function()
			local tracker = AssautVagues.newTracker()
			AssautVagues.follow(tracker, "atk1", { wave = 1, lost = false })
			tracker.spawned = 24
			local order = AssautVagues.follow(tracker, "atk2", { wave = 1, lost = false })
			expect(order.clear).to.equal(true)
			expect(order.wave).to.equal(1)
			expect(tracker.spawned).to.equal(0)
			expect(AssautVagues.follow(tracker, "atk2", nil).clear).to.equal(true)
			expect(AssautVagues.follow(tracker, "atk2", nil).clear).to.equal(false)
		end)

		it("une vague abattue ne presse plus la porte", function()
			local battle = CityAttack.newBattle()
			CityAttack.tick(battle, 1, 3)
			local members = AssautVagues.members("a", 1, battle.players, 5, READY, 0)
			local points = AssautVagues.points(1, battle.players, #members)
			for _ in members do
				CityAttack.slay(battle, points)
			end
			expect(battle.monsters).to.equal(0)
			local gate = battle.gate
			CityAttack.tick(battle, 1, 3)
			expect(battle.gate).to.equal(gate)
			CityAttack.slay(battle, -5)
			expect(battle.monsters).to.equal(0)
		end)
	end)
end
