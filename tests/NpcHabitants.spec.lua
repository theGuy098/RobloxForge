--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
-- Habitants du monde local : 12 à 15 par ville, métiers accordés au lieu, au moins 4 scènes par ville, rondes courtes,
-- moins de monde la nuit (gardes et veilleurs toujours là), budget de PNJ.
local NpcData = Loader.load("data", "NpcData")
local NpcHabitantsLocaux = Loader.load("data", "NpcHabitantsLocaux")
local NpcMarcheData = Loader.load("data", "NpcMarcheData")
local QualityPresets = Loader.load("data", "QualityPresets")
local NpcLook = Loader.load("logic", "NpcLook")
local NpcPresence = Loader.load("logic", "NpcPresence")
local Marche = if game ~= nil
	then require(game:GetService("ReplicatedStorage").Shared.logic.npc.Marche)
	else require("../src/shared/logic/npc/Marche")

-- Bornes de l'effectif par ville (consigne : 12 à 15).
local MIN_PER_TOWN, MAX_PER_TOWN = 12, 15
-- Scènes minimales par ville.
local MIN_SCENES = 4
-- Distance maximale d'un PNJ au centre de son lieu (studs) : le ponton du port est à 220 studs, le moulin de
-- Brèchemoulin hors les murs.
local MAX_FROM_CENTER = 240
-- Distance minimale entre deux PNJ d'un même lieu (studs) : la boîte d'un corps fait 2,6 studs de large.
local MIN_SPACING = 1.8
-- Distance maximale entre deux membres d'une scène à deux (studs).
local PAIR_DISTANCE = 4.5
-- Longueur maximale d'un aller simple de ronde (studs).
local MAX_ROUND_LENGTH = 30
-- Plafond de PNJ animés sur mobile.
local MOBILE_ANIMATED_CAP = 20
-- Heures de contrôle : nuit profonde et plein jour.
local NIGHT, DAY = 2, 12
-- Scènes dont les deux membres se font face (les autres, comme le puits ou le moulin, regardent le même objet).
local FACING = {
	fontaine = true,
	chargement = true,
	filets = true,
	champ = true,
	forge = true,
	brasero = true,
}
-- Titres exclus : tous les modèles sont des adultes.
local CHILD_WORDS = { "enfant", "gamin", "gosse", "petit", "bambin" }

local function habitantsOf(placeId)
	local list = {}
	for _, npc in NpcData.npcs do
		if npc.place == placeId and npc.scene ~= nil then
			table.insert(list, npc)
		end
	end
	return list
end

local function sceneCounts(placeId)
	local scenes, count = {}, 0
	for _, npc in habitantsOf(placeId) do
		if scenes[npc.scene] == nil then
			count += 1
		end
		scenes[npc.scene] = (scenes[npc.scene] or 0) + 1
	end
	return scenes, count
end

local function titleCount(placeId, pattern)
	local count = 0
	for _, npc in habitantsOf(placeId) do
		if string.find(npc.title, pattern) ~= nil then
			count += 1
		end
	end
	return count
end

local function tradeCount(placeId, set)
	local count = 0
	for _, npc in habitantsOf(placeId) do
		if set[NpcLook.tradeOf(npc)] then
			count += 1
		end
	end
	return count
end

local function localPosition(npc)
	local place = NpcData.places[npc.place]
	return place.x + npc.x, place.z + npc.z
end

return function()
	describe("habitants du monde local", function()
		it("chaque ville de départ compte 12 à 15 habitants, aux identifiants uniques", function()
			local seen = {}
			for _, start in NpcData.startPlaces do
				local list = habitantsOf(start.id)
				expect(#list >= MIN_PER_TOWN and #list <= MAX_PER_TOWN).to.equal(true)
				for _, npc in list do
					expect(seen[npc.id]).to.equal(nil)
					seen[npc.id] = true
					expect(NpcData.byId[npc.id]).to.equal(npc)
					expect(npc.schedule ~= nil).to.equal(true)
					expect(npc.role).to.equal("habitant")
					expect(#npc.dialogue.start.text > 0).to.equal(true)
				end
			end
		end)

		it("les métiers sont accordés au lieu", function()
			local anse = tradeCount("anse_aux_mouettes", {
				boulanger = true,
				tisserand = true,
				epicier = true,
				drapier = true,
				potier = true,
				couturier = true,
				cordonnier = true,
				chandelier = true,
				colporteur = true,
				herboriste = true,
				poissonnier = true,
				quincaillier = true,
				forgeron = true,
			})
			expect(anse >= 8).to.equal(true)
			-- Mareval : pêcheurs et dockers.
			expect(tradeCount("port_de_mareval", { pecheur = true }) >= 4).to.equal(true)
			expect(titleCount("port_de_mareval", "^Docker") >= 2).to.equal(true)
			-- Brèchemoulin : meuniers et paysans.
			expect(titleCount("brechemoulin_depart", "^Meuni") >= 2).to.equal(true)
			expect(titleCount("brechemoulin_depart", "^Paysan") >= 3).to.equal(true)
		end)

		it("chaque habitant a un métier reconnu et aucun n'est un enfant", function()
			for _, start in NpcData.startPlaces do
				for _, npc in habitantsOf(start.id) do
					expect(NpcLook.tradeOf(npc) ~= "habitant").to.equal(true)
					local title = string.lower(npc.title)
					for _, word in CHILD_WORDS do
						expect(string.find(title, word, 1, true)).to.equal(nil)
					end
					expect(NpcLook.isFemale(npc)).to.equal(npc.female)
				end
			end
		end)

		it("au moins 4 scènes par ville, avec les scènes demandées", function()
			for _, start in NpcData.startPlaces do
				local _, count = sceneCounts(start.id)
				expect(count >= MIN_SCENES).to.equal(true)
			end
			local anse = sceneCounts("anse_aux_mouettes")
			expect(anse.fontaine).to.equal(2)
			expect(anse.client).to.equal(1)
			expect(anse.patrouille).to.equal(2)
			expect(anse.pecheur).to.equal(1)
			expect(sceneCounts("port_de_mareval").ponton >= 2).to.equal(true)
			for _, start in NpcData.startPlaces do
				local scenes = sceneCounts(start.id)
				expect(scenes.patrouille).to.equal(2)
				expect(scenes.client).to.equal(1)
			end
		end)

		it("les scènes à deux se font face, proches l'une de l'autre", function()
			for _, start in NpcData.startPlaces do
				local byScene = {}
				for _, npc in habitantsOf(start.id) do
					byScene[npc.scene] = byScene[npc.scene] or {}
					table.insert(byScene[npc.scene], npc)
				end
				for scene, members in byScene do
					if #members == 2 and FACING[scene] then
						local a, b = members[1], members[2]
						local ax, az = localPosition(a)
						local bx, bz = localPosition(b)
						expect(math.sqrt((ax - bx) ^ 2 + (az - bz) ^ 2) <= PAIR_DISTANCE).to.equal(
							true
						)
						-- A regarde vers B (produit scalaire du regard et de la direction vers l'autre).
						local fx, fz = a.faceX - a.x, a.faceZ - a.z
						local flen = math.sqrt(fx * fx + fz * fz)
						local dx, dz = bx - ax, bz - az
						local dlen = math.sqrt(dx * dx + dz * dz)
						expect((fx * dx + fz * dz) / (flen * dlen) > 0.8).to.equal(true)
					end
				end
			end
		end)

		it("les habitants sont dans leur ville et à distance les uns des autres", function()
			for _, start in NpcData.startPlaces do
				local all = {}
				for _, npc in NpcData.npcs do
					if npc.place == start.id then
						table.insert(all, npc)
					end
				end
				for i, a in all do
					local ax, az = localPosition(a)
					expect(math.sqrt(a.x ^ 2 + a.z ^ 2) <= MAX_FROM_CENTER).to.equal(true)
					for j = i + 1, #all do
						local bx, bz = localPosition(all[j])
						expect(math.sqrt((ax - bx) ^ 2 + (az - bz) ^ 2) >= MIN_SPACING).to.equal(
							true
						)
					end
				end
			end
		end)

		it("les rondes sont courtes, compilables et partagées par les gardes appariés", function()
			local rounds = 0
			for _, list in NpcHabitantsLocaux.places do
				for _, habitant in list do
					local npc = NpcData.byId[habitant.id]
					expect(NpcMarcheData.startRounds[habitant.id]).to.equal(habitant.round)
					if habitant.round ~= nil then
						rounds += 1
						local points = {}
						expect(habitant.round[1].dx).to.equal(0)
						expect(habitant.round[1].dz).to.equal(0)
						for _, step in habitant.round do
							expect(math.sqrt(step.dx ^ 2 + step.dz ^ 2) <= MAX_ROUND_LENGTH).to.equal(
								true
							)
							table.insert(
								points,
								{ x = npc.x + step.dx, z = npc.z + step.dz, pause = step.pause }
							)
						end
						expect(
							Marche.compile(points, 3.4, NpcMarcheData.roundTurnRate).duration > 0
						).to.equal(true)
					end
					if habitant.sameAs ~= nil then
						local other = NpcHabitantsLocaux.places
						local found
						for _, l in other do
							for _, h in l do
								if h.id == habitant.sameAs then
									found = h
								end
							end
						end
						expect(found ~= nil).to.equal(true)
						-- Même ronde, même démarche.
						expect(#found.round).to.equal(#habitant.round)
						local mine = Marche.variation(habitant.id, NpcMarcheData)
						local theirs = Marche.variation(found.id, NpcMarcheData)
						expect(mine.speed).to.equal(theirs.speed)
						expect(mine.phase).to.equal(theirs.phase)
					end
				end
			end
			expect(rounds >= 6).to.equal(true)
		end)

		it("il y a moins de monde dans la rue la nuit, gardes et veilleurs toujours là", function()
			for _, start in NpcData.startPlaces do
				local day = NpcPresence.countOut(start.id, DAY)
				local night = NpcPresence.countOut(start.id, NIGHT)
				expect(night < day).to.equal(true)
				local guards = 0
				for _, npc in habitantsOf(start.id) do
					local trade = NpcLook.tradeOf(npc)
					if trade == "garde" or trade == "veilleur" then
						guards += 1
						for hour = 0, 23.5, 0.5 do
							expect(
								NpcPresence.isOut(
									NpcPresence.key(npc.place, npc.id, npc.scene),
									npc.schedule,
									hour
								)
							).to.equal(true)
						end
					end
				end
				-- Deux gardes de la patrouille et un veilleur au moins restent la nuit.
				expect(guards >= 3).to.equal(true)
				expect(night >= guards).to.equal(true)
			end
		end)

		it("les membres d'une même scène partent et reviennent ensemble", function()
			for _, start in NpcData.startPlaces do
				local byScene = {}
				for _, npc in habitantsOf(start.id) do
					byScene[npc.scene] = byScene[npc.scene] or {}
					table.insert(byScene[npc.scene], npc)
				end
				for _, members in byScene do
					for hour = 0, 23.5, 0.5 do
						local first
						for _, npc in members do
							local out = NpcPresence.isOut(
								NpcPresence.key(npc.place, npc.id, npc.scene),
								npc.schedule,
								hour
							)
							if first == nil then
								first = out
							end
							-- Les rôles d'une scène partagent l'emploi du temps (même clé) : même présence.
							expect(out).to.equal(first)
						end
					end
				end
			end
		end)

		it("l'échange hors de vue ne se fait qu'au-delà du rayon de vue", function()
			expect(NpcPresence.canSwap(NpcPresence.swapRadius - 1)).to.equal(false)
			expect(NpcPresence.canSwap(NpcPresence.swapRadius)).to.equal(true)
			expect(NpcPresence.canSwap(math.huge)).to.equal(true)
		end)

		it(
			"le budget est tenu : plafond de flux, PNJ animés au plus 20 sur tout appareil",
			function()
				for _, start in NpcData.startPlaces do
					local total = 0
					for _, npc in NpcData.npcs do
						if npc.place == start.id then
							total += 1
						end
					end
					expect(total <= NpcData.streaming.cap).to.equal(true)
				end
				for _, id in QualityPresets.order do
					local preset = QualityPresets.byId[id]
					expect(
						math.min(NpcMarcheData.client.maxAnimated, preset.maxNpcAnimated)
							<= MOBILE_ANIMATED_CAP
					).to.equal(true)
				end
			end
		)
	end)
end
