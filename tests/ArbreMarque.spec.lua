--!nocheck
-- Arbre de la marque : calcul figé (empreinte), couche écrite, règles d'achat, données abîmées, puissance.
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Arbre = Loader.load("logic", "ArbreMarque")
local Ecrit = Loader.load("data", "ArbreConstellations")
local Textes = Loader.load("data", "textes/Arbre")
local ProgressionData = Loader.load("data", "ProgressionData")
local StatsAuto = Loader.load("logic", "StatsAuto")

local NOMS = ProgressionData.stats.names
local METIER = { Force = true, Intelligence = true, Concentration = true }

local function somme(effets)
	local total = 0
	for _, points in effets do
		total += points
	end
	return total
end

-- Empreinte des 1 000 premiers nœuds (anneau, puis branche, puis voie).
local function empreinte(lire)
	local hash, compte = 17, 0
	for anneau = 1, 28 do
		for secteur = 1, Arbre.SECTEURS do
			for voie = 1, Arbre.VOIES do
				if compte < 1000 then
					compte += 1
					local texte = lire(anneau, secteur, voie)
					for i = 1, #texte do
						hash = (hash * 131 + string.byte(texte, i)) % 2147483647
					end
				end
			end
		end
	end
	return hash
end

local function calcul(anneau, secteur, voie)
	local n = Arbre.noeud(anneau, secteur, voie)
	local parents = table.concat(Arbre.parents(anneau, secteur, voie), ",")
	return `{n.id}:{n.genre}:{n.cout}:{n.stat}:{parents};`
end

local function ecrit(anneau, secteur, voie)
	local n = Arbre.fiche(anneau, secteur, voie)
	local effets = {}
	for _, nom in NOMS do
		if n.effets[nom] then
			table.insert(effets, nom .. n.effets[nom])
		end
	end
	return `{n.id}:{n.genre}:{n.cout}:{table.concat(effets, ",")};`
end

local function profil(level, ecus)
	return { level = level, ecus = ecus or 0, arbre = { converti = true, noeuds = {} } }
end

return function()
	describe("ArbreMarque", function()
		it("donne le même nœud quel que soit l'ordre du calcul", function()
			local avant = {}
			for anneau = 1, 60 do
				avant[anneau] = ecrit(anneau, 1 + anneau % 12, 1 + anneau % 3)
			end
			for anneau = 60, 1, -1 do
				expect(ecrit(anneau, 1 + anneau % 12, 1 + anneau % 3)).to.equal(avant[anneau])
			end
		end)

		it("n'a pas changé : empreinte des 1 000 premiers nœuds", function()
			-- Si ce test échoue, des nœuds déjà achetés changeraient : annuler la modification.
			expect(empreinte(calcul)).to.equal(354277470)
			expect(empreinte(ecrit)).to.equal(1643770745)
		end)

		it("n'a aucun nœud isolé sur 400 anneaux", function()
			for anneau = 1, 400 do
				for secteur = 1, 12 do
					for voie = 1, 3 do
						local parents = Arbre.parents(anneau, secteur, voie)
						assert(#parents >= 1, "isolé")
						for _, parent in parents do
							if anneau > 1 then
								local a = Arbre.lireId(parent)
								assert(a == anneau - 1, parent)
							end
						end
						assert(
							Arbre.noeud(anneau, secteur, voie).valeur <= 1.5 * 5,
							"valeur trop forte"
						)
						local fiche = Arbre.fiche(anneau, secteur, voie)
						assert(somme(fiche.effets) <= 1.5 * fiche.cout + 1e-9, fiche.id)
						assert(somme(fiche.effets) > 0, fiche.id)
					end
				end
			end
		end)

		it("relie les nœuds dans les deux sens", function()
			for anneau = 2, 40 do
				for secteur = 1, 12 do
					for voie = 1, 3 do
						local id = Arbre.id(anneau, secteur, voie)
						for _, voisin in Arbre.voisins(id) do
							assert(table.find(Arbre.voisins(voisin), id), id .. " " .. voisin)
						end
					end
				end
			end
		end)

		it("a ses 20 anneaux écrits et ses 30 constellations à des places propres", function()
			expect(#Ecrit.branches).to.equal(12)
			for _, branche in Ecrit.branches do
				expect(#branche).to.equal(20)
			end
			for anneau = 1, 20 do
				for secteur = 1, 12 do
					for voie = 1, 3 do
						local fiche = Arbre.fiche(anneau, secteur, voie)
						assert(fiche.genre and fiche.cout, fiche.id)
						assert(anneau >= 3 or fiche.genre == "mineur", fiche.id)
					end
				end
			end
			expect(#Ecrit.constellations).to.equal(30)
			local vus, noms, metier = {}, {}, 0
			for _, c in Ecrit.constellations do
				assert(not noms[c.id], c.id)
				noms[c.id] = true
				assert(c.anneau > 20, c.id)
				if METIER[c.stat] then
					metier += 1
				end
				for _, membre in Ecrit.forme do
					local anneau = c.anneau + membre[1]
					local id = Arbre.id(anneau, c.secteur, membre[2])
					assert(not vus[id], id)
					vus[id] = true
					assert(Arbre.fiche(anneau, c.secteur, membre[2]).constellation == c.id, id)
				end
			end
			assert(metier >= 10, "métiers : " .. metier)
		end)

		it("sert les métiers par au moins un tiers des grands nœuds et des clefs", function()
			local tous, metier = { notable = 0, clef = 0 }, { notable = 0, clef = 0 }
			for anneau = 1, 300 do
				for secteur = 1, 12 do
					for voie = 1, 3 do
						local f = Arbre.fiche(anneau, secteur, voie)
						if tous[f.genre] then
							tous[f.genre] += 1
							if METIER[NOMS[f.stat]] then
								metier[f.genre] += 1
							end
						end
					end
				end
			end
			assert(metier.notable * 3 >= tous.notable, "trop peu de grands nœuds de métier")
			assert(metier.clef * 3 >= tous.clef, "trop peu de clefs de métier")
		end)

		it("donne à chaque clef un gain et un défaut", function()
			for secteur = 1, 12 do
				local f = Arbre.fiche(25, secteur, 2)
				expect(f.genre).to.equal("clef")
				local gain, perte = 0, 0
				for _, points in f.effets do
					if points > 0 then
						gain += points
					else
						perte -= points
					end
				end
				assert(gain > 0 and perte > 0, "clef sans gain ou sans défaut")
				expect(gain - perte).to.equal(7.5)
			end
		end)

		it("a tous ses textes dans les deux langues", function()
			local cles = {}
			for i = 1, 12 do
				table.insert(cles, "arbre_branche_" .. i)
				table.insert(cles, "arbre_clef_" .. i)
			end
			for _, c in Ecrit.constellations do
				table.insert(cles, "arbre_const_" .. c.id)
			end
			for _, nom in NOMS do
				table.insert(cles, "arbre_abr_" .. nom)
			end
			for _, cle in cles do
				assert(Textes.fr[cle], cle)
			end
			for cle in Textes.fr do
				assert(Textes.en[cle], cle)
			end
			for cle in Textes.en do
				assert(Textes.fr[cle], cle)
			end
		end)

		it("accorde les mêmes points que StatsAuto : un par niveau, le premier compris", function()
			expect(Arbre.gagnes(1)).to.equal(1)
			for niveau = 1, 600 do
				assert(
					Arbre.gagnes(niveau) == StatsAuto.pointsCompetence(niveau),
					`niveau {niveau}`
				)
			end
			expect(Arbre.disponibles(1, {})).to.equal(1)
		end)

		it("vérifie l'achat : lien, points, doublon, identifiant", function()
			local p = profil(2)
			expect(Arbre.disponibles(2, {})).to.equal(2)
			expect(select(2, Arbre.acheter(p, "2.1.1"))).to.equal("pas_relie")
			expect(select(2, Arbre.acheter(p, "01.1.1"))).to.equal("inconnu")
			expect(select(2, Arbre.acheter(p, "1.13.1"))).to.equal("inconnu")
			expect(select(2, Arbre.acheter(p, {}))).to.equal("inconnu")
			expect(Arbre.acheter(p, "1.1.1")).to.equal(true)
			expect(select(2, Arbre.acheter(p, "1.1.1"))).to.equal("deja")
			expect(Arbre.acheter(p, "2.1.1")).to.equal(true)
			expect(select(2, Arbre.acheter(p, "1.1.2"))).to.equal("points")
			expect(#p.arbre.noeuds).to.equal(2)
			expect(Arbre.disponibles(2, p.arbre.noeuds)).to.equal(0)
			expect(select(2, Arbre.acheter({ level = 9, ecus = 0 }, "1.1.1"))).to.equal(
				"indisponible"
			)
		end)

		it("perte de niveau : une dette, aucun nœud arraché", function()
			local p = profil(2)
			Arbre.acheter(p, "1.1.1")
			Arbre.acheter(p, "2.1.1")
			p.level = 1
			expect(Arbre.disponibles(p.level, p.arbre.noeuds)).to.equal(-1)
			expect(#p.arbre.noeuds).to.equal(2)
			expect(select(2, Arbre.acheter(p, "1.2.1"))).to.equal("points")
			expect(Arbre.valider(p.arbre.noeuds)).to.equal(true)
		end)

		it("réinitialise une branche ou tout, contre des écus", function()
			local p = profil(40, 100)
			for _, id in { "1.1.1", "2.1.1", "1.2.1" } do
				expect(Arbre.acheter(p, id)).to.equal(true)
			end
			expect(select(2, Arbre.reinitialiser(p, 1, 500))).to.equal("ecus")
			expect(select(2, Arbre.reinitialiser(p, 13, 0))).to.equal("inconnu")
			expect(select(2, Arbre.reinitialiser(p, 1.5, 0))).to.equal("inconnu")
			expect(select(2, Arbre.reinitialiser(p, 5, 10))).to.equal("rien")
			expect(p.ecus).to.equal(100)
			local ok, _, rendus = Arbre.reinitialiser(p, 1, 40)
			expect(ok).to.equal(true)
			expect(rendus).to.equal(2)
			expect(p.ecus).to.equal(60)
			expect(p.arbre.noeuds[1]).to.equal("1.2.1")
			expect(Arbre.reinitialiser(p, 0, 60)).to.equal(true)
			expect(#p.arbre.noeuds).to.equal(0)
			expect(p.ecus).to.equal(0)
		end)

		it("rend aussi les nœuds qui ne tenaient que par la branche rendue", function()
			-- Branche 2 jusqu'à l'anneau 4, puis le pont vers la voie 3 de la branche 1.
			local liste = { "1.2.1", "2.2.1", "3.2.1", "4.2.1", "5.1.3" }
			expect(Arbre.valider(liste)).to.equal(true)
			expect(#Arbre.assainir(liste, 2)).to.equal(0)
		end)

		it("valide sans planter sur des données abîmées", function()
			expect(Arbre.valider({})).to.equal(true)
			expect(Arbre.valider({ "1.1.1", "2.1.1" })).to.equal(true)
			local trop = table.create(Arbre.MAX_NOEUDS + 1, "1.1.1")
			for _, abime in
				{
					false,
					"1.1.1",
					{ 4 },
					{ "1.1.1", "1.1.1" },
					{ "3.1.1" },
					{ "999999999.1.1" },
					{ "1.1.1\n" },
					{ a = "1.1.1" },
					{ [1] = "1.1.1", [3] = "1.2.1" },
					{ {} },
					trop,
				}
			do
				local ok, raison = Arbre.valider(abime)
				expect(ok).to.equal(false)
				expect(raison).to.be.ok()
				Arbre.totalStats(abime)
				Arbre.assainir(abime)
			end
			expect(Arbre.valider(nil)).to.equal(false)
			local sain = Arbre.assainir({ "1.1.1", "x", "1.1.1", "9.9.9", "2.1.1" })
			expect(#sain).to.equal(2)
			expect(Arbre.valider(sain)).to.equal(true)
		end)

		it("additionne les points de stat, sans compter les doublons", function()
			local vide = Arbre.totalStats({})
			for _, nom in NOMS do
				expect(vide[nom]).to.equal(0)
			end
			local total = Arbre.totalStats({ "1.1.1", "1.1.1", "2.1.1", "abc" })
			expect(total.Force).to.equal(3)
		end)

		it("laisse au moins 80 % de puissance à qui prend surtout des techniques", function()
			local function fiche(id)
				return Arbre.fiche(Arbre.lireId(id))
			end
			-- Chemin le moins cher depuis les nœuds acquis jusqu'à la technique la plus proche.
			local function chemin(acquis)
				local cout, avant, ouverts = {}, {}, {}
				local function pousser(id, total, depuis)
					if not acquis[id] and (cout[id] == nil or total < cout[id]) then
						cout[id], avant[id], ouverts[id] = total, depuis, true
					end
				end
				for secteur = 1, 12 do
					for voie = 1, 3 do
						local id = Arbre.id(1, secteur, voie)
						pousser(id, fiche(id).cout)
					end
				end
				for id in acquis do
					for _, voisin in Arbre.voisins(id) do
						pousser(voisin, fiche(voisin).cout)
					end
				end
				while next(ouverts) do
					local meilleur
					for id in ouverts do
						if
							meilleur == nil
							or cout[id] < cout[meilleur]
							or (cout[id] == cout[meilleur] and id < meilleur)
						then
							meilleur = id
						end
					end
					ouverts[meilleur] = nil
					if fiche(meilleur).genre == "technique" then
						local liste = {}
						local id = meilleur
						while id do
							table.insert(liste, 1, id)
							id = avant[id]
						end
						return liste, cout[meilleur]
					end
					for _, voisin in Arbre.voisins(meilleur) do
						pousser(voisin, cout[meilleur] + fiche(voisin).cout, meilleur)
					end
				end
				return {}, math.huge
			end
			for _, niveau in { 20, 50, 100, 300 } do
				local acquis, liste = {}, {}
				local libres, enTechniques = Arbre.gagnes(niveau), 0
				local function prendre(id)
					local f = fiche(id)
					libres -= f.cout
					enTechniques += if f.genre == "technique" then f.cout else 0
					acquis[id] = true
					table.insert(liste, id)
				end
				while true do
					local suite, prix = chemin(acquis)
					if prix > libres then
						break
					end
					for _, id in suite do
						prendre(id)
					end
				end
				assert(Arbre.valider(liste))
				-- Au moins un tiers des points en techniques : un joueur « à outils ».
				assert(enTechniques * 3 >= niveau - libres, `techniques {enTechniques} au {niveau}`)
				-- Équilibré : chaque point de compétence vaut 1,5 point de stat, partagé en six. Les points restés
				-- libres ne donnent rien ici (cas le plus défavorable).
				local arbre = Arbre.totalStats(liste)
				local ecart = 0
				for _, nom in NOMS do
					ecart += (arbre[nom] - 1.5 * niveau / #NOMS) / #NOMS
				end
				local puissance = (1 + ProgressionData.stats.relativeGainPerPoint) ^ ecart
				assert(puissance >= 0.8, `puissance {puissance} au niveau {niveau}`)
				print(
					string.format(
						"  niveau %d : %d points en techniques sur %d, puissance %.1f %%",
						niveau,
						enTechniques,
						niveau,
						puissance * 100
					)
				)
			end
		end)
	end)
end
