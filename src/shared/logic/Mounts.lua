--!strict
-- Montures : possession, conditions d'invocation, vitesse selon le terrain, endurance du galop et
-- invocation de 2 secondes annulable par un coup. Logique pure : les données viennent de
-- shared/data/MountData.lua, le temps est fourni par l'appelant (dt) et rien n'est lu depuis Roblox.
--
-- Vitesses : le galop va à `maxSpeedStudsPerSecond` (× terrain) et consomme l'endurance ; le trot
-- (monture sans endurance restante, ou galop refusé) va à la vitesse de marche (× terrain).
--
-- Anti-triche : le galop dépasse le plafond standard du détecteur (26 studs/s). `Mounts.speedCap`
-- donne le plafond du joueur monté ; `Mounts.maxSpeedCeiling` le plus haut de toutes les montures.

local MountData = require("../data/MountData")

export type Mount = {
	id: string,
	name: string,
	speedMultiplier: number,
	maxSpeedStudsPerSecond: number,
	enduranceSeconds: number,
	rechargePerSecond: number,
	terrainResistance: number,
	source: string,
	price: number,
}

-- `owned` : montures possédées (clé = identifiant, valeur = vrai). `mounted` : monture montée.
-- `endurance` : secondes de galop restantes par monture ; une monture absente est à pleine endurance.
export type State = {
	owned: { [string]: boolean },
	mounted: string?,
	endurance: { [string]: number },
}

export type Context = {
	mountId: string?,
	inCombat: boolean,
	inCave: boolean,
	indoors: boolean,
}

-- Invocation en cours : la monture est appelée depuis `elapsed` secondes.
export type Summon = {
	mountId: string,
	elapsed: number,
}

export type SummonStatus = "casting" | "done" | "cancelled"

local Mounts = {}

local WALK_SPEED = MountData.WALK_SPEED
local SUMMON_SECONDS = MountData.summonSeconds

local function isFiniteNumber(value: any): boolean
	return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

-- Identifiant inconnu ou non textuel : nil, jamais d'erreur.
local function findMount(id: any): Mount?
	if type(id) ~= "string" then
		return nil
	end
	for _, mount in MountData.list do
		if mount.id == id then
			return mount
		end
	end
	return nil
end

Mounts.find = findMount

function Mounts.new(): State
	return { owned = {}, mounted = nil, endurance = {} }
end

-- Ajoute une monture à la possession (quête, achat, butin). Identifiant inconnu : état inchangé.
function Mounts.grant(state: State, mountId: string): State
	if findMount(mountId) == nil then
		return state
	end
	local owned = table.clone(state.owned)
	owned[mountId] = true
	return { owned = owned, mounted = state.mounted, endurance = state.endurance }
end

function Mounts.isOwned(state: State, mountId: string): boolean
	return state.owned[mountId] == true
end

-- Vérifie qu'une monture peut être montée ou invoquée. Renvoie (vrai, nil) ou (faux, raison).
-- Interdit en combat, dans une grotte et à l'intérieur : la monture ne passe pas les portes.
function Mounts.canMount(state: State, context: Context): (boolean, string?)
	if type(state) ~= "table" or type(context) ~= "table" then
		return false, "invalid_context"
	end
	local mount = findMount(context.mountId)
	if mount == nil then
		return false, "unknown_mount"
	end
	if not Mounts.isOwned(state, mount.id) then
		return false, "not_owned"
	end
	if state.mounted ~= nil then
		return false, "already_mounted"
	end
	if context.inCombat then
		return false, "in_combat"
	end
	if context.inCave then
		return false, "in_cave"
	end
	if context.indoors then
		return false, "indoors"
	end
	return true, nil
end

-- Monte la monture demandée si les conditions sont réunies. Renvoie (état, nil) ou (état, raison).
function Mounts.mountUp(state: State, context: Context): (State, string?)
	local ok, reason = Mounts.canMount(state, context)
	if not ok then
		return state, reason
	end
	return {
		owned = state.owned,
		mounted = context.mountId,
		endurance = state.endurance,
	},
		nil
end

function Mounts.dismount(state: State): State
	return { owned = state.owned, mounted = nil, endurance = state.endurance }
end

-- Facteur de vitesse du terrain pour une monture. La résistance réduit la pénalité : une monture
-- adaptée (résistance 1) n'en subit aucune. Terrain inconnu ou absent : terrain plat (1).
local function terrainFactor(mount: Mount, terrain: string?): number
	local base = 1
	if terrain ~= nil then
		base = MountData.terrainFactors[terrain] or 1
	end
	return 1 - (1 - base) * (1 - mount.terrainResistance)
end

-- Vitesse de galop (studs/s) selon le terrain. Une monture absente vaut 0.
function Mounts.speed(mount: Mount?, terrain: string?): number
	if mount == nil then
		return 0
	end
	return mount.maxSpeedStudsPerSecond * terrainFactor(mount, terrain)
end

-- Vitesse de trot (studs/s) : la marche, ralentie par le terrain.
function Mounts.trotSpeed(mount: Mount?, terrain: string?): number
	if mount == nil then
		return 0
	end
	return WALK_SPEED * terrainFactor(mount, terrain)
end

-- Secondes de galop restantes pour une monture (pleine si jamais galopée).
function Mounts.enduranceOf(state: State, mount: Mount): number
	local stored = state.endurance[mount.id]
	if stored == nil then
		return mount.enduranceSeconds
	end
	return stored
end

-- Vitesse effective : galop si demandé et si l'endurance le permet, sinon trot.
function Mounts.currentSpeed(
	state: State,
	mount: Mount?,
	terrain: string?,
	galloping: boolean
): number
	if mount == nil then
		return 0
	end
	if galloping and Mounts.enduranceOf(state, mount) > 0 then
		return Mounts.speed(mount, terrain)
	end
	return Mounts.trotSpeed(mount, terrain)
end

-- Avance l'endurance d'un pas de `dt` secondes. Seule la monture montée s'use ; un galop demandé à
-- endurance nulle compte comme du repos. Renvoie un nouvel état, l'ancien n'est jamais modifié.
function Mounts.stepEndurance(state: State, mount: Mount?, galloping: boolean, dt: number): State
	if mount == nil or state.mounted ~= mount.id or not isFiniteNumber(dt) or dt <= 0 then
		return state
	end
	local current = Mounts.enduranceOf(state, mount)
	local nextValue: number
	if galloping and current > 0 then
		nextValue = math.max(0, current - dt)
	else
		nextValue = math.min(mount.enduranceSeconds, current + mount.rechargePerSecond * dt)
	end
	local endurance = table.clone(state.endurance)
	endurance[mount.id] = nextValue
	return { owned = state.owned, mounted = state.mounted, endurance = endurance }
end

-- Démarre une invocation si la monture peut être appelée maintenant.
function Mounts.startSummon(state: State, context: Context): (Summon?, string?)
	local ok, reason = Mounts.canMount(state, context)
	if not ok then
		return nil, reason
	end
	return { mountId = context.mountId :: string, elapsed = 0 }, nil
end

-- Fait avancer une invocation. Un coup reçu pendant l'invocation l'annule ; à 2 secondes elle aboutit.
-- Un `dt` invalide ne fait pas avancer le temps.
function Mounts.stepSummon(summon: Summon, dt: number, tookDamage: boolean): (Summon?, SummonStatus)
	if tookDamage then
		return nil, "cancelled"
	end
	if not isFiniteNumber(dt) or dt < 0 then
		return summon, "casting"
	end
	local elapsed = summon.elapsed + dt
	if elapsed >= SUMMON_SECONDS then
		return nil, "done"
	end
	return { mountId = summon.mountId, elapsed = elapsed }, "casting"
end

-- Plafond de vitesse du joueur monté, pour le détecteur d'AntiCheat. nil si le joueur est à pied.
function Mounts.speedCap(state: State): number?
	local mount = findMount(state.mounted)
	if mount == nil then
		return nil
	end
	return mount.maxSpeedStudsPerSecond
end

-- Vitesse de galop la plus haute de toutes les montures : borne globale de l'AntiCheat.
function Mounts.maxSpeedCeiling(): number
	local best = 0
	for _, mount in MountData.list do
		if mount.maxSpeedStudsPerSecond > best then
			best = mount.maxSpeedStudsPerSecond
		end
	end
	return best
end

return Mounts
