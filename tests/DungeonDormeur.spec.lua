--!nocheck
-- Le Dormeur seul : durée du combat seul et à trois, annonces, trois arcs, ennemis de la Cave présents en jeu.
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local DungeonRun = Loader.load("logic", "DungeonRun")
local DungeonRooms = Loader.load("logic", "DungeonRooms")
local Barres = Loader.load("logic", "BarresVivantes")
local Bestiary = Loader.load("data", "Bestiary")
local Cave = if game == nil
	then require("../src/shared/data/donjons/CaveQuiRespire")
	else require(
		game:GetService("ReplicatedStorage").Shared.data.donjons.CaveQuiRespire :: any
	)

local STEP = 0.25
local DPS = 100 -- coups de référence : PV du boss comptés en secondes de coups
local UPTIME = 0.6 -- part du temps où l'on frappe vraiment (le reste : esquiver, se replacer)

local function combat(joueurs, difficulte)
	local now = 1000
	local plan = DungeonRooms.build(Cave, "essai", difficulte, true)
	local run = DungeonRun.new(Cave, {
		id = "essai",
		plan = plan,
		difficulty = difficulte,
		level = 12,
		bossHealth = function(_, secondes)
			return secondes * DPS
		end,
	}, now)
	for _, salle in plan.rooms do
		if salle.id ~= plan.boss then
			run.rooms[salle.id].status = "faite"
		end
	end
	for id = 1, joueurs do
		DungeonRun.join(run, id, { level = 12, bossReady = true, needsChoice = false })
	end
	for id = 1, joueurs do
		assert(DungeonRun.enterRoom(run, id, plan.boss, now))
	end
	local salle = plan.byId[plan.boss]
	local positions = {}
	for id = 1, joueurs do
		positions[id] = { userId = id, x = salle.x + id * 4, z = salle.z + 20 }
	end
	local bilan = { annonces = {}, phases = {}, seconds = nil }
	local debut = now
	local function lire(evenements)
		for _, e in evenements do
			if e.kind ~= "boss" then
				continue
			elseif e.what == "annonce" then
				for _, zone in e.zones do
					-- Ce que le joueur a pour réagir : de l'apparition de la zone à son coup.
					table.insert(bilan.annonces, zone.windup)
					assert(zone.startedAt >= now - 1e-6, "zone annoncée dans le passé")
				end
			elseif e.what == "phase" then
				table.insert(bilan.phases, e.phase)
			elseif e.what == "calme" then
				bilan.seconds = now - debut
			end
		end
	end
	while bilan.seconds == nil and now - debut < 600 do
		now += STEP
		lire(DungeonRun.tick(run, now, positions))
		for id = 1, joueurs do
			lire(DungeonRun.hitBoss(run, id, DPS * UPTIME * STEP, now))
		end
	end
	return bilan
end

return function()
	describe("Le Dormeur", function()
		it("se combat en 90 à 150 secondes, seul comme à trois, à niveau égal", function()
			for _, difficulte in { "histoire", "normale" } do
				for _, joueurs in { 1, 3 } do
					local bilan = combat(joueurs, difficulte)
					print(`    {difficulte}, {joueurs} joueur(s) : {bilan.seconds} s`)
					expect(bilan.seconds >= 90).to.equal(true)
					expect(bilan.seconds <= 150).to.equal(true)
					expect(#bilan.phases).to.equal(3)
				end
			end
		end)

		it("annonce chaque zone au moins 0,8 s avant de frapper", function()
			local bilan = combat(1, "histoire")
			expect(#bilan.annonces > 10).to.equal(true)
			for _, preavis in bilan.annonces do
				expect(preavis >= 0.8).to.equal(true)
			end
		end)

		it("montre trois arcs, et le dernier se vide quand il se rendort", function()
			local seuils = Barres.seuils(Cave.boss.phases)
			expect(#seuils).to.equal(3)
			local fin = Barres.arcs(seuils, Cave.boss.calmAt, Cave.boss.calmAt)
			expect(fin.index).to.equal(3)
			expect(fin.rempli).to.equal(0)
		end)

		it("ne peuple la Cave que d'espèces connues et non retirées", function()
			if game ~= nil then
				return
			end
			local Retires = require("../src/shared/data/monstres/retires")
			local connues = {}
			for _, zone in Bestiary.zones do
				for _, espece in zone.species do
					connues[espece.id] = true
				end
			end
			for _, salle in Cave.rooms do
				for _, vague in salle.waves or {} do
					expect(connues[vague[1]]).to.equal(true)
					expect(Retires.retiree(vague[1], "tranche")).to.equal(false)
				end
			end
			expect(Retires.retiree(Cave.boss.species, "tranche")).to.equal(false)
		end)
	end)
end
