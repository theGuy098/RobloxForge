--!nocheck
-- Effets de l'arbre sans classe : sans nœud rien ne change, chiffres plafonnés, clefs, et la simulation de puissance
-- (spécialiste, équilibré, « tout techniques »).
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Effets = Loader.load("logic", "ArbreEffets")
local Arbre = Loader.load("logic", "ArbreMarque")
local StatsAuto = Loader.load("logic", "StatsAuto")
local ProgressionData = Loader.load("data", "ProgressionData")

local NOMS = ProgressionData.stats.names
local GAIN = ProgressionData.stats.relativeGainPerPoint

local function profil(level, noeuds)
	local stats = {}
	for _, nom in NOMS do
		stats[nom] = ProgressionData.stats.startingPointsPerStat
	end
	return { level = level, stats = stats, arbre = { converti = true, noeuds = noeuds or {} } }
end

local function fiche(id)
	return Arbre.fiche(Arbre.lireId(id))
end

-- Chemins d'un joueur : achète, au moins cher, le nœud suivant que `veut` préfère, jusqu'à épuiser ses points.
local function construit(niveau, veut)
	local acquis, liste, libres = {}, {}, Arbre.gagnes(niveau)
	while true do
		local cout, avant, ouverts = {}, {}, {}
		local function pousser(id, total, depuis)
			if not acquis[id] and (cout[id] == nil or total < cout[id]) then
				cout[id], avant[id], ouverts[id] = total, depuis, true
			end
		end
		for secteur = 1, 12 do
			for voie = 1, 3 do
				pousser(Arbre.id(1, secteur, voie), fiche(Arbre.id(1, secteur, voie)).cout)
			end
		end
		for id in acquis do
			for _, voisin in Arbre.voisins(id) do
				pousser(voisin, fiche(voisin).cout)
			end
		end
		local trouve
		while trouve == nil and next(ouverts) do
			local best
			for id in ouverts do
				if
					best == nil
					or cout[id] < cout[best]
					or (cout[id] == cout[best] and id < best)
				then
					best = id
				end
			end
			ouverts[best] = nil
			if cout[best] > libres then
				break
			end
			if veut(fiche(best)) then
				trouve = best
			else
				for _, voisin in Arbre.voisins(best) do
					pousser(voisin, cout[best] + fiche(voisin).cout, best)
				end
			end
		end
		if trouve == nil then
			return liste
		end
		local chemin = {}
		local id = trouve
		while id do
			table.insert(chemin, 1, id)
			id = avant[id]
		end
		for _, n in chemin do
			libres -= fiche(n).cout
			acquis[n] = true
			table.insert(liste, n)
		end
	end
end

return function()
	describe("ArbreEffets", function()
		it("sans nœud, ou profil non converti : rien ne change", function()
			for _, p in { profil(1), profil(300), { level = 9, stats = profil(9).stats } } do
				for _, nom in Effets.ATTRIBUTS do
					expect(Effets.attributs(p)[nom]).to.equal(0)
				end
			end
		end)

		it(
			"un nœud de la première rangée donne 2 à 4 %, et chaque effet est plafonné",
			function()
				for _, stat in Effets.STATS do
					local un = Effets.valeur(stat, 1.5)
					expect(un >= 0.02 and un <= 0.04).to.equal(true)
					expect(Effets.valeur(stat, 1000)).to.equal(Effets.plafond(stat))
					expect(Effets.valeur(stat, -3)).to.equal(0)
				end
				-- Premier nœud d'Endurance réellement achetable : branche 7.
				local a = Effets.attributs(profil(1, { "1.7.1" }))
				expect(math.abs(a.ArbreEndurance - 0.03) < 1e-9).to.equal(true)
				expect(a.ArbreEsquive).to.equal(0)
			end
		)

		it("neuf clefs ajoutent une règle et son défaut, une seule fois", function()
			local compte = 0
			for secteur, r in ProgressionData.arbre.clefs do
				compte += 1
				local liste = {}
				for anneau = 1, 50 do
					table.insert(liste, Arbre.id(anneau, secteur, 2))
				end
				expect(Effets.clefs(liste)[secteur]).to.equal(true)
				expect(next(Effets.clefs({ liste[1] }))).to.equal(nil)
				local bon, mauvais = 0, 0
				for nom, v in r do
					local favorable = if nom == "ArbreSubis" then -v else v
					if favorable > 0 then
						bon += 1
					else
						mauvais += 1
					end
				end
				assert(bon > 0 and mauvais > 0, `clef {secteur} sans défaut`)
			end
			expect(compte).to.equal(9) -- restent les clefs de métier : 2, 6 et 12
			local tout = {}
			for anneau = 1, 25 do
				table.insert(tout, Arbre.id(anneau, 3, 2))
			end
			local a = Effets.attributs(profil(100, tout))
			expect(a.ArbreSubis).to.equal(0.1)
			expect(a.ArbreEsquive <= ProgressionData.arbre.esquive.max).to.equal(true)
		end)

		it("pose les attributs sur le joueur et les retire", function()
			local attributs = {}
			local joueur = {
				SetAttribute = function(_, nom, v)
					attributs[nom] = v
				end,
			}
			Effets.poser(joueur, profil(5, { "1.7.1" }))
			expect(attributs.ArbreEndurance).to.be.ok()
			expect(attributs.ArbreSubis).to.equal(nil)
			Effets.poser(joueur, profil(5))
			expect(attributs.ArbreEndurance).to.equal(nil)
		end)

		it("simulation : « tout techniques » garde au moins 80 % de l'équilibré", function()
			local function moyenne(stats)
				local total = 0
				for _, nom in NOMS do
					total += stats[nom] / #NOMS
				end
				return total
			end
			for _, niveau in { 10, 50, 100 } do
				-- Équilibré : ses points partagés en six, avec les effets qu'ils donnent.
				local part = StatsAuto.pointsCompetence(niveau)
					* ProgressionData.stats.statPointsPerSkillPoint
					/ #NOMS
				local reference = 1 / (1 - Effets.valeur("Endurance", part))
				local function puissance(liste)
					local total = Arbre.totalStats(liste)
					local endurance = 1 / (1 - Effets.valeur("Endurance", total.Endurance))
					return (1 + GAIN) ^ (moyenne(total) - part), endurance / reference
				end
				local techniques = construit(niveau, function(f)
					return f.genre == "technique"
				end)
				local force = construit(niveau, function(f)
					return (f.effets.Force or 0) > 0
				end)
				expect(Arbre.valider(techniques)).to.equal(true)
				local stats, survie = puissance(techniques)
				assert(stats * survie >= 0.8, `techniques {stats * survie} au niveau {niveau}`)
				local forceTotal = Arbre.totalStats(force).Force
				print(
					string.format(
						"  niveau %d : techniques %.1f %% (stats %.1f, survie %.1f) ; spécialiste Force : dégâts %.1f %%, stats %.1f %% ; équilibré survie x%.3f",
						niveau,
						stats * survie * 100,
						stats * 100,
						survie * 100,
						(1 + GAIN) ^ (forceTotal - part) * 100,
						puissance(force) * 100,
						reference
					)
				)
			end
		end)
	end)
end
