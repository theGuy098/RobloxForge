--!nocheck
-- Techniques de l'arbre : la compétence donnée puis améliorée, la barre, et la simulation de puissance avec les
-- compétences (aucun choix au-dessus de 125 % de l'équilibré, « tout techniques » au moins à 80 %).
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Techniques = Loader.load("logic", "ArbreTechniques")
local Effets = Loader.load("logic", "ArbreEffets")
local Arbre = Loader.load("logic", "ArbreMarque")
local StatsAuto = Loader.load("logic", "StatsAuto")
local Skills = Loader.load("logic", "Skills")
local SkillData = Loader.load("data", "SkillData")
local CombatConfig = Loader.load("data", "CombatConfig")
local Balance = Loader.load("data", "combat/Balance")
local ProgressionData = Loader.load("data", "ProgressionData")

local regles = ProgressionData.arbre.techniques
local NOMS = ProgressionData.stats.names
local GAIN = ProgressionData.stats.relativeGainPerPoint
local skills = Skills.new(SkillData)

local function profil(level, noeuds, classId)
	local stats = {}
	for _, nom in NOMS do
		stats[nom] = ProgressionData.stats.startingPointsPerStat
	end
	return {
		level = level,
		classId = classId,
		stats = stats,
		arbre = { converti = true, noeuds = noeuds or {} },
	}
end

local function fiche(id)
	return Arbre.fiche(Arbre.lireId(id))
end

local function techniquesDe(secteur)
	local liste = {}
	for anneau = 1, regles.dernierAnneau do
		for voie = 1, 3 do
			local id = Arbre.id(anneau, secteur, voie)
			if fiche(id).genre == "technique" then
				table.insert(liste, id)
			end
		end
	end
	return liste
end

-- Achète, au moins cher, le prochain nœud que `veut` accepte (chemin compris), jusqu'à épuiser les points.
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
			if veut(fiche(best), liste) then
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

-- Puissance = dégâts infligés x survie, sur un combat de 30 s où le joueur recevrait sa barre de vie entière.
-- Unité : un coup d'un joueur du même niveau sans nœud. Dégâts : auto-attaques et deux compétences d'arme, puis
-- les techniques de l'arbre, lancées tant que l'énergie le permet, le meilleur gain par point d'énergie d'abord.
local DUREE = 30
local ARME = DUREE / CombatConfig.autoAttack.epees.cooldown + DUREE / 9 * 3.2 + DUREE / 40 * 9
local BARRE = CombatConfig.playerHealthInHits
-- Part des coups qu'un joueur esquive et pare : sans elle, les défauts des clefs ne coûteraient rien.
local ESQUIVES, GARDES = 0.2, 0.3
local GARDE = Balance.guard.reduction
local function passe(esquive, garde)
	return (1 - ESQUIVES / (1 - esquive)) * (1 - GARDES * (GARDE + garde))
end

local function puissance(niveau, noeuds, classId)
	local p = profil(niveau, noeuds, classId)
	local stats = StatsAuto.stats(p)
	local base = StatsAuto.base(niveau)
	local function valeur(nom)
		return (1 + GAIN) ^ (stats[nom] - base)
	end
	local a = Effets.attributs(p)
	local recu = (1 - a.ArbreEndurance)
		* (1 + a.ArbreSubis)
		* passe(a.ArbreEsquive, a.ArbreGarde)
		/ passe(0, 0)
	local degats = ARME * valeur("Force") * (1 + a.ArbreDegats)
	-- Les quatre meilleures cases possibles : on essaie chaque groupe.
	local liste = Techniques.liste(noeuds, classId)
	local meilleur = degats / ARME / recu
	local function essai(cases)
		local d, soins, gardes, energie = degats, 0, 0, SkillData.resource.max
		energie += SkillData.resource.regenPerSecond * DUREE
		local lances = {}
		local function total(dd, s, g)
			return dd / ARME * (BARRE + s) / BARRE / (recu * (1 - math.min(0.6, g)))
		end
		while true do
			local choix, gain, apres
			for _, def in cases do
				if def.cost <= energie and (lances[def] or 0) < 1 + DUREE // def.cooldown then
					local v = valeur(def.stat)
					local dd, s, g = d, soins, gardes
					if def.kind == "damage" then
						dd += def.multiplier * v
					elseif def.kind == "heal" then
						s += def.multiplier * v
					end
					for _, e in def.effects do
						if e.type == "bleed" or e.type == "burn" then
							dd += e.multiplier * v * e.duration
						elseif e.type == "shield" then
							s += e.multiplier * v
						elseif e.type == "regen" then
							s += e.multiplier * v * e.duration
						elseif e.type == "guard" then
							g += e.magnitude * math.min(e.duration, def.cooldown) / DUREE
						end
					end
					local monte = (total(dd, s, g) - total(d, soins, gardes)) / def.cost
					if monte > 0 and (gain == nil or monte > gain) then
						choix, gain, apres = def, monte, { dd, s, g }
					end
				end
			end
			if choix == nil then
				break
			end
			energie -= choix.cost
			lances[choix] = (lances[choix] or 0) + 1
			d, soins, gardes = apres[1], apres[2], apres[3]
		end
		meilleur = math.max(meilleur, total(d, soins, gardes))
	end
	local function groupes(depuis, cases)
		if #cases == math.min(4, #liste) then
			essai(cases)
			return
		end
		for i = depuis, #liste - (math.min(4, #liste) - #cases) + 1 do
			table.insert(cases, liste[i])
			groupes(i + 1, cases)
			table.remove(cases)
		end
	end
	groupes(1, {})
	return meilleur
end

-- L'équilibré : toujours la stat qu'il a le moins, sans chercher ni fuir les techniques.
local function equilibre(niveau)
	return construit(niveau, function(f, liste)
		local total = Arbre.totalStats(liste)
		local bas = math.huge
		for _, nom in NOMS do
			bas = math.min(bas, total[nom])
		end
		for nom, v in f.effets do
			if v > 0 and total[nom] <= bas then
				return true
			end
		end
		return false
	end)
end

return function()
	describe("ArbreTechniques", function()
		it("chaque technique des anneaux 1 à 20 donne ou améliore sa compétence", function()
			for secteur = 1, 12 do
				local ids = techniquesDe(secteur)
				expect(#ids).to.equal(4)
				local avant
				for rang = 1, 4 do
					local def = Techniques.liste({ table.unpack(ids, 1, rang) }, nil)[1]
					expect(def.id).to.equal(regles.branches[secteur].competence)
					expect(def.level).to.equal(1)
					-- Chaque rang change quelque chose.
					local signe =
						`{def.cost}:{def.cooldown}:{def.multiplier}:{def.shape.range}:{def.shape.radius}`
					for _, e in def.effects do
						signe ..= `:{e.duration}:{e.multiplier}:{e.magnitude}`
					end
					expect(signe ~= avant).to.equal(true)
					avant = signe
					Techniques.moteur(def) -- les règles l'acceptent
				end
			end
		end)

		it("sans classe elle se lance ; la classe garde la sienne, améliorée", function()
			local ids = techniquesDe(1)
			local def = Techniques.pour(profil(30, { ids[1] }), "massier.cogne")
			local moteur = Techniques.moteur(def)
			local lanceur = moteur.newCaster(0)
			local ok = moteur.use(
				lanceur,
				{ classId = "massier", level = 1, skillId = def.id, now = 0, distance = 5 }
			)
			expect(ok).to.equal(true)
			local sienne = Techniques.pour(profil(30, { ids[1] }, "massier"), "massier.cogne")
			expect(sienne.multiplier).to.equal(skills.get("massier.cogne").multiplier)
			expect(def.multiplier < sienne.multiplier).to.equal(true)
			expect(Techniques.pour(profil(30), "massier.cogne")).to.equal(nil)
			expect(Techniques.pour(profil(30, { ids[1] }), "massier.enclume")).to.equal(nil)
			expect(Techniques.pour({ level = 30, stats = {} }, "massier.cogne")).to.equal(nil)
		end)

		it("une clef à règle change la compétence", function()
			local noeuds = { techniquesDe(1)[1] }
			local avant = Techniques.liste(noeuds, nil)[1]
			table.insert(noeuds, Arbre.id(25, 4, 2))
			local apres = Techniques.liste(noeuds, nil)[1]
			expect(apres.cooldown < avant.cooldown).to.equal(true)
			expect(apres.cost > avant.cost).to.equal(true)
		end)

		it("la barre : classe d'abord, arbre dans les cases libres, le choix à la fin", function()
			local function ids(list)
				local r = {}
				for _, d in list do
					table.insert(r, d.id)
				end
				return table.concat(r, " ")
			end
			local classe = skills.forClass("epeiste")
			local arbre = Techniques.liste({ techniquesDe(1)[1], techniquesDe(3)[1] }, "epeiste")
			expect(ids(Techniques.barre(classe, arbre, {}))).to.equal(
				"epeiste.taille epeiste.moulinet epeiste.garde massier.cogne"
			)
			expect(ids(Techniques.barre(classe, arbre, { "archer.fleche" }))).to.equal(
				"epeiste.taille epeiste.moulinet epeiste.garde archer.fleche"
			)
			expect(ids(Techniques.barre({}, arbre, { "inconnue" }))).to.equal(
				"massier.cogne archer.fleche"
			)

			local attributs = {}
			local joueur = {
				GetAttribute = function(_, nom)
					return attributs[nom]
				end,
				SetAttribute = function(_, nom, v)
					attributs[nom] = v
				end,
			}
			expect(Techniques.barreDe(joueur, classe, "epeiste")).to.equal(classe)
			Effets.poser(joueur, profil(30, { "1.1.1", techniquesDe(1)[1] }))
			expect(attributs.ArbreTechniques).to.equal(techniquesDe(1)[1])
			expect(ids(Techniques.barreDe(joueur, {}, nil))).to.equal("massier.cogne")
			Techniques.choisir(joueur, "massier.cogne")
			expect(attributs.ArbreBarre).to.equal("massier.cogne")
			Techniques.choisir(joueur, "massier.cogne")
			expect(attributs.ArbreBarre).to.equal(nil)
		end)

		it(
			"simulation : aucun choix au-dessus de 125 %, les techniques au moins à 80 %",
			function()
				for _, niveau in { 10, 20, 50 } do
					local reference = puissance(niveau, equilibre(niveau))
					local choix = {
						["tout techniques"] = construit(niveau, function(f)
							return f.genre == "technique"
						end),
					}
					for _, nom in NOMS do
						choix[nom] = construit(niveau, function(f)
							return (f.effets[nom] or 0) > 0
						end)
						choix["techniques " .. nom] = construit(niveau, function(f)
							return f.genre == "technique" and (f.effets[nom] or 0) > 0
						end)
					end
					for secteur = 1, 12 do
						choix["branche " .. secteur] = construit(niveau, function(f)
							return f.secteur == secteur
						end)
					end
					-- Une clef à règle (anneau 25) puis des techniques : le chemin n'est payable qu'au niveau 50.
					if niveau == 50 then
						for secteur in ProgressionData.arbre.clefs do
							local clef = Arbre.id(25, secteur, 2)
							choix["clef " .. secteur] = construit(niveau, function(f, liste)
								if table.find(liste, clef) then
									return f.genre == "technique"
								end
								return f.id == clef
							end)
						end
					end

					local parts, haut, bas = {}, 0, math.huge
					for nom, noeuds in choix do
						local part = puissance(niveau, noeuds) / reference
						parts[nom] = part
						haut, bas = math.max(haut, part), math.min(bas, part)
					end
					print(
						string.format(
							"  niveau %d : de %.0f %% à %.0f %% de l'équilibré ; tout techniques %.0f %%",
							niveau,
							bas * 100,
							haut * 100,
							parts["tout techniques"] * 100
						)
					)
					for nom, part in parts do
						assert(part <= 1.25, `{nom} : {part} au niveau {niveau}`)
					end
					assert(parts["tout techniques"] >= 0.8, `techniques au niveau {niveau}`)
				end
			end
		)
	end)
end
