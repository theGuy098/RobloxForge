--!nocheck
-- Le vrai RewardService sous FauxServeur : l'état du jour arrive dès que le profil est prêt, la récompense ne se
-- prend qu'une fois.
return function()
	if game ~= nil then
		return
	end
	local Faux = (require :: any)("./support/FauxServeur")

	describe("RewardParcours", function()
		it(
			"envoie l'état à l'arrivée et ne donne la récompense qu'une fois par jour",
			function()
				local donne = 0
				local m = Faux.monde({
					doubles = {
						ForgeService = {
							addMaterial = function()
								return true
							end,
						},
						ProgressionService = {
							grant = function(_, _, ecus)
								donne += ecus
							end,
						},
					},
				})
				m.service("RewardService").start()
				local joueur = m.joueur(1, (Faux.profil(3)))
				expect(m.dernier(joueur, "DailyRewardState")).to.be.ok()
				expect(m.appelle(joueur, "DailyRewardClaim").ok).to.equal(true)
				expect(m.appelle(joueur, "DailyRewardClaim").ok).to.equal(false)
				expect(donne > 0).to.equal(true)
				m.quitte(joueur)
			end
		)
	end)
end
