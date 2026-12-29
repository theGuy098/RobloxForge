--!strict
-- Gestes d'ouverture des interfaces (plan directeur, §20.4) : quelle version jouer, à quel instant la page prend la
-- place de l'objet, et que faire quand le geste est interrompu.
-- Logique pure : aucun service Roblox, le temps est passé en paramètre. Les gestes sont dans data/GestureData, leur
-- lecture sur le personnage dans client/controllers/InterfaceGestures.

local AnimDef = require("./combat/AnimDef")
local Ik = require("./combat/Ik")
local Rig = require("../data/combat/Rig")
local Vec = require("./combat/Vec")

local GestureTimeline = {}

export type Version = "none" | "short" | "long"

export type Context = {
	now: number,
	inCombat: boolean,
	reduced: boolean, -- mouvements réduits (système ou réglages du jeu)
	moving: boolean,
	free: boolean, -- le corps peut jouer un geste : debout, vivant, ni monture, ni nage, ni saut
}

export type History = { number } -- instants des dernières ouvertures

export type Timing = {
	id: string,
	duration: number, -- durée du geste complet
	reveal: number, -- instant où la page commence à prendre la place de l'objet
}

export type Run = {
	id: string,
	version: Version,
	startedAt: number,
	revealAt: number,
	doneAt: number,
	speed: number, -- vitesse de lecture de l'animation
	revealed: boolean,
	finished: boolean,
	-- Ouverte en plein combat : le joueur savait ce qu'il faisait, un coup ne referme pas la page.
	braced: boolean,
}

-- Version longue : 0,9 s au plus. Version courte : 0,2 s.
GestureTimeline.LONG_MAX = 0.9
GestureTimeline.SHORT = 0.2
-- Troisième ouverture en moins de NEAR secondes : version courte.
GestureTimeline.NEAR = 40
GestureTimeline.NEAR_COUNT = 2
-- Rangement de l'objet à la fermeture (s) ; tout d'un coup si le joueur est attaqué.
GestureTimeline.PUT_AWAY = 0.34
GestureTimeline.PUT_AWAY_HIT = 0.12
-- Le combat est « en cours » pendant ce délai après le dernier coup donné ou reçu (s).
GestureTimeline.COMBAT_HOLD = 6
-- Perte de vie, en part du maximum, qui compte comme une attaque : une petite brûlure ne ferme pas la carte.
GestureTimeline.HIT_SHARE = 0.015
-- Durée du passage de l'objet à la page (s), et échelle la plus petite d'une page qui en sort.
GestureTimeline.MORPH = 0.22
GestureTimeline.MIN_SCALE = 0.05

---------------------------------------------------------------------------------------------------
-- Choix de la version

-- Garde seulement les ouvertures encore proches de `now`.
function GestureTimeline.recent(history: History, now: number): History
	local kept: History = {}
	for _, at in history do
		if now - at < GestureTimeline.NEAR and at <= now then
			table.insert(kept, at)
		end
	end
	return kept
end

function GestureTimeline.record(history: History, now: number): History
	local kept = GestureTimeline.recent(history, now)
	table.insert(kept, now)
	return kept
end

function GestureTimeline.choose(hasGesture: boolean, context: Context, history: History): Version
	if not hasGesture or not context.free then
		return "none"
	end
	if context.inCombat or context.reduced or context.moving then
		return "short"
	end
	if #GestureTimeline.recent(history, context.now) >= GestureTimeline.NEAR_COUNT then
		return "short"
	end
	return "long"
end

---------------------------------------------------------------------------------------------------
-- Déroulé

function GestureTimeline.begin(
	timing: Timing,
	version: Version,
	now: number,
	inCombat: boolean?
): Run
	local speed, reveal, duration = 1, timing.reveal, timing.duration
	if version == "short" then
		-- Même geste, joué très vite : la silhouette reste reconnaissable de loin.
		speed = timing.duration / GestureTimeline.SHORT
		reveal, duration = timing.reveal / speed, GestureTimeline.SHORT
	elseif version == "none" then
		reveal, duration = 0, 0
	end
	return {
		id = timing.id,
		version = version,
		startedAt = now,
		revealAt = now + reveal,
		doneAt = now + duration,
		speed = speed,
		revealed = false,
		finished = false,
		braced = inCombat == true,
	}
end

-- Avance le geste. Renvoie (la page peut s'afficher maintenant, le geste est fini) ; chacun une seule fois.
function GestureTimeline.step(run: Run, now: number): (boolean, boolean)
	local reveal, done = false, false
	if not run.revealed and now >= run.revealAt then
		run.revealed = true
		reveal = true
	end
	if not run.finished and now >= run.doneAt then
		run.finished = true
		done = true
	end
	return reveal, done
end

-- Instant dans l'animation (0 à duration), pour placer l'objet tenu.
function GestureTimeline.animTime(run: Run, now: number, duration: number): number
	return math.clamp((now - run.startedAt) * run.speed, 0, duration)
end

export type Outcome = "reveal" | "abort" | "close" | "ignore"

-- Interruption. Le geste ne bloque jamais :
--   "input", "move", "combat" : la page s'ouvre tout de suite ;
--   "hit" : tout est rangé d'un coup (sauf si la page a été ouverte en connaissance de cause, en plein combat) ;
--   "death", "removed" : tout s'arrête.
function GestureTimeline.interrupt(run: Run, reason: string): Outcome
	if reason == "death" or reason == "removed" then
		local wasOpen = run.revealed
		run.revealed, run.finished = true, true
		return if wasOpen then "close" else "abort"
	end
	if reason == "hit" then
		if run.braced then
			return "ignore"
		end
		local wasOpen = run.revealed
		run.revealed, run.finished = true, true
		return if wasOpen then "close" else "abort"
	end
	if run.revealed then
		return "ignore"
	end
	run.revealed = true
	return "reveal"
end

-- Vrai si cette perte de vie est une attaque. Un soin, ou une vie illisible, n'en est pas une.
function GestureTimeline.isHit(before: number, after: number, maximum: number): boolean
	if not (maximum > 0) or before ~= before or after ~= after then
		return false
	end
	return (before - after) / maximum >= GestureTimeline.HIT_SHARE
end

---------------------------------------------------------------------------------------------------
-- De l'objet à la page

export type Rect = { x: number, y: number, w: number, h: number }

-- Centre et échelle d'une fenêtre (taille w × h, ancrée au centre) pour qu'elle couvre l'objet. `parentX`, `parentY` :
-- coin du conteneur de la fenêtre, dans le même repère que `origin`.
function GestureTimeline.cover(
	window: { w: number, h: number },
	origin: Rect,
	parentX: number,
	parentY: number
): { x: number, y: number, scale: number }
	local scale = math.max(origin.w / math.max(window.w, 1), origin.h / math.max(window.h, 1))
	return {
		x = origin.x + origin.w / 2 - parentX,
		y = origin.y + origin.h / 2 - parentY,
		scale = math.clamp(scale, GestureTimeline.MIN_SCALE, 1),
	}
end

-- Rectangle droit qui entoure des points de l'écran ; nil si l'objet est hors de la vue ou derrière la caméra.
function GestureTimeline.bounds(
	points: { { x: number, y: number, z: number } },
	width: number,
	height: number
): Rect?
	local left, top, right, bottom = math.huge, math.huge, -math.huge, -math.huge
	for _, p in points do
		if p.z <= 0 then
			return nil
		end
		left, right = math.min(left, p.x), math.max(right, p.x)
		top, bottom = math.min(top, p.y), math.max(bottom, p.y)
	end
	if #points == 0 or right < 0 or bottom < 0 or left > width or top > height then
		return nil
	end
	return { x = left, y = top, w = math.max(1, right - left), h = math.max(1, bottom - top) }
end

---------------------------------------------------------------------------------------------------
-- Rangement : le même geste, à l'envers et plus vite. L'objet repart d'où il est venu.

export type Def = AnimDef.AnimDef

local OPPOSITE = { In = "Out", Out = "In", InOut = "InOut" }

-- Animation (AnimDef) retournée et ramenée à `duration` secondes. `from` : on ne garde que ce qui précède cet instant.
function GestureTimeline.reverse(def: Def, duration: number, from: number?): Def
	local last = math.min(from or def.duration, def.duration)
	local kept: { any } = {}
	for _, key in def.keyposes do
		if key.t <= last + 1e-6 then
			table.insert(kept, key)
		end
	end
	local span = math.max(kept[#kept].t, 1e-3)
	local keyposes = {}
	for i = #kept, 1, -1 do
		-- L'adoucissement décrit l'arrivée sur une pose : à l'envers, c'est celui de la pose suivante, retourné.
		local after = kept[i + 1]
		local joints = {}
		for name, joint in kept[i].joints do
			local source = if after then after.joints[name] or joint else joint
			joints[name] = {
				rot = joint.rot,
				pos = joint.pos,
				ease = source.ease,
				dir = OPPOSITE[source.dir or "In"] or "Out",
			}
		end
		table.insert(keyposes, { t = (span - kept[i].t) / span * duration, joints = joints })
	end
	return {
		id = def.id .. ".rangement",
		duration = duration,
		looped = false,
		priority = def.priority,
		keyposes = keyposes,
		markers = {},
	}
end

---------------------------------------------------------------------------------------------------
-- Compilation : une pose clé dit où sont les mains, les pieds et le regard ; la résolution inverse trouve les angles.
--
-- Mains : { x, y, z } depuis le milieu des épaules (x à droite, avant = -z), ou `world = { x, hauteur au-dessus du sol,
-- z }`. `f` : direction des doigts ; `p` : direction de la paume. Chaque pose hérite de la précédente.

export type Hand = { number } & { world: { number }?, f: { number }?, p: { number }? }
export type Key = {
	t: number,
	ease: { string }?,
	hips: { yaw: number?, lean: number?, roll: number?, x: number?, y: number?, z: number? }?,
	chest: { yaw: number?, lean: number?, tilt: number? }?,
	head: { yaw: number?, lean: number?, tilt: number? }?,
	R: any?,
	L: any?,
	feet: { R: { number }?, L: { number }? }?, -- { x, z, lacet, hauteur, angle du talon levé }
	air: number?,
}
export type Spec = {
	id: string,
	duration: number,
	looped: boolean?,
	priority: string?,
	keys: { Key },
}
export type Report = { hand: number, foot: number }

-- Debout, détendu : tous les gestes en partent et y reviennent.
GestureTimeline.rest = {
	hips = { yaw = 0, lean = 0, roll = 0, x = 0, y = -0.05, z = 0 },
	chest = { yaw = 0, lean = 2, tilt = 0 },
	head = { yaw = 0, lean = 0, tilt = 0 },
	R = { 0.95, -1.94, -0.12, f = { 0.05, -1, -0.12 }, p = { -1, 0, 0.1 } },
	L = { -0.95, -1.94, -0.12, f = { -0.05, -1, -0.12 }, p = { 1, 0, 0.1 } },
	feet = { R = { 0.5, 0.05, -8, 0, 0 }, L = { -0.5, -0.12, 8, 0, 0 } },
	air = 0,
}

local function mix(base: any, change: any): any
	if change == nil then
		return base
	end
	local out = table.clone(base)
	for key, value in change do
		out[key] = value
	end
	-- Une cible au sol remplace une cible relative, et inversement.
	if change[1] ~= nil then
		out.world = nil
	end
	return out
end

local function v3(t: { number }): vector
	return vector.create(t[1], t[2], t[3])
end

-- Orientation d'une main d'après ses doigts (-Y de la pièce) et sa paume (-X à droite, +X à gauche).
local function handRotation(side: number, fingers: vector, palm: vector): Vec.Mat
	local y = Vec.unit(fingers) * -1
	local x = palm * -side
	x = Vec.unit(x - y * vector.dot(x, y))
	return { x, y, vector.cross(x, y) }
end

local SIDES: { { any } } = { { "Right", 1, "R" }, { "Left", -1, "L" } }
local SHOULDERS = (v3(Rig.joints.RightShoulder.a0) + v3(Rig.joints.LeftShoulder.a0)) * 0.5

function GestureTimeline.compile(spec: Spec): (Def, Report)
	local report: Report = { hand = 0, foot = 0 }
	local memory: { [string]: { number } } = {}
	local seeds: { [string]: { number } } = {}
	local keyposes = {}
	local state: any = table.clone(GestureTimeline.rest)

	for index, key in spec.keys do
		state.hips = mix(state.hips, key.hips)
		state.chest = mix(state.chest, key.chest)
		state.head = mix(state.head, key.head)
		state.R = mix(state.R, key.R)
		state.L = mix(state.L, key.L)
		state.feet = mix(state.feet, key.feet)
		state.air = key.air or 0
		local ease = key.ease or { "Sine", "InOut" }
		local joints: { [string]: any } = {}
		local function put(name: string, rot: { number }, pos: { number }?)
			local last = memory[name]
			if last ~= nil then
				local x, y, z = Vec.continuous(rot[1], rot[2], rot[3], last[1], last[2], last[3])
				rot = { x, y, z }
			end
			memory[name] = rot
			joints[name] = { rot = rot, pos = pos, ease = ease[1], dir = ease[2] }
		end

		local hips, chest, head, air = state.hips, state.chest, state.head, state.air
		local shift = vector.create(hips.x, hips.y + air, hips.z)
		local pelvis =
			Ik.child(Ik.origin, "Root", Vec.euler(-hips.lean, hips.yaw, hips.roll), shift)
		local torso = Ik.child(pelvis, "Waist", Vec.euler(-chest.lean, chest.yaw, chest.tilt))
		local middle = torso.pos + Vec.apply(torso.rot, SHOULDERS)
		put("Root", { -hips.lean, hips.yaw, hips.roll }, { hips.x, hips.y + air, hips.z })
		put("Waist", { -chest.lean, chest.yaw, chest.tilt })
		put("Neck", { -head.lean, head.yaw, head.tilt })

		for _, row in SIDES do
			local prefix: string, side: number, letter: string = row[1], row[2], row[3]
			local hand = state[letter]
			local target = if hand.world
				then vector.create(hand.world[1], Rig.floorY + hand.world[2], hand.world[3])
				else middle + v3(hand)
			local rotation = handRotation(side, v3(hand.f), v3(hand.p))
			local arm = Ik.arm(torso, side, target, rotation, seeds[prefix])
			report.hand = math.max(report.hand, arm.error)
			seeds[prefix] = { arm.shoulder[1], arm.shoulder[2], arm.shoulder[3], arm.elbow }
			put(prefix .. "Shoulder", arm.shoulder)
			put(prefix .. "Elbow", { arm.elbow, 0, 0 })
			put(prefix .. "Wrist", arm.wrist)

			local foot = state.feet[letter]
			local lift = foot[4] or 0
			local ankle = vector.create(foot[1], Rig.floorY + Rig.ankleHeight + lift + air, foot[2])
			local heel = foot[5] or 0
			local leg = Ik.leg(pelvis, side, ankle, foot[3] or 0, heel == 0, seeds[prefix .. "Leg"])
			report.foot = math.max(report.foot, leg.error)
			seeds[prefix .. "Leg"] = { leg.hip[1], leg.hip[2], leg.hip[3], leg.knee }
			put(prefix .. "Hip", leg.hip)
			put(prefix .. "Knee", { leg.knee, 0, 0 })
			put(prefix .. "Ankle", if heel == 0 then leg.ankle else { -heel, 0, 0 })
		end
		keyposes[index] = { t = key.t, joints = joints }
	end

	return {
		id = spec.id,
		duration = spec.duration,
		looped = spec.looped == true,
		priority = spec.priority or "Action",
		keyposes = keyposes,
		markers = {},
	},
		report
end

-- Coupe une animation en deux : l'entrée (0 à `at`), puis la boucle (`at` à la fin). La boucle se referme sur
-- elle-même : sa dernière pose reprend la première.
function GestureTimeline.split(def: Def, at: number): (Def, Def)
	local enter: { any }, loop: { any } = {}, {}
	for _, key in def.keyposes do
		if key.t <= at + 1e-6 then
			table.insert(enter, key)
		end
		if key.t >= at - 1e-6 then
			table.insert(loop, { t = math.max(0, key.t - at), joints = key.joints })
		end
	end
	local first, last = loop[1], loop[#loop]
	if #loop >= 2 then
		local closing = {}
		for name, joint in first.joints do
			local arrival = last.joints[name] or joint
			closing[name] =
				{ rot = joint.rot, pos = joint.pos, ease = arrival.ease, dir = arrival.dir }
		end
		loop[#loop] = { t = last.t, joints = closing }
	end
	local function part(suffix: string, keyposes: { any }, duration: number, looped: boolean): Def
		return {
			id = def.id .. suffix,
			duration = duration,
			looped = looped,
			priority = def.priority,
			keyposes = keyposes,
			markers = {},
		}
	end
	return part(".entree", enter, at, false), part(".boucle", loop, def.duration - at, true)
end

-- Pose tenue pendant que la page est ouverte : la dernière du geste, avec une respiration. Une statue ferait faux.
GestureTimeline.BREATH = 3.4
local BREATHING: { [string]: { number } } = {
	Waist = { 1.3, 0, 0.3 },
	Neck = { -1.6, 1.2, 0 },
	RightShoulder = { -1.4, 0, 0.6 },
	LeftShoulder = { -1.4, 0, -0.6 },
}
function GestureTimeline.breathe(def: Def): Def
	local pose = def.keyposes[#def.keyposes].joints
	local function at(t: number, amount: number): any
		local joints = {}
		for name, joint in pose do
			local add = BREATHING[name] or { 0, 0, 0 }
			joints[name] = {
				rot = {
					joint.rot[1] + add[1] * amount,
					joint.rot[2] + add[2] * amount,
					joint.rot[3] + add[3] * amount,
				},
				pos = joint.pos,
				ease = "Sine",
				dir = "InOut",
			}
		end
		return { t = t, joints = joints }
	end
	return {
		id = def.id .. ".tenue",
		duration = GestureTimeline.BREATH,
		looped = true,
		priority = def.priority,
		keyposes = {
			at(0, 0),
			at(GestureTimeline.BREATH * 0.42, 1),
			at(GestureTimeline.BREATH, 0),
		},
		markers = {},
	}
end

---------------------------------------------------------------------------------------------------
-- Objet tenu : des pièces simples, placées d'après les mains à chaque image. Le jeu et les aperçus lisent le même
-- calcul, l'objet est donc exactement là où on l'a vu.

export type Station = {
	t: number,
	-- R, L : une main ; mid : entre les deux mains, face aux yeux ; body : devant le corps, `at` mesuré depuis le sol ;
	-- LA : avant-bras gauche ; UT : buste.
	on: string,
	at: { number }?,
	rot: { number }?,
}
export type Piece = {
	size: { number },
	color: string, -- nom dans Palette.object
	shape: string?, -- "block" (défaut) | "cylinder" (couché sur x) | "ball"
	at: { number }?,
	rot: { number }?,
	pivot: { number }?, -- charnière : `rot` tourne autour de ce point
	-- État ouvert, atteint quand l'ouverture vaut 1.
	openAt: { number }?,
	openRot: { number }?,
	openSize: { number }?,
	openColor: string?,
	openClear: number?, -- transparence une fois ouvert
	clear: number?,
	delay: number?, -- retard de cette pièce (s)
	-- Pièce tendue entre les deux mains, en part de leur écart : centre (-0,5 à 0,5) et longueur.
	along: number?,
	stretch: number?,
	glow: boolean?,
	screen: boolean?, -- c'est cette surface qui devient la page
	on: string?, -- pièce qui reste sur ce membre au lieu de suivre l'objet (le sac dans le dos)
}
export type Object = {
	appear: number,
	gone: number?, -- instant où l'objet est rangé
	stations: { Station },
	open: { number }, -- début et fin de l'ouverture (s)
	ecart: { number }?, -- avant cet intervalle, l'objet reste roulé : il ignore l'écart des mains
	fondu: number?, -- durée du fondu d'apparition (s) ; sans elle, l'objet est là d'un coup
	light: number?, -- portée de la lumière
	parts: { Piece },
}
export type Placed = {
	pos: vector,
	rot: Vec.Mat,
	size: vector,
	color: string,
	toColor: string?,
	mix: number,
	clear: number,
}

local ZERO = { 0, 0, 0 }

local function lerp3(a: { number }, b: { number }?, k: number): vector
	local to = b or a
	return vector.create(
		a[1] + (to[1] - a[1]) * k,
		a[2] + (to[2] - a[2]) * k,
		a[3] + (to[3] - a[3]) * k
	)
end

local function smooth(a: number): number
	a = math.clamp(a, 0, 1)
	return a * a * (3 - 2 * a)
end

local function blendRot(a: Vec.Mat, b: Vec.Mat, k: number): Vec.Mat
	local x = Vec.unit(a[1] + (b[1] - a[1]) * k)
	local y = a[2] + (b[2] - a[2]) * k
	y = Vec.unit(y - x * vector.dot(x, y))
	return { x, y, vector.cross(x, y) }
end

local function anchor(on: string, frames: { [string]: any }): (vector, Vec.Mat)
	local right, left = frames.RightHand, frames.LeftHand
	if on == "R" then
		return right.pos, right.rot
	elseif on == "L" then
		return left.pos, left.rot
	elseif on == "LA" then
		return frames.LeftLowerArm.pos, frames.LeftLowerArm.rot
	elseif on == "UT" then
		return frames.UpperTorso.pos, frames.UpperTorso.rot
	elseif on == "mid" then
		local middle = (right.pos + left.pos) * 0.5
		local x = Vec.unit(right.pos - left.pos)
		-- La face lisible regarde les yeux.
		local toEyes = frames.Head.pos - middle
		local z = Vec.unit(toEyes - x * vector.dot(x, toEyes))
		return middle, { x, vector.cross(z, x), z }
	end
	return vector.create(0, Rig.floorY, 0), Ik.origin.rot
end

local function station(s: Station, frames: { [string]: any }): (vector, Vec.Mat)
	local pos, rot = anchor(s.on, frames)
	local turn = s.rot or ZERO
	return pos + Vec.apply(rot, v3(s.at or ZERO)),
		Vec.mul(rot, Vec.euler(turn[1], turn[2], turn[3]))
end

-- Pièces de l'objet à l'instant `t`, dans le repère du HumanoidRootPart. Liste vide avant son apparition.
-- `frames` : positions des membres (Ik.solve, ou celles du vrai personnage).
function GestureTimeline.place(object: Object, frames: { [string]: any }, t: number): { Placed }
	local placed: { Placed } = {}
	if t < object.appear or t > (object.gone or math.huge) then
		return placed
	end
	local stations = object.stations
	local from, to = stations[1], stations[1]
	for _, s in stations do
		if s.t <= t then
			from, to = s, s
		elseif to.t <= t then
			to = s
		end
	end
	local pos, rot = station(from, frames)
	if to ~= from then
		local k = smooth((t - from.t) / math.max(1e-3, to.t - from.t))
		local nextPos, nextRot = station(to, frames)
		pos, rot = pos + (nextPos - pos) * k, blendRot(rot, nextRot, k)
	end
	local gap = vector.magnitude(frames.RightHand.pos - frames.LeftHand.pos)
	if object.ecart ~= nil then
		gap *= smooth((t - object.ecart[1]) / math.max(1e-3, object.ecart[2] - object.ecart[1]))
	end
	local shown = if object.fondu then smooth((t - object.appear) / object.fondu) else 1
	local first, last = object.open[1], object.open[2]
	for index, piece in object.parts do
		local base, baseRot = pos, rot
		if piece.on ~= nil then
			base, baseRot = anchor(piece.on, frames)
		end
		local k = smooth((t - first - (piece.delay or 0)) / math.max(1e-3, last - first))
		local size = lerp3(piece.size, piece.openSize, k)
		local at = lerp3(piece.at or ZERO, piece.openAt, k)
		if piece.stretch ~= nil then
			size = vector.create(math.max(size.x, gap * piece.stretch), size.y, size.z)
		end
		local turn = lerp3(piece.rot or ZERO, piece.openRot, k)
		local pivot = v3(piece.pivot or ZERO) + vector.create(gap * (piece.along or 0), 0, 0)
		local own = Vec.mul(baseRot, Vec.euler(turn.x, turn.y, turn.z))
		local clear = piece.clear or 0
		placed[index] = {
			pos = base + Vec.apply(baseRot, pivot) + Vec.apply(own, at),
			rot = own,
			size = size,
			color = piece.color,
			toColor = piece.openColor,
			mix = k,
			clear = 1 - (1 - clear - ((piece.openClear or clear) - clear) * k) * shown,
		}
	end
	return placed
end

-- Coins des surfaces qui deviennent la page (repère du personnage).
function GestureTimeline.screenCorners(object: Object, placed: { Placed }): { vector }
	local corners = {}
	for index, piece in object.parts do
		local p = placed[index]
		if piece.screen and p ~= nil then
			-- Une surface a deux grands côtés : on ignore l'épaisseur, quel que soit son axe.
			local size, axes = p.size, p.rot
			local u, v = axes[1] * size.x, axes[2] * size.y
			if size.x <= size.y and size.x <= size.z then
				u = axes[3] * size.z
			elseif size.y <= size.x and size.y <= size.z then
				v = axes[3] * size.z
			end
			for _, su in { -0.5, 0.5 } do
				for _, sv in { -0.5, 0.5 } do
					table.insert(corners, p.pos + u * su + v * sv)
				end
			end
		end
	end
	return corners
end

---------------------------------------------------------------------------------------------------
-- Icône d'une émote : sa propre silhouette, vue de trois quarts, dans un carré de `size`. Même format que Glyphs.

local FIGURE_TURN = 32 -- degrés : de face, une révérence serait un simple trait
local LIMBS = {
	{ "RightShoulder", "RightElbow", "RightWrist" },
	{ "LeftShoulder", "LeftElbow", "LeftWrist" },
	{ "RightHip", "RightKnee", "RightAnkle" },
	{ "LeftHip", "LeftKnee", "LeftAnkle" },
}

function GestureTimeline.figure(def: Def, t: number, size: number): { { any } }
	local bones = Ik.solve(AnimDef.sample(def, t) :: any)
	local turn = math.rad(FIGURE_TURN)
	-- Vu de devant : la droite du personnage est à gauche de l'image.
	local function flat(p: vector): { number }
		return { -(p.x * math.cos(turn) + p.z * math.sin(turn)), -p.y }
	end
	local function joint(name: string): { number }
		local j = Rig.joints[name]
		local parent = bones[j.parent]
		return flat(parent.pos + Vec.apply(parent.rot, v3(j.a0)))
	end
	local function hand(name: string): { number }
		return flat(bones[name].pos)
	end
	local lines = {
		{ joint("Neck"), joint("Root") },
		{ joint("RightShoulder"), joint("LeftShoulder") },
		{ joint("RightHip"), joint("LeftHip") },
	}
	for i, limb in LIMBS do
		local line = {}
		for _, name in limb do
			table.insert(line, joint(name))
		end
		if i <= 2 then
			table.insert(line, hand(if i == 1 then "RightHand" else "LeftHand"))
		end
		table.insert(lines, line)
	end
	local head = flat(bones.Head.pos)
	local radius = 0.55
	local left, right = head[1] - radius, head[1] + radius
	local top, bottom = head[2] - radius, head[2] + radius
	for _, line in lines do
		for _, p in line do
			left, right = math.min(left, p[1]), math.max(right, p[1])
			top, bottom = math.min(top, p[2]), math.max(bottom, p[2])
		end
	end
	local margin = size * 0.06
	local scale = (size - margin * 2) / math.max(right - left, bottom - top)
	local ox = size / 2 - (left + right) / 2 * scale
	local oy = size / 2 - (top + bottom) / 2 * scale
	local shapes: { { any } } =
		{ { "d", head[1] * scale + ox, head[2] * scale + oy, radius * scale } }
	for _, line in lines do
		local shape: { any } = { "l" }
		for _, p in line do
			table.insert(shape, p[1] * scale + ox)
			table.insert(shape, p[2] * scale + oy)
		end
		table.insert(shapes, shape)
	end
	return shapes
end

---------------------------------------------------------------------------------------------------
-- Message d'un geste aux autres joueurs : ce que le serveur accepte de relayer.

-- `known` : identifiants existants ; `last` : instant du dernier relais pour ce joueur. Renvoie (accepté, raison).
GestureTimeline.RELAY_GAP = 0.25
function GestureTimeline.canRelay(
	id: any,
	known: { [string]: any },
	now: number,
	last: number?
): (boolean, string?)
	if type(id) ~= "string" or known[id] == nil then
		return false, "unknown"
	end
	if last ~= nil and now - last < GestureTimeline.RELAY_GAP then
		return false, "too_fast"
	end
	return true, nil
end

return GestureTimeline
