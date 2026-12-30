--!strict
-- Règles de la forge en cinq gestes (plan directeur §15.4) : ce qu'on peut choisir, où vont les points, ce que l'objet
-- garde en mémoire, et la transaction qui retire les matières et donne l'arme. Logique pure : ni horloge, ni hasard, ni
-- service Roblox ; l'appelant fournit tout. Réglages : data/ForgeGestesData. Déroulé et droits : logic/ForgeSeance.

local Data = require("../data/ForgeGestesData")
local MaterialData = require("../data/MaterialData")
local DataSchema = require("./DataSchema")
local Forge = require("./Forge")
local ItemHistory = require("./ItemHistory")
local ItemStats = require("./ItemStats")
local Melt = require("./Melt")
local Smithing = require("./Smithing")

local ForgeGestes = {}

export type Points = Data.Points
-- Décisions prises : rubrique -> identifiant du choix (ou clé de matière, ou catégorie d'arme).
export type Decisions = { [string]: string }
export type Contexte = {
	materials: { [string]: number }, -- sac du joueur
	feux: { [string]: boolean }?, -- feux appris, en plus du premier
}
export type Option = {
	id: string,
	points: Points,
	nature: string?, -- pour une matière : sa nature (franc, bois, cuir...)
	quantite: number?,
}
export type Borne = { min: number, max: number }
export type Effets = {
	degats: number, -- multiplicateur
	critique: number, -- chance ajoutée
	usure: number, -- multiplicateur des points de durabilité perdus
	recul: number,
	eblouir: number,
}
export type Fiche = {
	points: Points, -- valeur de chaque qualité, 0 à 20
	matiere: string?, -- identifiant du métal
	gestes: { [string]: string }, -- rubrique -> identifiant du choix
}
export type Demande = {
	forge: Forge.Forge,
	effective: number, -- forge effective du joueur
	weapons: { any },
	rng: () -> number,
	uid: () -> string,
	artisan: string,
	jour: number,
	lieu: string,
	nom: string?, -- déjà filtré, ou texte du jeu
}
export type Resultat = {
	ok: boolean,
	raison: string?,
	itemId: string?,
	item: DataSchema.Item?,
	niveaux: number?,
}

local MATIERES = { "metal", "coeur", "manche" }
-- Décisions gravées dans la signature, dans cet ordre : une lettre chacune.
local GRAVEES = { "metal", "coeur", "manche", "chauffe", "frappe", "feu", "plongee", "finition" }
local VERSION = "1"
local EMPREINTE = 5 -- lettres qui désignent le métal
local ALPHABET = "0123456789abcdefghijklmnopqrstuvwxyz"

local rubriqueParId: { [string]: Data.Rubrique } = {}
for _, rubrique in Data.rubriques do
	rubriqueParId[rubrique.id] = rubrique
end

local AUCUN: { Data.Choix } = {}
-- Choix écrits d'avance pour une rubrique (vide pour l'arme, les matières et les feux).
local function choixFixes(id: string): { Data.Choix }
	local rubrique = rubriqueParId[id]
	return if rubrique ~= nil and rubrique.choix ~= nil then rubrique.choix else AUCUN
end

---------------------------------------------------------------------------------------------------
-- Matières

-- Nature d'une matière à une place donnée, ou nil si elle n'y va pas.
function ForgeGestes.nature(place: string, cle: string): Data.Choix?
	local regle = Data.matieres[place]
	local materiau = MaterialData.byId[(ItemStats.parseMaterialKey(cle))]
	if regle == nil or materiau == nil then
		return nil
	end
	local id = regle.familles[materiau.family]
	if id == nil then
		return nil
	end
	if place == "metal" then
		id = Data.natureParElement[materiau.element or "terre"] or "franc"
	end
	local natures: { Data.Choix } = Data.natures[place]
	for _, nature in natures do
		if nature.id == id then
			return nature
		end
	end
	return nil
end

-- Empreinte courte et stable d'un identifiant de matière (FNV-1a) : l'histoire d'un objet n'a que 64 octets.
function ForgeGestes.empreinte(id: string): string
	local h = 2166136261
	for i = 1, #id do
		h = bit32.bxor(h, string.byte(id, i))
		-- h * 16777619 modulo 2^32, sans dépasser la précision des nombres.
		h = (h * 403 + bit32.lshift(bit32.band(h, 0xFF), 24)) % 4294967296
	end
	local texte = ""
	for _ = 1, EMPREINTE do
		local n = h % #ALPHABET + 1
		texte ..= string.sub(ALPHABET, n, n)
		h = h // #ALPHABET
	end
	return texte
end

local parEmpreinte: { [string]: string }? = nil
function ForgeGestes.matiereDe(empreinte: string): string?
	local table_ = parEmpreinte
	if table_ == nil then
		table_ = {}
		for id in MaterialData.byId do
			(table_ :: any)[ForgeGestes.empreinte(id)] = id
		end
		parEmpreinte = table_
	end
	return (table_ :: any)[empreinte]
end

-- Matières prises par ces décisions : clé -> quantité (une même matière peut servir à deux places).
function ForgeGestes.cout(decisions: Decisions): { [string]: number }
	local total = {}
	for _, place in MATIERES do
		local cle = decisions[place]
		if cle ~= nil then
			total[cle] = (total[cle] or 0) + Data.matieres[place].quantite
		end
	end
	return total
end

-- Vrai si le sac contient de quoi payer ces décisions.
function ForgeGestes.payable(decisions: Decisions, materials: { [string]: number }): boolean
	for cle, quantite in ForgeGestes.cout(decisions) do
		if (materials[cle] or 0) < quantite then
			return false
		end
	end
	return true
end

---------------------------------------------------------------------------------------------------
-- Points et effets

function ForgeGestes.effets(points: Points): Effets
	local e = Data.effets
	local function ecart(qualite: string): number
		return (points[qualite] or Data.BASE) - Data.BASE
	end
	return {
		degats = 1 + e.degats * ecart("durete"),
		critique = e.critique * ecart("tranchant"),
		usure = 1 - e.usure * ecart("souplesse"),
		recul = 1 + e.recul * ecart("poids"),
		eblouir = 1 + e.eblouir * ecart("eclat"),
	}
end

-- Qualité la plus forte (la première de la liste à égalité).
function ForgeGestes.dominante(points: Points): string
	local best = Data.qualites[1]
	for _, qualite in Data.qualites do
		if points[qualite] > points[best] then
			best = qualite
		end
	end
	return best
end

function ForgeGestes.nomsProposes(points: Points): { string }
	local cles = table.clone(Data.noms[ForgeGestes.dominante(points)])
	for _, cle in Data.noms.toujours do
		table.insert(cles, cle)
	end
	return cles
end

---------------------------------------------------------------------------------------------------
-- Durées

function ForgeGestes.mode(forgeLevel: number): Data.Mode
	local mode = Data.modes[1]
	for _, candidat in Data.modes do
		if forgeLevel >= candidat.forge then
			mode = candidat
		end
	end
	return mode
end

function ForgeGestes.dureeGeste(etape: string, mode: Data.Mode): number
	return Data.gestes[etape] / mode.vitesse
end

-- Durée attendue de toute la forge (s) pour `decisions` rubriques qui offrent vraiment un choix.
function ForgeGestes.duree(mode: Data.Mode, decisions: number): number
	local total = Data.NOMMER + Data.DECISION * decisions
	for _, etape in Data.etapes do
		total += ForgeGestes.dureeGeste(etape, mode)
	end
	return total
end

---------------------------------------------------------------------------------------------------
-- Règles complètes : `feux` ajoute ceux que seul le serveur connaît.

function ForgeGestes.new(feux: { Data.Choix }?)
	local regles = {}
	local tousLesFeux: { Data.Choix } = { Data.premierFeu }
	local appris: { Data.Choix } = feux or AUCUN
	for _, feu in appris do
		table.insert(tousLesFeux, feu)
	end

	-- Ce qu'on peut choisir pour une rubrique. Une matière déjà promise à une autre place n'est plus libre.
	function regles.options(id: string, decisions: Decisions, contexte: Contexte): { Option }
		local options: { Option } = {}
		if id == "arme" then
			for _, categorie in Data.armes do
				table.insert(options, { id = categorie, points = {} })
			end
		elseif id == "feu" then
			for index, feu in tousLesFeux do
				if index == 1 or (contexte.feux ~= nil and contexte.feux[feu.id]) then
					table.insert(options, { id = feu.id, points = feu.points })
				end
			end
		elseif Data.matieres[id] ~= nil then
			local autres = table.clone(decisions)
			autres[id] = nil
			local promis = ForgeGestes.cout(autres)
			local quantite = Data.matieres[id].quantite
			for cle, possede in contexte.materials do
				local nature = ForgeGestes.nature(id, cle)
				if nature ~= nil and possede - (promis[cle] or 0) >= quantite then
					table.insert(options, {
						id = cle,
						points = nature.points,
						nature = nature.id,
						quantite = quantite,
					})
				end
			end
			-- Les meilleures matières d'abord ; à égalité, l'ordre des noms (toujours le même).
			local function niveau(cle: string): number
				return MaterialData.byId[(ItemStats.parseMaterialKey(cle))].level
			end
			table.sort(options, function(a, b)
				local na, nb = niveau(a.id), niveau(b.id)
				return if na ~= nb then na > nb else a.id < b.id
			end)
		else
			for _, choix in choixFixes(id) do
				table.insert(options, { id = choix.id, points = choix.points })
			end
		end
		return options
	end

	-- Le choix fait pour une rubrique (points et lettre), sans vérifier le sac. nil : inconnu.
	local function choixDe(id: string, valeur: string): Data.Choix?
		if Data.matieres[id] ~= nil then
			return ForgeGestes.nature(id, valeur)
		end
		local liste: { Data.Choix } = if id == "feu" then tousLesFeux else choixFixes(id)
		for _, choix in liste do
			if choix.id == valeur then
				return choix
			end
		end
		return nil
	end

	-- Prend une décision. Renvoie les nouvelles décisions, ou nil et la raison ; la table reçue ne change pas.
	function regles.choisir(
		decisions: Decisions,
		id: string,
		valeur: string,
		contexte: Contexte
	): (Decisions?, string?)
		if rubriqueParId[id] == nil then
			return nil, "choix_inconnu"
		end
		for _, option in regles.options(id, decisions, contexte) do
			if option.id == valeur then
				local suite = table.clone(decisions)
				suite[id] = valeur
				return suite, nil
			end
		end
		return nil, "choix_inconnu"
	end

	-- Première rubrique d'une étape qui attend encore une décision, ou nil si l'étape est complète.
	function regles.manque(etape: string, decisions: Decisions): string?
		for _, rubrique in Data.rubriques do
			if rubrique.etape == etape and decisions[rubrique.id] == nil then
				return rubrique.id
			end
		end
		return nil
	end

	-- Valeur de chaque qualité pour des décisions complètes (ou partielles : le reste compte zéro).
	function regles.points(decisions: Decisions): Points
		local points: Points = {}
		for _, qualite in Data.qualites do
			points[qualite] = Data.BASE
		end
		for id, valeur in decisions do
			local choix = if id == "arme" then nil else choixDe(id, valeur)
			if choix ~= nil then
				for qualite, ecart in choix.points do
					points[qualite] += ecart
				end
			end
		end
		return points
	end

	-- Fourchette de chaque qualité : ce que les choix qui restent peuvent encore changer. Elle se resserre à chaque geste.
	function regles.fourchette(decisions: Decisions, contexte: Contexte): { [string]: Borne }
		local points = regles.points(decisions)
		local bornes: { [string]: Borne } = {}
		for _, qualite in Data.qualites do
			bornes[qualite] = { min = points[qualite], max = points[qualite] }
		end
		for _, rubrique in Data.rubriques do
			if decisions[rubrique.id] ~= nil or rubrique.id == "arme" then
				continue
			end
			local options = regles.options(rubrique.id, decisions, contexte)
			if #options == 0 then
				continue
			end
			for _, qualite in Data.qualites do
				local bas, haut = math.huge, -math.huge
				for _, option in options do
					local ecart = option.points[qualite] or 0
					bas, haut = math.min(bas, ecart), math.max(haut, ecart)
				end
				bornes[qualite].min += bas
				bornes[qualite].max += haut
			end
		end
		return bornes
	end

	-- Ce geste répond-il à ce qui est sur l'enclume ? nil : rien à juger (ou rien de choisi).
	function regles.juste(decisions: Decisions, id: string): boolean?
		local accord = Data.qualite.accords[id]
		local valeur = decisions[id]
		if accord == nil or valeur == nil then
			return nil
		end
		local regarde: string? = decisions[accord.selon]
		if regarde ~= nil and Data.matieres[accord.selon] ~= nil then
			local nature = ForgeGestes.nature(accord.selon, regarde)
			regarde = if nature then nature.id else nil
		end
		if regarde == nil then
			return nil
		end
		return accord.juste[regarde] == valeur
	end

	-- Bornes de la qualité quand les `faites` premières étapes sont passées : un geste pas encore fait compte dans les
	-- deux sens, pour qu'essayer une carte ne révèle rien.
	function regles.bornesQualite(decisions: Decisions, forgeLevel: number, faites: number): Borne
		local q = Data.qualite
		local min = q.base + math.clamp(math.floor(forgeLevel / q.niveauxParPoint), 0, q.main)
		local max = min
		for _, rubrique in Data.rubriques do
			if q.accords[rubrique.id] ~= nil then
				local passee = (table.find(Data.etapes, rubrique.etape) :: number) <= faites
				local juste: boolean? = nil
				if passee then
					juste = regles.juste(decisions, rubrique.id)
				end
				if juste ~= false then
					max += q.geste
				end
				if juste == true then
					min += q.geste
				end
			end
		end
		return { min = math.min(min, 100), max = math.min(max, 100) }
	end

	-- Qualité de l'arme finie (0 à 100), sans hasard.
	function regles.qualite(decisions: Decisions, forgeLevel: number): number
		return regles.bornesQualite(decisions, forgeLevel, #Data.etapes).min
	end

	-- Signature gravée dans l'objet : une lettre par décision, puis l'empreinte du métal. 14 octets.
	function regles.signature(decisions: Decisions): string?
		local texte = VERSION
		for _, id in GRAVEES do
			local valeur = decisions[id]
			local choix = if valeur ~= nil then choixDe(id, valeur) else nil
			if choix == nil then
				return nil
			end
			texte ..= choix.code
		end
		return texte .. ForgeGestes.empreinte((ItemStats.parseMaterialKey(decisions.metal)))
	end

	-- Relit une signature. nil si elle est illisible ou d'une version inconnue.
	function regles.lire(signature: any): Fiche?
		if type(signature) ~= "string" or #signature ~= 1 + #GRAVEES + EMPREINTE then
			return nil
		end
		if string.sub(signature, 1, 1) ~= VERSION then
			return nil
		end
		local points: Points = {}
		for _, qualite in Data.qualites do
			points[qualite] = Data.BASE
		end
		local gestes: { [string]: string } = {}
		for index, id in GRAVEES do
			local code = string.sub(signature, index + 1, index + 1)
			local liste: { Data.Choix } = if id == "feu"
				then tousLesFeux
				else (Data.natures[id] or choixFixes(id))
			local trouve: Data.Choix? = nil
			for _, choix in liste do
				if choix.code == code then
					trouve = choix
				end
			end
			if trouve == nil then
				return nil
			end
			gestes[id] = trouve.id
			for qualite, ecart in trouve.points do
				points[qualite] += ecart
			end
		end
		return {
			points = points,
			gestes = gestes,
			matiere = ForgeGestes.matiereDe(string.sub(signature, -EMPREINTE)),
		}
	end

	-- Fiche d'un objet du profil, ou nil s'il n'a pas été fait en cinq gestes.
	function regles.fiche(item: any): Fiche?
		for _, ligne in (if type(item) == "table" then item.history else nil) or {} do
			local lue = ItemHistory.decode(ligne)
			if lue ~= nil and lue.code == "forge" and lue.args[3] ~= nil then
				return regles.lire(lue.args[3])
			end
		end
		return nil
	end

	-- Effets d'un objet : ceux de ses choix, ou aucun changement pour un objet ordinaire.
	function regles.effetsDe(item: any): Effets
		local fiche = regles.fiche(item)
		return ForgeGestes.effets(if fiche then fiche.points else {})
	end

	-- Matières choisies, au format de Smithing.analyse.
	local function analyse(decisions: Decisions): Smithing.Analysis
		local entrees = {}
		for _, place in MATIERES do
			local cle = decisions[place]
			if cle ~= nil then
				local base, rarete = ItemStats.parseMaterialKey(cle)
				local materiau = MaterialData.byId[base]
				table.insert(entrees, {
					level = materiau.level,
					rarity = rarete,
					stats = materiau.stats,
					count = Data.matieres[place].quantite,
				})
			end
		end
		return Smithing.analyse(decisions.arme or Data.armes[1], entrees)
	end

	-- Chances de chaque rareté pour ces matières : exactement celles du tirage de `forger`.
	function regles.chances(
		decisions: Decisions,
		forge: Forge.Forge,
		effective: number
	): { [string]: number }
		local a = analyse(decisions)
		return forge.rarityWeights((effective + a.rarityBonus) * a.quality)
	end

	-- Retire les matières et crée l'arme. Tout est vérifié et l'objet entièrement construit AVANT le premier changement ;
	-- aucune attente n'est possible entre les deux. Un refus ne change rien au profil.
	function regles.forger(data: any, decisions: Decisions, demande: Demande): Resultat
		local function refus(raison: string): Resultat
			return { ok = false, raison = raison }
		end
		for _, rubrique in Data.rubriques do
			local valeur = decisions[rubrique.id]
			if valeur == nil then
				return refus("incomplet")
			end
			if rubrique.id == "arme" then
				if table.find(Data.armes, valeur) == nil then
					return refus("choix_inconnu")
				end
			elseif choixDe(rubrique.id, valeur) == nil then
				return refus("choix_inconnu")
			end
		end
		if not ForgeGestes.payable(decisions, data.materials) then
			return refus("matieres")
		end
		if DataSchema.bagCount(data) >= DataSchema.MAX_ITEMS then
			return refus("sac_plein")
		end
		local a = analyse(decisions)
		local arme = Smithing.pickVariant(
			demande.weapons,
			decisions.arme,
			demande.forge.itemLevel(a.level, data.forgeLevel)
				+ (Smithing.hardness[decisions.arme] or 0)
		)
		local signature = regles.signature(decisions)
		if arme == nil or signature == nil then
			return refus("choix_inconnu")
		end

		-- Le plus haut niveau que sa main permet et que le joueur peut porter lui-même.
		local niveau =
			ItemStats.clampForgeLevel(data.level + ItemStats.EQUIP_MARGIN, data.forgeLevel)
		local rarete =
			demande.forge.rollRarity((demande.effective + a.rarityBonus) * a.quality, demande.rng)
		local item: DataSchema.Item = {
			defId = arme.id,
			itemLevel = niveau,
			rarity = rarete,
			-- Aucun choix ne change la puissance : les qualités ne font que déplacer des points.
			power = ItemStats.power(niveau, rarete, arme.itemLevel),
			damaged = false,
			-- La main et les gestes (niveau de forge d'avant cette arme, comme la fourchette montrée).
			quality = regles.qualite(decisions, data.forgeLevel),
		}
		if not ItemHistory.sign(item, demande.artisan, demande.jour, demande.lieu) then
			return refus("artisan")
		end
		-- Première ligne de son histoire : qui, quel jour, où, et comment. Le nom complet est dans `smithName`.
		local lieu = string.sub(demande.lieu, 1, 16)
		local place = DataSchema.LIMITS.historyLineBytes
			- #`forge|{math.floor(demande.jour)}||{lieu}|{signature}`
		local court = item.smithName :: string
		while #court > place do
			court = string.sub(court, 1, (utf8.offset(court, -1) or 1) - 1)
		end
		item.history = nil
		ItemHistory.add(item, "forge", demande.jour, court, lieu, signature)
		-- Ce que les matières valaient : la fonte n'en rendra jamais plus.
		local cout = 0
		for cle, quantite in ForgeGestes.cout(decisions) do
			cout += Melt.price(cle) * quantite
		end
		Melt.stampCost(item, cout)
		if demande.nom ~= nil then
			local nomme, raison = ItemHistory.setGivenName(item, demande.nom, demande.jour)
			if not nomme then
				return refus(if raison == "filtered" then "nom_refuse" else "nom_invalide")
			end
		end
		local uid = demande.uid()
		if not DataSchema.isItem(item) or data.items[uid] ~= nil then
			return refus("objet_invalide")
		end
		local forgeLevel, forgeXp, niveaux = demande.forge.addForgeXp(
			data.forgeLevel,
			data.forgeXp,
			demande.forge.xpForItem(niveau, rarete)
		)

		for cle, quantite in ForgeGestes.cout(decisions) do
			local reste = data.materials[cle] - quantite
			data.materials[cle] = if reste > 0 then reste else nil
		end
		data.items[uid] = item
		data.forgeLevel, data.forgeXp = forgeLevel, forgeXp
		return { ok = true, itemId = uid, item = item, niveaux = niveaux }
	end

	return regles
end

return ForgeGestes
