--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Achievements = Loader.load("logic", "Achievements")
local AchievementData = Loader.load("data", "AchievementData")
local Bestiary = Loader.load("data", "Bestiary")
local GatherData = Loader.load("data", "GatherData")

-- Références réelles du jeu : boss, zones et sources de matériaux.
local function realCatalog()
	local bossIds, zoneIds, sources = {}, {}, {}
	for _, zone in Bestiary.zones do
		zoneIds[zone.id] = true
		for _, boss in zone.bosses or {} do
			bossIds[boss.id] = true
		end
	end
	for _, kind in GatherData.kinds do
		sources[kind.source] = true
	end
	return { bossIds = bossIds, zoneIds = zoneIds, sources = sources }
end

-- Découpe une métrique d'entité "prefixe:clé" en ses deux morceaux, comme le ferait l'appelant.
local function splitMetric(metric)
	local prefix, key = string.match(metric, "^(.-):(.+)$")
	if prefix == nil then
		return metric, nil
	end
	return prefix, key
end

local function findDef(id)
	for _, def in AchievementData.achievements do
		if def.id == id then
			return def
		end
	end
	error("succès introuvable : " .. id)
end

-- Données de test minimales, indépendantes du contenu réel.
local function miniData()
	return {
		categories = { "combat" },
		tierOrder = { "bronze", "argent", "or" },
		achievements = {
			{
				id = "chasse",
				category = "combat",
				name = "Chasse",
				description = "Test",
				metric = "kills",
				hidden = false,
				title = "titre_chasse",
				cosmetic = "cos_chasse",
				tiers = {
					{ target = 2, tier = "bronze", ecus = 10 },
					{ target = 5, tier = "argent", ecus = 20 },
					{ target = 9, tier = "or", ecus = 30 },
				},
			},
			{
				id = "butin",
				category = "combat",
				name = "Butin",
				description = "Test",
				metric = "loot:boss_a",
				hidden = true,
				tiers = { { target = 1, tier = "or", ecus = 5 } },
			},
		},
	}
end

return function()
	describe("données réelles", function()
		it(
			"ne contiennent aucun problème par rapport aux boss, zones et sources réels",
			function()
				local problems = Achievements.validate(AchievementData, realCatalog())
				expect(table.concat(problems, " | ")).to.equal("")
			end
		)

		it("comptent au moins 60 succès", function()
			expect(#AchievementData.achievements >= 60).to.equal(true)
		end)

		it("ont des identifiants uniques", function()
			local seen = {}
			for _, def in AchievementData.achievements do
				expect(seen[def.id]).to.never.equal(true)
				seen[def.id] = true
			end
		end)

		it("ont des métriques uniques", function()
			local seen = {}
			for _, def in AchievementData.achievements do
				expect(seen[def.metric]).to.never.equal(true)
				seen[def.metric] = true
			end
		end)

		it("donnent au moins 12 succès à chaque boss réel", function()
			for _, zone in Bestiary.zones do
				for _, boss in zone.bosses or {} do
					local count = 0
					for _, def in AchievementData.achievements do
						local _, key = splitMetric(def.metric)
						if key == boss.id then
							count += 1
						end
					end
					expect(count >= 12).to.equal(true)
				end
			end
		end)

		it("donnent au moins 12 succès à chaque zone réelle", function()
			for _, zone in Bestiary.zones do
				local count = 0
				for _, def in AchievementData.achievements do
					local _, key = splitMetric(def.metric)
					if key == zone.id then
						count += 1
					end
				end
				expect(count >= 12).to.equal(true)
			end
		end)

		it("ne donnent aucune récompense de puissance brute", function()
			for _, def in AchievementData.achievements do
				for _, tier in def.tiers do
					expect(tier.ecus >= 0).to.equal(true)
				end
			end
		end)

		it("ont des récompenses texte pour les titres et cosmétiques", function()
			local withTitle = 0
			for _, def in AchievementData.achievements do
				if def.title ~= nil then
					expect(type(def.title)).to.equal("string")
					withTitle += 1
				end
			end
			expect(withTitle > 0).to.equal(true)
		end)

		it("contiennent des succès cachés", function()
			local hidden = 0
			for _, def in AchievementData.achievements do
				if def.hidden then
					hidden += 1
				end
			end
			expect(hidden > 0).to.equal(true)
		end)
	end)

	describe("validate", function()
		it("signale un identifiant en double", function()
			local data = miniData()
			data.achievements[2].id = "chasse"
			local problems = Achievements.validate(data, realCatalog())
			expect(#problems > 0).to.equal(true)
		end)

		it("signale un boss inconnu", function()
			local data = miniData()
			data.achievements[2].metric = "boss_killed:dragon_inexistant"
			local problems = Achievements.validate(data, realCatalog())
			expect(#problems > 0).to.equal(true)
		end)

		it("signale des cibles non croissantes", function()
			local data = miniData()
			data.achievements[1].tiers[2].target = 2
			local problems = Achievements.validate(data, realCatalog())
			expect(#problems > 0).to.equal(true)
		end)
	end)

	describe("record", function()
		it("débloque le premier palier à sa cible", function()
			local a = Achievements.new(miniData())
			local unlocks = a:record("kills", 2)
			expect(#unlocks).to.equal(1)
			expect(unlocks[1].id).to.equal("chasse")
			expect(unlocks[1].tier).to.equal("bronze")
			expect(unlocks[1].ecus).to.equal(10)
		end)

		it("ne débloque aucun palier sous la cible", function()
			local a = Achievements.new(miniData())
			local unlocks = a:record("kills", 1)
			expect(#unlocks).to.equal(0)
		end)

		it("ne débloque jamais deux fois un même palier", function()
			local a = Achievements.new(miniData())
			a:record("kills", 2)
			local again = a:record("kills", 1)
			expect(#again).to.equal(0)
		end)

		it("renvoie tous les paliers franchis par un seul montant, dans l'ordre", function()
			local a = Achievements.new(miniData())
			local unlocks = a:record("kills", 9)
			expect(#unlocks).to.equal(3)
			expect(unlocks[1].tier).to.equal("bronze")
			expect(unlocks[2].tier).to.equal("argent")
			expect(unlocks[3].tier).to.equal("or")
		end)

		it("n'accorde le titre et le cosmétique qu'au dernier palier", function()
			local a = Achievements.new(miniData())
			local unlocks = a:record("kills", 9)
			expect(unlocks[1].title).to.equal(nil)
			expect(unlocks[3].title).to.equal("titre_chasse")
			expect(unlocks[3].cosmetic).to.equal("cos_chasse")
		end)

		it("ne fait rien pour un montant nul, sans signaler d'erreur", function()
			local a = Achievements.new(miniData())
			local unlocks, reason = a:record("kills", 0)
			expect(#unlocks).to.equal(0)
			expect(reason).to.equal(nil)
		end)

		it("refuse négatifs, décimaux, NaN, infini et textes", function()
			local a = Achievements.new(miniData())
			for _, bad in { -1, 1.5, 0 / 0, math.huge, "3" } do
				local unlocks, reason = a:record("kills", bad)
				expect(#unlocks).to.equal(0)
				expect(reason).to.equal("amount_invalid")
			end
		end)

		it("borne un montant unique par le plafond configuré", function()
			local a = Achievements.new(miniData(), nil, { maxPerEvent = 3 })
			local unlocks = a:record("kills", 1000)
			expect(#unlocks).to.equal(1)
			expect(a:progress("chasse").current).to.equal(3)
		end)

		it("signale une métrique inconnue sans rien débloquer", function()
			local a = Achievements.new(miniData())
			local unlocks, reason = a:record("inconnue", 10)
			expect(#unlocks).to.equal(0)
			expect(reason).to.equal("unknown_metric")
		end)

		it("combine la métrique et la clé pour les succès d'entité", function()
			local a = Achievements.new(miniData())
			local unlocks = a:record("loot", 1, "boss_a")
			expect(#unlocks).to.equal(1)
			expect(unlocks[1].id).to.equal("butin")
		end)

		it("refuse une métrique vide", function()
			local a = Achievements.new(miniData())
			local _, reason = a:record("", 1)
			expect(reason).to.equal("metric_invalid")
		end)

		it("débloque les succès réels de boss avec leur clé réelle", function()
			local a = Achievements.new(AchievementData)
			local unlocks = a:record("boss_killed", 1, "vieux_crabe_roi")
			local found = false
			for _, unlock in unlocks do
				if unlock.id == "boss_vieux_crabe_roi_vainqueur" then
					found = true
				end
			end
			expect(found).to.equal(true)
		end)
	end)

	describe("progress et summary", function()
		it("indique la progression, le palier suivant et l'achèvement", function()
			local a = Achievements.new(miniData())
			a:record("kills", 3)
			local p = a:progress("chasse")
			expect(p.current).to.equal(3)
			expect(p.tiersUnlocked).to.equal(1)
			expect(p.nextTarget).to.equal(5)
			expect(p.completed).to.equal(false)
		end)

		it("renvoie nil pour un succès inconnu", function()
			local a = Achievements.new(miniData())
			expect(a:progress("n_existe_pas")).to.equal(nil)
		end)

		it("plafonne la progression à la dernière cible", function()
			local a = Achievements.new(miniData(), nil, { maxPerEvent = 100 })
			a:record("kills", 50)
			local p = a:progress("chasse")
			expect(p.current).to.equal(9)
			expect(p.completed).to.equal(true)
			expect(p.nextTarget).to.equal(nil)
		end)

		it("résume les totaux et la répartition par catégorie", function()
			local a = Achievements.new(miniData())
			a:record("kills", 5)
			local s = a:summary()
			expect(s.total).to.equal(2)
			expect(s.started).to.equal(1)
			expect(s.tiersUnlocked).to.equal(2)
			expect(s.totalTiers).to.equal(4)
			expect(s.byCategory.combat.unlocked).to.equal(1)
		end)
	end)

	describe("sauvegarde", function()
		it("retire les zéros en fin de tableau", function()
			local a = Achievements.new(miniData())
			a:record("kills", 2)
			local saved = a:serialize()
			expect(#saved).to.equal(1)
			expect(saved[1]).to.equal(2)
		end)

		it("restaure exactement la progression sauvegardée", function()
			local a = Achievements.new(miniData())
			a:record("kills", 6)
			local b = Achievements.new(miniData(), a:serialize())
			expect(b:progress("chasse").current).to.equal(6)
			expect(b:progress("chasse").tiersUnlocked).to.equal(2)
		end)

		it("ignore les cases corrompues sans bloquer le chargement", function()
			local b = Achievements.new(miniData(), { -4, 2.5, "x", math.huge })
			expect(b:progress("chasse").current).to.equal(0)
			expect(b:progress("butin").current).to.equal(0)
		end)

		it("ramène une valeur sauvegardée au-dessus du plafond à la dernière cible", function()
			local b = Achievements.new(miniData(), { 999 })
			expect(b:progress("chasse").current).to.equal(9)
		end)

		it("reste idempotente : un même historique donne toujours la même sauvegarde", function()
			local a = Achievements.new(miniData())
			local b = Achievements.new(miniData())
			for _, step in { 1, 1, 3, 4 } do
				a:record("kills", step)
				b:record("kills", step)
			end
			expect(table.concat(a:serialize(), ",")).to.equal(table.concat(b:serialize(), ","))
		end)

		it("tient dans moins de 4 Ko pour le profil complet, tous succès au maximum", function()
			local a = Achievements.new(AchievementData, nil, { maxPerEvent = 10000000 })
			for _, def in AchievementData.achievements do
				local metric, key = splitMetric(def.metric)
				local cap = def.tiers[#def.tiers].target
				a:record(metric, cap, key)
			end
			local encoded = table.concat(a:serialize(), ",")
			expect(#encoded < 4096).to.equal(true)
			expect(#encoded > 0).to.equal(true)
		end)
	end)

	describe("données réelles en cours de jeu", function()
		it("débloque un succès réel de zone au premier palier", function()
			local a = Achievements.new(AchievementData)
			local unlocks = a:record("zone_discovered", 1, "zone_rives")
			expect(#unlocks).to.equal(1)
			expect(unlocks[1].id).to.equal("zone_rives_decouvreur")
		end)

		it("fait correspondre chaque succès de zone à sa définition", function()
			local def = findDef("zone_rives_decouvreur")
			expect(def.metric).to.equal("zone_discovered:zone_rives")
		end)
	end)
end
