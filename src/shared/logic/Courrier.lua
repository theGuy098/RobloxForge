--!strict
-- Courrier : ce qui s'est passé sans le joueur. Logique pure, en lecture : rien ici ne donne d'argent ni d'objet.
--   * journal du profil `data.courrier` : 30 lignes au plus, numérotées ; `lu` = dernier numéro montré ;
--   * journal d'un document partagé (`doc.courrier`), ajouté APRÈS la fonction d'UpdateAsync existante, par simple
--     comparaison avant / après : les échanges ne changent pas, et une opération rejouée n'ajoute rien ;
--   * ce qui attend d'être récupéré, calculé à partir des dépôts que les services gardent déjà.

local BoutiqueLouee = require("./BoutiqueLouee")
local Encheres = require("./Encheres")

export type Ligne = {
	n: number,
	at: number,
	genre: string, -- "vente" | "commande" | "guilde"
	lieu: string, -- "halles" | "etal" | "contrat" | "encheres" | "guilde"
	ville: string?,
	objet: string?, -- clé « genre:identifiant » ; absente pour un dépôt d'écus
	detail: any, -- de quoi nommer un objet unique
	q: number?,
	ecus: number?,
	qui: string?, -- membre de la guilde
	par: string?, -- identifiant de l'auteur, pour ne pas lui montrer son propre geste
}
export type Bloc = { n: number, at: number, lignes: { Ligne } }
export type Etat = { n: number, lu: number, lignes: { Ligne }, vus: { [string]: number } }
export type Attente = { lieu: string, ville: string, ecus: number, objets: number }

local Courrier = {}

Courrier.LIGNES = 30
-- Document partagé : destinataires gardés au plus, et âge au-delà duquel un journal s'efface (s).
Courrier.DESTINATAIRES = 200
Courrier.AGE = 30 * 86400
-- Sources suivies par un profil (villes et guildes passées).
Courrier.SOURCES = 64
Courrier.GUILDE = "guilde"

local function entier(value: any): number
	return if type(value) == "number" and value == value then math.floor(value) else 0
end

-- Seulement ce qu'il faut pour nommer un objet.
function Courrier.detail(detail: any): any
	if type(detail) ~= "table" then
		return nil
	end
	local court = {
		defId = detail.defId,
		itemLevel = detail.itemLevel,
		givenName = detail.givenName,
		classId = detail.classId,
	}
	return if next(court) ~= nil then court else nil
end

local function borner(lignes: { Ligne })
	while #lignes > Courrier.LIGNES do
		table.remove(lignes, 1)
	end
end

-- ---- Profil -------------------------------------------------------------------------------------

function Courrier.etat(data: any): Etat
	local etat = data.courrier
	if type(etat) ~= "table" then
		etat = {}
		data.courrier = etat
	end
	etat.n = entier(etat.n)
	etat.lu = entier(etat.lu)
	etat.lignes = if type(etat.lignes) == "table" then etat.lignes else {}
	etat.vus = if type(etat.vus) == "table" then etat.vus else {}
	return etat
end

function Courrier.ajouter(data: any, ligne: any)
	local etat = Courrier.etat(data)
	etat.n += 1
	local copie = table.clone(ligne)
	copie.n = etat.n
	table.insert(etat.lignes, copie)
	borner(etat.lignes)
end

-- Recopie dans le profil les lignes du journal partagé `bloc` pas encore vues. `garder` filtre (guilde).
-- Relire la même source n'ajoute rien. Renvoie le nombre de lignes neuves.
function Courrier.relever(
	data: any,
	source: string,
	bloc: any,
	garder: ((ligne: Ligne) -> boolean)?
): number
	if type(bloc) ~= "table" or type(bloc.lignes) ~= "table" then
		return 0
	end
	local etat = Courrier.etat(data)
	local vu = entier(etat.vus[source])
	if entier(bloc.n) <= vu then
		return 0
	end
	local neuves = 0
	for _, ligne in bloc.lignes do
		if entier(ligne.n) > vu and (garder == nil or garder(ligne)) then
			Courrier.ajouter(data, ligne)
			neuves += 1
		end
	end
	if etat.vus[source] == nil then
		local nombre, ancienne, plusVieux = 0, nil :: string?, math.huge
		for autre, n in etat.vus do
			nombre += 1
			if n < plusVieux then
				ancienne, plusVieux = autre, n
			end
		end
		if nombre >= Courrier.SOURCES and ancienne ~= nil then
			etat.vus[ancienne] = nil
		end
	end
	etat.vus[source] = entier(bloc.n)
	return neuves
end

function Courrier.nonLus(data: any): number
	local etat = data.courrier
	if type(etat) ~= "table" then
		return 0
	end
	local nombre = 0
	for _, ligne in etat.lignes or {} do
		if ligne.n > entier(etat.lu) then
			nombre += 1
		end
	end
	return nombre
end

-- La page a montré les lignes jusqu'à `n`. Rejouer la demande ne change rien ; on ne recule jamais.
function Courrier.marquerLu(data: any, n: number)
	local etat = Courrier.etat(data)
	etat.lu = math.clamp(entier(n), etat.lu, etat.n)
end

-- ---- Journal d'un document partagé --------------------------------------------------------------

-- Ajoute une ligne pour `cle` (joueur, ou Courrier.GUILDE). Les numéros partent de l'heure : un journal effacé puis
-- recréé ne réutilise jamais un numéro déjà vu.
function Courrier.noter(doc: any, cle: string, ligne: any, now: number)
	local journaux = doc.courrier
	if type(journaux) ~= "table" then
		journaux = {}
		doc.courrier = journaux
	end
	local nombre, ancien, plusVieux = 0, nil :: string?, math.huge
	for autre, bloc in journaux do
		if now - bloc.at > Courrier.AGE then
			journaux[autre] = nil
		else
			nombre += 1
			if bloc.at < plusVieux then
				ancien, plusVieux = autre, bloc.at
			end
		end
	end
	local bloc = journaux[cle]
	if bloc == nil then
		if nombre >= Courrier.DESTINATAIRES and ancien ~= nil then
			journaux[ancien] = nil
		end
		bloc = { n = 0, at = now, lignes = {} }
		journaux[cle] = bloc
	end
	bloc.n = math.max(bloc.n + 1, math.floor(now) * 1000)
	bloc.at = now
	local copie = table.clone(ligne)
	copie.n = bloc.n
	copie.at = now
	table.insert(bloc.lignes, copie)
	borner(bloc.lignes)
end

export type Note = { pour: string, ligne: any }

-- Enveloppe la fonction donnée à UpdateAsync. Une erreur du journal ne touche jamais à l'échange.
function Courrier.envelopper(
	transform: (raw: any) -> any,
	comparer: (avant: any, apres: any) -> { Note },
	now: () -> number
): (raw: any) -> any
	return function(raw: any): any
		local apres = transform(raw)
		if apres ~= nil then
			pcall(function()
				for _, note in comparer(raw, apres) do
					Courrier.noter(apres, note.pour, note.ligne, now())
				end
			end)
		end
		return apres
	end
end

-- Lots d'étal achetés par un autre que leur propriétaire : le stock a baissé sans qu'il y soit pour rien.
function Courrier.ventesEtal(
	avant: any,
	apres: any,
	acteur: string,
	ville: string,
	now: number
): { Note }
	local notes: { Note } = {}
	if type(avant) ~= "table" then
		return notes
	end
	for id, etal in avant.stalls or {} do
		local reste = apres.stalls[id]
		if etal.owner == acteur or etal.paidUntil <= now then
			continue
		end
		if reste == nil or reste.owner ~= etal.owner then
			continue
		end
		for _, lot in etal.listings do
			local restant = 0
			for _, autre in reste.listings do
				if autre.id == lot.id then
					restant = autre.quantity
				end
			end
			local vendu = lot.quantity - restant
			if vendu > 0 then
				local total = vendu * lot.unitPrice
				table.insert(notes, {
					pour = etal.owner,
					ligne = {
						genre = "vente",
						lieu = "etal",
						ville = ville,
						objet = lot.itemKey,
						detail = Courrier.detail(lot.detail),
						q = vendu,
						ecus = total - BoutiqueLouee.saleTax(total, etal.vip),
					},
				})
			end
		end
	end
	return notes
end

-- Commandes remplies par un autre que leur auteur. Un contrat échu (remboursé) ne compte pas.
function Courrier.commandesRemplies(
	avant: any,
	apres: any,
	acteur: string,
	ville: string,
	now: number
): { Note }
	local notes: { Note } = {}
	if type(avant) ~= "table" then
		return notes
	end
	for id, contrat in avant.contracts or {} do
		if contrat.owner == acteur or contrat.expiresAt <= now then
			continue
		end
		local reste = apres.contracts[id]
		local livre = contrat.remaining - (if reste then reste.remaining else 0)
		if livre > 0 then
			local want = contrat.want
			local genre = if want.kind == "item" then "famille" else want.kind
			table.insert(notes, {
				pour = contrat.owner,
				ligne = {
					genre = "commande",
					lieu = "contrat",
					ville = ville,
					objet = genre .. ":" .. want.id,
					q = livre,
				},
			})
		end
	end
	return notes
end

-- Enchères finies avec une mise : le vendeur est payé, le gagnant a son objet. Les deux sont prévenus, même celui dont
-- le geste a clos le lot. Un lot annulé ou sans mise n'écrit rien (il attend simplement au dépôt).
function Courrier.encheresFinies(avant: any, apres: any, ville: string): { Note }
	local notes: { Note } = {}
	if type(avant) ~= "table" then
		return notes
	end
	for id, lot in avant.lots or {} do
		if apres.lots[id] ~= nil or lot.bidder == nil then
			continue
		end
		local commun = {
			lieu = "encheres",
			ville = ville,
			objet = lot.itemKey,
			detail = Courrier.detail(lot.detail),
			q = lot.quantity,
		}
		local vente: any = table.clone(commun)
		vente.genre = "vente"
		vente.ecus = lot.bid - Encheres.saleTax(lot.bid, lot.vip)
		table.insert(notes, { pour = lot.owner, ligne = vente })
		local gain: any = table.clone(commun)
		gain.genre = "commande"
		table.insert(notes, { pour = lot.bidder, ligne = gain })
	end
	return notes
end

-- Dépôt au coffre de guilde qui vient d'être accepté (logic/GuildeJoueurs.apply a rendu un document et « ok »).
function Courrier.depotGuilde(op: any, auteur: string, nom: string): any
	return {
		genre = "guilde",
		lieu = "guilde",
		objet = op.itemKey,
		detail = Courrier.detail(op.detail),
		q = op.quantity,
		ecus = op.ecus,
		qui = nom,
		par = auteur,
	}
end

-- ---- Halles -------------------------------------------------------------------------------------

-- Les ordres exécutés d'un autre joueur : sa vente, ou sa commande d'achat remplie.
function Courrier.ventesHalles(
	fills: { any },
	acteur: string,
	ville: string,
	detail: any,
	now: number
): { Note }
	local notes: { Note } = {}
	for _, fill in fills do
		local commun = {
			lieu = "halles",
			ville = ville,
			objet = fill.itemKey,
			detail = Courrier.detail(detail),
			q = fill.quantity,
			at = now,
		}
		if fill.sellerId ~= acteur then
			local ligne: any = table.clone(commun)
			ligne.genre = "vente"
			ligne.ecus = fill.quantity * fill.unitPrice - fill.tax
			table.insert(notes, { pour = fill.sellerId, ligne = ligne })
		end
		if fill.buyerId ~= acteur then
			local ligne: any = table.clone(commun)
			ligne.genre = "commande"
			table.insert(notes, { pour = fill.buyerId, ligne = ligne })
		end
	end
	return notes
end

-- ---- Ce qui attend ------------------------------------------------------------------------------

-- `halles` : ville -> { ecus, goods }. Rien n'est modifié.
function Courrier.attente(data: any, halles: { [string]: any }?): { Attente }
	local liste: { Attente } = {}
	local function voir(lieu: string, depots: any)
		if type(depots) ~= "table" then
			return
		end
		for ville, depot in depots do
			local objets = 0
			for _, nombre in depot.goods or {} do
				objets += nombre
			end
			local ecus = entier(depot.ecus)
			if ecus > 0 or objets > 0 then
				table.insert(liste, { lieu = lieu, ville = ville, ecus = ecus, objets = objets })
			end
		end
	end
	voir("halles", halles or data.market)
	voir("etal", data.boutiques and data.boutiques.depot)
	voir("contrat", data.contratsJoueurs and data.contratsJoueurs.depot)
	voir("encheres", data.encheres and data.encheres.depot)
	table.sort(liste, function(a: Attente, b: Attente): boolean
		if a.lieu ~= b.lieu then
			return a.lieu < b.lieu
		end
		return a.ville < b.ville
	end)
	return liste
end

return Courrier
