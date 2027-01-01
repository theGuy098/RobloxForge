--!strict
-- Compile (une fois, à la demande) toutes les animations d'une catégorie d'arme : combo,
-- animations communes, capacités et briques d'ultime. Les marqueurs sont déduits des données.

local Choreo = require("./Choreo")
local AnimDef = require("./AnimDef")
local Vec = require("./Vec")
local Categories = require("../../data/combat/Categories")
local Bricks = require("../../data/combat/Bricks")
local Balance = require("../../data/combat/Balance")
local GestesArmes = require("../../data/combat/GestesArmes")
local common = require("../../data/combat/moves/common")

export type Hit = { t: number, kind: string }
export type Effect = { t: number, fx: string }
export type Move = { t: number, distance: number, duration: number }
export type Action = {
	anim: AnimDef.AnimDef,
	duration: number,
	hits: { Hit },
	effects: { Effect },
	move: Move?,
	cancelAt: number, -- instant à partir duquel le coup suivant est accepté
	finisher: boolean?,
}
export type Set = {
	category: string,
	family: string,
	weaponSide: string,
	weaponLength: number,
	combo: { Action },
	common: { [string]: AnimDef.AnimDef },
}

local Moveset = {}

local LOWER = { "Root", "RightHip", "RightKnee", "RightAnkle", "LeftHip", "LeftKnee", "LeftAnkle" }

local cache: { [string]: Set } = {}
local actionCache: { [string]: Action } = {}
-- Erreurs de résolution inverse par animation (tests et mise au point).
Moveset.reports = {} :: { [string]: Choreo.Report }

-- Drapeau gestesArmes : jeu de poses refait (data/combat/gestes) à la place de celui de l'arme.
local gestes = false

function Moveset.choisirGestes(actif: boolean)
	if gestes == actif then
		return
	end
	gestes = actif
	table.clear(cache)
end

-- Chorégraphie à compiler. Seules les poses et les images clés changent : durée, impacts et avance sont
-- toujours lus dans le coup d'origine. Les briques (capacités, ultimes) gardent les poses d'origine.
local refaits: { [string]: any } = {}
local function choregraphie(moveset: any): any
	local neuf = if gestes then GestesArmes[moveset.id] else nil
	if not neuf then
		return moveset
	end
	local fait = refaits[moveset.id]
	if not fait then
		fait = table.clone(moveset)
		fait.poses = table.clone(moveset.poses)
		for name, pose in neuf.poses do
			fait.poses[name] = pose
		end
		fait.combo = {}
		for index, step in moveset.combo do
			local copy = table.clone(step)
			copy.keys = neuf.combo[index] or step.keys
			fait.combo[index] = copy
		end
		refaits[moveset.id] = fait
	end
	return fait
end

local function options(moveset: any): Choreo.Options
	return {
		vocabulary = moveset.poses,
		base = moveset.poses.guard,
		weaponSide = moveset.weaponSide,
		weaponLength = moveset.weaponLength,
	}
end

local function marker(markers: { any }, t: number, name: string, param: string?)
	table.insert(
		markers,
		{ t = math.floor(math.max(0, t) * 1000 + 0.5) / 1000, name = name, param = param }
	)
end

-- Marqueurs d'un coup ou d'une brique : traînée pendant la frappe, sons, impacts, fenêtres.
local function markersFor(
	duration: number,
	hits: { Hit },
	effects: { Effect },
	move: Move?,
	cancelAt: number,
	trail: { number }?,
	heavy: boolean
): { any }
	local markers = {}
	if trail then
		marker(markers, trail[1], "TrailOn")
		marker(markers, trail[2], "TrailOff")
	end
	for _, hit in hits do
		marker(markers, hit.t, "Hit", hit.kind)
		marker(markers, hit.t - 0.05, "Sfx", "whoosh")
		marker(markers, hit.t, "CameraShake", if heavy then "fort" else "leger")
	end
	for _, effect in effects do
		local name = if effect.fx == "arcs" then "SlashVfx" else "ImpactVfx"
		marker(markers, effect.t, name, effect.fx)
	end
	if move then
		marker(markers, move.t, "RootMotion", tostring(move.distance))
	end
	marker(markers, cancelAt, "CancelWindowOpen")
	marker(markers, duration, "CancelWindowClose")
	return markers
end

local MELEE = { melee = true }

local function comboAction(
	category: Categories.Category,
	moveset: any,
	index: number,
	step: any,
	previous: any,
	pause: (() -> ())?
): (Action, any)
	local keys = step.keys
	local duration = step.duration
	local hits: { Hit } = {}
	for _, t in step.hits do
		table.insert(hits, { t = t, kind = "combo" })
	end
	local effects: { Effect } = {}
	for _, hit in hits do
		table.insert(
			effects,
			{ t = hit.t, fx = if MELEE[moveset.family] then "arcs" else "projectile" }
		)
	end
	if step.finisher then
		local last = hits[#hits].t
		table.insert(effects, { t = last, fx = "burst" })
		if category.id == "haches" then
			table.insert(effects, { t = last, fx = "fissure" })
			table.insert(effects, { t = last, fx = "debris" })
		elseif category.id == "masses" then
			table.insert(effects, { t = last, fx = "shockwave" })
			table.insert(effects, { t = last, fx = "fissure" })
			table.insert(effects, { t = last, fx = "debris" })
		elseif category.id == "lances" then
			table.insert(effects, { t = last, fx = "cone" })
		elseif category.id == "fleaux" then
			table.insert(effects, { t = last, fx = "ring" })
		elseif moveset.family == "staff" then
			table.insert(effects, { t = step.channel[1], fx = "circle" })
		elseif moveset.family == "bow" or moveset.family == "crossbow" then
			table.insert(effects, { t = last, fx = "heavyProjectile" })
			table.insert(effects, { t = last, fx = "cone" })
		end
	end
	if step.reload then
		table.insert(effects, { t = step.reload[1], fx = "reload" })
	end
	if step.charge then
		table.insert(effects, { t = step.charge[1], fx = "charge" })
	end
	local move: Move? = nil
	if step.advance ~= 0 then
		local first = hits[1].t
		move = {
			t = math.max(0, first - 0.1),
			distance = step.advance,
			duration = math.min(0.18, first),
		}
	end
	local cancelAt = duration * Balance.combo.cancelAt
	local trail = nil
	if MELEE[moveset.family] then
		trail = { math.max(0, hits[1].t - 0.08), math.min(duration, hits[#hits].t + 0.1) }
	end
	local spec = {
		id = string.format("%s.auto.%d", moveset.prefix, index),
		duration = duration,
		keys = keys,
		markers = markersFor(duration, hits, effects, move, cancelAt, trail, step.finisher == true),
	}
	local settings = options(moveset)
	settings.previous = previous
	settings.pause = pause
	local anim, report = Choreo.compile(spec, settings)
	Moveset.reports[anim.id] = report
	local action: Action = {
		anim = anim,
		duration = duration,
		hits = hits,
		effects = effects,
		move = move,
		cancelAt = cancelAt,
		finisher = step.finisher,
	}
	return action, { joints = anim.keyposes[#anim.keyposes].joints, edge = report.edge }
end

-- Brique compilée pour une catégorie et des paramètres donnés (capacités et ultimes).
function Moveset.brick(categoryId: string, name: string, params: { [string]: any }?): Action
	local category = Categories.get(categoryId)
	local moveset = category.moveset
	local key = moveset.id .. "/" .. name
	local full = Bricks.defaults(name)
	local given: { [string]: any } = params or {}
	for field, value in given do
		full[field] = value
	end
	local fields = {}
	for field in full do
		table.insert(fields, field)
	end
	table.sort(fields)
	for _, field in fields do
		key ..= "|" .. field .. "=" .. tostring(full[field])
	end
	local cached = actionCache[key]
	if cached then
		return cached
	end

	local brick = Bricks.build(moveset.family, name, full)
	local duration = brick.duration
	local cancelAt = duration * Balance.skill.cancelAt
	local trail = nil
	if MELEE[moveset.family] then
		local first = if brick.hits[1] then brick.hits[1].t else duration * 0.3
		local last = if brick.hits[1] then brick.hits[#brick.hits].t else duration * 0.7
		trail = {
			math.max(0, math.min(first, brick.move and brick.move.t or first) - 0.08),
			math.min(duration, last + 0.1),
		}
	end
	local spec = {
		id = string.format("%s.brick.%s", moveset.prefix, name),
		duration = duration,
		keys = brick.keys,
		markers = markersFor(
			duration,
			brick.hits,
			brick.effects,
			brick.move,
			cancelAt,
			trail,
			true
		),
	}
	local anim, report = Choreo.compile(spec, options(moveset))
	Moveset.reports[anim.id] = report
	local action: Action = {
		anim = anim,
		duration = duration,
		hits = brick.hits,
		effects = brick.effects,
		move = brick.move,
		cancelAt = cancelAt,
	}
	actionCache[key] = action
	return action
end

-- Tous les finishers reviennent en garde : on leur donne exactement la solution d'articulations
-- de l'attente, sinon le bras se vrille d'un coup quand elle reprend la main.
local function settle(finisher: AnimDef.AnimDef, idle: AnimDef.AnimDef)
	local keys = finisher.keyposes
	local last, before = keys[#keys].joints, keys[#keys - 1].joints
	for name, rest in idle.keyposes[1].joints do
		local from = before[name].rot
		local x, y, z =
			Vec.continuous(rest.rot[1], rest.rot[2], rest.rot[3], from[1], from[2], from[3])
		last[name].rot = { x, y, z }
	end
end

local function strip(def: AnimDef.AnimDef)
	for _, keypose in def.keyposes do
		for _, joint in LOWER do
			keypose.joints[joint] = nil
		end
	end
end

-- Animations d'une catégorie. `pause` (facultatif) est appelé entre deux compilations pour
-- répartir le travail sur plusieurs images.
function Moveset.get(categoryId: string?, pause: (() -> ())?): Set
	local category = Categories.get(categoryId)
	local cached = cache[category.id]
	if cached then
		return cached
	end
	local moveset = choregraphie(category.moveset)
	local combo = {}
	local previous = nil
	for index, step in moveset.combo do
		combo[index], previous = comboAction(category, moveset, index, step, previous, pause)
		if pause then
			pause()
		end
	end
	local animations: { [string]: AnimDef.AnimDef } = {}
	for name, spec in common(moveset) do
		local anim, report = Choreo.compile({
			id = string.format("%s.%s", moveset.prefix, name),
			duration = spec.duration,
			looped = spec.looped,
			priority = spec.priority,
			keys = spec.keys,
		}, options(moveset))
		Moveset.reports[anim.id] = report
		if spec.upperOnly then
			strip(anim)
		end
		animations[name] = anim
		if pause then
			pause()
		end
	end
	settle(combo[#combo].anim, animations.idle)
	local set: Set = {
		category = category.id,
		family = moveset.family,
		weaponSide = moveset.weaponSide,
		weaponLength = moveset.weaponLength,
		combo = combo,
		common = animations,
	}
	cache[category.id] = set
	return set
end

return Moveset
