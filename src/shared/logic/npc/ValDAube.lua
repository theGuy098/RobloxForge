--!strict
-- Habitants du Val d'Aube : journées, présence et budget téléphone (logique pure, aucune API Roblox).
--
-- Principe : personne n'est calculé « à chaque image ». Au premier appel (`prepare`), chaque journée est compilée en
-- 48 demi-heures (lieu + activité) pour trois sortes de jour (normal, pluie, fete) ; ensuite
--   - où est un habitant à telle heure : une lecture de tableau (`lieuAt`), sans boucle ;
--   - qui est dans tel lieu à telle heure : une lecture d'un index construit une fois (`presents`) ;
--   - quels habitants animer près du joueur : `Budget.assign`, qui ne trie que les candidats proches.
-- Le serveur et chaque client lisent la même heure du jeu (Lighting.ClockTime) et obtiennent le même résultat.
-- Les positions sont des NOMS de lieux (NpcValDAubeLieux) ; `pointOf` les traduit en point du monde, d'après les points
-- nommés de `pose` si on les lui donne, sinon d'après la zone du lieu.

-- Chargement d'un module voisin, dans Roblox comme dans les tests Lune.
local function load(group: string, name: string): any
	if game ~= nil then
		return (require :: any)((script :: any).Parent.Parent.Parent[group][name])
	end
	return (require :: any)("../../" .. group .. "/" .. name)
end

local Seeded = load("logic", "Seeded")
local Data = load("data", "NpcValDAube")
local Lieux = load("data", "NpcValDAubeLieux")

local ValDAube = {}

export type Jour = "normal" | "pluie" | "fete"
export type Compiled = { places: { string }, acts: { string } }

local SLOTS = 48
local SLOT_MINUTES = 30
local KINDS: { Jour } = { "normal", "pluie", "fete" }

ValDAube.slots = SLOTS
ValDAube.data = Data
ValDAube.lieux = Lieux
ValDAube.habitants = Data.habitants
ValDAube.kinds = KINDS

local byId: { [string]: any } = {}
local byCle: { [string]: any } = {}
for _, habitant in Data.habitants do
	byId[habitant.id] = habitant
	byCle[habitant.cle] = habitant
end
ValDAube.byId = byId
ValDAube.byCle = byCle

-- Jour à vivre : la fête prime sur la pluie.
function ValDAube.jourKind(raining: boolean, fete: boolean): Jour
	if fete then
		return "fete"
	end
	return if raining then "pluie" else "normal"
end

-- Demi-heure du jour (1 à 48) pour une heure du jeu (0 à 24, Lighting.ClockTime) ; une valeur invalide donne minuit.
function ValDAube.slotOf(clockTime: number): number
	if clockTime ~= clockTime or clockTime == math.huge or clockTime == -math.huge then
		return 1
	end
	return math.floor((clockTime % 24) * 60 / SLOT_MINUTES) % SLOTS + 1
end

local function minutesOf(text: string): number
	local h, m = string.match(text, "^(%d%d):(%d%d)$")
	assert(h ~= nil and m ~= nil, "heure invalide : " .. text)
	return tonumber(h) :: number * 60 + tonumber(m) :: number
end

local function lieuOf(id: string): any
	return Lieux.lieux[id]
end

-- Rôle (« @maison ») remplacé par le lieu de l'habitant.
local function resolve(habitant: any, role: string): string
	if string.sub(role, 1, 1) ~= "@" then
		return role
	end
	local key = string.sub(role, 2)
	if key == "maison" then
		return habitant.maison
	elseif key == "travail" then
		return habitant.travail
	elseif key == "midi" then
		return habitant.midi or habitant.maison
	elseif key == "soir" then
		return habitant.soir or "auberge_salle"
	elseif key == "abri" then
		return habitant.abri or habitant.maison
	end
	error("rôle inconnu : " .. role)
end

local function expand(entries: { { string } }, habitant: any): Compiled
	local places: { string } = table.create(SLOTS, "")
	local acts: { string } = table.create(SLOTS, "")
	local at = 1
	for slot = 1, SLOTS do
		local minute = (slot - 1) * SLOT_MINUTES
		while entries[at + 1] ~= nil and minutesOf(entries[at + 1][1]) <= minute do
			at += 1
		end
		places[slot] = resolve(habitant, entries[at][2])
		acts[slot] = entries[at][3]
	end
	return { places = places, acts = acts }
end

-- Mise à l'abri sous la pluie d'une journée dérivée : dehors et à découvert, on rentre ou on se met sous la halle.
local WORKING = { travailler = true, vendre = true }
local IDLE = { flaner = true, veiller = true, jouer = true, preparer = true, celebrer = true }
local function shelter(habitant: any, compiled: Compiled)
	if habitant.aimeLaPluie then
		return
	end
	local home = habitant.abri or habitant.maison
	for slot = 1, SLOTS do
		local lieu = lieuOf(compiled.places[slot])
		if not lieu.indoors and not lieu.abri then
			local act = compiled.acts[slot]
			if WORKING[act] then
				compiled.places[slot] = home
				compiled.acts[slot] = if lieuOf(home).travail then "travailler" else "bricoler"
			elseif IDLE[act] then
				compiled.places[slot] = "halle_marche"
				compiled.acts[slot] = "veiller"
			end
		end
	end
end

local compiled: { [string]: { [string]: Compiled } } = {}
local prepared = false

local function compile(habitant: any, kind: Jour): Compiled
	local template = Lieux.gabarits[habitant.gabarit]
	local entries: { { string } }
	local derived = false
	if kind == "fete" then
		entries = Lieux.fetes[habitant.fete]
	elseif kind == "pluie" and template.pluie ~= nil then
		entries = template.pluie
	else
		entries = template.normal
		derived = kind == "pluie"
	end
	local day = expand(entries, habitant)
	for _, touche in habitant.touches or {} do
		if table.find(touche.jours, kind) ~= nil then
			local from, to = minutesOf(touche.de) / SLOT_MINUTES, 0
			to = if touche.a == "24:00" then SLOTS else minutesOf(touche.a) / SLOT_MINUTES
			for slot = from + 1, to do
				day.places[slot] = touche.lieu
				day.acts[slot] = touche.act
			end
		end
	end
	if derived then
		shelter(habitant, day)
	end
	return day
end

-- Compile toutes les journées. Appelée une fois (au démarrage du service ou au premier appel).
function ValDAube.prepare()
	if prepared then
		return
	end
	prepared = true
	for _, habitant in Data.habitants do
		local perKind: { [string]: Compiled } = {}
		for _, kind in KINDS do
			perKind[kind] = compile(habitant, kind :: Jour)
		end
		compiled[habitant.id] = perKind
	end
end

-- Journée compilée d'un habitant (tableaux de 48 : lieux et activités). nil si l'habitant est inconnu.
function ValDAube.day(id: string, kind: Jour): Compiled?
	ValDAube.prepare()
	local perKind = compiled[id]
	return if perKind ~= nil then perKind[kind] else nil
end

-- Où est l'habitant, et que fait-il ? Une lecture de tableau.
function ValDAube.lieuAt(id: string, clockTime: number, kind: Jour): (string?, string?)
	local day = ValDAube.day(id, kind)
	if day == nil then
		return nil, nil
	end
	local slot = ValDAube.slotOf(clockTime)
	return day.places[slot], day.acts[slot]
end

-- Index lieu -> habitants, par jour et demi-heure ; construit une fois, à la demande.
local index: { [string]: { { [string]: { string } } } } = {}
local function indexOf(kind: Jour): { { [string]: { string } } }
	local built = index[kind]
	if built ~= nil then
		return built
	end
	ValDAube.prepare()
	built = {}
	for slot = 1, SLOTS do
		built[slot] = {}
	end
	for _, habitant in Data.habitants do
		local day = compiled[habitant.id][kind]
		for slot = 1, SLOTS do
			local lieu = day.places[slot]
			local list = built[slot][lieu]
			if list == nil then
				list = {}
				built[slot][lieu] = list
			end
			table.insert(list, habitant.id)
		end
	end
	index[kind] = built
	return built
end

-- Habitants présents dans un lieu à cette heure (liste en lecture seule).
local EMPTY: { string } = {}
function ValDAube.presents(lieu: string, clockTime: number, kind: Jour): { string }
	return indexOf(kind)[ValDAube.slotOf(clockTime)][lieu] or EMPTY
end

-- Durée de marche entre deux lieux, en minutes de jeu (vol d'oiseau × facteur des rues, vitesse d'un habitant).
function ValDAube.travelMinutes(from: string, to: string): number
	local a, b = Lieux.zones[lieuOf(from).zone], Lieux.zones[lieuOf(to).zone]
	local distance = math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2)
	return distance * Lieux.pathFactor / Lieux.walkStudsPerGameMinute
end

-- Points nommés posés par `pose` : { [lieu] = { x, y, z, yaw? } }. Sans eux, la zone du lieu sert de repli.
local points: { [string]: { x: number, y: number?, z: number, yaw: number? } } = {}
function ValDAube.setPoints(named: any)
	points = if type(named) == "table" then named else {}
end

-- Point où se tient un habitant dans un lieu. Plusieurs habitants du même lieu s'écartent de quelques studs
-- (écart fixé par leur identifiant : même résultat partout). `source` : "point" (posé) ou "zone" (repli).
local SPREAD_MIN, SPREAD_MAX = 3, 12
function ValDAube.pointOf(
	lieu: string,
	habitantId: string
): { x: number, y: number?, z: number, yaw: number?, source: string }?
	local def = lieuOf(lieu)
	if def == nil then
		return nil
	end
	local random = Seeded.new(lieu .. ":" .. habitantId .. ":point")
	local angle = random() * math.pi * 2
	local radius = SPREAD_MIN + random() * (SPREAD_MAX - SPREAD_MIN)
	local named = points[lieu]
	if named ~= nil then
		-- Un point posé (lit, chaise) reste exact pour son seul occupant ; un point partagé s'écarte peu.
		local share = if def.lit then 0 else 1.5
		return {
			x = named.x + math.cos(angle) * share,
			y = named.y,
			z = named.z + math.sin(angle) * share,
			yaw = named.yaw,
			source = "point",
		}
	end
	local zone = Lieux.zones[def.zone]
	return {
		x = zone.x + math.cos(angle) * radius,
		z = zone.z + math.sin(angle) * radius,
		source = "zone",
	}
end

-- Retard au départ d'un trajet, en secondes réelles (0 à maxSeconds) : la foule ne se lève pas en bloc au changement
-- de demi-heure. Fixé par l'identifiant.
function ValDAube.startDelay(id: string, maxSeconds: number): number
	return Seeded.new(id .. ":depart")() * maxSeconds
end

-- Liens d'un habitant, lus des deux côtés : { { rel = "enfant_de", id = "val_daube_x" } }.
function ValDAube.liensDe(id: string): { { rel: string, id: string } }
	local out: { { rel: string, id: string } } = {}
	local cle = if byId[id] ~= nil then byId[id].cle else id
	for _, link in Data.liens do
		if link[1] == cle then
			table.insert(out, { rel = link[2], id = byCle[link[3]].id })
		elseif link[3] == cle then
			table.insert(out, { rel = Data.inverse[link[2]], id = byCle[link[1]].id })
		end
	end
	return out
end

---------------------------------------------------------------------------------------------- Budget téléphone

local Budget = {}
ValDAube.Budget = Budget

-- Par palier de qualité : combien d'habitants animés (gestes, marche, regard) et simplifiés (pose fixe, peu de pièces),
-- et jusqu'où (studs). Au-delà de `view`, ou hors de vue au-delà de `animated`, un habitant est absent (pas créé).
Budget.caps = {
	bas = { animated = 4, simple = 6, animatedRadius = 45, simpleRadius = 110, viewRadius = 170 },
	moyen = { animated = 8, simple = 12, animatedRadius = 60, simpleRadius = 140, viewRadius = 210 },
	haut = { animated = 12, simple = 20, animatedRadius = 75, simpleRadius = 180, viewRadius = 260 },
} :: {
	[string]: {
		animated: number,
		simple: number,
		animatedRadius: number,
		simpleRadius: number,
		viewRadius: number,
	},
}

-- Plafond de pièces de la tenue (NpcLook.maxParts) selon le niveau de détail.
Budget.partsCap = { animated = 35, simple = 14 }

-- Les trois grands rôles passent avant les autres à distance égale (bonus en studs).
local GRAND_BONUS = 25

export type Candidate = { id: string, distance: number, visible: boolean }
export type Assignment = { animated: { string }, simple: { string }, absent: { string } }

function Budget.assign(candidates: { Candidate }, quality: string): Assignment
	local caps = Budget.caps[quality] or Budget.caps.moyen
	local grands: { [string]: boolean } = {}
	for _, id in Data.grands do
		grands[id] = true
	end
	local order = table.clone(candidates)
	local function rank(c: Candidate): number
		return c.distance - (if grands[c.id] then GRAND_BONUS else 0)
	end
	table.sort(order, function(a, b)
		local ra, rb = rank(a), rank(b)
		if ra ~= rb then
			return ra < rb
		end
		return a.id < b.id
	end)
	local result: Assignment = { animated = {}, simple = {}, absent = {} }
	for _, c in order do
		local far = c.distance > caps.viewRadius
			or (not c.visible and c.distance > caps.animatedRadius)
		if not far and #result.animated < caps.animated and c.distance <= caps.animatedRadius then
			table.insert(result.animated, c.id)
		elseif not far and #result.simple < caps.simple and c.distance <= caps.simpleRadius then
			table.insert(result.simple, c.id)
		else
			-- Trop loin, ou plus de place dans le budget : absent.
			table.insert(result.absent, c.id)
		end
	end
	return result
end

---------------------------------------------------------------------------------------------- Contrôles

-- Défauts des données, triés. Liste vide = tout est cohérent (voir aussi tests/NpcValDAube.spec.lua).
function ValDAube.validate(): { string }
	local problems: { string } = {}
	local function bad(text: string)
		table.insert(problems, text)
	end
	local ids: { [string]: boolean } = {}
	local names: { [string]: boolean } = {}
	for _, h in Data.habitants do
		if ids[h.id] then
			bad("identifiant en double : " .. h.id)
		end
		ids[h.id] = true
		if names[h.prenom] then
			bad("prénom en double : " .. h.prenom)
		end
		names[h.prenom] = true
		for _, field in { "maison", "travail", "midi", "soir", "abri" } do
			local name = (h :: any)[field]
			if name ~= nil and lieuOf(name) == nil then
				bad(h.id .. " : lieu inconnu « " .. name .. " » (" .. field .. ")")
			end
		end
		if lieuOf(h.maison) ~= nil and not lieuOf(h.maison).lit then
			bad(h.id .. " : sa maison n'a pas de lit")
		end
		if Lieux.gabarits[h.gabarit] == nil then
			bad(h.id .. " : gabarit inconnu " .. h.gabarit)
		end
		if Lieux.fetes[h.fete] == nil then
			bad(h.id .. " : fête inconnue " .. h.fete)
		end
		if byCle[h.parle] == nil or h.parle == h.cle then
			bad(h.id .. " : parle d'un habitant inconnu ou de lui-même")
		end
	end
	for _, link in Data.liens do
		if byCle[link[1]] == nil or byCle[link[3]] == nil or Data.inverse[link[2]] == nil then
			bad("lien invalide : " .. table.concat(link, " "))
		end
	end
	if #problems == 0 then
		for _, h in Data.habitants do
			for _, kind in KINDS do
				local day = ValDAube.day(h.id, kind :: Jour) :: Compiled
				for slot = 1, SLOTS do
					local lieu, act = lieuOf(day.places[slot]), day.acts[slot]
					local rule = Lieux.activites[act]
					if lieu == nil then
						bad(h.id .. " : lieu inconnu " .. day.places[slot] .. " (" .. kind .. ")")
					elseif rule == nil then
						bad(h.id .. " : activité inconnue " .. act)
					elseif rule.exige ~= nil and not (lieu :: any)[rule.exige] then
						bad(
							("%s : « %s » à %s (%s, demi-heure %d) exige « %s »"):format(
								h.id,
								act,
								day.places[slot],
								kind,
								slot,
								rule.exige
							)
						)
					end
				end
			end
		end
	end
	table.sort(problems)
	return problems
end

return ValDAube
