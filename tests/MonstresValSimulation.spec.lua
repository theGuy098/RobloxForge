--!nocheck
-- Temps de combat d'un débutant face aux 8 monstres du Val d'Aube (BalanceSim, sans Studio) : conforme à
-- docs/equilibrage.md (monstre normal : temps pour tuer réaliste entre 2 s et 60 s) et à la cible du jeu
-- (CombatConfig.killSecondsTarget).
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local BalanceSim = Loader.load("logic", "BalanceSim")
local Data = Loader.load("data", "ReperesMonstresData")
local CombatConfig = Loader.load("data", "CombatConfig")

local CLASSE = "epeiste"

return function()
	local region = Data.regions.val_d_aube

	describe("combat d'un débutant au Val d'Aube", function()
		it(
			"tue chaque monstre en 2 à 10 s à niveau égal, sur toute sa plage de niveaux",
			function()
				for _, id in region.especes do
					local e = Data.especes[id]
					for niveau = e.niveaux[1], e.niveaux[2] do
						local joueur = BalanceSim.playerProfile(niveau, CLASSE)
						local ttk =
							BalanceSim.timeToKill(joueur, BalanceSim.monsterProfile(id, niveau))
						if ttk.realistic < 2 or ttk.realistic > 10 then
							error(`{id} niveau {niveau} : {ttk.realistic} s`)
						end
					end
				end
			end
		)

		it(
			"ne met jamais en danger un joueur de niveau égal qui joue normalement (temps avant mort >= 3 x temps pour tuer)",
			function()
				for _, id in region.especes do
					local e = Data.especes[id]
					for niveau = e.niveaux[1], e.niveaux[2] do
						local joueur = BalanceSim.playerProfile(niveau, CLASSE)
						local monstre = BalanceSim.monsterProfile(id, niveau)
						local ttk = BalanceSim.timeToKill(joueur, monstre)
						expect(BalanceSim.timeToDie(monstre, joueur) >= 3 * ttk.realistic).to.equal(
							true
						)
					end
				end
			end
		)

		it(
			"le premier monstre (niveau 1) tombe près de la cible du jeu et fait peu mal",
			function()
				local joueur = BalanceSim.playerProfile(1, CLASSE)
				local gelatin = BalanceSim.monsterProfile("gelatin", 1)
				local ttk = BalanceSim.timeToKill(joueur, gelatin)
				expect(ttk.ideal <= CombatConfig.killSecondsTarget).to.equal(true)
				expect(ttk.realistic >= 2 and ttk.realistic <= 8).to.equal(true)
				expect(BalanceSim.attackFraction(gelatin, 1) < 0.1).to.equal(true)
			end
		)

		it(
			"la difficulté monte de la gélatine au loup, sans texte : le rapport sécurité baisse",
			function()
				local function rapport(id)
					local niveau = Data.especes[id].niveaux[2]
					local joueur = BalanceSim.playerProfile(niveau, CLASSE)
					local monstre = BalanceSim.monsterProfile(id, niveau)
					return BalanceSim.timeToDie(monstre, joueur)
						/ BalanceSim.timeToKill(joueur, monstre).realistic
				end
				expect(rapport("gelatin") > rapport("herisson_des_digues")).to.equal(true)
				expect(rapport("herisson_des_digues") > rapport("loup_gris")).to.equal(true)
			end
		)

		it(
			"une meute pleine demande de l'adresse : sans esquive, quatre loups tuent avant d'être tués",
			function()
				local niveau = Data.especes.loup_gris.niveaux[1]
				local joueur = BalanceSim.playerProfile(niveau, CLASSE)
				local loup = BalanceSim.monsterProfile("loup_gris", niveau)
				local n = Data.especes.loup_gris.groupe[2]
				local mort = BalanceSim.timeToDie(loup, joueur) / n
				local tuerTous = n * BalanceSim.timeToKill(joueur, loup).realistic
				expect(mort < tuerTous).to.equal(true)
				-- Mais un seul loup à la fois, c'est battable : la meute se sépare au premier cri.
				expect(
					BalanceSim.timeToDie(loup, joueur)
						> BalanceSim.timeToKill(joueur, loup).realistic * 3
				).to.equal(true)
			end
		)
	end)
end
