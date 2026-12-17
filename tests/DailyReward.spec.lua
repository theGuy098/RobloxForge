--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local DailyReward = Loader.load("logic", "DailyReward")

local DAY = 86400
-- 2026-01-10 à 12:00 UTC : un jour en milieu de journée, loin des bornes.
local NOON_DAY_10 = 20462 * DAY + 12 * 3600
local DAY_10 = 20462
local DAY_11 = DAY_10 + 1

local function fresh()
	return DailyReward.initialState()
end

-- Réclame à un jour donné (à 12 h UTC) et renvoie (récompense, état, infos).
local function claimOn(state, day: number, rewards: any?)
	return DailyReward.claim(state, day * DAY + 12 * 3600, rewards)
end

return function()
	describe("DailyReward.claim", function()
		it("accorde la première récompense au tout premier passage", function()
			local reward, state, info = DailyReward.claim(fresh(), NOON_DAY_10)
			expect(reward).to.be.ok()
			expect(info.status).to.equal("claimed")
			expect(state.streak).to.equal(1)
			expect(state.lastClaimDay).to.equal(DAY_10)
			expect(info.cycleDay).to.equal(1)
		end)

		it("refuse un second clic le même jour, sans modifier l'état", function()
			local _, state = DailyReward.claim(fresh(), NOON_DAY_10)
			local reward, after, info = DailyReward.claim(state, NOON_DAY_10 + 600)
			expect(reward).to.equal(nil)
			expect(info.status).to.equal("alreadyClaimed")
			expect(after.streak).to.equal(state.streak)
			expect(after.lastClaimDay).to.equal(state.lastClaimDay)
		end)

		it("considère minuit UTC comme le début d'un nouveau jour", function()
			local _, state = DailyReward.claim(fresh(), DAY_10 * DAY + DAY - 1)
			local reward, after, info = DailyReward.claim(state, DAY_11 * DAY)
			expect(reward).to.be.ok()
			expect(info.status).to.equal("claimed")
			expect(after.lastClaimDay).to.equal(DAY_11)
		end)

		it("juste avant minuit, la journée UTC n'est pas encore changée", function()
			local _, state = DailyReward.claim(fresh(), DAY_10 * DAY)
			local reward, _, info = DailyReward.claim(state, DAY_11 * DAY - 1)
			expect(reward).to.equal(nil)
			expect(info.status).to.equal("alreadyClaimed")
		end)

		it("prolonge la série d'un cran quand on réclame le jour suivant", function()
			local _, state = claimOn(fresh(), DAY_10)
			local _, nextState, info = claimOn(state, DAY_11)
			expect(nextState.streak).to.equal(2)
			expect(info.cycleDay).to.equal(2)
		end)

		it(
			"ne remet pas la série à zéro après un jour manqué, mais recule d'un cran",
			function()
				local _, state = claimOn(fresh(), DAY_10)
				local _, afterSecond = claimOn(state, DAY_11)
				local _, afterThird = claimOn(afterSecond, DAY_11 + 1)
				expect(afterThird.streak).to.equal(3)
				-- Un jour manqué (DAY_11 + 2) : la série recule d'un cran seulement, sans repartir de zéro.
				local _, afterMiss = claimOn(afterThird, DAY_11 + 3)
				expect(afterMiss.streak).to.equal(2)
			end
		)

		it("ne descend jamais sous un cran", function()
			local _, state = claimOn(fresh(), DAY_10)
			local _, afterMiss = claimOn(state, DAY_10 + 30)
			expect(afterMiss.streak).to.equal(1)
		end)

		it("recommence le cycle de récompenses après 7 jours", function()
			local state = fresh()
			local first, eighth
			for offset = 0, 7 do
				local reward, nextState, info = claimOn(state, DAY_10 + offset)
				if offset == 0 then
					first = reward
				end
				if offset == 7 then
					eighth = reward
					expect(info.cycleDay).to.equal(1)
				end
				state = nextState
			end
			expect(eighth.ecus).to.equal(first.ecus)
		end)

		it("donne des récompenses croissantes sur les 7 premiers jours", function()
			local state = fresh()
			local previous = 0
			for offset = 0, 6 do
				local reward, nextState = claimOn(state, DAY_10 + offset)
				expect(reward.ecus > previous).to.be.ok()
				previous = reward.ecus
				state = nextState
			end
		end)

		it("refuse une horloge reculée sans rien modifier", function()
			local _, state = claimOn(fresh(), DAY_10)
			local reward, after, info = claimOn(state, DAY_10 - 2)
			expect(reward).to.equal(nil)
			expect(info.status).to.equal("clockBackwards")
			expect(after.lastClaimDay).to.equal(state.lastClaimDay)
			expect(after.streak).to.equal(state.streak)
		end)

		it("refuse une heure invalide (négative, NaN, infinie) sans erreur", function()
			for _, now in { -1, 0 / 0, math.huge } do
				local reward, after, info = DailyReward.claim(fresh(), now)
				expect(reward).to.equal(nil)
				expect(info.status).to.equal("invalidTime")
				expect(after.streak).to.equal(0)
			end
		end)

		it("n'altère pas l'état d'entrée", function()
			local state = { lastClaimDay = DAY_10, streak = 4 }
			DailyReward.claim(state, DAY_11 * DAY + 60)
			expect(state.lastClaimDay).to.equal(DAY_10)
			expect(state.streak).to.equal(4)
		end)

		it(
			"renvoie une copie de la récompense, sans partager la table de configuration",
			function()
				local reward = DailyReward.claim(fresh(), NOON_DAY_10)
				reward.ecus = 999999
				local again = DailyReward.claim(fresh(), NOON_DAY_10)
				expect(again.ecus).to.never.equal(999999)
			end
		)

		it("utilise une table de récompenses injectée", function()
			local custom = { { ecus = 7, materials = {} }, { ecus = 9, materials = { x = 1 } } }
			local reward, state = DailyReward.claim(fresh(), NOON_DAY_10, custom)
			expect(reward.ecus).to.equal(7)
			local second = DailyReward.claim(state, (DAY_10 + 1) * DAY + 60, custom)
			expect(second.ecus).to.equal(9)
			expect(second.materials.x).to.equal(1)
		end)

		it("prend la table par défaut si la table injectée est vide", function()
			local reward = DailyReward.claim(fresh(), NOON_DAY_10, {})
			expect(reward.ecus).to.equal(DailyReward.DEFAULT_REWARDS[1].ecus)
		end)

		it("répare un état altéré au lieu de planter", function()
			local reward, state =
				DailyReward.claim({ lastClaimDay = "x", streak = {} } :: any, NOON_DAY_10)
			expect(reward).to.be.ok()
			expect(state.streak).to.equal(1)
		end)

		it(
			"garde l'état de la journée sur un jour complet, et le jour suivant est bien disponible",
			function()
				local _, state = claimOn(fresh(), DAY_10)
				local status = DailyReward.status(state, DAY_10 * DAY + DAY - 1)
				expect(status.claimable).to.equal(false)
				expect(status.secondsUntilNext).to.equal(1)
				expect(DailyReward.status(state, DAY_11 * DAY).claimable).to.equal(true)
			end
		)

		it("donne le matériau prévu par le cycle au deuxième jour", function()
			local _, state = claimOn(fresh(), DAY_10)
			local reward = claimOn(state, DAY_11)
			expect(reward.materials.bois_bois_de_chene_des_rives).to.equal(3)
		end)
	end)

	describe("DailyReward.status", function()
		it("est disponible pour un joueur qui n'a jamais réclamé", function()
			local status = DailyReward.status(fresh(), NOON_DAY_10)
			expect(status.claimable).to.equal(true)
			expect(status.secondsUntilNext).to.equal(0)
		end)

		it("indique le délai exact avant la prochaine réclamation après un clic", function()
			local _, state = claimOn(fresh(), DAY_10)
			local status = DailyReward.status(state, DAY_10 * DAY + 3600)
			expect(status.claimable).to.equal(false)
			expect(status.secondsUntilNext).to.equal(23 * 3600)
		end)

		it(
			"reste cohérente avec une horloge reculée : pas de réclamation avant la fin du dernier jour",
			function()
				local _, state = claimOn(fresh(), DAY_10)
				local status = DailyReward.status(state, (DAY_10 - 1) * DAY)
				expect(status.claimable).to.equal(false)
				expect(status.secondsUntilNext > 0).to.be.ok()
			end
		)

		it("signale une heure invalide comme non disponible", function()
			local status = DailyReward.status(fresh(), -5)
			expect(status.claimable).to.equal(false)
		end)
	end)
end
