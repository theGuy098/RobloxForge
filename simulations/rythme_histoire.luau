-- Rythme de l'histoire : heures par chapitre, avec les sources d'expérience réellement branchées. Aucun hasard,
-- simulations/params.json n'est pas touché.   Usage : lune run simulations/rythme_histoire
--
-- Hypothèses (à mesurer en jeu) : un objectif du récit prend 4 minutes ; un premier donjon rapporte 60 monstres ;
-- une chasse rapporte 6 monstres par minute ; une quête secondaire coûte son geste plus 3 minutes de trajet.
-- « normal » : bloqué par un niveau, fait des quêtes secondaires, puis chasse.
-- « pressé » : saute les quêtes secondaires, mais chasse 1,5 fois plus vite (monstres plus forts, contrats, repas).
local Joueur = require("../tests/support/JoueurComplet")
local TravauxVal = require("../src/shared/data/histoire/TravauxVal")
local Villes = require("../src/server/histoire/TravauxVilles")
local Rythme = require("../src/server/histoire/Rythme")
local Progression = require("../src/shared/logic/Progression")
local ProgressionData = require("../src/shared/data/ProgressionData")
local SideQuestData = require("../src/shared/data/SideQuestData")

local RegionLogic = require("../src/shared/logic/QuetesRegions")
local Regions = require("../src/server/histoire/QuetesRegions")
local Metiers = require("../src/shared/data/ExperienceMetiersData")

local progression = Progression.new(ProgressionData.xp)
-- Quêtes de région (drapeau `quetesRegions`) : payées comme le serveur, environ 6 minutes chacune.
local payer = RegionLogic.recompense(SideQuestData.quests)
local AVEC_REGIONS = table.clone(SideQuestData.quests)
for _, q in Regions.quetes do
	table.insert(
		AVEC_REGIONS,
		{ id = q.id, level = q.level, reward = payer(q.level), kind = "region" }
	)
end
-- Métiers faits en passant (drapeau `experienceMetiers`) : la moitié du plafond du jour, pour 2 h de jeu. Les
-- métiers faits À LA PLACE de la chasse ne changent rien : ils rapportent au plus autant qu'elle.
local PASSANT = 0
for _, source in Metiers.sources do
	PASSANT += source.minutes * source.parJour / 2 / 120
end
local TOUT =
	{ peche = true, cuisine = true, recolte = true, guilde = true, dungeons = true, mounts = true }
local OBJECTIF_MIN = 4
-- Plan directeur §5.3 : heures de jeu de chaque chapitre.
local PLAN = { c0 = 2.5, c1 = 2.5, c2 = 6, c3 = 9, c4 = 14, c5 = 25, c6 = 32, c7 = 69, c8 = 77 }
local ORDRE = { "c0", "c1", "c2", "c3", "c4", "c5", "c6", "c7", "c8" }

local base = TravauxVal.inserer(Joueur.Recit, TOUT, Villes.pour(TOUT))

local function run(story: any, normal: boolean, source: any, quetes: any, passant: number)
	local level, xp = 1, 0
	local heures: { [string]: number } = {}
	local impose: { [string]: number } = {}
	local pire, ecart = 0, 0
	local done: { [string]: boolean } = {}
	local function gain(amount: number)
		local r = progression.applyXp(level, xp, math.floor(amount))
		level, xp = r.level, r.xp
	end
	-- Quand un verrou le bloque : quêtes secondaires à sa portée, une seule fois chacune. Renvoie les minutes.
	local function secondaires(target: number): number
		local minutes = 0
		for _, side in quetes do
			if level >= target then
				break
			end
			-- Pas les quêtes d'une région quittée depuis longtemps : trop loin, trop peu payées.
			if not done[side.id] and side.level <= level and side.level >= level - 25 then
				done[side.id] = true
				local count = side.count or 1
				local extra, duree = 0, if side.kind == "region" then 6 else 5
				if side.kind == "kill" then
					extra = count * progression.monsterXp(level, side.monsterLevel or side.level)
					duree = count / 6 + 3
				elseif side.kind == "harvest" then
					extra = count * 0.95 * progression.xpPerMinute(math.min(level, side.level))
					duree = count / 2 + 3
				end
				gain(side.reward.xp + extra)
				minutes += duree
			end
		end
		return minutes
	end
	for index, quest in story.quests do
		local chapter = quest.chapter
		local minutes = 0
		local annexes = 0
		if level < quest.level and normal then
			annexes = secondaires(quest.level)
			minutes += annexes
			impose[chapter] = (impose[chapter] or 0) + annexes / 60
			pire = math.max(pire, annexes)
		end
		if level < quest.level then
			local manque = -xp
			for l = level, quest.level - 1 do
				manque += progression.xpRequired(l)
			end
			local attente = manque / (progression.xpPerMinute(level) * (if normal then 1 else 1.5))
			minutes += attente
			impose[chapter] = (impose[chapter] or 0) + attente / 60
			pire = math.max(pire, annexes + attente)
			level, xp = quest.level, 0
		end
		-- Écart entre le niveau du contenu (inchangé) et le niveau demandé.
		ecart = math.max(ecart, source.quests[index].level - quest.level)
		for _, objective in quest.objectives do
			minutes += OBJECTIF_MIN
			if objective.type == "kill" then
				gain(
					(objective.count or 1)
						* progression.monsterXp(level, source.quests[index].level)
				)
			elseif objective.type == "dungeon" then
				gain(60 * progression.monsterXp(level, source.quests[index].level))
			end
		end
		gain(quest.reward.xp + passant * minutes * progression.xpPerMinute(level))
		heures[chapter] = (heures[chapter] or 0) + minutes / 60
	end
	return { heures = heures, impose = impose, pire = pire, ecart = ecart, niveau = level }
end

local noms = { "actuel", "bas", "genereux", "mixte" }
for _, nom in noms do
	local story = if nom == "actuel" then base else Rythme.appliquer(base, nom)
	print(`\n== {nom}`)
	print("chapitre | plan h | normal h (dont attente) | pressé h (dont attente)")
	local a = run(story, true, base, SideQuestData.quests, 0)
	local b = run(story, false, base, SideQuestData.quests, 0)
	local total = { 0, 0, 0, 0, 0 }
	for _, c in ORDRE do
		local row =
			{ PLAN[c], a.heures[c] or 0, a.impose[c] or 0, b.heures[c] or 0, b.impose[c] or 0 }
		for i, v in row do
			total[i] += v
		end
		print(string.format("%-8s | %6.1f | %6.1f (%5.1f) | %6.1f (%5.1f)", c, table.unpack(row)))
	end
	print(string.format("total    | %6.1f | %6.1f (%5.1f) | %6.1f (%5.1f)", table.unpack(total)))
	print(
		string.format(
			"plus long trou : normal %.0f min, pressé %.0f min ; niveau final %d / %d ; contenu au-dessus : %d",
			a.pire,
			b.pire,
			a.niveau,
			b.niveau,
			a.ecart
		)
	)
end

print("\n== avec les nouvelles sources (total en heures : normal / pressé, dont attente)")
print("réglage   | aujourd'hui            | + quêtes de région     | + région et métiers")
for _, nom in noms do
	local story = if nom == "actuel" then base else Rythme.appliquer(base, nom)
	local cases = {}
	for _, cas in { { SideQuestData.quests, 0 }, { AVEC_REGIONS, 0 }, { AVEC_REGIONS, PASSANT } } do
		local textes = {}
		for _, normal in { true, false } do
			local r = run(story, normal, base, cas[1], cas[2])
			local h, attente = 0, 0
			for _, c in ORDRE do
				h += r.heures[c] or 0
				attente += r.impose[c] or 0
			end
			table.insert(textes, string.format("%.0f (%.0f)", h, attente))
		end
		table.insert(cases, string.format("%-22s", table.concat(textes, " / ")))
	end
	print(string.format("%-9s | %s", nom, table.concat(cases, " | ")))
end
