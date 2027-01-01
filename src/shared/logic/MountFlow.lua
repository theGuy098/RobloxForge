--!strict
-- Règles de montures et de planeur côté serveur, sans aucun appel Roblox. Le MountService décide
-- de rien : il lit la position et le sol, appelle ce module, puis applique le résultat (attributs,
-- vitesse, vélocité). Le temps (`now`, `dt`), la position et le contexte sont fournis par l'appelant.
--
-- Ordre des refus à l'invocation : mort, planeur en vol, cadence, puis les règles propres à la
-- monture (Mounts.startSummon : possession, déjà montée, combat, grotte, intérieur).
--
-- Un même état `Flow` porte la monture (Mounts), l'invocation en cours, la cadence, la vie et le
-- planeur. Le planeur reste « suivi » tant que le personnage est en l'air après l'avoir ouvert
-- (même fermé) : son atterrissage est alors toujours classé par Glider.landing.

local Mounts = (require :: any)(if game ~= nil then script.Parent.Mounts else "./Mounts")
local Glider = (require :: any)(if game ~= nil then script.Parent.Glider else "./Glider")
local MountData = (require :: any)(
	if game ~= nil then script.Parent.Parent.data.MountData else "../data/MountData"
)

-- Types recopiés de Mounts.lua et Glider.lua : les modules sont chargés sans type ici.
type MountsSummon = {
	mountId: string,
	elapsed: number,
}

type MountsState = {
	owned: { [string]: boolean },
	mounted: string?,
	endurance: { [string]: number },
}

type MountsContext = {
	mountId: string?,
	inCombat: boolean,
	inCave: boolean,
	indoors: boolean,
}

type GliderState = {
	x: number,
	y: number,
	z: number,
	groundY: number,
	hx: number,
	hz: number,
	vy: number,
	airborne: number,
	gliding: boolean,
	endurance: number,
	launchY: number,
	landed: boolean,
	impactSpeed: number,
}

-- Position et cap mesurés par l'appelant. `airborne` (secondes hors du sol) ne sert qu'à l'ouverture
-- du planeur ; `groundY` est la hauteur du sol sous le personnage.
export type Pose = {
	x: number,
	y: number,
	z: number,
	groundY: number,
	hx: number,
	hz: number,
	airborne: number?,
}

-- Atterrissage classé par Glider.landing : « soft » (sans dégât) ou « hard », avec la fraction de
-- dégât (0 à 1) que le jeu convertit en dégâts.
export type Landing = {
	kind: string,
	fraction: number,
}

export type Flow = {
	mounts: MountsState,
	summon: MountsSummon?,
	-- Horloge (`now`) avant laquelle une nouvelle invocation ou descente est refusée.
	cooldownUntil: number,
	alive: boolean,
	-- Planeur suivi : présent pendant un vol ouvert ou une chute après fermeture. Absent au sol.
	glider: GliderState?,
	-- Énergie du planeur conservée entre deux vols.
	gliderEndurance: number,
	-- Montures à bout de souffle : au trot jusqu'à avoir repris SECOND_WIND de leur endurance.
	winded: { [string]: boolean },
}

export type Context = {
	inCombat: boolean,
	inCave: boolean,
	indoors: boolean,
}

-- Délai entre deux invocations ou descentes : empêche d'appeler et de descendre la monture en
-- boucle. Proposition, à régler en jeu.
local COOLDOWN_SECONDS = 3
-- Énergie du planeur regagnée par seconde hors vol (plein en 10 s). Proposition, à régler en jeu.
local GLIDER_RECHARGE_PER_SECOND = 10
-- Pas utilisé pour ouvrir le planeur : l'ouverture passe par Glider.step, qui vérifie les conditions.
local DEPLOY_STEP_SECONDS = 1 / 60
-- Part de l'endurance à reprendre avant de regaloper après épuisement.
local SECOND_WIND = 0.3

local MountFlow = {}

MountFlow.COOLDOWN_SECONDS = COOLDOWN_SECONDS
MountFlow.GLIDER_RECHARGE_PER_SECOND = GLIDER_RECHARGE_PER_SECOND

local function isFiniteNumber(value: any): boolean
	return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

-- Copie superficielle du flux : l'état d'origine n'est jamais modifié. Les appelants affectent
-- ensuite les champs voulus ; une affectation à nil efface bien le champ.
local function copyFlow(flow: Flow): Flow
	return table.clone(flow)
end

local function contextOf(context: Context, mountId: string?): MountsContext
	return {
		mountId = mountId,
		inCombat = context.inCombat,
		inCave = context.inCave,
		indoors = context.indoors,
	}
end

function MountFlow.new(): Flow
	return {
		mounts = Mounts.new(),
		summon = nil,
		cooldownUntil = 0,
		alive = true,
		glider = nil,
		gliderEndurance = Glider.CONFIG.enduranceMax,
		winded = {},
	}
end

-- Recalcule la possession depuis une fonction de lecture (le profil, à terme). Les montures
-- montées et leur endurance sont conservées ; seule la liste des possédées est remplacée.
function MountFlow.syncOwnership(flow: Flow, isOwned: (string) -> boolean): Flow
	local owned: { [string]: boolean } = {}
	for _, mount in MountData.list do
		if isOwned(mount.id) == true then
			owned[mount.id] = true
		end
	end
	local next = copyFlow(flow)
	next.mounts =
		{ owned = owned, mounted = flow.mounts.mounted, endurance = flow.mounts.endurance }
	return next
end

-- Demande l'invocation d'une monture. Renvoie (flux, nil) si elle démarre, sinon (flux, raison).
function MountFlow.requestSummon(
	flow: Flow,
	mountId: string,
	context: Context,
	now: number
): (Flow, string?)
	if not flow.alive then
		return flow, "dead"
	end
	if flow.glider ~= nil and flow.glider.gliding then
		return flow, "gliding"
	end
	-- La cadence (3 s) dure plus longtemps que l'invocation (2 s) : pendant une invocation,
	-- une nouvelle demande est donc toujours refusée ici.
	if now < flow.cooldownUntil then
		return flow, "cooldown"
	end
	local summon, reason = Mounts.startSummon(flow.mounts, contextOf(context, mountId))
	if summon == nil then
		return flow, reason
	end
	-- La cadence part dès la demande : une invocation annulée par un coup attend aussi.
	local next = copyFlow(flow)
	next.summon = summon
	next.cooldownUntil = now + COOLDOWN_SECONDS
	return next, nil
end

-- Fait avancer l'invocation. Renvoie (flux, statut, raison) :
--   « none » (aucune invocation), « casting » (en cours), « mounted » (montée) ou
--   « cancelled » (annulée : raison « damaged » après un coup, ou la raison de Mounts.mountUp).
function MountFlow.stepSummon(
	flow: Flow,
	dt: number,
	tookDamage: boolean,
	context: Context
): (Flow, string, string?)
	local summon = flow.summon
	if summon == nil then
		return flow, "none", nil
	end
	local nextSummon, status = Mounts.stepSummon(summon, dt, tookDamage)
	local next = copyFlow(flow)
	if status == "casting" then
		next.summon = nextSummon
		return next, "casting", nil
	end
	if status == "cancelled" then
		next.summon = nil
		return next, "cancelled", "damaged"
	end
	-- Invocation arrivée à terme : la monture ne monte que si les conditions tiennent encore
	-- (un combat ou une grotte atteint pendant les 2 secondes annule l'invocation).
	local mounts, reason = Mounts.mountUp(flow.mounts, contextOf(context, summon.mountId))
	next.summon = nil
	if reason ~= nil then
		return next, "cancelled", reason
	end
	next.mounts = mounts
	return next, "mounted", nil
end

-- Descend la monture. Pendant une invocation, la descente annule celle-ci. Renvoie (flux, raison) ;
-- raison nil si l'action a réussi. Une descente démarre la cadence.
function MountFlow.dismount(flow: Flow, now: number): (Flow, string?)
	local next = copyFlow(flow)
	if flow.summon ~= nil then
		next.summon = nil
		return next, nil
	end
	if flow.mounts.mounted == nil then
		return flow, "not_mounted"
	end
	next.mounts = Mounts.dismount(flow.mounts)
	next.cooldownUntil = now + COOLDOWN_SECONDS
	return next, nil
end

-- Construit le planeur candidat à partir de la pose : l'état suivi s'il existe, sinon un neuf.
local function candidateFrom(flow: Flow, pose: Pose): GliderState
	local base: GliderState
	if flow.glider ~= nil then
		base = table.clone(flow.glider)
	else
		base = Glider.new(pose.x, pose.y, pose.z, pose.hx, pose.hz)
		base.airborne = pose.airborne or 0
		base.endurance = flow.gliderEndurance
	end
	base.x, base.y, base.z = pose.x, pose.y, pose.z
	base.groundY = pose.groundY
	-- Le cap vient de la pose ; Glider.new le normalise, on réutilise cette normalisation.
	local heading = Glider.new(0, 0, 0, pose.hx, pose.hz)
	base.hx, base.hz = heading.hx, heading.hz
	return base
end

-- Ouvre ou ferme le planeur. Ouvrir exige : en vie, pas monté, et les règles de Glider.canDeploy
-- (en l'air depuis 0,4 s, à 12 studs du sol, avec de l'énergie). Fermer ne fait que lâcher le
-- planeur : le personnage continue sa chute et l'atterrissage reste classé.
-- Renvoie (flux, nil) en cas de succès, sinon (flux, raison).
function MountFlow.toggleGlide(flow: Flow, pose: Pose): (Flow, string?)
	if not flow.alive then
		return flow, "dead"
	end
	local next = copyFlow(flow)
	if flow.glider ~= nil and flow.glider.gliding then
		local falling = table.clone(flow.glider)
		falling.gliding = false
		next.glider = falling
		return next, nil
	end
	if flow.mounts.mounted ~= nil then
		return flow, "mounted"
	end
	local candidate = candidateFrom(flow, pose)
	local ok, reason = Glider.canDeploy(candidate)
	if not ok then
		return flow, reason
	end
	-- Un pas d'ouverture : Glider.step passe le planeur en vol, sauf si le sol est touché entre-temps.
	local opened = Glider.step(candidate, { tilt = 0, deploy = true }, DEPLOY_STEP_SECONDS)
	if not opened.gliding then
		return flow, "not_opened"
	end
	next.glider = opened
	return next, nil
end

-- Fait avancer le planeur suivi de `dt` secondes, à partir de la position mesurée (`pose`) et de
-- l'inclinaison demandée (bornée par Glider). Renvoie (flux, atterrissage) ; l'atterrissage est nil
-- tant que le personnage est en l'air, et le planeur suivi est alors retiré.
function MountFlow.stepGlide(flow: Flow, dt: number, pose: Pose, tilt: number): (Flow, Landing?)
	if flow.glider == nil or not isFiniteNumber(dt) or dt <= 0 then
		return flow, nil
	end
	local nextGlider = Glider.step(candidateFrom(flow, pose), { tilt = tilt, deploy = false }, dt)
	local next = copyFlow(flow)
	next.gliderEndurance = nextGlider.endurance
	if nextGlider.landed then
		local kind, fraction = Glider.landing(nextGlider.impactSpeed)
		next.glider = nil
		return next, { kind = kind, fraction = fraction }
	end
	next.glider = nextGlider
	return next, nil
end

-- Regagne l'énergie du planeur hors vol. Sans effet pendant un vol ou une chute suivie.
function MountFlow.restGlider(flow: Flow, dt: number): Flow
	if flow.glider ~= nil or not isFiniteNumber(dt) or dt <= 0 then
		return flow
	end
	local next = copyFlow(flow)
	next.gliderEndurance =
		math.min(Glider.CONFIG.enduranceMax, flow.gliderEndurance + GLIDER_RECHARGE_PER_SECOND * dt)
	return next
end

-- Vitesse de la monture montée (studs/s) : galop tant qu'il reste de l'endurance, sinon trot.
-- Renvoie 0 si rien n'est monté. Le terrain n'est pas connu ici : terrain plat.
function MountFlow.mountSpeed(flow: Flow): number
	local mount = Mounts.find(flow.mounts.mounted)
	if mount == nil then
		return 0
	end
	return Mounts.currentSpeed(flow.mounts, mount, nil, not flow.winded[mount.id])
end

-- Use ou recharge l'endurance de la monture montée. `moving` : le joueur avance, donc galope.
function MountFlow.stepMount(flow: Flow, dt: number, moving: boolean): Flow
	local mount = Mounts.find(flow.mounts.mounted)
	if mount == nil then
		return flow
	end
	local next = copyFlow(flow)
	-- Une monture à bout de souffle trotte : elle récupère même en avançant. Sans cela, quelques
	-- centièmes regagnés à chaque pas rendaient le galop presque sans fin.
	local winded = flow.winded[mount.id] == true
	next.mounts = Mounts.stepEndurance(flow.mounts, mount, moving and not winded, dt)
	local left = Mounts.enduranceOf(next.mounts, mount)
	if left <= 0 or (winded and left >= mount.enduranceSeconds * SECOND_WIND) then
		next.winded = table.clone(flow.winded)
		next.winded[mount.id] = if left <= 0 then true else nil :: any
	end
	return next
end

-- Mort : tout s'arrête (monture, invocation, planeur). L'énergie du planeur est pleine à la
-- réapparition ; l'endurance des montures est conservée.
function MountFlow.onDeath(flow: Flow): Flow
	local next = copyFlow(flow)
	next.mounts = Mounts.dismount(flow.mounts)
	next.summon = nil
	next.glider = nil
	next.alive = false
	next.cooldownUntil = 0
	next.gliderEndurance = Glider.CONFIG.enduranceMax
	return next
end

-- Un nouveau personnage est à pied, même s'il est apparu sans passer par la mort.
function MountFlow.onRespawn(flow: Flow): Flow
	local next = copyFlow(flow)
	next.mounts = Mounts.dismount(flow.mounts)
	next.summon = nil
	next.glider = nil
	next.alive = true
	return next
end

-- Téléportation : la monture et le planeur ne suivent pas. La cadence reste en place.
function MountFlow.onTeleport(flow: Flow): Flow
	local next = copyFlow(flow)
	next.mounts = Mounts.dismount(flow.mounts)
	next.summon = nil
	next.glider = nil
	return next
end

return MountFlow
