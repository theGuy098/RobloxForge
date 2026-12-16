--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local NpcComposer = Loader.load("logic", "NpcComposer")
local NpcLook = Loader.load("logic", "NpcLook")
local NpcData = Loader.load("data", "NpcData")

local function entries(prefix, count, extra)
	local list = {}
	for i = 1, count do
		local entry = { id = prefix .. i }
		for key, value in extra and extra(i) or {} do
			entry[key] = value
		end
		table.insert(list, entry)
	end
	return list
end

local function sexOf(i)
	return if i % 2 == 0 then "femme" else "homme"
end

local modules = {
	builds = {},
	skins = { { 240, 200, 170 }, { 200, 150, 110 }, { 150, 100, 70 }, { 90, 60, 45 } },
	hairColors = {
		{ 30, 22, 20 },
		{ 120, 78, 42 },
		{ 200, 160, 90 },
		{ 135, 130, 126 },
		{ 210, 206, 198 },
	},
	eyeColors = { { 60, 40, 24 }, { 52, 88, 120 } },
	fabrics = entries("tissu", 6),
	faces = entries("visage", 12, function(i)
		return { sex = sexOf(i), age = ({ "jeune", "adulte", "age" })[(i - 1) // 2 % 3 + 1] }
	end),
	hairs = entries("cheveux", 10, function(i)
		return { sex = if i > 8 then "tous" else sexOf(i) }
	end),
	beards = entries("barbe", 4),
	outfits = {
		{ id = "civil_f", sex = "femme", jobs = {} },
		{ id = "civil_h", sex = "homme", jobs = {} },
		{ id = "civil", sex = "tous", jobs = {} },
		{ id = "forge", sex = "tous", jobs = { "forgeron" } },
		{ id = "arme", sex = "tous", jobs = { "garde" } },
	},
	hats = {
		{ id = "casque", jobs = { "garde" }, hidesHair = true },
		{ id = "bonnet", jobs = {}, hidesHair = false },
		{ id = "capuche", jobs = {}, hidesHair = true },
	},
	accessories = {
		{ id = "marteau", jobs = { "forgeron" } },
		{ id = "sacoche", jobs = {} },
	},
}

local people = {}
local byPlace = {}
for _, npc in NpcData.npcs do
	local person = {
		id = npc.id,
		job = NpcLook.tradeOf(npc),
		sex = if NpcLook.isFemale(npc) then "femme" else "homme",
	}
	table.insert(people, person)
	byPlace[npc.place] = byPlace[npc.place] or {}
	table.insert(byPlace[npc.place], person)
end

local all = {}
for _, list in byPlace do
	for id, c in NpcComposer.composePlace(modules, list) do
		all[id] = c
	end
end

local function compatible(entry, job)
	return #entry.jobs == 0 or table.find(entry.jobs, job) ~= nil
end

return function()
	describe("composition des PNJ", function()
		it("est déterministe, quel que soit l'ordre", function()
			for i = 1, #people, 29 do
				local p = people[i]
				local a = NpcComposer.compose(modules, p.id, p.job, p.sex)
				local b = NpcComposer.compose(modules, p.id, p.job, p.sex)
				expect(NpcComposer.signature(a)).to.equal(NpcComposer.signature(b))
			end
			for _, list in byPlace do
				local reversed = {}
				for i = #list, 1, -1 do
					table.insert(reversed, list[i])
				end
				for id, c in NpcComposer.composePlace(modules, reversed) do
					expect(NpcComposer.signature(c)).to.equal(NpcComposer.signature(all[id]))
				end
			end
		end)

		it("respecte le sexe et le métier", function()
			for _, p in people do
				local c = all[p.id]
				expect(c).to.be.ok()
				expect(c.sex).to.equal(p.sex)
				expect(c.face.sex).to.equal(p.sex)
				if c.hair then
					expect(c.hair.sex == "tous" or c.hair.sex == p.sex).to.equal(true)
				end
				expect(c.outfit.sex == "tous" or c.outfit.sex == p.sex).to.equal(true)
				expect(compatible(c.outfit, p.job)).to.equal(true)
				if c.hat then
					expect(compatible(c.hat, p.job)).to.equal(true)
				end
				if c.accessory then
					expect(compatible(c.accessory, p.job)).to.equal(true)
				end
				if p.job == "forgeron" then
					expect(c.outfit.id).to.equal("forge")
				end
				if p.sex == "femme" then
					expect(c.beard).to.equal(nil)
				end
				if c.hat and c.hat.hidesHair then
					expect(c.hair).to.equal(nil)
				else
					expect(c.hair).to.be.ok()
				end
			end
		end)

		it("barbe environ 45 % des hommes et grisonne surtout les âgés", function()
			local men, bearded = 0, 0
			local old, oldGrey, other, otherGrey = 0, 0, 0, 0
			for _, c in all do
				if c.sex == "homme" then
					men += 1
					bearded += if c.beard then 1 else 0
				end
				local grey = if c.hairColor[1] == 135 or c.hairColor[1] == 210 then 1 else 0
				if c.face.age == "age" then
					old += 1
					oldGrey += grey
				else
					other += 1
					otherGrey += grey
				end
			end
			expect(bearded / men > 0.35 and bearded / men < 0.55).to.equal(true)
			expect(oldGrey / old > 0.7).to.equal(true)
			expect(otherGrey / other < 0.15).to.equal(true)
		end)

		it("donne au moins 700 combinaisons distinctes, sans doublon dans un lieu", function()
			local seen, distinct = {}, 0
			for _, c in all do
				local key = NpcComposer.signature(c)
				if not seen[key] then
					seen[key] = true
					distinct += 1
				end
			end
			expect(distinct >= 700).to.equal(true)
			for _, list in byPlace do
				local local_ = {}
				for _, p in list do
					local key = NpcComposer.signature(all[p.id])
					expect(local_[key]).to.equal(nil)
					local_[key] = true
				end
			end
		end)

		it("renvoie nil proprement avec des listes vides", function()
			expect(NpcComposer.compose({}, "a", "forgeron")).to.equal(nil)
			local empty = { faces = {}, outfits = {}, skins = {} }
			expect(NpcComposer.compose(empty, "a", "forgeron", "homme")).to.equal(nil)
			expect(next(NpcComposer.composePlace(empty, people))).to.equal(nil)
		end)

		it("accepte des pièces facultatives absentes", function()
			local minimal = table.clone(modules)
			minimal.beards, minimal.hats, minimal.accessories, minimal.hairs = {}, {}, {}, {}
			local c = NpcComposer.compose(minimal, "a", "forgeron", "homme")
			expect(c).to.be.ok()
			expect(c.beard).to.equal(nil)
			expect(c.hat).to.equal(nil)
		end)

		it("offre des corpulences par défaut, aux échelles raisonnables", function()
			local seen, count = {}, 0
			for _, p in people do
				local build = NpcComposer.buildFor({}, p.id)
				if not seen[build.id] then
					seen[build.id] = true
					count += 1
				end
				for limb in NpcLook.reference do
					local x, y, z = NpcComposer.limbScale(build, limb)
					for _, value in { x, y, z } do
						expect(value > 0.75 and value < 1.45).to.equal(true)
					end
				end
			end
			expect(count).to.equal(#NpcComposer.defaultBuilds)
			local own = { { id = "seule", width = 1, depth = 1, height = 1 } }
			expect(NpcComposer.buildFor(own, "a").id).to.equal("seule")
		end)
	end)
end
