--!nocheck
-- Les succès se lisent en anglais et se gagnent : textes complets, et liste des succès qu'aucun fait ne fait avancer.
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Achievements = Loader.load("logic", "Achievements")
local SuccesFaits = Loader.load("logic", "SuccesFaits")
local GameEventMap = Loader.load("logic", "GameEventMap")
local AchievementData = Loader.load("data", "AchievementData")
local Succes = (require :: any)(
	if game ~= nil
		then game:GetService("ReplicatedStorage").Shared.data.textes.Succes
		else "../src/shared/data/textes/Succes"
)

-- Les faits que les services émettent aujourd'hui, avec les champs qu'ils donnent.
local AUJOURDHUI = {
	{ "monsterKilled", { target = "*", species = "s" } },
	{ "bossKilled", { target = "*" } },
	{ "resourceGathered", { target = "m", amount = 1, kind = "minerai" } },
	{ "resourceGathered", { target = "m", amount = 1, kind = "arbre" } },
	{ "resourceGathered", { target = "m", amount = 1, kind = "herbe" } },
	{ "resourceGathered", { target = "m", amount = 1, kind = "champ" } },
	{ "chestOpened", { target = "c" } },
	{ "npcConversation", { target = "n" } },
	{ "itemCrafted", { target = "i", amount = 1, kind = "consumable" } },
	{ "weaponForged", {} },
	{ "lootCollected", {} },
	{ "levelGained", { amount = 1 } },
	{ "shopPurchase", {} },
	{ "questCompleted", { kind = "main" } },
	{ "questCompleted", { kind = "side", zone = "*" } },
	{ "townVisited", { target = "t" } },
	{ "placeReached", { target = "p", first = true } },
}

-- Les mêmes faits enrichis, et les nouveaux, une fois le branchement fait.
local BRANCHE = {
	{ "playerDied", { zone = "*", boss = "*" } },
	{ "damageDealt", { amount = 9, boss = "*" } },
	{ "damageTaken", { amount = 9 } },
	{ "comboHit", {} },
	{ "parried", {} },
	{ "perfectDodge", { boss = "*" } },
	{ "walked", { amount = 9, zone = "*" } },
	{ "zoneEntered", { zone = "*" } },
	{ "poiReached", { zone = "*" } },
	{ "bossEngaged", { target = "*" } },
	{ "bossPhaseCleared", { target = "*" } },
	{ "goldEarned", { amount = 9, zone = "*" } },
	{ "wildlifeSeen", { zone = "*" } },
	{ "forgeLevel", { value = 3 } },
	{ "skillLevel", { value = 3 } },
	{ "partyJoined", {} },
	{ "guildJoined", {} },
	{ "marketSale", {} },
	{ "citiesAllied", { value = 1 } },
	{ "introSeen", {} },
	{ "destinyXp", { amount = 9 } },
	{ "classChosen", {} },
	{ "bookObtained", {} },
	{ "weaponsOwned", { value = 1 } },
	{ "armorOwned", { value = 1 } },
	{ "legendaryObtained", {} },
	{ "resourceGathered", { zone = "*" } },
	{ "chestOpened", { zone = "*" } },
	{ "lootCollected", { boss = "*" } },
	{ "monsterKilled", { zone = "*", elite = true, night = true } },
	{ "bossKilled", { target = "*", solo = true, duration = 10, downed = true, finalBlow = true } },
	{ "bossKilled", { target = "*", solo = false } },
}

-- Impossible même après branchement : le profil ne garde pas la liste des espèces vues (champ à ajouter).
local JUSTIFIES = { "carnet_du_chasseur" }

local function produits(faits, avecNouveaux)
	local out = {}
	for _, fait in faits do
		local plan = GameEventMap.plan(fait[1], fait[2])
		for _, signal in if plan then plan.stats else {} do
			table.insert(out, signal)
		end
		if avecNouveaux then
			for _, signal in SuccesFaits.signals(fait[1], fait[2]) do
				table.insert(out, signal)
			end
		end
	end
	return out
end

return function()
	describe("textes des succès", function()
		it("chaque succès a un nom et une description dans les deux langues", function()
			local manquants = {}
			for _, def in AchievementData.achievements do
				for _, suffixe in { "nom", "desc" } do
					local key = `succes_{def.id}_{suffixe}`
					if not Succes.fr[key] or not Succes.en[key] then
						table.insert(manquants, key)
					end
				end
			end
			expect(table.concat(manquants, " ")).to.equal("")
		end)

		it("aucun texte anglais ne garde du français", function()
			local mots =
				{ "le", "la", "les", "des", "du", "de", "aux", "dans", "contre", "vaincre", "sur" }
			local restes = {}
			for key, text in Succes.en do
				local minuscules = " " .. string.lower(text):gsub("[^%a]", " ") .. " "
				local reste = string.find(text, "[\128-\255]") ~= nil
				for _, mot in mots do
					reste = reste or string.find(minuscules, " " .. mot .. " ", 1, true) ~= nil
				end
				for _, def in AchievementData.achievements do
					-- Un nom ou une description identique au français n'a pas été traduit.
					local same = key == `succes_{def.id}_nom` or key == `succes_{def.id}_desc`
					if
						same
						and Succes.fr[key] == text
						and def.id ~= "ascension"
						and def.id ~= "bibliophile"
					then
						reste = true
					end
				end
				if reste then
					table.insert(restes, key .. "=" .. text)
				end
			end
			expect(table.concat(restes, " | ")).to.equal("")
		end)

		it("localize traduit sans toucher aux identifiants ni aux données", function()
			local out = Achievements.localize(AchievementData.achievements, function(key)
				return Succes.en[key]
			end, function(key)
				return Succes.en[key] ~= nil
			end)
			expect(out[1].id).to.equal("premier_sang")
			expect(out[1].name).to.equal("First Blood")
			expect(AchievementData.achievements[1].name).to.equal("Premier sang")
		end)
	end)

	describe("succès gagnables", function()
		it("aujourd'hui, 246 succès n'ont aucun fait qui les fasse avancer", function()
			local liste = Achievements.unwinnable(AchievementData, produits(AUJOURDHUI, false))
			expect(#liste).to.equal(246)
		end)

		it("après branchement, il ne reste que les succès justifiés", function()
			local tous = table.clone(AUJOURDHUI)
			table.move(BRANCHE, 1, #BRANCHE, #tous + 1, tous)
			local liste = Achievements.unwinnable(AchievementData, produits(tous, true))
			expect(table.concat(liste, " ")).to.equal(table.concat(JUSTIFIES, " "))
		end)

		it("chaque nouveau fait est déclaré et donne au moins un signal", function()
			local connus, anciens = {}, {}
			for _, fait in AUJOURDHUI do
				anciens[fait[1]] = true
			end
			for _, fait in BRANCHE do
				if not anciens[fait[1]] then
					expect(SuccesFaits.NOUVEAUX[fait[1]]).to.equal(true)
					connus[fait[1]] = true
				end
				expect(#SuccesFaits.signals(fait[1], fait[2]) > 0).to.equal(true)
			end
			for name in SuccesFaits.NOUVEAUX do
				expect(connus[name]).to.equal(true)
			end
		end)

		it("garde la valeur atteinte et compte les régions découvertes", function()
			local suivi = Achievements.new(AchievementData)
			suivi:record("forge_level_reached", 3)
			suivi:record("forge_level_reached", 2)
			expect(suivi:progress("feu_de_forge").current).to.equal(3)
			suivi:record("zone_entered", 1, "zone_rives")
			suivi:record("zone_entered", 1, "zone_rives")
			suivi:record("zone_entered", 1, "zone_col_noir")
			expect(suivi:progress("terres_connues").current).to.equal(2)
		end)
	end)
end
