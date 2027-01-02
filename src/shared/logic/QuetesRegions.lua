--!nonstrict
-- Quêtes des régions (drapeau `quetesRegions`) : logique pure, données injectées (server/histoire/QuetesRegions).
-- L'avancement vit avec les quêtes secondaires (`data.sideQuests`) : active[id] = étape en cours (1, 2...), done[id].
-- Chaque étape est un point à toucher, un trajet de repères ou un geste de métier ; la dernière est le retour.

local Ecriture = require(
	if game ~= nil
		then (game :: any):GetService("ReplicatedStorage").Shared.data.histoire.Ecriture
		else "../data/histoire/Ecriture"
)

local Q = {}

-- Décalages autour de l'habitant (studs).
local DEPART = { 8, 6 }
local PRES = { { 30, 14 }, { -24, 34 }, { 16, -38 } }
local LOIN = { { 90, 40 }, { 170, 110 }, { 240, 200 } }

local MATIERE = {
	herbe = "cueillir",
	arbre = "ramasser",
	minerai = "ramasser",
	peche = "ramasser",
	forge = "travailler",
}

-- Drapeaux qui font tourner le métier, loin du Val.
local METIER = {
	herbe = { "recolte", "recolteRegions" },
	arbre = { "recolte", "recolteRegions" },
	minerai = { "recolte", "recolteRegions" },
	peche = { "peche", "recolteRegions" },
	forge = { "forgeGestes" },
}

local function tourne(metier: string, features: any): boolean
	for _, drapeau in METIER[metier] do
		if features[drapeau] ~= true then
			return false
		end
	end
	return true
end

local function plus(texte: any, suite: any): any
	return { fr = texte.fr, en = texte.en, next = suite }
end

-- Assemble les données : points, scènes (arbres), étapes et textes. `features` : un métier éteint devient un geste
-- simple. `recompense(level)` : { xp, ecus }.
function Q.assembler(donnees: any, features: any, recompense: (number) -> any): any
	local pack = { quetes = {}, byId = {}, points = {}, scenes = {}, textes = Ecriture.newTexts() }
	local textes = pack.textes

	local function point(id: string, x: number, z: number, geste: string, nom: any)
		pack.points[id] = { x = x, z = z, geste = geste, fr = nom.fr, en = nom.en }
		Ecriture.put(textes, "lieu_" .. id, nom.fr, nom.en)
	end
	local function scene(id: string, at: string, who: string, lines: any)
		pack.scenes[id] = Ecriture.tree(id, { at = at, who = who, lines = lines }, textes)
		return id
	end

	for _, source in donnees.quetes do
		local centre = donnees.postes[source.chez] or donnees.villes[source.ville]
		local id = source.id
		Ecriture.put(textes, "nom_" .. id, source.qui.fr, source.qui.en)
		local depart = `{id}_d`
		point(depart, centre.x + DEPART[1], centre.z + DEPART[2], "parler", donnees.demander)

		local etapes: { any } = {}
		local function toucher(offsets: any, geste: string, index: number): string
			local nom = `{id}_{index}`
			point(
				nom,
				centre.x + offsets[index][1],
				centre.z + offsets[index][2],
				geste,
				source.chose
			)
			return nom
		end
		local sorte = source.sorte
		local function chemin(offsets: any, geste: string, escorte: boolean)
			local path = {}
			for index = 1, #offsets do
				table.insert(path, toucher(offsets, geste, index))
			end
			table.insert(etapes, { type = if escorte then "escorte" else "points", path = path })
		end
		if sorte == "enquete" then
			for index, indice in source.indices do
				local at = toucher(PRES, "regarder", index)
				table.insert(etapes, {
					type = "points",
					path = { at },
					scene = scene(`{id}_s{index}`, at, "toi", { a = plus(indice) }),
				})
			end
		elseif sorte == "escorte" then
			chemin(LOIN, "suivre", true)
		elseif sorte == "metier" and tourne(source.metier, features) then
			table.insert(etapes, {
				type = if source.metier == "forge" then "forge" else "gather",
				kind = source.metier,
				count = if source.metier == "forge" then 1 else 4,
			})
		elseif sorte == "reparation" then
			chemin(PRES, "travailler", false)
		elseif sorte == "metier" then
			chemin({ PRES[1] }, MATIERE[source.metier], false)
		else
			-- objet et choix : deux endroits à visiter.
			chemin({ PRES[1], PRES[2] }, if sorte == "objet" then "ramasser" else "parler", false)
		end

		local demande = plus(source.demande)
		demande.choices = {
			{ fr = donnees.accepter.fr, en = donnees.accepter.en },
			{ fr = donnees.plusTard.fr, en = donnees.plusTard.en, later = true },
		}
		local offre = scene(`{id}_o`, depart, id, { a = demande })

		-- La faction de la ville s'en souvient : réputation au retour, une seule fois.
		local merite = if source.ville == "dernier_feu"
			then nil
			else { { kind = "reputation", city = source.ville, amount = 15, claim = "merci" } }
		local fin = plus(source.fin)
		if source.choix ~= nil then
			fin.choices = {}
			for _, reponse in source.choix do
				table.insert(fin.choices, { fr = reponse.fr, en = reponse.en, effects = merite })
			end
		else
			fin.effects = merite
		end
		table.insert(etapes, {
			type = "points",
			path = { depart },
			scene = scene(`{id}_f`, depart, id, { a = fin }),
		})

		Ecriture.put(textes, id, source.titre.fr, source.titre.en)
		Ecriture.put(textes, id .. "_but", source.but.fr, source.but.en)
		local quete = {
			id = id,
			ville = source.ville,
			apres = source.apres,
			level = source.level,
			sorte = sorte,
			titre = Ecriture.PREFIX .. id,
			but = Ecriture.PREFIX .. id .. "_but",
			depart = depart,
			offre = offre,
			etapes = etapes,
			reward = recompense(source.level),
		}
		table.insert(pack.quetes, quete)
		pack.byId[id] = quete
	end
	return pack
end

-- Moyenne des quêtes secondaires existantes de niveau voisin (ou les plus proches) : la récompense reste à l'échelle.
function Q.recompense(existantes: { any }): (number) -> { xp: number, ecus: number }
	return function(level: number)
		local ecart = 3
		while true do
			local n, xp, ecus = 0, 0, 0
			for _, quest in existantes do
				if math.abs(quest.level - level) <= ecart then
					n += 1
					xp += quest.reward.xp
					ecus += quest.reward.ecus
				end
			end
			if n >= 3 or ecart > 500 then
				return {
					xp = math.floor(xp / math.max(n, 1)),
					ecus = math.floor(ecus / math.max(n, 1)),
				}
			end
			ecart += 3
		end
	end
end

local function etat(data: any): any
	data.sideQuests = data.sideQuests or { active = {}, done = {} }
	return data.sideQuests
end

-- Peut-elle être proposée à ce joueur ?
function Q.ouverte(quete: any, data: any): boolean
	local side = etat(data)
	local recit = data.mainQuest and data.mainQuest.done
	return recit ~= nil
		and recit[quete.apres] == true
		and (data.level or 1) >= quete.level
		and not side.done[quete.id]
		and side.active[quete.id] == nil
end

function Q.accepter(quete: any, data: any, maxActives: number): boolean
	if not Q.ouverte(quete, data) then
		return false
	end
	local n = 0
	for _ in etat(data).active do
		n += 1
	end
	if n >= maxActives then
		return false
	end
	etat(data).active[quete.id] = 100
	return true
end

-- Étape en cours et compte, ou nil. Gardé sous la forme étape × 100 + compte.
function Q.etape(quete: any, data: any): (any, number, number)
	local saved = etat(data).active[quete.id]
	if saved == nil then
		return nil, 0, 0
	end
	local index = math.clamp(saved // 100, 1, #quete.etapes)
	return quete.etapes[index], index, saved % 100
end

-- Ajoute au compte de l'étape ; passe à la suivante, ou termine. Renvoie vrai quand la quête vient de finir.
function Q.avancer(quete: any, data: any, gain: number): boolean
	local step, index, count = Q.etape(quete, data)
	if step == nil then
		return false
	end
	local side = etat(data)
	count += gain
	local needed = if step.path ~= nil then #step.path else step.count
	if count < needed then
		side.active[quete.id] = index * 100 + count
		return false
	end
	if index < #quete.etapes then
		side.active[quete.id] = (index + 1) * 100
		return false
	end
	side.active[quete.id] = nil
	side.done[quete.id] = true
	return true
end

-- Points que ce joueur peut toucher : { { id, quete, offre = bool, scene? } }.
function Q.points(pack: any, data: any): { any }
	local list, vus = {}, {}
	for _, quete in pack.quetes do
		local step, _, count = Q.etape(quete, data)
		if step ~= nil then
			if step.path ~= nil then
				table.insert(list, {
					id = step.path[count + 1],
					quete = quete,
					scene = step.scene,
					escorte = step.type == "escorte",
				})
			end
		elseif not vus[quete.ville] and Q.ouverte(quete, data) then
			-- Une seule demande à la fois par ville.
			vus[quete.ville] = true
			table.insert(
				list,
				{ id = quete.depart, quete = quete, scene = quete.offre, offre = true }
			)
		end
	end
	return list
end

-- Un fait de jeu (récolte, forge) : fait avancer les étapes de métier concernées. Renvoie les quêtes finies.
function Q.fait(pack: any, data: any, type: string, kind: string?, amount: number?): { any }
	local finies = {}
	for id in table.clone(etat(data).active) do
		local quete = pack.byId[id]
		if quete ~= nil then
			local step = Q.etape(quete, data)
			if step ~= nil and step.type == type and (type == "forge" or step.kind == kind) then
				if Q.avancer(quete, data, math.max(1, amount or 1)) then
					table.insert(finies, quete)
				end
			end
		end
	end
	return finies
end

return Q
