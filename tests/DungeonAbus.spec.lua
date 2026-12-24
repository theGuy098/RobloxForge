--!nocheck
-- Abus signalés par la relecture de sécurité du 24 décembre : coffres repris lors d'un retour pour le choix, délai du
-- boss contourné en sortant puis en revenant.
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Cave = if game ~= nil
	then require(
		game:GetService("ReplicatedStorage").Shared.data.donjons:WaitForChild("CaveQuiRespire") :: any
	)
	else require("../src/shared/data/donjons/CaveQuiRespire")
local DungeonRun = Loader.load("logic", "DungeonRun")
local DungeonRooms = Loader.load("logic", "DungeonRooms")
local DungeonProgress = Loader.load("logic", "DungeonProgress")

local HEURE = 1_800_000_000
local function info(over)
	local base = { level = 10, way = nil, bossReady = true, needsChoice = true }
	for k, v in over or {} do
		base[k] = v
	end
	return base
end
local function partie(onlyChoice)
	return DungeonRun.new(Cave, {
		id = "essai",
		plan = DungeonRooms.build(Cave, "essai", "histoire", false),
		difficulty = "histoire",
		level = 10,
		bossHealth = function(_, seconds)
			return seconds
		end,
		onlyChoice = onlyChoice,
	}, 0)
end

return function()
	describe("Donjon : abus", function()
		it("ne donne aucun coffre dans une partie rouverte pour le seul choix", function()
			local vus = 0
			for _, only in { false, true } do
				local run = partie(only)
				expect((DungeonRun.join(run, 1, info()))).to.equal(true)
				for _, room in run.plan.rooms do
					if room.kind == "tresor" or room.kind == "voie" then
						run.rooms[room.id].status = "faite"
						run.members[1].room = room.id
						local events = DungeonRun.openChest(run, 1, room.id)
						expect(#events).to.equal(if only then 0 else 1)
						vus += 1
					end
				end
			end
			expect(vus >= 2).to.equal(true)
		end)

		it("relit la fiche du joueur à son retour", function()
			local run = partie(false)
			DungeonRun.join(run, 1, info())
			DungeonRun.leave(run, 1, "sortie", 1)
			expect((DungeonRun.join(run, 1, info({ bossReady = false })))).to.equal(true)
			expect(run.members[1].info.bossReady).to.equal(false)
		end)

		it("ne paie le butin du boss qu'une fois par délai, même promis deux fois", function()
			local delai = Cave.rewards.bossDelaySeconds
			local data = { level = 10, storyFlags = {} }
			local promis = { bossLoot = true, materials = { { id = "x", count = 1 } }, kills = 3 }
			local premier = DungeonProgress.atPayment(data, Cave.id, promis, delai, HEURE)
			expect(#premier.materials).to.equal(1)
			DungeonProgress.recordWin(data, Cave.id, "histoire", premier.bossLoot, HEURE)
			local second = DungeonProgress.atPayment(data, Cave.id, promis, delai, HEURE + 10)
			expect(#second.materials).to.equal(0)
			expect(second.bossLoot).to.equal(false)
			expect(second.kills).to.equal(3) -- le reste de la récompense est gardé
			expect(#promis.materials).to.equal(1) -- la promesse n'est pas modifiée
			local plusTard = DungeonProgress.atPayment(data, Cave.id, promis, delai, HEURE + delai)
			expect(#plusTard.materials).to.equal(1)
		end)
	end)
end
