--!strict
-- Champs facultatifs du profil arrivés avec les nouveaux systèmes : leur forme, leurs bornes et leur réparation.
-- Une seule règle par champ : `nettoyer` rend la version saine d'une valeur. DataSchema accepte un champ qui en
-- sort identique ; DataHealth le remplace sinon par cette version, sans toucher au reste du profil.
-- Une clé inconnue d'un serveur plus ancien, petite et lisible, est gardée.

local DecouvertesData = (require :: any)(
	if game ~= nil
		then (script :: any).Parent.Parent.data.DecouvertesData
		else "../data/DecouvertesData"
)

local M = {}

-- Bornes communes.
local TEXTE, CLE, LIBRE_ENTREES, LIBRE_NIVEAUX = 256, 64, 64, 3

type Regle = (value: any) -> any

local function fini(value: any): boolean
	return type(value) == "number" and value == value and math.abs(value) <= 2 ^ 53
end

local function nombre(value: any): any
	return if fini(value) then value else nil
end

local function entier(min: number, max: number): Regle
	return function(value: any): any
		if not fini(value) then
			return nil
		end
		return math.clamp(math.floor(value), min, max)
	end
end

local function texte(max: number): Regle
	return function(value: any): any
		return if type(value) == "string" and #value <= max then value else nil
	end
end

local function booleen(value: any): any
	return if type(value) == "boolean" then value else nil
end

local function vrai(value: any): any
	return if value then true else nil
end

-- Valeur de forme libre mais petite : scalaire, ou table peu profonde.
local function libre(value: any, niveau: number?): any
	local kind = type(value)
	if kind == "number" then
		return nombre(value)
	elseif kind == "string" then
		return if #value <= TEXTE then value else nil
	elseif kind == "boolean" then
		return value
	elseif kind ~= "table" or (niveau or 0) >= LIBRE_NIVEAUX then
		return nil
	end
	local out, n = {}, 0
	for key, child in value do
		local kept = libre(child, (niveau or 0) + 1)
		local okKey = (type(key) == "string" and #key <= CLE) or fini(key)
		if okKey and kept ~= nil and n < LIBRE_ENTREES then
			out[key] = kept
			n += 1
		end
	end
	return out
end

-- Table { [identifiant] = valeur } d'au plus `max` entrées (les premières dans l'ordre des identifiants).
local function carte(regle: Regle, max: number): Regle
	return function(value: any): any
		if type(value) ~= "table" then
			return nil
		end
		local cles = {}
		for key in value do
			if type(key) == "string" and #key <= CLE then
				table.insert(cles, key)
			end
		end
		table.sort(cles)
		local out, n = {}, 0
		for _, key in cles do
			local kept = regle(value[key])
			if kept ~= nil and n < max then
				out[key] = kept
				n += 1
			end
		end
		return out
	end
end

-- Liste numérotée de 1 à n ; en trop, les plus anciennes partent.
local function liste(regle: Regle, max: number): Regle
	return function(value: any): any
		if type(value) ~= "table" then
			return nil
		end
		local indices = {}
		for key in value do
			if type(key) == "number" then
				table.insert(indices, key)
			end
		end
		table.sort(indices)
		local out = {}
		for _, index in indices do
			local kept = regle(value[index])
			if kept ~= nil then
				table.insert(out, kept)
			end
		end
		while #out > max do
			table.remove(out, 1)
		end
		return out
	end
end

-- Table à champs connus. `defauts` : remis quand un champ manque ou est illisible (le code en a besoin).
local function fiche(champs: { [string]: Regle }, defauts: { [string]: () -> any }?): Regle
	local inconnu = carte(libre, 16)
	return function(value: any): any
		if type(value) ~= "table" then
			return nil
		end
		local reste = table.clone(value)
		local out: { [string]: any } = {}
		for key, regle in champs do
			if value[key] ~= nil then
				out[key] = regle(value[key])
			end
			reste[key] = nil
		end
		for key, kept in inconnu(reste) do
			out[key] = kept
		end
		for key, defaut in (defauts or {}) :: { [string]: () -> any } do
			if out[key] == nil then
				out[key] = defaut()
			end
		end
		return out
	end
end

local function zero(): number
	return 0
end
local function vide(): any
	return {}
end

local compteur = entier(0, 1000000000)
local date = entier(0, 2 ^ 53)

local feteGarde = fiche({
	possede = carte(vrai, 128),
	porte = texte(CLE),
	moments = carte(nombre, 64),
}, { possede = vide, moments = vide })

local fete = fiche({
	an = compteur,
	faits = carte(compteur, 32),
	paye = carte(booleen, 32),
	tout = booleen,
}, { an = zero, faits = vide, paye = vide })

-- Copie enregistrable d'une valeur illisible : rien n'est jeté, ce qui ne s'écrit pas devient un texte.
local function brut(value: any, niveau: number): any
	local kind = type(value)
	if kind == "string" or kind == "boolean" or (kind == "number" and fini(value)) then
		return value
	elseif kind ~= "table" or niveau >= 8 then
		return tostring(value)
	end
	local out = {}
	for key, child in value do
		local okKey = type(key) == "string" or fini(key)
		out[if okKey then key else tostring(key)] = brut(child, niveau + 1)
	end
	return out
end

local MARCHE_GENRES = {
	sell = true,
	buyOrder = true,
	buyNow = true,
	sellNow = true,
	cancel = true,
	sweep = true,
}

local function bienLisible(bundle: any): boolean
	if
		type(bundle) ~= "table"
		or type(bundle.goods) ~= "table"
		or type(bundle.details) ~= "table"
	then
		return false
	end
	local function quantite(n: any, min: number): boolean
		return fini(n) and n % 1 == 0 and n >= min
	end
	if not quantite(bundle.ecus, 0) then
		return false
	end
	for key, n in bundle.goods do
		if type(key) ~= "string" or #key > TEXTE or not quantite(n, 1) then
			return false
		end
	end
	for key, detail in bundle.details do
		if type(key) ~= "string" or type(detail) ~= "table" then
			return false
		end
	end
	return true
end

-- Envoi qu'on peut renvoyer au marché et ranger sans risque (logic/MarketOutbox). Il n'est jamais retouché.
local function envoiLisible(id: any, op: any): boolean
	if type(id) ~= "string" or type(op) ~= "table" or op.id ~= id then
		return false
	end
	local joueur = string.match(id, "^(.+):%d+$")
	return joueur ~= nil
		and op.player == joueur
		and MARCHE_GENRES[op.kind] == true
		and type(op.town) == "string"
		and #op.town <= CLE
		and fini(op.shard)
		and (op.itemKey == nil or type(op.itemKey) == "string")
		and (op.quantity == nil or fini(op.quantity))
		and (op.unitPrice == nil or fini(op.unitPrice))
		and (op.orderId == nil or type(op.orderId) == "string")
		and bienLisible(op.escrow)
end

local function numero(id: any): number
	return tonumber(string.match(tostring(id), ":(%d+)$")) or 0
end

-- Envois du marché en cours : ils portent des écus et des biens. Un envoi illisible passe tel quel dans `garde`
-- (ni renvoyé, ni rendu, ni effacé : il ne peut donc ni se perdre ni se doubler). Le numéro ne redescend jamais.
local function marketOutbox(value: any): any
	local etat: any = if type(value) == "table" then table.clone(value) else {}
	local garde: any = {}
	local function garder(cle: any, chose: any)
		local nom = tostring(cle)
		while garde[nom] ~= nil do
			nom ..= "+"
		end
		garde[nom] = brut(chose, 0)
	end
	if type(value) ~= "table" then
		garder("champ", value)
	end
	if type(etat.garde) == "table" then
		for cle, chose in etat.garde do
			garder(cle, chose)
		end
	elseif etat.garde ~= nil then
		garder("garde", etat.garde)
	end
	local ops, plusHaut = {}, 0
	if type(etat.ops) == "table" then
		for id, op in etat.ops do
			if envoiLisible(id, op) then
				ops[id] = op
			else
				garder(id, op)
			end
		end
	elseif etat.ops ~= nil then
		garder("ops", etat.ops)
	end
	for _, map in { ops, garde } do
		for id in map do
			plusHaut = math.max(plusHaut, numero(id))
		end
	end
	-- Numéro perdu : on saute loin devant, pour ne jamais reprendre un numéro que le marché a déjà vu.
	if not (fini(etat.seq) and etat.seq % 1 == 0 and etat.seq >= 0) then
		etat.seq = plusHaut + 1000000
	end
	etat.seq = math.max(etat.seq, plusHaut)
	etat.ops = ops
	etat.open = carte(vrai, 512)(etat.open) or {}
	etat.towns = carte(vrai, 128)(etat.towns) or {}
	etat.garde = if next(garde) ~= nil then garde else nil
	return etat
end

local RECORDS: { [string]: Regle } = {
	-- logic/BossDeMonde : { [apparition] = date déjà payée }.
	bossDeMonde = carte(nombre, 64),
	-- logic/MarcheInfos.
	marcheInfos = fiche({
		jour = compteur,
		achats = compteur,
		gains = compteur,
		infos = carte(libre, 16),
		vus = carte(libre, 64),
		vendus = carte(vrai, 256),
	}, { jour = zero, achats = zero, gains = zero, infos = vide, vus = vide, vendus = vide }),
	-- logic/Chambre : les meubles du carton sont des biens.
	chambre = fiche({
		carton = carte(entier(1, 1000), 128),
		style = entier(1, 100),
		jardin = compteur,
		-- Visites : droits d'un ami (1 à 3), mot de bienvenue, note de chaque visiteur.
		droits = carte(entier(1, 3), 64),
		mot = entier(0, 1000),
		notes = carte(
			fiche({ s = entier(1, 5), d = compteur }, {
				s = function()
					return 1
				end,
				d = zero,
			}),
			64
		),
	}, { carton = vide }),
	-- logic/QuetesRegions.
	sideQuests = fiche({
		active = carte(compteur, 64),
		done = carte(booleen, 500),
	}, { active = vide, done = vide }),
	-- logic/Courrier : journal de 30 lignes.
	courrier = fiche({
		n = date,
		lu = date,
		lignes = liste(function(value: any): any
			return if type(value) == "table" then libre(value) else nil
		end, 30),
		vus = carte(date, 64),
	}, { n = zero, lu = zero, lignes = vide, vus = vide }),
	-- logic/ExperienceMetiers.
	experienceMetiers = fiche({
		jour = compteur,
		faits = carte(compteur, 16),
		acheteurs = carte(vrai, 64),
		vendeurs = carte(vrai, 64),
		articles = carte(vrai, 64),
	}, { jour = zero, faits = vide, acheteurs = vide, vendeurs = vide, articles = vide }),
	-- logic/Eveil.
	eveil = fiche({
		essais = carte(
			fiche(
				{ kills = entier(0, 1000000), clears = entier(0, 1000000) },
				{ kills = zero, clears = zero }
			),
			32
		),
		voies = carte(texte(32), 32),
	}),
	-- logic/Decouvertes : { [lieu] = true }.
	decouvertes = carte(vrai, 256),
}

-- logic/Fetes et logic/FetesVie partagent le champ : `garde` à part, le reste par fête.
function RECORDS.fetes(value: any): any
	if type(value) ~= "table" then
		return nil
	end
	local autres = table.clone(value)
	autres.garde = nil
	local out = carte(fete, 32)(autres)
	if value.garde ~= nil then
		out.garde = feteGarde(value.garde)
	end
	return out
end

RECORDS.marketOutbox = marketOutbox

-- logic/ChefOeuvre : nombre de chefs-d'œuvre.
RECORDS.chefsOeuvre = function(value: any): any
	return if fini(value) and value >= 0 then math.floor(value) else nil
end

-- Champ entièrement illisible : la valeur qui ne redonne rien.
local SECOURS: { [string]: () -> any } = {
	decouvertes = function(): any
		local all = {}
		for _, lieu in DecouvertesData.lieux do
			all[lieu.id] = true
		end
		return all
	end,
	-- Le carton de départ n'est donné qu'à un champ absent.
	chambre = function(): any
		return { carton = {} }
	end,
	sideQuests = function(): any
		return { active = {}, done = {} }
	end,
}

M.CHAMPS = {}
for name in RECORDS do
	table.insert(M.CHAMPS, name)
end
table.sort(M.CHAMPS)

function M.nettoyer(name: string, value: any): any
	local out = RECORDS[name](value)
	if out == nil and SECOURS[name] ~= nil then
		return SECOURS[name]()
	end
	return out
end

local function pareil(a: any, b: any): boolean
	if type(a) ~= "table" or type(b) ~= "table" then
		return a == b
	end
	for key, child in a do
		if not pareil(child, b[key]) then
			return false
		end
	end
	for key in b do
		if a[key] == nil then
			return false
		end
	end
	return true
end

function M.sain(name: string, value: any): boolean
	return value == nil or pareil(M.nettoyer(name, value), value)
end

return M
