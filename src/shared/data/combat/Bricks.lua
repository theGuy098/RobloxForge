--!strict
-- Bibliothèque de briques (§7) : 8 par famille d'arme. Chaque brique est une chorégraphie
-- construite sur le vocabulaire de poses de la catégorie, plus ses impacts, ses effets et son
-- éventuel déplacement. Les chiffres de dégâts et de portée viennent de Balance.

export type Hit = { t: number, kind: string }
export type Fx = { t: number, fx: string }
export type Move = { t: number, distance: number, duration: number }
export type Brick = {
	duration: number,
	keys: { any },
	hits: { Hit },
	effects: { Fx },
	move: Move?,
}

export type Params = { [string]: any }

local Bricks = {}

-- Bornes des paramètres : { min, max, défaut } ; les booléens sont notés directement.
Bricks.bounds = {
	dash_slash = { distance = { 6, 20, 14 }, arcs = { 1, 3, 2 }, debris = true },
	leap_slam = { distance = { 4, 14, 9 }, radius = { 5, 12, 8 }, fissures = { 0, 10, 5 } },
	whirlwind = { turns = { 1, 3, 1 }, radius = { 5, 10, 7 } },
	flurry = { count = { 3, 6, 4 } },
	wave = { range = { 12, 30, 20 }, width = { 3, 8, 5 }, speed = { 60, 120, 85 }, cross = false },
	charged_strike = { charge = { 0.2, 0.6, 0.35 }, radius = { 6, 10, 8 } },
	rising = { height = { 1, 3, 1.6 } },
	pierce = { range = { 8, 16, 12 } },
	volley = { count = { 2, 5, 3 } },
	charged_shot = { charge = { 0.2, 0.6, 0.35 }, range = { 40, 60, 50 } },
	backflip_shot = { distance = { 8, 14, 11 }, count = { 1, 5, 3 } },
	rain = { radius = { 6, 12, 9 }, count = { 8, 20, 14 } },
	fan_shot = { count = { 3, 7, 5 }, angle = { 20, 60, 40 } },
	kneel_shot = { range = { 40, 60, 48 } },
	spin_shot = { count = { 4, 10, 6 } },
	ground_shot = { radius = { 5, 9, 7 } },
	bolt = { count = { 1, 4, 2 } },
	channel = { duration = { 0.8, 2.0, 1.2 }, ticks = { 3, 8, 5 }, radius = { 5, 9, 7 } },
	nova = { radius = { 7, 12, 9 } },
	meteor = { radius = { 6, 10, 8 }, count = { 1, 5, 2 } },
	beam = { range = { 20, 40, 30 }, width = { 2, 5, 3 } },
	whirl = { radius = { 6, 10, 8 }, turns = { 1, 2, 1 } },
	leap_cast = { height = { 1, 3, 1.5 }, radius = { 6, 9, 7 } },
	summon = { radius = { 6, 10, 8 }, count = { 4, 10, 6 } },
} :: { [string]: { [string]: any } }

Bricks.families = {
	melee = {
		"dash_slash",
		"leap_slam",
		"whirlwind",
		"flurry",
		"wave",
		"charged_strike",
		"rising",
		"pierce",
	},
	bow = {
		"volley",
		"charged_shot",
		"backflip_shot",
		"rain",
		"fan_shot",
		"kneel_shot",
		"spin_shot",
		"ground_shot",
	},
	crossbow = {
		"volley",
		"charged_shot",
		"backflip_shot",
		"rain",
		"fan_shot",
		"kneel_shot",
		"spin_shot",
		"ground_shot",
	},
	staff = { "bolt", "channel", "nova", "meteor", "beam", "whirl", "leap_cast", "summon" },
} :: { [string]: { string } }

local function round(t: number): number
	return math.floor(t * 1000 + 0.5) / 1000
end

local function key(
	t: number,
	pose: string,
	style: string?,
	direction: string?,
	extra: { [string]: any }?
): any
	local k: { [string]: any } =
		{ t = round(t), pose = pose, ease = { style or "Sine", direction or "InOut" } }
	if extra then
		for name, value in extra do
			k[name] = value
		end
	end
	return k
end

-- Tour complet : quatre poses « bras tendu » réparties sur le tour.
local function spin(keys: { any }, from: number, duration: number, turns: number, pose: string)
	local count = math.floor(turns) * 4
	for i = 1, count do
		table.insert(
			keys,
			key(from + duration * i / count, pose, "Linear", "InOut", { hips = { yaw = 90 * i } })
		)
	end
end

local melee: { [string]: (Params) -> Brick } = {
	dash_slash = function(p: Params): Brick
		local effects =
			{ { t = 0.14, fx = "dash" }, { t = 0.36, fx = "arcs" }, { t = 0.36, fx = "burst" } }
		if p.debris then
			table.insert(effects, { t = 0.37, fx = "debris" })
		end
		return {
			duration = 0.66,
			keys = {
				key(0, "guard"),
				key(0.10, "thrustWind", "Quad", "Out"),
				key(0.16, "thrust", "Quad", "In"),
				key(0.34, "thrust", "Linear"),
				key(0.42, "throughL", "Quad", "Out"),
				key(0.66, "guard"),
			},
			hits = { { t = 0.36, kind = "dash" } },
			effects = effects,
			move = { t = 0.12, distance = p.distance, duration = 0.2 },
		}
	end,
	leap_slam = function(p: Params): Brick
		return {
			duration = 0.92,
			keys = {
				key(0, "guard"),
				key(0.16, "low", "Sine", "Out"),
				key(0.34, "windUp", "Quad", "Out", { air = 1.8 }),
				key(0.46, "windUp", "Sine", "InOut", { air = 1.4 }),
				key(0.55, "slam", "Cubic", "In", { air = 0 }),
				key(0.70, "slam", "Quad", "Out"),
				key(0.92, "guard"),
			},
			hits = { { t = 0.55, kind = "slam" } },
			effects = {
				{ t = 0.55, fx = "shockwave" },
				{ t = 0.55, fx = "fissure" },
				{ t = 0.55, fx = "debris" },
			},
			move = { t = 0.18, distance = p.distance, duration = 0.34 },
		}
	end,
	whirlwind = function(p: Params): Brick
		local turns = math.floor(p.turns)
		local spinTime = 0.3 * turns
		local keys = {
			key(0, "guard"),
			key(0.12, "windR", "Sine", "Out"),
			key(0.18, "side", "Quad", "In", { hips = { yaw = 0 } }),
		}
		spin(keys, 0.18, spinTime, turns, "side")
		local yaw = 360 * turns
		table.insert(
			keys,
			key(
				0.18 + spinTime + 0.08,
				"throughL",
				"Quad",
				"Out",
				{ space = "world", head = "target", hips = { yaw = yaw + 18 } }
			)
		)
		table.insert(
			keys,
			key(0.18 + spinTime + 0.28, "guard", "Sine", "InOut", { hips = { yaw = yaw - 12 } })
		)
		local hits = {}
		local effects = {}
		for i = 1, turns do
			local at = round(0.18 + 0.3 * (i - 0.5))
			table.insert(hits, { t = at, kind = "spin" })
			table.insert(effects, { t = at, fx = "ring" })
		end
		return {
			duration = round(0.18 + spinTime + 0.28),
			keys = keys,
			hits = hits,
			effects = effects,
		}
	end,
	flurry = function(p: Params): Brick
		local count = math.floor(p.count)
		local keys = { key(0, "guard") }
		local hits, effects = {}, {}
		local t = 0.04
		for i = 1, count do
			local right = i % 2 == 1
			table.insert(keys, key(t + 0.02, if right then "windR" else "windL", "Sine", "Out"))
			table.insert(keys, key(t + 0.08, "front", "Quad", "In"))
			table.insert(
				keys,
				key(t + 0.12, if right then "throughL" else "throughR", "Quad", "Out")
			)
			table.insert(hits, { t = round(t + 0.08), kind = "flurry" })
			table.insert(effects, { t = round(t + 0.08), fx = "arcs" })
			t += 0.14
		end
		table.insert(keys, key(t + 0.2, "guard"))
		return {
			duration = round(t + 0.2),
			keys = keys,
			hits = hits,
			effects = effects,
			move = { t = 0.06, distance = 3, duration = round(t - 0.1) },
		}
	end,
	wave = function(p: Params): Brick
		local keys = {
			key(0, "guard"),
			key(0.24, "windUp", "Sine", "Out"),
			key(0.32, "windUp", "Sine", "InOut"),
			key(0.40, "slam", "Cubic", "In"),
			key(0.52, "slam", "Quad", "Out"),
			key(0.76, "guard"),
		}
		local effects = { { t = 0.40, fx = "wave" }, { t = 0.40, fx = "arcs" } }
		local hits = { { t = 0.40, kind = "wave" } }
		if p.cross then
			keys = {
				key(0, "guard"),
				key(0.20, "windR", "Sine", "Out"),
				key(0.28, "throughL", "Quad", "In"),
				key(0.40, "windL", "Sine", "Out"),
				key(0.48, "throughR", "Quad", "In"),
				key(0.76, "guard"),
			}
			hits = { { t = 0.28, kind = "wave" }, { t = 0.48, kind = "wave" } }
			effects = {
				{ t = 0.26, fx = "wave" },
				{ t = 0.28, fx = "arcs" },
				{ t = 0.46, fx = "wave" },
				{ t = 0.48, fx = "arcs" },
			}
		end
		return { duration = 0.76, keys = keys, hits = hits, effects = effects }
	end,
	charged_strike = function(p: Params): Brick
		local ready = 0.2 + p.charge
		return {
			duration = round(ready + 0.45),
			keys = {
				key(0, "guard"),
				key(0.2, "windR", "Sine", "Out"),
				key(ready, "windR", "Sine", "InOut", { chest = { yaw = -52, lean = 10 } }),
				key(ready + 0.08, "front", "Cubic", "In"),
				key(ready + 0.18, "throughL", "Back", "Out"),
				key(ready + 0.45, "guard"),
			},
			hits = { { t = round(ready + 0.08), kind = "heavy" } },
			effects = {
				{ t = 0.2, fx = "charge" },
				{ t = round(ready + 0.08), fx = "arcs" },
				{ t = round(ready + 0.1), fx = "burst" },
			},
			move = { t = ready, distance = 3, duration = 0.1 },
		}
	end,
	rising = function(p: Params): Brick
		return {
			duration = 0.64,
			keys = {
				key(0, "guard"),
				key(0.14, "low", "Sine", "Out"),
				key(0.24, "windUp", "Quad", "In", { air = p.height * 0.6 }),
				key(0.36, "windUp", "Sine", "Out", { air = p.height }),
				key(0.52, "front", "Quad", "In", { air = 0 }),
				key(0.64, "guard"),
			},
			hits = { { t = 0.22, kind = "rise" } },
			effects = { { t = 0.22, fx = "arcs" }, { t = 0.15, fx = "dust" } },
			move = { t = 0.14, distance = 3, duration = 0.14 },
		}
	end,
	pierce = function(_: Params): Brick
		return {
			duration = 0.62,
			keys = {
				key(0, "guard"),
				key(0.18, "thrustWind", "Sine", "Out"),
				key(0.25, "thrust", "Cubic", "In"),
				key(0.44, "thrust", "Linear"),
				key(0.62, "guard"),
			},
			hits = { { t = 0.26, kind = "line" } },
			effects = { { t = 0.25, fx = "cone" }, { t = 0.25, fx = "streak" } },
			move = { t = 0.2, distance = 4, duration = 0.08 },
		}
	end,
}

-- Tir élémentaire : arc (carquois, encoche, bandé) ou arbalète (visée, recul).
-- Renvoie l'instant du lâcher et l'instant à partir duquel le tir suivant peut commencer.
local function shotKeys(bow: boolean, keys: { any }, at: number): (number, number)
	if bow then
		table.insert(keys, key(at + 0.05, "quiver", "Quad", "Out"))
		table.insert(keys, key(at + 0.1, "nock"))
		table.insert(keys, key(at + 0.18, "draw", "Quad", "Out"))
		table.insert(keys, key(at + 0.21, "release", "Quad", "In"))
		return round(at + 0.21), round(at + 0.23)
	end
	table.insert(keys, key(at + 0.05, "aim", "Sine", "Out"))
	table.insert(keys, key(at + 0.09, "recoil", "Quad", "Out"))
	table.insert(keys, key(at + 0.14, "aim"))
	return round(at + 0.05), round(at + 0.14)
end

local function ranged(bow: boolean): { [string]: (Params) -> Brick }
	local recoil = if bow then "follow" else "recoil"
	local release = if bow then "release" else "aim"
	local draw = if bow then "draw" else "aim"
	return {
		volley = function(p: Params): Brick
			local keys = { key(0, "guard") }
			local hits, effects = {}, {}
			local t = 0
			for _ = 1, math.floor(p.count) do
				local at, after = shotKeys(bow, keys, t)
				table.insert(hits, { t = at, kind = "shot" })
				table.insert(effects, { t = at, fx = "projectile" })
				t = after
			end
			table.insert(keys, key(t + 0.2, "guard"))
			return { duration = round(t + 0.2), keys = keys, hits = hits, effects = effects }
		end,
		charged_shot = function(p: Params): Brick
			local ready = 0.24 + p.charge
			return {
				duration = round(ready + 0.34),
				keys = {
					key(0, "guard"),
					key(0.12, if bow then "nock" else "aim"),
					key(0.24, draw, "Quad", "Out"),
					key(ready, draw, "Sine", "InOut", { hips = { y = -0.75 } }),
					key(ready + 0.03, release, "Quad", "In"),
					key(ready + 0.12, recoil, "Quad", "Out", { hips = { z = 0.3 } }),
					key(ready + 0.34, "guard"),
				},
				hits = { { t = round(ready + 0.03), kind = "pierce" } },
				effects = {
					{ t = 0.2, fx = "charge" },
					{ t = round(ready + 0.03), fx = "heavyProjectile" },
					{ t = round(ready + 0.03), fx = "cone" },
				},
				move = { t = ready + 0.03, distance = -1.5, duration = 0.1 },
			}
		end,
		backflip_shot = function(p: Params): Brick
			local keys = {
				key(0, "guard"),
				key(0.1, "crouch", "Sine", "Out"),
				key(0.26, "flip", "Quad", "Out"),
			}
			local hits, effects = {}, { { t = 0.12, fx = "dust" } }
			local t = 0.3
			for i = 1, math.floor(p.count) do
				table.insert(
					keys,
					key(t, release, "Quad", "In", { air = math.max(0, 1.6 - 0.4 * i) })
				)
				table.insert(hits, { t = round(t), kind = "shot" })
				table.insert(effects, { t = round(t), fx = "projectile" })
				t += 0.09
			end
			table.insert(keys, key(t + 0.08, "crouch", "Quad", "Out", { air = 0 }))
			table.insert(keys, key(t + 0.3, "guard"))
			return {
				duration = round(t + 0.3),
				keys = keys,
				hits = hits,
				effects = effects,
				move = { t = 0.12, distance = -p.distance, duration = 0.3 },
			}
		end,
		rain = function(_: Params): Brick
			return {
				duration = 0.95,
				keys = {
					key(0, "guard"),
					key(0.18, "aimUp", "Sine", "Out"),
					key(0.34, "releaseUp", "Quad", "In"),
					key(0.46, "aimUp", "Sine", "InOut"),
					key(0.56, "releaseUp", "Quad", "In"),
					key(0.95, "guard"),
				},
				hits = {
					{ t = 0.62, kind = "rain" },
					{ t = 0.78, kind = "rain" },
					{ t = 0.94, kind = "rain" },
				},
				effects = {
					{ t = 0.34, fx = "skyShot" },
					{ t = 0.56, fx = "skyShot" },
					{ t = 0.5, fx = "rain" },
				},
			}
		end,
		fan_shot = function(_: Params): Brick
			return {
				duration = 0.6,
				keys = {
					key(0, "guard"),
					key(0.14, "crouch", "Sine", "Out"),
					key(0.28, release, "Quad", "In"),
					key(0.38, recoil, "Quad", "Out"),
					key(0.6, "guard"),
				},
				hits = { { t = 0.28, kind = "fan" } },
				effects = { { t = 0.28, fx = "fan" }, { t = 0.28, fx = "cone" } },
			}
		end,
		kneel_shot = function(_: Params): Brick
			return {
				duration = 0.85,
				keys = {
					key(0, "guard"),
					key(0.22, "kneel", "Quad", "Out"),
					key(0.48, "kneel", "Linear"),
					key(0.56, if bow then "recoil" else "kneelRecoil", "Quad", "Out"),
					key(0.85, "guard"),
				},
				hits = { { t = 0.5, kind = "pierce" } },
				effects = {
					{ t = 0.22, fx = "charge" },
					{ t = 0.5, fx = "heavyProjectile" },
					{ t = 0.5, fx = "cone" },
					{ t = 0.51, fx = "dust" },
				},
				move = { t = 0.5, distance = -2.5, duration = 0.12 },
			}
		end,
		spin_shot = function(p: Params): Brick
			local keys = {
				key(0, "guard"),
				key(0.1, "crouch", "Sine", "Out"),
				key(0.16, "side", "Quad", "In", { hips = { yaw = 0 } }),
			}
			spin(keys, 0.16, 0.36, 1, "side")
			table.insert(
				keys,
				key(
					0.74,
					"guard",
					"Sine",
					"InOut",
					{ space = "world", head = "target", hips = { yaw = 345 } }
				)
			)
			local hits, effects = {}, {}
			local count = math.floor(p.count)
			for i = 1, count do
				local at = round(0.16 + 0.36 * (i - 0.5) / count)
				table.insert(hits, { t = at, kind = "spinShot" })
				table.insert(effects, { t = at, fx = "projectile" })
			end
			return { duration = 0.74, keys = keys, hits = hits, effects = effects }
		end,
		ground_shot = function(_: Params): Brick
			return {
				duration = 0.66,
				keys = {
					key(0, "guard"),
					key(0.2, "crouch", "Sine", "Out"),
					key(0.34, release, "Quad", "In", {
						hand = if bow then { -0.2, -0.7, -1.8 } else { -0.05, -0.55, -1.35 },
						blade = { 0, -0.5, -0.87 },
					}),
					key(0.44, recoil, "Quad", "Out"),
					key(0.66, "guard"),
				},
				hits = { { t = 0.34, kind = "groundShot" } },
				effects = {
					{ t = 0.34, fx = "projectile" },
					{ t = 0.4, fx = "shockwave" },
					{ t = 0.4, fx = "debris" },
				},
			}
		end,
	}
end

local staff: { [string]: (Params) -> Brick } = {
	bolt = function(p: Params): Brick
		local keys = { key(0, "guard") }
		local hits, effects = {}, {}
		local t = 0
		for i = 1, math.floor(p.count) do
			table.insert(
				keys,
				key(t + 0.08, if i % 2 == 1 then "windR" else "windL", "Sine", "Out")
			)
			table.insert(keys, key(t + 0.16, "pointF", "Quad", "In"))
			table.insert(hits, { t = round(t + 0.16), kind = "bolt" })
			table.insert(effects, { t = round(t + 0.16), fx = "projectile" })
			t += 0.2
		end
		table.insert(keys, key(t + 0.2, "guard"))
		return { duration = round(t + 0.2), keys = keys, hits = hits, effects = effects }
	end,
	channel = function(p: Params): Brick
		local hold = 0.24 + p.duration
		local hits, effects = {}, { { t = 0.12, fx = "circle" }, { t = 0.24, fx = "channel" } }
		local ticks = math.floor(p.ticks)
		for i = 1, ticks do
			table.insert(hits, { t = round(0.24 + p.duration * i / (ticks + 0.5)), kind = "tick" })
		end
		return {
			duration = round(hold + 0.24),
			keys = {
				key(0, "guard"),
				key(0.24, "twoHand", "Sine", "Out"),
				key(
					0.24 + p.duration * 0.5,
					"twoHand",
					"Sine",
					"InOut",
					{ hips = { y = -0.82 }, chest = { lean = 16 } }
				),
				key(hold, "twoHand", "Sine", "InOut"),
				key(hold + 0.24, "guard"),
			},
			hits = hits,
			effects = effects,
		}
	end,
	nova = function(_: Params): Brick
		return {
			duration = 0.9,
			keys = {
				key(0, "guard"),
				key(0.22, "raise", "Quad", "Out"),
				key(0.42, "channel", "Sine", "InOut"),
				key(0.5, "slam", "Cubic", "In"),
				key(0.66, "hold", "Quad", "Out"),
				key(0.9, "guard"),
			},
			hits = { { t = 0.5, kind = "nova" } },
			effects = {
				{ t = 0.22, fx = "charge" },
				{ t = 0.5, fx = "nova" },
				{ t = 0.5, fx = "shockwave" },
			},
		}
	end,
	meteor = function(p: Params): Brick
		local hits, effects = {}, { { t = 0.2, fx = "circle" } }
		for i = 1, math.floor(p.count) do
			table.insert(effects, { t = round(0.45 + 0.12 * (i - 1)), fx = "meteor" })
			table.insert(hits, { t = round(0.72 + 0.12 * (i - 1)), kind = "meteor" })
		end
		local finish = 0.72 + 0.12 * (math.floor(p.count) - 1)
		return {
			duration = round(finish + 0.3),
			keys = {
				key(0, "guard"),
				key(0.2, "raise", "Quad", "Out"),
				key(0.44, "channel", "Sine", "InOut"),
				key(0.55, "pointF", "Cubic", "In"),
				key(finish, "pointF", "Linear"),
				key(finish + 0.3, "guard"),
			},
			hits = hits,
			effects = effects,
		}
	end,
	beam = function(_: Params): Brick
		return {
			duration = 1.0,
			keys = {
				key(0, "guard"),
				key(0.2, "windR", "Sine", "Out"),
				key(0.34, "twoHand", "Cubic", "In"),
				key(0.74, "twoHand", "Linear", "InOut", { hips = { z = 0.22 } }),
				key(1.0, "guard"),
			},
			hits = {
				{ t = 0.36, kind = "beam" },
				{ t = 0.52, kind = "beam" },
				{ t = 0.68, kind = "beam" },
			},
			effects = { { t = 0.18, fx = "charge" }, { t = 0.34, fx = "beam" } },
		}
	end,
	whirl = function(p: Params): Brick
		local turns = math.floor(p.turns)
		local keys = {
			key(0, "guard"),
			key(0.14, "windR", "Sine", "Out"),
			key(0.2, "side", "Quad", "In", { hips = { yaw = 0 } }),
		}
		spin(keys, 0.2, 0.34 * turns, turns, "side")
		table.insert(
			keys,
			key(
				0.2 + 0.34 * turns + 0.26,
				"guard",
				"Sine",
				"InOut",
				{ space = "world", head = "target", hips = { yaw = 360 * turns - 10 } }
			)
		)
		local hits, effects = {}, {}
		for i = 1, turns do
			local at = round(0.2 + 0.34 * (i - 0.5))
			table.insert(hits, { t = at, kind = "spin" })
			table.insert(effects, { t = at, fx = "ring" })
		end
		return {
			duration = round(0.2 + 0.34 * turns + 0.26),
			keys = keys,
			hits = hits,
			effects = effects,
		}
	end,
	leap_cast = function(p: Params): Brick
		return {
			duration = 0.95,
			keys = {
				key(0, "guard"),
				key(0.14, "windR", "Sine", "Out"),
				key(0.34, "raise", "Quad", "Out", { air = p.height }),
				key(0.46, "raise", "Sine", "InOut", { air = p.height * 0.85 }),
				key(0.58, "slam", "Cubic", "In", { air = 0 }),
				key(0.74, "hold", "Quad", "Out"),
				key(0.95, "guard"),
			},
			hits = { { t = 0.58, kind = "nova" } },
			effects = {
				{ t = 0.14, fx = "dust" },
				{ t = 0.58, fx = "nova" },
				{ t = 0.58, fx = "debris" },
			},
			move = { t = 0.14, distance = 5, duration = 0.4 },
		}
	end,
	summon = function(_: Params): Brick
		return {
			duration = 1.05,
			keys = {
				key(0, "guard"),
				key(0.2, "wide", "Quad", "Out"),
				key(0.34, "slam", "Cubic", "In"),
				key(0.5, "wide", "Sine", "Out"),
				key(0.66, "slam", "Cubic", "In"),
				key(0.8, "hold", "Quad", "Out"),
				key(1.05, "guard"),
			},
			hits = { { t = 0.4, kind = "summon" }, { t = 0.72, kind = "summon" } },
			effects = {
				{ t = 0.2, fx = "circle" },
				{ t = 0.34, fx = "summon" },
				{ t = 0.66, fx = "summon" },
			},
		}
	end,
}

local bowBricks = ranged(true)
local crossbowBricks = ranged(false)

local library: { [string]: { [string]: (Params) -> Brick } } =
	{ melee = melee, bow = bowBricks, crossbow = crossbowBricks, staff = staff }

-- Paramètres complétés par les valeurs par défaut.
function Bricks.defaults(name: string): Params
	local out: Params = {}
	local bounds: { [string]: any } = Bricks.bounds[name] or {}
	for field, bound in bounds do
		out[field] = if type(bound) == "table" then bound[3] else bound
	end
	return out
end

function Bricks.validate(name: string, params: Params): { string }
	local errors = {}
	local bounds = Bricks.bounds[name]
	if bounds == nil then
		return { "brique inconnue " .. name }
	end
	for field, value in params do
		local bound = bounds[field]
		if bound == nil then
			table.insert(errors, name .. " : paramètre inconnu " .. field)
		elseif type(bound) == "table" then
			if type(value) ~= "number" or value < bound[1] or value > bound[2] then
				table.insert(errors, name .. " : " .. field .. " hors bornes")
			end
		elseif type(value) ~= "boolean" then
			table.insert(errors, name .. " : " .. field .. " doit être un booléen")
		end
	end
	return errors
end

function Bricks.build(family: string, name: string, params: Params?): Brick
	local full = Bricks.defaults(name)
	for field, value in params or {} :: Params do
		full[field] = value
	end
	local builder = library[family][name]
	assert(builder, "brique " .. name .. " absente de la famille " .. family)
	return builder(full)
end

return Bricks
