--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local SfxData = Loader.load("data", "SfxData")
local SkillData = Loader.load("data", "SkillData")
local Bestiary = Loader.load("data", "Bestiary")
local WeaponCatalog = Loader.load("data", "WeaponCatalog")

local function allParts()
	local parts = {}
	local function addCue(cue)
		for _, part in cue do
			table.insert(parts, part)
		end
	end
	for _, group in
		{
			SfxData.weapons,
			SfxData.skills,
			SfxData.monsters,
			SfxData.armor,
			SfxData.combat,
			SfxData.ui,
		}
	do
		for _, cue in group do
			addCue(cue)
		end
	end
	addCue(SfxData.impact)
	addCue(SfxData.critical)
	for _, group in { SfxData.voices, SfxData.loops, SfxData.music } do
		for _, part in group do
			table.insert(parts, part)
		end
	end
	for _, layer in SfxData.scatter do
		addCue(layer.parts)
	end
	return parts
end

return function()
	describe("sons", function()
		it("vient uniquement de Roblox, avec un nom noté", function()
			for _, sound in SfxData.sounds do
				expect(#sound.name > 0).to.equal(true)
				if string.find(sound.asset, "^rbxassetid://%d+$") then
					expect(sound.creator).to.equal("Roblox")
				else
					expect(string.find(sound.asset, "^rbxasset://sounds/") ~= nil).to.equal(true)
				end
			end
		end)

		it("ne référence que des sons déclarés, à un volume raisonnable", function()
			for _, part in allParts() do
				expect(SfxData.sounds[part.sound]).to.be.ok()
				expect(part.volume > 0 and part.volume <= 1).to.equal(true)
			end
		end)
	end)

	describe("recettes", function()
		it("couvre chaque catégorie d'arme, avec un accent critique", function()
			for _, category in WeaponCatalog.categories do
				local normal = SfxData.weaponCue("attack_" .. category, false)
				local touched = SfxData.weaponCue("attack_" .. category, true)
				local critical = SfxData.weaponCue("critical_" .. category, true)
				expect(normal).to.be.ok()
				expect(#touched).to.equal(#normal + #SfxData.impact)
				expect(#critical).to.equal(#normal + #SfxData.critical)
			end
			expect(SfxData.weaponCue("attack_inconnue", true)).to.equal(nil)
		end)

		it("donne une famille connue à chaque compétence", function()
			local used = {}
			for _, list in SkillData.classes do
				for _, skill in list do
					local family = SfxData.skillFamily(skill)
					expect(SfxData.skills[family]).to.be.ok()
					used[family] = true
				end
			end
			for family in SfxData.skills do
				expect(used[family]).to.equal(true)
			end
		end)

		it("reconnaît le feu, le givre et le soin", function()
			local function family(classId, index)
				return SfxData.skillFamily(SkillData.classes[classId][index])
			end
			expect(family("pyromancien", 1)).to.equal("feu")
			expect(family("cryomancien", 1)).to.equal("givre")
			expect(family("clerc", 1)).to.equal("soin")
		end)

		it("distingue les boss des autres monstres", function()
			local bosses = SfxData.bossIds(Bestiary)
			for _, zone in Bestiary.zones do
				for _, species in zone.species do
					expect(SfxData.monsterCue("attack_" .. species.id, bosses)).to.be.ok()
					expect(SfxData.monsterCue("death_" .. species.id, bosses)).to.be.ok()
				end
				for _, boss in zone.bosses do
					expect(SfxData.monsterCue("death_" .. boss.id, bosses)).to.equal(
						SfxData.monsters.bossDeath
					)
					expect(SfxData.monsterCue("special_" .. boss.id, bosses)).to.equal(
						SfxData.monsters.bossSpecial
					)
				end
			end
		end)

		it("couvre les trois réactions d'armure", function()
			for _, key in { "hit_leger", "block_moyen", "break_lourd" } do
				expect(SfxData.armorCue(key)).to.be.ok()
			end
		end)
	end)

	describe("règles", function()
		it("borne les réglages de volume", function()
			expect(SfxData.volume(nil, 0.8)).to.equal(0.8)
			expect(SfxData.volume("fort", 0.5)).to.equal(0.5)
			expect(SfxData.volume(3, 0.5)).to.equal(1)
			expect(SfxData.volume(-1, 0.5)).to.equal(0)
		end)

		it("fait varier légèrement la hauteur", function()
			expect(SfxData.pitch(1, 0.06, 0.5)).to.be.near(1)
			expect(SfxData.pitch(1, 0.06, 0)).to.be.near(0.94)
			expect(SfxData.pitch(2, 0.06, 1)).to.be.near(2.12)
		end)

		it("limite les sons simultanés et donne la priorité au joueur", function()
			local limit = SfxData.limits.pc.maxVoices
			expect(SfxData.canPlay(false, 10, 0, false)).to.equal(true)
			expect(SfxData.canPlay(false, 10, limit, false)).to.equal(false)
			expect(SfxData.canPlay(false, 10, limit, true)).to.equal(true)
			expect(SfxData.canPlay(false, 10, limit + SfxData.limits.ownBonus, true)).to.equal(
				false
			)
			expect(SfxData.canPlay(false, 500, 0, false)).to.equal(false)
		end)

		it("fond sans dépasser la cible", function()
			expect(SfxData.fade(0, 1, 0.5, 2)).to.be.near(0.25)
			expect(SfxData.fade(0.9, 1, 1, 2)).to.equal(1)
			expect(SfxData.fade(0.1, 0, 1, 2)).to.equal(0)
		end)

		it("choisit les ambiances selon le lieu et l'heure", function()
			expect(SfxData.isNight(2)).to.equal(true)
			expect(SfxData.isNight(15.6)).to.equal(false)
			local day = SfxData.ambience({ night = false, town = false })
			expect(day.oiseaux).to.equal(1)
			expect(day.feu).to.equal(0)
			expect(day.eau).to.equal(0)
			local night = SfxData.ambience({ night = true, town = false, fire = 5, water = 500 })
			expect(night.oiseaux).to.equal(0)
			expect(night.feu).to.equal(1)
			expect(night.eau).to.equal(0)
			expect(SfxData.ambience({ night = false, town = true }).ville).to.equal(1)
		end)
	end)
end
