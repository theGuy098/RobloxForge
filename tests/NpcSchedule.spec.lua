--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local NpcSchedule = Loader.load("logic", "NpcSchedule")
local NpcScheduleData = Loader.load("data", "NpcScheduleData")

return function()
	local ROLES = { "forgeron", "marchand", "garde", "aubergiste", "villageois", "fermier" }
	local MINUTES_PER_DAY = 1440

	-- Heure du jeu (en heures) qui place un PNJ à la minute `minute` de SON emploi du temps. Un micro-décalage
	-- de 1e-6 minute écarte le bruit des flottants : une frontière de tronçon n'est jamais franchie par erreur.
	local function clockFor(npcId, minute)
		return ((minute + NpcSchedule.offset(npcId) + 1e-6) % MINUTES_PER_DAY) / 60
	end

	-- Entrée d'un PNJ à une minute de son propre emploi du temps.
	local function atMinute(npcId, role, minute)
		return NpcSchedule.at(npcId, role, clockFor(npcId, minute))
	end

	-- Premier tronçon d'un rôle dont l'activité diffère du précédent (là où une transition a lieu).
	local function firstChange(role)
		local segments = NpcSchedule.segments(role)
		for index = 2, #segments do
			if segments[index].activity ~= segments[index - 1].activity then
				return index, segments[index]
			end
		end
		return nil, nil
	end

	describe("données et validation", function()
		it("valide toutes les données d'emploi du temps", function()
			local problems = NpcSchedule.validate()
			expect(table.concat(problems, " ; ")).to.equal("")
		end)

		it(
			"couvre chaque rôle avec des tronçons qui se suivent sans trou sur 1 440 minutes",
			function()
				local failures = {}
				for _, role in ROLES do
					local segments = NpcSchedule.segments(role)
					local total = 0
					for index, segment in segments do
						total += segment.minutes
						local nextSegment = segments[index + 1] or segments[1]
						local expectedStart = (segment.start + segment.minutes) % MINUTES_PER_DAY
						if nextSegment.start ~= expectedStart then
							table.insert(failures, role .. " : trou après le tronçon " .. index)
						end
					end
					if total ~= MINUTES_PER_DAY then
						table.insert(failures, role .. " : " .. total .. " minutes")
					end
				end
				expect(table.concat(failures, "\n")).to.equal("")
			end
		)

		it("commence la journée à l'aube, à 5 h", function()
			for _, role in ROLES do
				expect(NpcSchedule.segments(role)[1].start).to.equal(300)
			end
		end)

		it("ne connaît que les lieux logiques prévus", function()
			local known = {}
			for _, place in NpcScheduleData.places do
				known[place] = true
			end
			local failures = {}
			for _, role in ROLES do
				for _, segment in NpcSchedule.segments(role) do
					if not known[segment.place] then
						table.insert(failures, role .. " : " .. segment.place)
					end
				end
			end
			expect(table.concat(failures, "\n")).to.equal("")
		end)
	end)

	describe("NpcSchedule.at", function()
		it("renvoie nil pour un rôle inconnu", function()
			expect(NpcSchedule.at("pnj_1", "roi", 12)).to.equal(nil)
		end)

		it("renvoie nil si l'identifiant n'est pas un texte", function()
			expect(NpcSchedule.at(42 :: any, "garde", 12)).to.equal(nil)
		end)

		it("donne une activité et un lieu à toute heure, pour chaque rôle", function()
			local failures = {}
			for _, role in ROLES do
				for step = 0, MINUTES_PER_DAY - 1, 7 do
					local entry = NpcSchedule.at("pnj_test", role, step / 60)
					if entry == nil or entry.activity == "" then
						table.insert(failures, role .. " à " .. step)
					end
				end
			end
			expect(table.concat(failures, "\n")).to.equal("")
		end)

		it("est déterministe : même PNJ, même heure, même résultat", function()
			local first = NpcSchedule.at("forgeron_aurelien", "forgeron", 9.5)
			local second = NpcSchedule.at("forgeron_aurelien", "forgeron", 9.5)
			expect(first.activity).to.equal(second.activity)
			expect(first.place).to.equal(second.place)
			expect(first.blendT).to.equal(second.blendT)
		end)

		it("traite 24 h comme minuit", function()
			local midnight = NpcSchedule.at("pnj_minuit", "villageois", 0)
			local wrapped = NpcSchedule.at("pnj_minuit", "villageois", 24)
			expect(midnight.activity).to.equal(wrapped.activity)
		end)

		it("ne bascule pas d'activité en plein tronçon", function()
			local index, segment = firstChange("forgeron")
			expect(index).to.be.ok()
			local entry = atMinute("pnj_test", "forgeron", segment.start + 30)
			expect(entry.activity).to.equal(segment.activity)
			expect(entry.blendT).to.be.near(1, 0.001)
			expect(entry.blendFrom).to.equal(nil)
		end)

		it("démarre une transition douce avec l'activité précédente", function()
			local _, segment = firstChange("forgeron")
			local entry = atMinute("pnj_test", "forgeron", segment.start)
			expect(entry.activity).to.equal(segment.activity)
			expect(entry.blendFrom).to.be.ok()
			expect(entry.blendT).to.be.near(0, 0.001)
		end)

		it("fait monter la transition de 0 à 1 puis l'arrête après dix minutes", function()
			local _, segment = firstChange("forgeron")
			local halfway = atMinute("pnj_test", "forgeron", segment.start + 5)
			expect(halfway.blendT).to.be.greaterThan(0)
			expect(halfway.blendT).to.be.lessThan(1)
			local done =
				atMinute("pnj_test", "forgeron", segment.start + NpcScheduleData.blendMinutes)
			expect(done.blendFrom).to.equal(nil)
			expect(done.blendT).to.be.near(1, 0.001)
		end)

		it("enchaîne la nuit sur l'aube sans rupture à minuit", function()
			local segments = NpcSchedule.segments("marchand")
			local dawn = segments[1]
			local entry = atMinute("pnj_test", "marchand", dawn.start)
			local night = segments[#segments]
			expect(entry.blendFrom).to.equal(night.activity)
		end)

		it("place les PNJ d'un même rôle à des instants légèrement différents", function()
			local offsets = {}
			for index = 1, 40 do
				offsets[NpcSchedule.offset("pnj_" .. index)] = true
			end
			local distinct = 0
			for _ in offsets do
				distinct += 1
			end
			expect(distinct).to.be.greaterThan(1)
		end)
	end)

	describe("NpcSchedule.offset", function()
		it("reste dans la limite de variation prévue", function()
			local limit = NpcScheduleData.varianceMinutes
			local failures = {}
			for index = 1, 200 do
				local value = NpcSchedule.offset("pnj_" .. index)
				if value < -limit or value > limit then
					table.insert(failures, "pnj_" .. index .. " = " .. value)
				end
			end
			expect(table.concat(failures, ", ")).to.equal("")
		end)

		it("donne toujours le même décalage pour le même identifiant", function()
			expect(NpcSchedule.offset("aubergiste_pell")).to.equal(
				NpcSchedule.offset("aubergiste_pell")
			)
		end)

		it("donne un nombre entier de minutes", function()
			local value = NpcSchedule.offset("pnj_entier")
			expect(math.floor(value)).to.equal(value)
		end)
	end)

	describe("NpcSchedule.shopOpen", function()
		it("ouvre l'échoppe du forgeron en plein jour", function()
			expect(NpcSchedule.shopOpen("forgeron", 12)).to.equal(true)
		end)

		it("ferme l'échoppe du marchand la nuit", function()
			expect(NpcSchedule.shopOpen("marchand", 2)).to.equal(false)
		end)

		it("laisse l'aubergiste ouvert la nuit", function()
			expect(NpcSchedule.shopOpen("aubergiste", 2)).to.equal(true)
		end)

		it("laisse le garde ouvert la nuit", function()
			expect(NpcSchedule.shopOpen("garde", 23)).to.equal(true)
		end)

		it("ne tient jamais de boutique pour le villageois", function()
			expect(NpcSchedule.shopOpen("villageois", 12)).to.equal(false)
		end)

		it("renvoie faux pour un rôle inconnu", function()
			expect(NpcSchedule.shopOpen("roi", 12)).to.equal(false)
		end)

		it(
			"ferme l'échoppe du forgeron au crépuscule, après le tronçon de rangement",
			function()
				expect(NpcSchedule.shopOpen("forgeron", 17.5)).to.equal(true)
				expect(NpcSchedule.shopOpen("forgeron", 18.5)).to.equal(false)
			end
		)
	end)
end
