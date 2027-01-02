--!strict
-- Étage de guilde : la disposition vit dans le document de la guilde (« g/<id> », GuildeJoueursService), champ
-- `etage` = { plan = texte HousePlan, box = { [meuble] = nombre } }. Logique pure.
--
-- `apply` est la fonction donnée à UpdateAsync : droits, place, carton et paiement sont jugés sur le document FRAIS
-- et écrits d'un seul geste. Deux serveurs ne peuvent donc ni perdre ni dédoubler un meuble ou un écu, et un
-- renvoi après une réponse perdue est refusé (la case est prise, ou le meuble n'y est plus).
--
-- Paiement : toujours le coffre de la guilde. Faire payer le profil du joueur demanderait deux écritures (profil
-- puis guilde) et un journal d'intentions ; ici une seule suffit. Les joueurs alimentent le coffre comme avant.
-- Le carton sert avant d'acheter : les achats sont donc bornés par les limites de HouseData.

local function sibling(folder: string, name: string): any
	if script ~= nil then
		return (require :: any)((script :: any).Parent.Parent[folder][name])
	end
	return (require :: any)("../" .. folder .. "/" .. name)
end

local EtageData = sibling("data", "EtageData")
local HouseData = sibling("data", "HouseData")
local SocialConfig = sibling("data", "SocialConfig")
local HousePlan = sibling("logic", "HousePlan")
local GuildeData = sibling("data", "GuildeJoueursData")
local DataSchema = sibling("logic", "DataSchema")

export type Action = {
	kind: string, -- "place" | "remove" | "refund"
	id: string,
	x: number?,
	z: number?,
	rot: number?,
}

type Layout = { tier: number, items: { any } }

local Etage = {}

local byId: { [string]: any } = {}
for _, def in HouseData.items do
	byId[def.id] = def
end

-- Les motifs de HousePlan sont en français : la page les traduit à partir de ces codes.
local REASONS = {
	{ "hors de la pièce", "dehors" },
	{ "emplacement occupé", "occupe" },
	{ "porte", "porte" },
	{ "contre un mur", "mur" },
	{ "limite atteinte", "limite" },
	{ "maison pleine", "complet" },
	{ "inaccessible", "chemin" },
}

function Etage.code(reason: string?): string
	for _, pair in REASONS do
		if reason ~= nil and string.find(reason, pair[1], 1, true) ~= nil then
			return pair[2]
		end
	end
	return "generique"
end

local function copy(value: any): any
	if type(value) ~= "table" then
		return value
	end
	local result: { [any]: any } = {}
	for k, v in value :: { [any]: any } do
		result[k] = copy(v)
	end
	return result
end

-- Rang du joueur dans le document, nil s'il n'est pas membre (ou guilde dissoute).
function Etage.rank(doc: any, userId: number): string?
	if type(doc) ~= "table" or doc.dead or type(doc.members) ~= "table" then
		return nil
	end
	local member = doc.members[tostring(userId)]
	return if member ~= nil then member.rank else nil
end

function Etage.rights(doc: any, userId: number): any
	return EtageData.rights[Etage.rank(doc, userId) or "recrue"] or EtageData.rights.recrue
end

-- Disposition et carton écrits dans le document. Plan nil : illisible, on n'y touchera pas.
function Etage.read(doc: any): (Layout?, { [string]: number }, string)
	local stored = if type(doc) == "table" then doc.etage else nil
	local text = if type(stored) == "table" and type(stored.plan) == "string"
		then stored.plan
		else tostring(EtageData.tier)
	local box: { [string]: number } = {}
	if type(stored) == "table" and type(stored.box) == "table" then
		for id, count in stored.box do
			if type(count) == "number" and count >= 1 then
				box[id] = math.floor(count)
			end
		end
	end
	return (HousePlan.decode(text)), box, text
end

-- Vrai si l'emprise recouvre un repère fixe.
local function onFixture(x: number, z: number, w: number, d: number): boolean
	for _, fixture in EtageData.fixtures do
		if
			x < fixture.x + fixture.w
			and fixture.x < x + w
			and z < fixture.z + fixture.d
			and fixture.z < z + d
		then
			return true
		end
	end
	return false
end

-- La pose est-elle géométriquement possible ? (Sert aussi à la page, pour le fantôme vert ou rouge.)
function Etage.fit(
	layout: Layout,
	id: string,
	x: number,
	z: number,
	rot: number
): (Layout?, string?)
	if #layout.items >= EtageData.maxItems then
		return nil, "complet"
	end
	local after, reason = HousePlan.place(layout, id, { x = x, z = z }, rot)
	if after == nil then
		return nil, Etage.code(reason)
	end
	local w, d = HousePlan.footprint(id, rot)
	if onFixture(x, z, w :: number, d :: number) then
		return nil, "occupe"
	end
	return after, nil
end

local function bankKey(material: string): string
	-- logic/Guild range les objets sous « item:<clé> » ; la clé d'un matériau est « material:<id> ».
	return "item:material:" .. material
end

-- Matériaux du coffre, par identifiant.
function Etage.materials(doc: any): { [string]: number }
	local result: { [string]: number } = {}
	for key, count in (doc.bank or {}) :: { [string]: number } do
		local id = string.match(key, "^item:material:(.+)$")
		if id ~= nil then
			result[id] = count
		end
	end
	return result
end

-- Vrai si le coffre peut payer ce meuble.
function Etage.affordable(ecus: number, materials: { [string]: number }, id: string): boolean
	local def = byId[id]
	if def == nil or ecus < def.cost.ecus then
		return false
	end
	for _, need in def.cost.materials do
		if (materials[need.id] or 0) < need.count then
			return false
		end
	end
	return true
end

local function journal(doc: any, userId: number, kind: string, detail: string, now: number)
	doc.journal = doc.journal or {}
	table.insert(doc.journal, { at = now, actorId = userId, kind = kind, detail = detail })
	while #doc.journal > SocialConfig.guild.journalMaxEntries do
		table.remove(doc.journal, 1)
	end
end

-- Vrai s'il reste un meuble posé ou au carton (un plan illisible compte : on ne le jette pas).
function Etage.furnished(doc: any): boolean
	if type(doc) ~= "table" or type(doc.etage) ~= "table" then
		return false
	end
	local layout, box = Etage.read(doc)
	return layout == nil or #layout.items > 0 or next(box) ~= nil
end

-- Renvoie (document à écrire, nil) ou (nil, code de refus). Ne modifie jamais `raw` ; peut être rappelée.
function Etage.apply(raw: any, userId: number, action: Action, now: number): (any, string?)
	if type(raw) ~= "table" or raw.members == nil or raw.dead then
		return nil, "dissoute"
	end
	if Etage.rank(raw, userId) == nil then
		return nil, "pas_membre"
	end
	local rights = Etage.rights(raw, userId)
	local layout, box = Etage.read(raw)
	if layout == nil then
		return nil, "illisible"
	end
	local doc = copy(raw)
	if action.kind == "place" then
		if not rights.place then
			return nil, "rang"
		end
		local id = action.id
		local stored = box[id] or 0
		if byId[id] == nil or (stored == 0 and EtageData.models[id] == nil) then
			return nil, "inconnu"
		end
		local after, reason =
			Etage.fit(layout, id, action.x :: number, action.z :: number, action.rot or 0)
		if after == nil then
			return nil, reason
		end
		if stored > 0 then
			local left: any = if stored > 1 then stored - 1 else nil
			box[id] = left
			journal(doc, userId, "etage_pose", id, now)
		else
			if not rights.buy then
				return nil, "rang_achat"
			end
			local bank = doc.bank or {}
			if not Etage.affordable(bank.ecus or 0, Etage.materials(doc), id) then
				return nil, "coffre"
			end
			local cost = byId[id].cost
			local function spend(key: string, amount: number)
				if amount > 0 then
					local left: any = bank[key] - amount
					bank[key] = if left > 0 then left else nil
				end
			end
			spend("ecus", cost.ecus)
			for _, need in cost.materials do
				spend(bankKey(need.id), need.count)
			end
			doc.bank = bank
			journal(doc, userId, "etage_achat", id, now)
		end
		doc.etage = { plan = HousePlan.encode(after), box = box }
		return doc, nil
	elseif action.kind == "remove" then
		if not rights.remove then
			return nil, "rang"
		end
		-- Désigné par le meuble et sa case (uniques), jamais par un rang qui change d'un serveur à l'autre.
		for index, item in layout.items do
			if item.id == action.id and item.x == action.x and item.z == action.z then
				local after = HousePlan.remove(layout, index) :: Layout
				box[item.id] = (box[item.id] or 0) + 1
				doc.etage = { plan = HousePlan.encode(after), box = box }
				journal(doc, userId, "etage_retrait", item.id, now)
				return doc, nil
			end
		end
		return nil, "introuvable"
	elseif action.kind == "refund" then
		-- Un meuble du carton redevient écus et matériaux au coffre : exactement son coût, donc rien n'est créé.
		if not rights.buy then
			return nil, "rang"
		end
		local id = action.id
		local stored = box[id] or 0
		if byId[id] == nil or stored == 0 then
			return nil, "introuvable"
		end
		local bank = doc.bank or {}
		local cost = byId[id].cost
		local function give(key: string, amount: number)
			if amount > 0 then
				bank[key] = (bank[key] or 0) + amount
			end
		end
		give("ecus", cost.ecus)
		for _, need in cost.materials do
			give(bankKey(need.id), need.count)
		end
		local used = 0
		for _ in bank do
			used += 1
		end
		if used > GuildeData.bankSlots or (bank.ecus or 0) > DataSchema.LIMITS.counter then
			return nil, "coffre_plein"
		end
		local left: any = if stored > 1 then stored - 1 else nil
		box[id] = left
		doc.bank = bank
		doc.etage = { plan = HousePlan.encode(layout), box = box }
		journal(doc, userId, "etage_rendu", id, now)
		return doc, nil
	end
	return nil, "generique"
end

return Etage
