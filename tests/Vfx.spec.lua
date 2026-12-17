--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Vfx = Loader.load("logic", "Vfx")
local WeaponVfx = Loader.load("data", "WeaponVfx")
local ArmorData = Loader.load("data", "ArmorData")
local ArmorVfx = Loader.load("data", "ArmorVfx")
local SkillVfx = Loader.load("data", "SkillVfx")
local MonsterVfx = Loader.load("data", "MonsterVfx")
local SkillData = Loader.load("data", "SkillData")
local Bestiary = Loader.load("data", "Bestiary")
local WeaponCatalog = Loader.load("data", "WeaponCatalog")

local RARE = { "rare", "epique", "legendaire" }
local ARMORS = { "leger", "moyen", "lourd" }

-- Affiche les premières erreurs pour guider la correction.
local function check(source, required, isAura)
	local bad = {}
	for _, id in required do
		local effect = source[id]
		if effect == nil then
			table.insert(bad, id .. " manquant")
		else
			for _, message in Vfx.validate(effect, isAura) do
				table.insert(bad, id .. " : " .. message)
			end
		end
	end
	if #bad > 0 then
		print(table.concat(bad, "\n", 1, math.min(#bad, 8)), `({#bad} erreurs)`)
	end
	return #bad
end

return function()
	describe("effets d'armes", function()
		it("a un effet d'attaque et de coup critique par catégorie", function()
			local ids = {}
			for _, category in WeaponCatalog.categories do
				table.insert(ids, "attack_" .. category)
				table.insert(ids, "critical_" .. category)
			end
			expect(check(WeaponVfx, ids, false)).to.equal(0)
		end)

		it("a une aura par catégorie et par rareté à partir de rare", function()
			local ids = {}
			for _, category in WeaponCatalog.categories do
				for _, rarity in RARE do
					table.insert(ids, `aura_{category}_{rarity}`)
				end
			end
			expect(check(WeaponVfx, ids, true)).to.equal(0)
		end)
	end)

	describe("effets d'armures", function()
		it("a une aura par type d'armure et rareté", function()
			local ids = {}
			for _, armor in ARMORS do
				for _, rarity in RARE do
					table.insert(ids, `aura_{armor}_{rarity}`)
				end
			end
			expect(check(ArmorVfx, ids, true)).to.equal(0)
		end)

		it("a un effet quand l'armure encaisse, pare ou se brise", function()
			local ids = {}
			for _, armor in ARMORS do
				for _, event in { "hit", "block", "break" } do
					table.insert(ids, `{event}_{armor}`)
				end
			end
			expect(check(ArmorVfx, ids, false)).to.equal(0)
		end)
	end)

	describe("capacités d'armure", function()
		it("a un effet valide pour chacune des 108 pièces", function()
			local ids = {}
			for _, piece in ArmorData.pieces do
				table.insert(ids, "skill_" .. piece.id)
			end
			expect(#ids).to.equal(108)
			expect(check(ArmorVfx, ids, false)).to.equal(0)
		end)
	end)

	describe("effets de compétences", function()
		it("couvre chaque compétence de SkillData", function()
			local ids = {}
			for _, skills in SkillData.classes do
				for _, skill in skills do
					table.insert(ids, skill.id)
				end
			end
			expect(#ids > 100).to.equal(true)
			expect(check(SkillVfx, ids, false)).to.equal(0)
		end)
	end)

	describe("mises en scène", function()
		it("donne à chaque compétence une mise en scène, toutes différentes", function()
			local seen = {}
			local problems = {}
			for classId, skills in SkillData.classes do
				local families = {}
				for _, skill in skills do
					local motif = SkillVfx[skill.id].motif
					if motif == nil then
						table.insert(problems, skill.id .. " sans motif")
						continue
					end
					if families[motif.family] then
						table.insert(problems, classId .. " répète " .. motif.family)
					end
					families[motif.family] = true
					local color = table.concat(motif.color, ",")
					local signature = `{motif.family}/{motif.variant}/{color}`
					if seen[signature] then
						table.insert(problems, skill.id .. " identique à " .. seen[signature])
					end
					seen[signature] = skill.id
				end
			end
			if #problems > 0 then
				print(table.concat(problems, "\n"))
			end
			expect(#problems).to.equal(0)
		end)

		it("reste courte : 0,8 s au plus, 1,5 s pour un ultime", function()
			local long = 0
			for _, skills in SkillData.classes do
				for _, skill in skills do
					local effect = SkillVfx[skill.id]
					local ultimate = effect.motif.ultimate
					local limit = if ultimate then 1.5 else 0.8
					for _, layer in effect.layers do
						if (layer.delay or 0) + layer.duration > limit then
							long += 1
						end
					end
					if effect.motif.tempo > limit then
						long += 1
					end
				end
			end
			expect(long).to.equal(0)
		end)

		it("refuse une famille ou une variante inconnue", function()
			local motif = {
				family = "taille",
				variant = "inconnue",
				color = { 1, 2, 3 },
				color2 = { 1, 2, 3 },
				tempo = 0.5,
			}
			local layers = SkillVfx["epeiste.taille"].layers
			expect(#Vfx.validate({ layers = layers, motif = motif }, false)).to.equal(1)
		end)

		it("donne à chaque coup de monstre et spécial de boss une mise en scène", function()
			local missing = 0
			for _, zone in Bestiary.zones do
				for _, species in zone.species do
					if MonsterVfx["attack_" .. species.id].motif == nil then
						missing += 1
					end
				end
				for _, boss in zone.bosses do
					local special = MonsterVfx["special_" .. boss.id].motif
					if special == nil or not special.boss then
						missing += 1
					end
				end
			end
			expect(missing).to.equal(0)
		end)
	end)

	describe("effets de monstres", function()
		it("a une attaque et une mort par espèce, plus un effet spécial par boss", function()
			local ids = {}
			for _, zone in Bestiary.zones do
				for _, species in zone.species do
					table.insert(ids, "attack_" .. species.id)
					table.insert(ids, "death_" .. species.id)
				end
				for _, boss in zone.bosses do
					table.insert(ids, "attack_" .. boss.id)
					table.insert(ids, "death_" .. boss.id)
					table.insert(ids, "special_" .. boss.id)
				end
			end
			expect(check(MonsterVfx, ids, false)).to.equal(0)
		end)
	end)
end
