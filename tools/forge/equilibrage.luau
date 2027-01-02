--!nocheck
-- Équilibrage d'une épée commune portée par un joueur de niveau 5, pour TOUTES les suites de choix possibles à la
-- première forge (fer et bois de Haldren, premier feu). Quatre situations, chacune mesurée contre l'épée neutre
-- (100) : monstre seul, groupe de trois, gros monstre dangereux, longue sortie avec chutes et réparations.
-- Usage : lune run tools/forge/equilibrage          (tests/ForgeGestes.spec.lua s'en sert aussi)
local process = require("@lune/process")
local Loader = (require :: any)("../../tests/support/Loader")
local Data = Loader.load("data", "ForgeGestesData")
local ForgeGestes = Loader.load("logic", "ForgeGestes")
local BalanceSim = Loader.load("logic", "BalanceSim")
local CombatConfig = Loader.load("data", "CombatConfig")
local AtelierData = Loader.load("data", "AtelierData")
local MonsterAIData = Loader.load("data", "MonsterAIData")
local Balance = (require :: any)("../../src/shared/data/combat/Balance")
local Epees = (require :: any)("../../src/shared/data/combat/moves/epees")

local Equilibrage = {}

local NIVEAU = 5
local CLASSE = "epeiste"
local combo = Epees.combo or Epees.moveset.combo
local forme = Balance.categories.epees

-- Part du temps où l'ennemi peut frapper, au moins : même repoussé sans cesse, il finit par passer.
local PART_MINIMALE = 0.25

-- Un combat, coup par coup, avec les vrais réglages du combo d'épée. `ennemis` identiques, tous à portée.
-- Le coup final repousse et étourdit : l'ennemi perd l'étourdissement et le temps de revenir. On compte la part de temps
-- perdue plutôt que l'instant exact de chaque attaque : dans le jeu, un joueur ne tient pas une cadence parfaite.
local function combat(effets, ennemis, vieEnCoups, cadence, part)
	local cycle, poids = 0, 0
	for i, pas in combo do
		cycle += pas.duration * (if i < #combo then Balance.combo.cancelAt else 1)
		poids += forme.weights[i]
	end
	local recharge = CombatConfig.autoAttack.epees.cooldown
	local critique = Balance.critical.chance + effets.critique
	local perdu = 0.35 * effets.eblouir
		+ forme.knockback[#combo] * effets.recul / MonsterAIData.normal.chaseSpeed
	local presence = math.max(PART_MINIMALE, 1 - perdu * BalanceSim.EFFICIENCY / cycle)
	local vies = table.create(ennemis, vieEnCoups)
	local t, recu, vivants = 0, 0, ennemis
	while vivants > 0 and t < 600 do
		for i, pas in combo do
			local unites = cycle / recharge * forme.weights[i] / poids * effets.degats
			local premier = true
			local avant = vivants
			for e = 1, ennemis do
				if vies[e] > 0 then
					vies[e] -= unites * if premier
						then 1 + critique * (Balance.critical.multiplier - 1)
						else 1
					premier = false
					if vies[e] <= 0 then
						vivants -= 1
					end
				end
			end
			local duree = pas.duration
				* (if i < #combo then Balance.combo.cancelAt else 1)
				/ BalanceSim.EFFICIENCY
			t += duree
			recu += avant * duree / cadence * part * presence
			if vivants == 0 then
				break
			end
		end
	end
	return t, recu
end

-- Vie d'un monstre de son niveau, en coups de base du joueur équipé d'une épée commune.
local joueur = BalanceSim.playerProfile(NIVEAU, CLASSE, "epees_001")
local monstre = BalanceSim.referenceMonster(NIVEAU, false)
local vie = monstre.hp / joueur.damage
local part = BalanceSim.attackFraction(monstre, NIVEAU)
local cadence = BalanceSim.ATTACK_INTERVAL

-- Une vie perdue se paie en temps de repos : la barre entière se refait en 60 s environ.
local REPOS = 60
local RECHERCHE = 5 -- marche jusqu'au prochain monstre (s)
local REVENU = AtelierData.hourlyIncome[1].ecus

-- Note de chaque situation : plus haut vaut mieux.
local function situations(effets)
	local function rythme(ennemis, vieMonstre, force)
		-- Moyenne sur plusieurs points de vie : un combat s'arrête à un coup près, la moyenne lisse ce palier.
		local total = 0
		for pas = 0, 8 do
			local t, recu = combat(effets, ennemis, vieMonstre * (0.8 + 0.05 * pas), cadence, force)
			total += 1 / (t + RECHERCHE + recu * REPOS)
		end
		return total / 9
	end
	local function survie()
		local total = 0
		for pas = 0, 8 do
			local _, recu = combat(effets, 1, vie * (5 + 0.25 * pas), cadence, part * 1.6)
			total += 1 / recu
		end
		return total / 9
	end
	local chasse = rythme(1, vie, part)
	-- Longue sortie : une chute toutes les dix minutes ; chaque chute use l'épée, l'usure affaiblit puis se paie.
	local usure = 10 * 6 * effets.usure
	local cout = usure / AtelierData.repair.pointsPerHour * REVENU
	local sortie = rythme(1, vie, part) / rythme(1, vie, 0) * (REVENU * 1 - cout)
	return { seul = chasse, groupe = rythme(3, vie, part), colosse = survie(), sortie = sortie * 1 }
end

-- Valeur de cinq points de plus dans une seule qualité, situation par situation (100 = neutre) : sert à régler `effets`.
function Equilibrage.sensibilite()
	local neutre, out = situations(ForgeGestes.effets({})), {}
	for _, qualite in Data.qualites do
		local notes = {}
		for nom, valeur in situations(ForgeGestes.effets({ [qualite] = Data.BASE + 5 })) do
			notes[nom] = valeur / neutre[nom] * 100
		end
		out[qualite] = notes
	end
	return out
end

Equilibrage.situations = { "seul", "groupe", "colosse", "sortie" }

-- Toutes les suites de choix possibles avec ce sac. Renvoie la liste { decisions, points, notes (100 = neutre) }.
function Equilibrage.toutes(materials, feux)
	local regles = ForgeGestes.new(feux)
	local connus = {}
	for _, feu in feux or {} do
		connus[feu.id] = true
	end
	local ctx = { materials = materials, feux = connus }
	local neutre = situations(ForgeGestes.effets({}))
	local out, cache = {}, {}
	local function avance(index, decisions)
		local rubrique = Data.rubriques[index]
		if rubrique == nil then
			local points = regles.points(decisions)
			local cle = {}
			for _, q in Data.qualites do
				table.insert(cle, points[q])
			end
			cle = table.concat(cle, ",")
			local notes = cache[cle]
			if notes == nil then
				notes = {}
				for nom, valeur in situations(ForgeGestes.effets(points)) do
					notes[nom] = valeur / neutre[nom] * 100
				end
				cache[cle] = notes
			end
			table.insert(out, { decisions = decisions, points = points, cle = cle, notes = notes })
			return
		end
		if rubrique.id == "arme" then
			local suite = table.clone(decisions)
			suite.arme = "epees"
			avance(index + 1, suite)
			return
		end
		for _, option in regles.options(rubrique.id, decisions, ctx) do
			local suite = table.clone(decisions)
			suite[rubrique.id] = option.id
			avance(index + 1, suite)
		end
	end
	avance(1, {})
	return out
end

function Equilibrage.moyenne(notes)
	local total = 0
	for _, nom in Equilibrage.situations do
		total += notes[nom]
	end
	return total / #Equilibrage.situations
end

local function affiche(titre, liste)
	print(`\n{titre} : {#liste} suites de choix`)
	print("situation  meilleure  moins bonne  meilleure lame")
	for _, nom in Equilibrage.situations do
		table.sort(liste, function(a, b)
			return if a.notes[nom] ~= b.notes[nom]
				then a.notes[nom] > b.notes[nom]
				else a.cle < b.cle
		end)
		local d = liste[1]
		print(
			string.format(
				"%-9s  %8.1f  %10.1f  %s (points %s, sa moyenne %.1f)",
				nom,
				d.notes[nom],
				liste[#liste].notes[nom],
				table.concat(
					{
						d.decisions.coeur,
						d.decisions.manche,
						d.decisions.chauffe,
						d.decisions.frappe,
						d.decisions.feu,
						d.decisions.plongee,
						d.decisions.finition,
					},
					" "
				),
				d.cle,
				Equilibrage.moyenne(d.notes)
			)
		)
	end
	local bas, haut = math.huge, -math.huge
	for _, lame in liste do
		local m = Equilibrage.moyenne(lame.notes)
		bas, haut = math.min(bas, m), math.max(haut, m)
	end
	print(string.format("moyenne des quatre situations : de %.1f à %.1f", bas, haut))
end

if
	string.find(process.args[1] or "", "affiche")
	or debug.info(1, "s"):find("equilibrage") and process.args[1] == nil
then
	print("Cinq points de plus dans une seule qualité :")
	for qualite, notes in Equilibrage.sensibilite() do
		local ligne = string.format("%-10s", qualite)
		for _, nom in Equilibrage.situations do
			ligne ..= string.format("  %s %.1f", nom, notes[nom])
		end
		print(ligne)
	end
	affiche(
		"Première forge (fer et bois, eau)",
		Equilibrage.toutes({ fer_brut = 8, bois_cendre = 4 })
	)
end

return Equilibrage
