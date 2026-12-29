--!strict
-- Arbre de la marque : infini, calculé à la demande, identique pour tous les comptes.
-- Première partie : annexe A du guide, telle quelle (ne JAMAIS la modifier : elle déplacerait les nœuds achetés).
-- Seconde partie : couche écrite à la main (ArbreConstellations), règles d'achat, total des bonus.
-- Aucun Random du moteur : le hachage est écrit ici, donc il ne changera jamais avec une mise à jour de Roblox.

local Ecrit = require("../data/ArbreConstellations")
local ProgressionData = require("../data/ProgressionData")

local Arbre = {}

Arbre.VERSION = 1 -- figée : la changer déplacerait les nœuds déjà achetés
Arbre.SECTEURS = 12 -- branches autour de la marque
Arbre.VOIES = 3 -- nœuds côte à côte par branche et par anneau
Arbre.COUT = { mineur = 1, notable = 2, technique = 3, clef = 5 }

export type Noeud = {
	id: string,
	anneau: number,
	secteur: number,
	voie: number,
	genre: string,
	cout: number,
	stat: number,
	valeur: number,
}

local U32 = 4294967296
local function mul(a: number, b: number): number -- produit exact modulo 2^32
	local ah, al = a // 65536, a % 65536
	return ((ah * b % 65536) * 65536 + al * b) % U32
end
local function melange(h: number): number
	h = bit32.bxor(h, bit32.rshift(h, 16))
	h = mul(h, 0x85ebca6b)
	h = bit32.bxor(h, bit32.rshift(h, 13))
	h = mul(h, 0xc2b2ae35)
	return bit32.bxor(h, bit32.rshift(h, 16))
end
-- Nombre de 0 inclus à 1 exclu, propre à une place et à un usage.
local function tirage(anneau: number, secteur: number, voie: number, usage: number): number
	local h = Arbre.VERSION
	for _, v in { anneau, secteur, voie, usage } do
		h = melange((mul(h, 31) + v + 0x9e3779b9) % U32)
	end
	return h / U32
end

function Arbre.id(anneau: number, secteur: number, voie: number): string
	return `{anneau}.{secteur}.{voie}`
end

function Arbre.noeud(anneau: number, secteur: number, voie: number): Noeud
	local t = tirage(anneau, secteur, voie, 1)
	local genre = "mineur"
	if anneau % 25 == 0 and voie == 2 then
		genre = "clef" -- un grand choix tous les 25 anneaux
	elseif anneau >= 3 and t < 0.10 then
		genre = "technique" -- compétence, ou amélioration d'une compétence connue
	elseif t < 0.28 then
		genre = "notable"
	end
	-- Deux branches par statistique ; un nœud sur quatre porte une autre statistique, pour créer des carrefours.
	local stat = (secteur - 1) // 2 + 1
	if tirage(anneau, secteur, voie, 2) < 0.25 then
		stat = 1 + math.floor(tirage(anneau, secteur, voie, 3) * 6)
	end
	local cout = (Arbre.COUT :: any)[genre]
	-- 1 point de compétence = 1,5 point de stat. Technique et clef : la valeur est dans l'effet, pas dans la stat.
	local valeur = if genre == "technique" or genre == "clef" then 0 else 1.5 * cout
	return {
		id = Arbre.id(anneau, secteur, voie),
		anneau = anneau,
		secteur = secteur,
		voie = voie,
		genre = genre,
		cout = cout,
		stat = stat,
		valeur = valeur,
	}
end

-- Liens vers l'anneau précédent : toujours au moins un, donc rien n'est jamais isolé.
function Arbre.parents(anneau: number, secteur: number, voie: number): { string }
	if anneau <= 1 then
		return { "marque" }
	end
	local liste = { Arbre.id(anneau - 1, secteur, voie) }
	local t = tirage(anneau, secteur, voie, 4)
	if t < 0.45 then
		local v = voie + (if t < 0.225 then -1 else 1)
		if v >= 1 and v <= Arbre.VOIES then
			table.insert(liste, Arbre.id(anneau - 1, secteur, v))
		end
	end
	-- Pont entre deux branches voisines, tous les cinq anneaux.
	if anneau % 5 == 0 and voie == Arbre.VOIES then
		table.insert(liste, Arbre.id(anneau - 1, secteur % Arbre.SECTEURS + 1, 1))
	end
	return liste
end

---------------------------------------------------------------------------------------------------
-- Couche écrite à la main et règles.

-- Bornes de sûreté (données abîmées ou client malveillant), pas des règles de jeu.
Arbre.MAX_ANNEAU = 5000
Arbre.MAX_NOEUDS = 3000 -- un nœud coûte au moins 1 point, soit 1 niveau

-- Points de stat d'une technique (coût 3) : moins que 4,5, en attendant les vraies techniques.
local VALEUR_TECHNIQUE = 3

local LETTRES: { [string]: number } = { F = 1, A = 2, I = 3, E = 4, S = 5, C = 6 }
local GENRES: { [string]: string } = { m = "mineur", n = "notable", t = "technique" }

local NOMS: { string } = ProgressionData.stats.names

export type Fiche = {
	id: string,
	anneau: number,
	secteur: number,
	voie: number,
	genre: string,
	cout: number,
	stat: number, -- stat principale (indice dans ProgressionData.stats.names)
	effets: { [string]: number }, -- points de stat donnés (négatif : défaut d'une clef)
	constellation: string?, -- identifiant de la constellation écrite
	coeur: boolean, -- cœur d'une constellation
}

local function indiceStat(nom: string): number
	return table.find(NOMS, nom) :: number
end

-- Places des constellations : « anneau.secteur.voie » -> { id, stat, coeur }.
local places: { [string]: { id: string, stat: number, coeur: boolean } } = {}
for _, c in Ecrit.constellations do
	for _, membre in Ecrit.forme do
		local anneau, voie = c.anneau + membre[1], membre[2]
		places[Arbre.id(anneau, c.secteur, voie)] = {
			id = c.id,
			stat = indiceStat(c.stat),
			coeur = membre[1] == 1 and voie == 2,
		}
	end
end

-- Anneaux écrits à la main : « anneau.secteur.voie » -> { genre, stat }.
local ecrits: { [string]: { genre: string, stat: number } } = {}
for secteur, anneaux in Ecrit.branches do
	for anneau, ligne in anneaux do
		for voie, mot in string.split(ligne, " ") do
			local lettre = string.sub(mot, 2, 2)
			ecrits[Arbre.id(anneau, secteur, voie)] = {
				genre = GENRES[string.sub(mot, 1, 1)],
				stat = if lettre == "" then (secteur - 1) // 2 + 1 else LETTRES[lettre],
			}
		end
	end
end

-- Le nœud tel que le jeu le voit : écrit à la main, constellation, clef, sinon calcul.
function Arbre.fiche(anneau: number, secteur: number, voie: number): Fiche
	local calcul = Arbre.noeud(anneau, secteur, voie)
	local id = calcul.id
	local genre, stat = calcul.genre, calcul.stat
	local constellation: string?, coeur = nil :: string?, false
	local ecrit = ecrits[id]
	local place = places[id]
	if ecrit then
		genre, stat = ecrit.genre, ecrit.stat
	elseif place then
		genre = if place.coeur then "technique" else "notable"
		stat, constellation, coeur = place.stat, place.id, place.coeur
	end
	local cout = (Arbre.COUT :: any)[genre] :: number
	local effets: { [string]: number } = {}
	if genre == "clef" then
		local clef = Ecrit.clefs[secteur]
		stat = indiceStat(clef.bonus)
		effets[clef.bonus] = clef.gain
		effets[clef.malus] = -clef.perte
	elseif genre == "technique" then
		-- Cœur d'une constellation : la pleine valeur (c'est un but qu'on vise de loin).
		effets[NOMS[stat]] = if coeur then 1.5 * cout else VALEUR_TECHNIQUE
	else
		effets[NOMS[stat]] = 1.5 * cout
	end
	return {
		id = id,
		anneau = anneau,
		secteur = secteur,
		voie = voie,
		genre = genre,
		cout = cout,
		stat = stat,
		effets = effets,
		constellation = constellation,
		coeur = coeur,
	}
end

-- « 12.3.1 » -> 12, 3, 1. Refuse toute autre écriture (zéros en tête, espaces, hors bornes).
function Arbre.lireId(id: any): (number?, number?, number?)
	if type(id) ~= "string" or #id > 12 then
		return nil
	end
	local a, s, v = string.match(id, "^([1-9]%d*)%.([1-9]%d*)%.([1-9])$")
	if a == nil then
		return nil
	end
	local anneau, secteur, voie =
		tonumber(a) :: number, tonumber(s) :: number, tonumber(v) :: number
	if anneau > Arbre.MAX_ANNEAU or secteur > Arbre.SECTEURS or voie > Arbre.VOIES then
		return nil
	end
	return anneau, secteur, voie
end

-- Tous les nœuds reliés à celui-ci (un lien se prend dans les deux sens). "marque" n'est pas listée.
function Arbre.voisins(id: string): { string }
	local anneau, secteur, voie = Arbre.lireId(id)
	if anneau == nil or secteur == nil or voie == nil then
		return {}
	end
	local liste: { string } = {}
	for _, parent in Arbre.parents(anneau, secteur, voie) do
		if parent ~= "marque" then
			table.insert(liste, parent)
		end
	end
	local function enfant(s: number, v: number)
		if v >= 1 and v <= Arbre.VOIES and anneau < Arbre.MAX_ANNEAU then
			if table.find(Arbre.parents(anneau + 1, s, v), id) then
				table.insert(liste, Arbre.id(anneau + 1, s, v))
			end
		end
	end
	for v = voie - 1, voie + 1 do
		enfant(secteur, v)
	end
	if voie == 1 then
		enfant((secteur - 2) % Arbre.SECTEURS + 1, Arbre.VOIES) -- pont venu de la branche précédente
	end
	return liste
end

local function racine(id: string): boolean
	return string.sub(id, 1, 2) == "1."
end

-- Ensemble des identifiants valides et uniques d'une liste, même abîmée. Ne plante jamais.
function Arbre.ensemble(noeuds: any): { [string]: boolean }
	local set: { [string]: boolean } = {}
	if type(noeuds) ~= "table" then
		return set
	end
	local compte = 0
	for _, id in noeuds do
		compte += 1
		if compte > Arbre.MAX_NOEUDS then
			break
		end
		if Arbre.lireId(id) ~= nil then
			set[id] = true
		end
	end
	return set
end

-- Nœuds de l'ensemble reliés à la marque par des nœuds de l'ensemble.
local function relies(set: { [string]: boolean }): { [string]: boolean }
	local vus: { [string]: boolean } = {}
	local file: { string } = {}
	for id in set do
		if racine(id) then
			vus[id] = true
			table.insert(file, id)
		end
	end
	while #file > 0 do
		local id = table.remove(file) :: string
		for _, voisin in Arbre.voisins(id) do
			if set[voisin] and not vus[voisin] then
				vus[voisin] = true
				table.insert(file, voisin)
			end
		end
	end
	return vus
end

-- Un nœud est accessible s'il touche la marque ou un nœud acquis.
function Arbre.accessible(acquis: { [string]: boolean }, id: string): boolean
	if Arbre.lireId(id) == nil then
		return false
	end
	if racine(id) then
		return true
	end
	for _, voisin in Arbre.voisins(id) do
		if acquis[voisin] then
			return true
		end
	end
	return false
end

function Arbre.coutDe(id: string): number
	local anneau, secteur, voie = Arbre.lireId(id)
	if anneau == nil or secteur == nil or voie == nil then
		return 0
	end
	return Arbre.fiche(anneau, secteur, voie).cout
end

function Arbre.depenses(noeuds: any): number
	local total = 0
	for id in Arbre.ensemble(noeuds) do
		total += Arbre.coutDe(id)
	end
	return total
end

-- 1 point de compétence par niveau, le premier compris (guide §5.1 ; même règle que StatsAuto).
function Arbre.gagnes(niveau: number): number
	if type(niveau) ~= "number" or niveau ~= niveau or niveau < 1 then
		return 0
	end
	return math.min(math.floor(niveau), 1000000)
end

-- Points libres. Négatif : dette (niveaux perdus) ; aucun nœud n'est jamais arraché.
function Arbre.disponibles(niveau: number, noeuds: any): number
	return Arbre.gagnes(niveau) - Arbre.depenses(noeuds)
end

-- Bonus total de l'arbre, en points de stat. Les six stats sont toujours présentes.
function Arbre.totalStats(noeuds: { string }): { [string]: number }
	local total: { [string]: number } = {}
	for _, nom in NOMS do
		total[nom] = 0
	end
	for id in Arbre.ensemble(noeuds) do
		local anneau, secteur, voie = Arbre.lireId(id)
		local fiche = Arbre.fiche(anneau :: number, secteur :: number, voie :: number)
		for nom, points in fiche.effets do
			total[nom] += points
		end
	end
	return total
end

-- Liste saine : tableau dense d'identifiants connus, sans doublon, tous reliés à la marque.
-- Renvoie (vrai) ou (faux, raison).
function Arbre.valider(noeuds: any): (boolean, string?)
	if type(noeuds) ~= "table" then
		return false, "pas_une_liste"
	end
	local set: { [string]: boolean } = {}
	local compte = 0
	for cle, id in noeuds do
		compte += 1
		if compte > Arbre.MAX_NOEUDS then
			return false, "trop_de_noeuds"
		end
		if type(cle) ~= "number" or cle % 1 ~= 0 or cle < 1 then
			return false, "pas_une_liste"
		end
		if Arbre.lireId(id) == nil then
			return false, "identifiant_inconnu"
		end
		if set[id] then
			return false, "doublon"
		end
		set[id] = true
	end
	for index = 1, compte do
		if noeuds[index] == nil then
			return false, "pas_une_liste"
		end
	end
	local vus = relies(set)
	for id in set do
		if not vus[id] then
			return false, "noeud_isole"
		end
	end
	return true, nil
end

-- Répare une liste : garde, dans l'ordre, les identifiants connus, uniques et reliés à la marque.
-- `retire` (facultatif) enlève aussi tous les nœuds d'une branche (réinitialisation).
function Arbre.assainir(noeuds: any, retire: number?): { string }
	local set = Arbre.ensemble(noeuds)
	if retire ~= nil then
		for id in set do
			local _, secteur = Arbre.lireId(id)
			if secteur == retire then
				set[id] = nil
			end
		end
	end
	local vus = relies(set)
	local liste: { string } = {}
	if type(noeuds) ~= "table" then
		return liste
	end
	for _, id in noeuds do
		if vus[id] then
			table.insert(liste, id)
			vus[id] = nil
		end
	end
	return liste
end

-- Raisons : "inconnu", "deja", "plein", "pas_relie", "points".
function Arbre.peutAcheter(niveau: number, noeuds: { string }, id: any): (boolean, string?)
	if Arbre.lireId(id) == nil then
		return false, "inconnu"
	end
	local acquis = Arbre.ensemble(noeuds)
	if acquis[id] then
		return false, "deja"
	end
	if #noeuds >= Arbre.MAX_NOEUDS then
		return false, "plein"
	end
	if not Arbre.accessible(acquis, id) then
		return false, "pas_relie"
	end
	if Arbre.disponibles(niveau, noeuds) < Arbre.coutDe(id) then
		return false, "points"
	end
	return true, nil
end

---------------------------------------------------------------------------------------------------
-- Écritures sur le profil (appelées par le serveur seulement). Rien n'est modifié en cas de refus.

export type Profil = {
	level: number,
	ecus: number,
	arbre: { noeuds: { string } }?,
}

-- Achète un nœud. Raisons en plus de `peutAcheter` : "indisponible".
function Arbre.acheter(profil: Profil, id: any): (boolean, string?)
	local arbre = profil.arbre
	if arbre == nil or type(arbre.noeuds) ~= "table" then
		return false, "indisponible"
	end
	local ok, raison = Arbre.peutAcheter(profil.level, arbre.noeuds, id)
	if not ok then
		return false, raison
	end
	table.insert(arbre.noeuds, id)
	return true, nil
end

-- Rend les points d'une branche (`secteur` de 1 à 12) ou de tout l'arbre (0), contre `prix` écus. Les nœuds qui
-- ne tenaient à la marque que par la branche rendue sont rendus aussi. Renvoie (succès, raison, nœuds rendus).
-- Raisons : "indisponible", "inconnu", "rien", "ecus".
function Arbre.reinitialiser(profil: Profil, secteur: any, prix: number): (boolean, string?, number)
	local arbre = profil.arbre
	if arbre == nil or type(arbre.noeuds) ~= "table" then
		return false, "indisponible", 0
	end
	if type(secteur) ~= "number" or secteur % 1 ~= 0 or secteur < 0 or secteur > Arbre.SECTEURS then
		return false, "inconnu", 0
	end
	local restant = if secteur == 0 then {} else Arbre.assainir(arbre.noeuds, secteur)
	local rendus = #arbre.noeuds - #restant
	if rendus <= 0 then
		return false, "rien", 0
	end
	if not (profil.ecus >= prix) then
		return false, "ecus", 0
	end
	profil.ecus -= prix
	arbre.noeuds = restant
	return true, nil, rendus
end

return Arbre
