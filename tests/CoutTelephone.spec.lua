--!nocheck
-- Budgets en NOMBRES (pas en temps : la charge de la machine ne change rien) de ce que le jeu fait en continu, tous
-- drapeaux allumés, en jeu et à l'arrêt, dans le faux Roblox. Détail : docs/reprise/branchement/cout_telephone.md.
-- Un budget dépassé : `lune run tools/demarrage/mesurer_couts.luau 30 60 100` montre quelle ligne a grossi.
return function()
	if game ~= nil then
		return
	end
	local Couts = (require :: any)("../tools/demarrage/couts")

	local JOUEURS, SECONDES = 8, 12
	local mesure
	local function m()
		mesure = mesure or Couts.mesure(JOUEURS, SECONDES, 50)
		return mesure
	end
	local function parMinute(table_, filtre)
		return Couts.total(table_, filtre) * 60 / SECONDES
	end
	local function tient(valeur, budget, quoi)
		print(`   {quoi} : {math.floor(valeur + 0.5)} (budget {budget})`)
		assert(valeur <= budget, `{quoi} : {valeur} dépasse le budget {budget}`)
	end

	describe("coût sur téléphone, tous drapeaux allumés", function()
		it("client : à chaque image, boucles, parcours, pièces déplacées, objets", function()
			local client = m().client
			tient(#client.abonnes, 42, "abonnés à chaque image")
			tient(parMinute(client.reveils), 5300, "réveils de boucles par minute")
			tient(
				parMinute(client.parcours),
				700,
				"parcours d'étiquettes ou de Workspace par minute"
			)
			-- À l'arrêt, le décor lointain ne doit plus être reposé (216 pièces, vingt fois par seconde).
			tient(parMinute(client.deplacements), 0, "pièces déplacées par minute à l'arrêt")
			tient(parMinute(client.objets), 80, "objets créés par minute")
		end)

		it("serveur : boucles et parcours ne grossissent pas avec les joueurs", function()
			local serveur = m().serveur
			tient(#serveur.abonnes, 5, "abonnés à chaque image")
			tient(parMinute(serveur.reveils), 4300, "réveils de boucles par minute")
			tient(parMinute(serveur.parcours), 45, "parcours par minute")
		end)

		it("réseau et magasins : à l'arrêt, presque rien", function()
			tient(parMinute(m().serveur.reseau) / JOUEURS, 6, "messages vers un joueur par minute")
			tient(parMinute(m().serveur.magasins), 30, "requêtes aux magasins par minute")
		end)
	end)
end
