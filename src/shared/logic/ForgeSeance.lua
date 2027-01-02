--!strict
-- Déroulé d'une forge en cinq gestes, côté serveur : étape en cours, reprise après une coupure, cadence, nom filtré,
-- et une seule arme par forge quoi que le client envoie. Rien n'est pris au joueur avant la dernière étape : une
-- déconnexion en plein geste ne coûte rien, et le brouillon (choix déjà faits) attend dans le profil.
-- Logique pure : tout ce qui touche à Roblox arrive par `deps` (services/ForgeGestesService).

local Data = require("../data/ForgeGestesData")
local DataSchema = require("./DataSchema")
local Forge = require("./Forge")
local ForgeGestes = require("./ForgeGestes")
local ItemStats = require("./ItemStats")

export type Lieu = { id: string }
export type Deps = {
	regles: any, -- ForgeGestes.new(feux)
	forge: Forge.Forge,
	weapons: { any },
	data: (joueur: any) -> any, -- profil chargé, ou nil
	lieu: (joueur: any) -> string?, -- identifiant du lieu si le joueur est devant une enclume, sinon nil
	effective: (data: any) -> number, -- forge effective
	artisan: (joueur: any) -> string,
	texte: (cle: string, joueur: any) -> string, -- nom proposé, dans la langue du joueur
	filtrer: (joueur: any, texte: string) -> string?, -- filtre de Roblox ; suspend le fil ; nil : indisponible
	maintenant: () -> number,
	jour: () -> number,
	rng: () -> number,
	uid: () -> string,
	-- Quantité d'une matière promise dans un échange en cours.
	gele: ((joueur: any, cle: string) -> number)?,
	geste: ((joueur: any, etape: string) -> ())?, -- montrer le geste aux voisins
	forgee: ((joueur: any, itemId: string, item: any) -> ())?, -- après une forge réussie
	decrireFeu: ((id: string, joueur: any) -> string?)?, -- nom d'un feu que le client ne connaît pas
}

type Seance = {
	ticket: number,
	etape: number, -- 1 à 5
	decisions: ForgeGestes.Decisions,
	pretA: number, -- instant où le geste en cours peut se terminer
	occupe: boolean, -- un nom est au filtre
	fini: any?, -- réponse déjà donnée : un double envoi reçoit la même
}

local ForgeSeance = {}

-- Brouillon rangé dans un champ existant du profil : settings.options (texte de 64 caractères au plus).
ForgeSeance.BROUILLON = "forge_brouillon"
local VERSION = "1"
local VIDE = "-"
local PLACES = { "metal", "coeur", "manche" }
local GESTES = { "chauffe", "frappe", "feu", "plongee", "finition" }

local function optionsDuProfil(data: any): { [string]: any }?
	local settings = data.settings
	return if type(settings) == "table" and type(settings.options) == "table"
		then settings.options
		else nil
end

-- "1;étape;arme;métal;cœur;manche;chauffe;frappe;feu;plongée;finition" ; matière : empreinte et rareté, choix : rang.
function ForgeSeance.ecrire(etape: number, decisions: ForgeGestes.Decisions): string
	local parties = { VERSION, tostring(etape) }
	table.insert(parties, tostring(table.find(Data.armes, decisions.arme or "") or VIDE))
	for _, place in PLACES do
		local cle = decisions[place]
		if cle == nil then
			table.insert(parties, VIDE)
		else
			local base, rarete = ItemStats.parseMaterialKey(cle)
			local rang = table.find(ItemStats.rarityOrder, rarete) or 1
			table.insert(parties, ForgeGestes.empreinte(base) .. rang)
		end
	end
	for _, id in GESTES do
		table.insert(parties, decisions[id] or VIDE)
	end
	return table.concat(parties, ";")
end

-- Relit un brouillon. Un texte illisible vaut « rien de commencé ».
function ForgeSeance.relire(texte: any): (number, ForgeGestes.Decisions)
	local decisions: ForgeGestes.Decisions = {}
	if type(texte) ~= "string" then
		return 1, decisions
	end
	local parties = string.split(texte, ";")
	local etape = tonumber(parties[2])
	if
		parties[1] ~= VERSION
		or #parties ~= 3 + #PLACES + #GESTES
		or etape == nil
		or etape ~= math.floor(etape)
		or etape < 1
		or etape > #Data.etapes
	then
		return 1, decisions
	end
	decisions.arme = Data.armes[tonumber(parties[3]) or 0]
	for index, place in PLACES do
		local empreinte, rang = string.match(parties[3 + index], "^(%w+)(%d)$")
		local base = if empreinte then ForgeGestes.matiereDe(empreinte) else nil
		local rarete = ItemStats.rarityOrder[tonumber(rang) or 0]
		if base ~= nil and rarete ~= nil then
			decisions[place] = ItemStats.materialKey(base, rarete)
		end
	end
	for index, id in GESTES do
		local valeur = parties[3 + #PLACES + index]
		if valeur ~= VIDE then
			decisions[id] = valeur
		end
	end
	return etape, decisions
end

function ForgeSeance.new(deps: Deps)
	local seance = {}
	local regles = deps.regles
	local seances: { [any]: Seance } = {}
	-- Dernier texte libre envoyé au filtre, par joueur. Gardé tant que le joueur est là, d'une forge à l'autre.
	local dernierNom: { [any]: number } = {}
	local ticket = 0

	local function contexte(data: any): ForgeGestes.Contexte
		local feux: { [string]: boolean } = {}
		local mentor = data.mentor
		for _, technique in (if type(mentor) == "table" then mentor.techniques else nil) or {} do
			local id = string.match(technique, "^feu_(.+)$")
			if id ~= nil then
				feux[id] = true
			end
		end
		return { materials = data.materials, feux = feux }
	end

	local function garder(data: any, courante: Seance?)
		local options = optionsDuProfil(data)
		if options == nil then
			return
		end
		if courante == nil then
			options[ForgeSeance.BROUILLON] = nil
			return
		end
		if options[ForgeSeance.BROUILLON] == nil then
			local count = 0
			for _ in options do
				count += 1
			end
			if count >= DataSchema.LIMITS.options then
				return -- plus de place : la reprise ne marchera que sur ce serveur
			end
		end
		local texte = ForgeSeance.ecrire(courante.etape, courante.decisions)
		if #texte <= DataSchema.LIMITS.optionText then
			options[ForgeSeance.BROUILLON] = texte
		end
	end

	-- Une rubrique qui n'offre qu'une possibilité se remplit seule : ce n'est pas un choix.
	local function completer(courante: Seance, ctx: ForgeGestes.Contexte)
		local etape = Data.etapes[courante.etape]
		for _, rubrique in Data.rubriques do
			if rubrique.etape == etape and courante.decisions[rubrique.id] == nil then
				local options = regles.options(rubrique.id, courante.decisions, ctx)
				if #options == 1 then
					courante.decisions[rubrique.id] = options[1].id
				end
			end
		end
	end

	-- Écarte les décisions qui ne tiennent plus (matière vendue entre-temps, choix disparu). Renvoie vrai si l'on a dû
	-- revenir à la table des matières.
	local function assainir(courante: Seance, ctx: ForgeGestes.Contexte): boolean
		for _, rubrique in Data.rubriques do
			local valeur = courante.decisions[rubrique.id]
			if valeur ~= nil then
				local garde = regles.choisir(courante.decisions, rubrique.id, valeur, ctx)
				if garde == nil then
					courante.decisions[rubrique.id] = nil
				end
			end
		end
		for index = 1, courante.etape - 1 do
			if regles.manque(Data.etapes[index], courante.decisions) ~= nil then
				courante.etape = index
				return true
			end
		end
		return false
	end

	-- Ce que le client affiche. Les chances et les fourchettes sont celles du serveur.
	local function vue(joueur: any, data: any, courante: Seance): any
		local ctx = contexte(data)
		completer(courante, ctx)
		local etape = Data.etapes[courante.etape]
		local rubriques = {}
		for _, rubrique in Data.rubriques do
			if rubrique.etape == etape then
				local options = {}
				for _, option in regles.options(rubrique.id, courante.decisions, ctx) do
					local nom = if rubrique.id == "feu" and deps.decrireFeu ~= nil
						then deps.decrireFeu(option.id, joueur)
						else nil
					table.insert(options, {
						id = option.id,
						points = option.points,
						nature = option.nature,
						quantite = option.quantite,
						possede = if option.quantite then data.materials[option.id] else nil,
						nom = nom,
					})
				end
				table.insert(rubriques, {
					id = rubrique.id,
					choisi = courante.decisions[rubrique.id],
					options = options,
				})
			end
		end
		local mode = ForgeGestes.mode(data.forgeLevel)
		return {
			ticket = courante.ticket,
			etape = etape,
			index = courante.etape,
			decisions = table.clone(courante.decisions),
			rubriques = rubriques,
			complet = regles.manque(etape, courante.decisions) == nil,
			fourchette = regles.fourchette(courante.decisions, ctx),
			qualite = regles.bornesQualite(courante.decisions, data.forgeLevel, courante.etape - 1),
			chances = regles.chances(courante.decisions, deps.forge, deps.effective(data)),
			noms = if etape == "finir"
				then ForgeGestes.nomsProposes(regles.points(courante.decisions))
				else nil,
			mode = mode.id,
			vitesse = mode.vitesse,
			attendre = math.max(0, courante.pretA - deps.maintenant()),
			premiere = data.forgeXp == 0 and data.forgeLevel <= 1,
		}
	end

	local function refus(raison: string, laVue: any?): any
		return { ok = false, raison = raison, vue = laVue }
	end

	-- Profil et séance du joueur devant l'enclume, ou nil et la raison.
	local function ouverte(joueur: any): (any, Seance?, string?)
		local data = deps.data(joueur)
		if data == nil then
			return nil, nil, "profil"
		end
		if deps.lieu(joueur) == nil then
			return nil, nil, "trop_loin"
		end
		local courante = seances[joueur]
		if courante == nil then
			return nil, nil, "fermee"
		end
		return data, courante, nil
	end

	-- Ouvre une forge, ou reprend celle qui attend (dans ce serveur, ou dans le profil après une déconnexion).
	function seance.ouvrir(joueur: any): any
		local data = deps.data(joueur)
		if data == nil then
			return refus("profil")
		elseif deps.lieu(joueur) == nil then
			return refus("trop_loin")
		end
		local courante = seances[joueur]
		local reprise = courante ~= nil and courante.fini == nil
		if courante == nil or courante.fini ~= nil then
			ticket += 1
			local options = optionsDuProfil(data)
			local etape, decisions =
				ForgeSeance.relire(if options then options[ForgeSeance.BROUILLON] else nil)
			reprise = next(decisions) ~= nil
			courante = {
				ticket = ticket,
				etape = etape,
				decisions = decisions,
				pretA = 0,
				occupe = false,
				fini = nil,
			}
			seances[joueur] = courante
		end
		local active = courante :: Seance
		local perdu = assainir(active, contexte(data))
		return {
			ok = true,
			reprise = reprise,
			raison = if perdu then "matieres" else nil,
			vue = vue(joueur, data, active),
		}
	end

	-- Pose ou change une décision de l'étape en cours. On peut essayer autant qu'on veut avant de valider.
	function seance.choisir(joueur: any, rubrique: string, valeur: string): any
		local data, courante, raison = ouverte(joueur)
		if data == nil or courante == nil then
			return refus(raison or "fermee")
		end
		if courante.fini ~= nil or courante.occupe then
			return refus("fermee")
		end
		local etape = Data.etapes[courante.etape]
		for _, connue in Data.rubriques do
			if connue.id == rubrique and connue.etape == etape then
				local suite = regles.choisir(courante.decisions, rubrique, valeur, contexte(data))
				if suite == nil then
					return refus("choix_inconnu", vue(joueur, data, courante))
				end
				courante.decisions = suite
				garder(data, courante)
				return { ok = true, vue = vue(joueur, data, courante) }
			end
		end
		return refus("choix_inconnu", vue(joueur, data, courante))
	end

	-- Fait le geste de l'étape : le métal a changé, on ne revient plus en arrière.
	function seance.valider(joueur: any, etape: string): any
		local data, courante, raison = ouverte(joueur)
		if data == nil or courante == nil then
			return refus(raison or "fermee")
		end
		if courante.fini ~= nil or courante.occupe or Data.etapes[courante.etape] ~= etape then
			-- Double appui : l'étape est déjà passée, on renvoie l'état courant.
			return refus("etape", vue(joueur, data, courante))
		end
		if etape == Data.etapes[#Data.etapes] then
			return refus("etape", vue(joueur, data, courante))
		end
		if deps.maintenant() < courante.pretA then
			return refus("trop_tot", vue(joueur, data, courante))
		end
		if assainir(courante, contexte(data)) then
			garder(data, courante)
			return refus("matieres", vue(joueur, data, courante))
		end
		if regles.manque(etape, courante.decisions) ~= nil then
			return refus("incomplet", vue(joueur, data, courante))
		end
		if not ForgeGestes.payable(courante.decisions, data.materials) then
			return refus("matieres", vue(joueur, data, courante))
		end
		local duree = ForgeGestes.dureeGeste(etape, ForgeGestes.mode(data.forgeLevel))
		courante.etape += 1
		courante.pretA = deps.maintenant() + duree * Data.PART_MINIMALE
		garder(data, courante)
		if deps.geste ~= nil then
			deps.geste(joueur, etape)
		end
		-- Haldren dit si ce geste était le bon.
		local juste: boolean? = nil
		for _, rubrique in Data.rubriques do
			if rubrique.etape == etape and Data.qualite.accords[rubrique.id] ~= nil then
				juste = regles.juste(courante.decisions, rubrique.id)
			end
		end
		return {
			ok = true,
			geste = etape,
			duree = duree,
			juste = juste,
			vue = vue(joueur, data, courante),
		}
	end

	-- Nom retenu : (texte ou nil, raison du refus). `suspend` : vrai si l'appel a pu rendre la main.
	local function nommer(
		joueur: any,
		courante: Seance,
		sorte: string,
		texte: string
	): (string?, string?)
		if sorte == "sans" then
			return nil, nil
		end
		if sorte == "propose" then
			-- Nom écrit par le jeu : on n'accepte que ceux de cette lame, le filtre est inutile.
			local noms = ForgeGestes.nomsProposes(regles.points(courante.decisions))
			if table.find(noms, texte) == nil then
				return nil, "nom_invalide"
			end
			return deps.texte(texte, joueur), nil
		end
		local propre = string.match(texte, "^%s*(.-)%s*$") :: string
		local longueur = utf8.len(propre)
		if longueur == nil or longueur < 1 or longueur > Data.NOM_MAX then
			return nil, "nom_invalide"
		end
		local dernier = dernierNom[joueur]
		if dernier ~= nil and deps.maintenant() - dernier < Data.DELAI_NOM then
			return nil, "nom_trop_tot"
		end
		dernierNom[joueur] = deps.maintenant()
		local filtre = deps.filtrer(joueur, propre)
		if filtre == nil then
			return nil, "filtre"
		end
		if string.find(filtre, "#", 1, true) then
			return nil, "nom_refuse"
		end
		return filtre, nil
	end

	-- Dernier geste : finition, nom, puis la transaction. `sorte` : "propose" (clé), "libre" (texte) ou "sans".
	function seance.finir(joueur: any, numero: number, sorte: string, texte: string): any
		local data, courante, raison = ouverte(joueur)
		if data == nil or courante == nil then
			return refus(raison or "fermee")
		end
		if courante.ticket ~= numero then
			return refus("fermee")
		end
		if courante.fini ~= nil then
			return courante.fini
		end
		if courante.occupe then
			return refus("patience")
		end
		local derniere = Data.etapes[#Data.etapes]
		if Data.etapes[courante.etape] ~= derniere then
			return refus("etape", vue(joueur, data, courante))
		end
		if deps.maintenant() < courante.pretA then
			return refus("trop_tot", vue(joueur, data, courante))
		end
		if regles.manque(derniere, courante.decisions) ~= nil then
			return refus("incomplet", vue(joueur, data, courante))
		end

		courante.occupe = true
		local ok, nom, refusNom = (pcall :: any)(nommer, joueur, courante, sorte, texte)
		courante.occupe = false
		-- Le filtre a pu suspendre le fil : profil, place et séance sont relus avant de toucher à quoi que ce soit.
		local frais, active, perdu = ouverte(joueur)
		if frais == nil or active ~= courante then
			return refus(perdu or "fermee")
		end
		if not ok or refusNom ~= nil then
			return refus(if ok then refusNom else "filtre", vue(joueur, frais, courante))
		end
		if assainir(courante, contexte(frais)) then
			garder(frais, courante)
			return refus("matieres", vue(joueur, frais, courante))
		end

		-- Rien n'attend entre ce contrôle et le retrait : l'offre ne peut plus changer.
		if deps.gele ~= nil then
			for cle, quantite in ForgeGestes.cout(courante.decisions) do
				if (frais.materials[cle] or 0) - deps.gele(joueur, cle) < quantite then
					return refus("in_trade", vue(joueur, frais, courante))
				end
			end
		end

		local effective = deps.effective(frais)
		local chances = regles.chances(courante.decisions, deps.forge, effective)
		local resultat = regles.forger(frais, courante.decisions, {
			forge = deps.forge,
			effective = effective,
			weapons = deps.weapons,
			rng = deps.rng,
			uid = deps.uid,
			artisan = deps.artisan(joueur),
			jour = deps.jour(),
			lieu = deps.lieu(joueur) or "",
			nom = nom,
		})
		if not resultat.ok then
			return refus(resultat.raison or "choix_inconnu", vue(joueur, frais, courante))
		end
		-- Rien n'a rendu la main depuis le retrait des matières : le brouillon part dans la même sauvegarde.
		garder(frais, nil)
		-- L'arme existe : un nouvel envoi doit la retrouver, même si la suite de cette fonction tombait en panne.
		courante.fini = { ok = true, itemId = resultat.itemId }
		local item = resultat.item :: any
		local reponse = {
			ok = true,
			itemId = resultat.itemId,
			defId = item.defId,
			itemLevel = item.itemLevel,
			rarity = item.rarity,
			nom = item.givenName,
			artisan = item.smithName,
			lieu = deps.lieu(joueur) or "",
			jour = deps.jour(),
			niveaux = resultat.niveaux,
			qualite = item.quality,
			chances = chances,
			fiche = regles.fiche(item),
			effets = regles.effetsDe(item),
			feu = if deps.decrireFeu then deps.decrireFeu(courante.decisions.feu, joueur) else nil,
		}
		courante.fini = reponse
		if deps.geste ~= nil then
			deps.geste(joueur, derniere)
		end
		if deps.forgee ~= nil then
			deps.forgee(joueur, resultat.itemId :: string, item)
		end
		return reponse
	end

	-- Le joueur repose tout : rien n'a été pris, le brouillon disparaît.
	function seance.abandonner(joueur: any): any
		local data = deps.data(joueur)
		seances[joueur] = nil
		if data ~= nil then
			garder(data, nil)
		end
		if deps.geste ~= nil then
			deps.geste(joueur, "stop")
		end
		return { ok = true }
	end

	-- Départ du serveur : la mémoire vive part, le brouillon du profil reste.
	function seance.oublier(joueur: any)
		seances[joueur] = nil
		dernierNom[joueur] = nil
	end

	return seance
end

return ForgeSeance
