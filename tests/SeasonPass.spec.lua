--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local SeasonPass = Loader.load("logic", "SeasonPass")
local MonetisationData = Loader.load("data", "MonetisationData")

local DAY = 86400
local SEASON_LENGTH = MonetisationData.season.lengthDays * DAY
local START = MonetisationData.season.startUnix
local SEASON_TWO_START = START + SEASON_LENGTH
local SEASON_ONE_END = START + SEASON_LENGTH - 1
local MID_SEASON = START + 10 * DAY
-- Dernier jour de la saison 1 : dans la fenêtre de rattrapage.
local CATCH_UP_MOMENT = SEASON_ONE_END - 2 * DAY

-- État de test d'une saison donnée, avec `xp` déjà acquise.
local function stateWith(xp, seasonId)
	return {
		seasonId = seasonId or "saison1",
		xp = xp,
		day = -1,
		dayXp = {},
		claimedFree = {},
		claimedPremium = {},
	}
end

-- Helper exécuté hors du corps du spec : `expect` n'existe pas ici, on échoue donc directement.
local function addOk(state, source, amount, now)
	local ok, newState, gained = SeasonPass.addXp(state, source, amount, now)
	if ok ~= true then
		error("addXp refusé pour " .. tostring(source) .. " : " .. tostring(newState), 2)
	end
	return newState, gained
end

local function countTrue(set)
	local total = 0
	for _, value in set do
		if value == true then
			total += 1
		end
	end
	return total
end

return function()
	describe("saison courante", function()
		it("renvoie nil avant le premier jour de la saison 1", function()
			expect(SeasonPass.currentSeasonId(START - 1)).to.equal(nil)
		end)

		it("renvoie saison1 au premier instant de la saison 1", function()
			expect(SeasonPass.currentSeasonId(START)).to.equal("saison1")
		end)

		it("reste saison1 jusqu'à la dernière seconde", function()
			expect(SeasonPass.currentSeasonId(SEASON_ONE_END)).to.equal("saison1")
		end)

		it("passe à saison2 exactement 90 jours après le début", function()
			expect(SeasonPass.currentSeasonId(SEASON_TWO_START)).to.equal("saison2")
		end)

		it("numérote les saisons suivantes", function()
			expect(SeasonPass.currentSeasonId(START + 2 * SEASON_LENGTH + DAY)).to.equal("saison3")
		end)

		it("renvoie nil pour une horloge non finie", function()
			expect(SeasonPass.currentSeasonId(0 / 0)).to.equal(nil)
			expect(SeasonPass.currentSeasonId(math.huge)).to.equal(nil)
		end)
	end)

	describe("refresh", function()
		it("garde le même état quand la saison ne change pas", function()
			local state = stateWith(1200)
			expect(SeasonPass.refresh(state, MID_SEASON)).to.equal(state)
		end)

		it("remet l'XP et les paliers à zéro au changement de saison", function()
			local state = stateWith(5000)
			state.claimedFree[1] = true
			local fresh = SeasonPass.refresh(state, SEASON_TWO_START)
			expect(fresh.seasonId).to.equal("saison2")
			expect(fresh.xp).to.equal(0)
			expect(countTrue(fresh.claimedFree)).to.equal(0)
		end)

		it("laisse l'état tel quel avant le début de la saison 1", function()
			local state = stateWith(0, "")
			expect(SeasonPass.refresh(state, START - DAY)).to.equal(state)
		end)
	end)

	describe("paliers", function()
		it("0 XP donne le palier 0, 599 aussi, 600 donne le palier 1", function()
			expect(SeasonPass.tierFromXp(0)).to.equal(0)
			expect(SeasonPass.tierFromXp(599)).to.equal(0)
			expect(SeasonPass.tierFromXp(600)).to.equal(1)
		end)

		it("le palier est borné au nombre de paliers de la saison", function()
			expect(SeasonPass.tierFromXp(30000)).to.equal(50)
			expect(SeasonPass.tierFromXp(999999)).to.equal(50)
		end)

		it("la récompense d'un palier précis remplace la récompense de base", function()
			local reward = SeasonPass.rewardFor("free", 5)
			expect(reward.kind).to.equal("cosmetic")
			expect(reward.id).to.equal("teinture_mousse")
		end)

		it("un palier sans jalon donne la récompense de base de sa piste", function()
			local reward = SeasonPass.rewardFor("free", 6)
			expect(reward.kind).to.equal("ecus")
			expect(reward.amount).to.equal(10)
		end)

		it("une piste inconnue n'a pas de récompense", function()
			expect(SeasonPass.rewardFor("inconnue", 1)).to.equal(nil)
		end)
	end)

	describe("addXp", function()
		it("ajoute l'XP dans la saison en cours", function()
			local state = SeasonPass.refresh(SeasonPass.empty(), MID_SEASON)
			local newState, gained = addOk(state, "quest", 100, MID_SEASON)
			expect(gained).to.equal(100)
			expect(newState.xp).to.equal(100)
		end)

		it("ne modifie jamais l'état reçu", function()
			local state = SeasonPass.refresh(SeasonPass.empty(), MID_SEASON)
			addOk(state, "kill", 50, MID_SEASON)
			expect(state.xp).to.equal(0)
		end)

		it("refuse une source d'XP inconnue", function()
			local state = SeasonPass.refresh(SeasonPass.empty(), MID_SEASON)
			local ok, reason = SeasonPass.addXp(state, "loterie", 10, MID_SEASON)
			expect(ok).to.equal(false)
			expect(string.find(reason, "inconnue", 1, true)).to.be.ok()
		end)

		it("refuse un montant nul, négatif, fractionnaire ou trop grand", function()
			local state = SeasonPass.refresh(SeasonPass.empty(), MID_SEASON)
			expect(SeasonPass.addXp(state, "quest", 0, MID_SEASON)).to.equal(false)
			expect(SeasonPass.addXp(state, "quest", -5, MID_SEASON)).to.equal(false)
			expect(SeasonPass.addXp(state, "quest", 2.5, MID_SEASON)).to.equal(false)
			expect(SeasonPass.addXp(state, "quest", 10001, MID_SEASON)).to.equal(false)
		end)

		it("refuse l'XP avant le début de la saison", function()
			local ok, reason = SeasonPass.addXp(SeasonPass.empty(), "quest", 10, START - DAY)
			expect(ok).to.equal(false)
			expect(reason).to.equal("aucune saison en cours")
		end)

		it("applique le plafond journalier de la source", function()
			local state = SeasonPass.refresh(SeasonPass.empty(), MID_SEASON)
			state = addOk(state, "quest", 1000, MID_SEASON)
			local newState, gained = addOk(state, "quest", 1000, MID_SEASON)
			-- Plafond quest = 1200 : il ne reste que 200 d'XP aujourd'hui.
			expect(gained).to.equal(200)
			expect(newState.xp).to.equal(1200)
		end)

		it("rend 0 XP une fois le plafond de la source atteint, sans erreur", function()
			local state = SeasonPass.refresh(SeasonPass.empty(), MID_SEASON)
			state = addOk(state, "explore", 300, MID_SEASON)
			local ok, newState, gained = SeasonPass.addXp(state, "explore", 50, MID_SEASON)
			expect(ok).to.equal(true)
			expect(gained).to.equal(0)
			expect(newState.xp).to.equal(300)
		end)

		it("un plafond est par source : une autre source n'est pas bloquée", function()
			local state = SeasonPass.refresh(SeasonPass.empty(), MID_SEASON)
			state = addOk(state, "explore", 300, MID_SEASON)
			local _, gained = addOk(state, "craft", 100, MID_SEASON)
			expect(gained).to.equal(100)
		end)

		it("le plafond journalier repart à zéro le jour suivant", function()
			local state = SeasonPass.refresh(SeasonPass.empty(), MID_SEASON)
			state = addOk(state, "explore", 300, MID_SEASON)
			local _, gained = addOk(state, "explore", 300, MID_SEASON + DAY)
			expect(gained).to.equal(300)
		end)

		it("majore l'XP de 50 % pendant les 14 derniers jours (rattrapage)", function()
			local state = SeasonPass.refresh(SeasonPass.empty(), CATCH_UP_MOMENT)
			local _, gained = addOk(state, "kill", 100, CATCH_UP_MOMENT)
			expect(gained).to.equal(150)
		end)

		it("pas de majoration en milieu de saison", function()
			local state = SeasonPass.refresh(SeasonPass.empty(), MID_SEASON)
			local _, gained = addOk(state, "kill", 100, MID_SEASON)
			expect(gained).to.equal(100)
		end)

		it("un changement de saison réinitialise l'XP lors d'un addXp", function()
			local old = stateWith(4000, "saison1")
			local newState, gained = addOk(old, "quest", 100, SEASON_TWO_START)
			expect(newState.seasonId).to.equal("saison2")
			expect(newState.xp).to.equal(gained)
		end)

		it("gain identique pour deux appels aux mêmes entrées (déterminisme)", function()
			local state = SeasonPass.refresh(SeasonPass.empty(), MID_SEASON)
			local _, first = addOk(state, "craft", 77, MID_SEASON)
			local _, second = addOk(state, "craft", 77, MID_SEASON)
			expect(first).to.equal(second)
		end)
	end)

	describe("claim", function()
		it("réclame la récompense gratuite d'un palier atteint", function()
			local ok, newState, reward = SeasonPass.claim(stateWith(3000), 5, "free", false)
			expect(ok).to.equal(true)
			expect(reward.id).to.equal("teinture_mousse")
			expect(newState.claimedFree[5]).to.equal(true)
		end)

		it("ne modifie pas l'état reçu", function()
			local state = stateWith(3000)
			SeasonPass.claim(state, 5, "free", false)
			expect(state.claimedFree[5]).to.equal(nil)
		end)

		it("refuse de réclamer deux fois le même palier", function()
			local _, once = SeasonPass.claim(stateWith(3000), 5, "free", false)
			local ok, reason = SeasonPass.claim(once, 5, "free", false)
			expect(ok).to.equal(false)
			expect(string.find(reason, "déjà", 1, true)).to.be.ok()
		end)

		it("refuse un palier non atteint", function()
			local ok, reason = SeasonPass.claim(stateWith(3000), 6, "free", false)
			expect(ok).to.equal(false)
			expect(reason).to.equal("palier non atteint")
		end)

		it("refuse la piste premium sans achat", function()
			local ok, reason = SeasonPass.claim(stateWith(3000), 1, "premium", false)
			expect(ok).to.equal(false)
			expect(string.find(reason, "premium", 1, true)).to.be.ok()
		end)

		it(
			"réclame la piste premium avec l'achat, y compris pour des paliers déjà atteints",
			function()
				local ok, _, reward = SeasonPass.claim(stateWith(6000), 10, "premium", true)
				expect(ok).to.equal(true)
				expect(reward.id).to.equal("aura_aube")
			end
		)

		it("réclame un palier premium de base en écus", function()
			local ok, _, reward = SeasonPass.claim(stateWith(600), 1, "premium", true)
			expect(ok).to.equal(true)
			expect(reward.kind).to.equal("ecus")
			expect(reward.amount).to.equal(25)
		end)

		it("les deux pistes sont indépendantes", function()
			local _, afterFree = SeasonPass.claim(stateWith(3000), 5, "free", false)
			local ok = SeasonPass.claim(afterFree, 5, "premium", true)
			expect(ok).to.equal(true)
		end)

		it("refuse un palier hors bornes ou non entier", function()
			local state = stateWith(30000)
			expect(SeasonPass.claim(state, 0, "free", false)).to.equal(false)
			expect(SeasonPass.claim(state, 51, "free", false)).to.equal(false)
			expect(SeasonPass.claim(state, 1.5, "free", false)).to.equal(false)
		end)

		it("refuse une piste inconnue", function()
			expect(SeasonPass.claim(stateWith(3000), 1, "or", true)).to.equal(false)
		end)

		it("refuse toute réclamation sans saison en cours", function()
			local ok = SeasonPass.claim(SeasonPass.empty(), 1, "free", false)
			expect(ok).to.equal(false)
		end)

		it("avec l'horloge, refuse de réclamer une récompense d'une saison passée", function()
			local ok, reason =
				SeasonPass.claim(stateWith(3000, "saison1"), 5, "free", false, SEASON_TWO_START)
			expect(ok).to.equal(false)
			expect(reason).to.equal("palier non atteint")
		end)
	end)

	describe("status", function()
		it("résume la progression en milieu de saison", function()
			local state = stateWith(1500)
			local status = SeasonPass.status(state, MID_SEASON)
			expect(status.active).to.equal(true)
			expect(status.seasonId).to.equal("saison1")
			expect(status.tier).to.equal(2)
			expect(status.xpIntoTier).to.equal(300)
			expect(status.catchUpActive).to.equal(false)
		end)

		it("indique les jours restants", function()
			local status = SeasonPass.status(stateWith(0), START + DAY)
			expect(status.daysLeft).to.equal(MonetisationData.season.lengthDays - 1)
		end)

		it("liste les paliers atteints non réclamés, gratuits puis premium", function()
			local state = stateWith(1800)
			local _, claimed = SeasonPass.claim(state, 1, "free", false)
			local status = SeasonPass.status(claimed, MID_SEASON, true)
			expect(#status.freeClaimable).to.equal(2)
			expect(status.freeClaimable[1]).to.equal(2)
			expect(#status.premiumClaimable).to.equal(3)
		end)

		it("ne liste pas la piste premium sans achat", function()
			local status = SeasonPass.status(stateWith(1800), MID_SEASON, false)
			expect(#status.premiumClaimable).to.equal(0)
			expect(#status.freeClaimable).to.equal(3)
		end)

		it("est inactif avant le début de la saison 1", function()
			local status = SeasonPass.status(SeasonPass.empty(), START - DAY)
			expect(status.active).to.equal(false)
		end)

		it("signale le rattrapage pendant les 14 derniers jours", function()
			local status = SeasonPass.status(stateWith(0), CATCH_UP_MOMENT)
			expect(status.catchUpActive).to.equal(true)
		end)

		it("ne modifie pas l'état reçu", function()
			local state = stateWith(1800)
			SeasonPass.status(state, SEASON_TWO_START)
			expect(state.seasonId).to.equal("saison1")
			expect(state.xp).to.equal(1800)
		end)
	end)

	describe("sérialisation", function()
		-- Un état riche : XP, un compteur journalier, un palier de chaque piste réclamé.
		local function richState()
			local state = SeasonPass.refresh(SeasonPass.empty(), MID_SEASON)
			-- 1300 XP : tier 2 atteint, donc le palier premium 2 est réclamable ; sous le plafond de chaque source.
			state = addOk(state, "quest", 1000, MID_SEASON)
			state = addOk(state, "explore", 300, MID_SEASON)
			local _, claimedFree = SeasonPass.claim(state, 1, "free", false)
			local _, claimedBoth = SeasonPass.claim(claimedFree, 2, "premium", true)
			return claimedBoth
		end

		it("convertit les paliers numériques en clés textuelles", function()
			local saved = SeasonPass.serialize(richState())
			expect(saved.claimedFree["1"]).to.equal(true)
			expect(saved.claimedPremium["2"]).to.equal(true)
			expect(saved.claimedFree[1]).to.equal(nil)
		end)

		it("relit exactement l'état sérialisé (aller-retour)", function()
			local state = richState()
			local restored = SeasonPass.deserialize(SeasonPass.serialize(state))
			expect(restored).to.be.ok()
			expect(restored.seasonId).to.equal(state.seasonId)
			expect(restored.xp).to.equal(state.xp)
			expect(restored.day).to.equal(state.day)
			expect(restored.dayXp.quest).to.equal(state.dayXp.quest)
			expect(restored.dayXp.explore).to.equal(state.dayXp.explore)
			expect(restored.claimedFree[1]).to.equal(true)
			expect(restored.claimedPremium[2]).to.equal(true)
		end)

		it("une réclamation relue reste refusée après rechargement", function()
			local restored = SeasonPass.deserialize(SeasonPass.serialize(richState()))
			local ok, reason = SeasonPass.claim(restored, 1, "free", false)
			expect(ok).to.equal(false)
			expect(string.find(reason, "déjà", 1, true)).to.be.ok()
		end)

		it("ne modifie pas l'état sérialisé ni ne partage de table avec lui", function()
			local state = richState()
			local saved = SeasonPass.serialize(state)
			saved.dayXp.quest = 0
			saved.claimedFree["9"] = true
			expect(state.dayXp.quest).to.equal(1000)
			expect(state.claimedFree[9]).to.equal(nil)
		end)

		it("relit le format par défaut d'un joueur neuf (saison vide)", function()
			local restored = SeasonPass.deserialize({
				seasonId = "",
				xp = 0,
				day = 0,
				dayXp = {},
				claimedFree = {},
				claimedPremium = {},
			})
			expect(restored).to.be.ok()
			expect(restored.seasonId).to.equal("")
			expect(restored.xp).to.equal(0)
		end)

		it("refuse ce qui n'est pas une table", function()
			expect(SeasonPass.deserialize(nil)).to.equal(nil)
			expect(SeasonPass.deserialize("saison1")).to.equal(nil)
			expect(SeasonPass.deserialize(42)).to.equal(nil)
		end)

		it("refuse un identifiant de saison mal formé", function()
			local saved = SeasonPass.serialize(richState())
			saved.seasonId = "saison 1"
			expect(SeasonPass.deserialize(saved)).to.equal(nil)
			saved.seasonId = "../secret"
			expect(SeasonPass.deserialize(saved)).to.equal(nil)
		end)

		it("refuse un XP négatif, fractionnaire ou au-delà du compteur", function()
			local saved = SeasonPass.serialize(richState())
			saved.xp = -1
			expect(SeasonPass.deserialize(saved)).to.equal(nil)
			saved.xp = 2.5
			expect(SeasonPass.deserialize(saved)).to.equal(nil)
			saved.xp = 1000000001
			expect(SeasonPass.deserialize(saved)).to.equal(nil)
		end)

		it("refuse un jour hors bornes (sauf le -1 de l'état vide)", function()
			local saved = SeasonPass.serialize(richState())
			saved.day = -2
			expect(SeasonPass.deserialize(saved)).to.equal(nil)
			saved.day = 10000001
			expect(SeasonPass.deserialize(saved)).to.equal(nil)
			saved.day = -1
			expect(SeasonPass.deserialize(saved)).to.be.ok()
		end)

		it("refuse un compteur journalier au-delà du plafond de sa source", function()
			local saved = SeasonPass.serialize(richState())
			saved.dayXp.explore = MonetisationData.season.xpDailyCap.explore + 1
			expect(SeasonPass.deserialize(saved)).to.equal(nil)
		end)

		it("accepte un compteur journalier exactement au plafond", function()
			local saved = SeasonPass.serialize(richState())
			saved.dayXp.explore = MonetisationData.season.xpDailyCap.explore
			local restored = SeasonPass.deserialize(saved)
			expect(restored).to.be.ok()
			expect(restored.dayXp.explore).to.equal(MonetisationData.season.xpDailyCap.explore)
		end)

		it("écarte un compteur d'une source retirée du catalogue", function()
			local saved = SeasonPass.serialize(richState())
			saved.dayXp.loterie = 10
			local restored = SeasonPass.deserialize(saved)
			expect(restored).to.be.ok()
			expect(restored.dayXp.loterie).to.equal(nil)
			expect(restored.dayXp.quest).to.equal(1000)
		end)

		it("refuse une clé de palier non canonique", function()
			for _, badKey in { "05", "5.0", "x", "1e1", "0x5" } do
				local saved = SeasonPass.serialize(richState())
				saved.claimedFree = { [badKey] = true }
				expect(SeasonPass.deserialize(saved)).to.equal(nil)
			end
		end)

		it("refuse une valeur de palier qui n'est pas true", function()
			local saved = SeasonPass.serialize(richState())
			saved.claimedPremium = { ["2"] = false }
			expect(SeasonPass.deserialize(saved)).to.equal(nil)
		end)

		it("écarte un palier hors catalogue sans refuser la sauvegarde", function()
			local saved = SeasonPass.serialize(richState())
			saved.claimedFree["0"] = true
			saved.claimedFree["51"] = true
			local restored = SeasonPass.deserialize(saved)
			expect(restored).to.be.ok()
			expect(restored.claimedFree[0]).to.equal(nil)
			expect(restored.claimedFree[51]).to.equal(nil)
			expect(restored.claimedFree[1]).to.equal(true)
		end)

		it("ne modifie pas la table lue depuis le profil", function()
			local saved = SeasonPass.serialize(richState())
			local before = table.clone(saved.claimedFree)
			SeasonPass.deserialize(saved)
			expect(saved.claimedFree["1"]).to.equal(before["1"])
			expect(saved.xp).to.equal(1300)
		end)
	end)
end
