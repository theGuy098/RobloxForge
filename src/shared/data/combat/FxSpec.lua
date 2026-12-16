--!strict
-- Langage des mises en scène de combat (VFX) : une couche = { t, fx, at, c, c2, ...paramètres }.
-- Ce module décrit uniquement le vocabulaire (effets, ancrages, couleurs, bornes) et le valide ;
-- FxDirector (client) le joue. Les données par catégorie sont dans data/combat/fx/*.lua.
--
--   t   : délai en secondes après le déclencheur de la phase (0 à 1,5)
--   fx  : nom d'un effet de FxSpec.params
--   at  : ancrage = "self" | "tip" | "target" | "front" | "ground_front" | "ground_target"
--   c, c2 : couleur de la palette de l'arme = "primary" | "secondary" | "glow" | "white" | "dark"
--   n   : distance (studs) devant le personnage pour "front" / "ground_front"
--   les autres champs sont des paramètres bornés (voir FxSpec.params)

export type Layer = { [string]: any }
export type Phase = { arc: string?, layers: { Layer } }

local FxSpec = {}

FxSpec.anchors = {
	self = true,
	tip = true,
	target = true,
	front = true,
	ground_front = true,
	ground_target = true,
}
FxSpec.colors = { primary = true, secondary = true, glow = true, white = true, dark = true }
FxSpec.arcs = { net = true, onde = true, eclats = true, dechire = true }
FxSpec.maxLayers = 14 -- par phase : au-delà, trop cher sur mobile
FxSpec.maxTime = 1.5

-- Bornes { min, max, défaut }. Un champ absent de la couche prend son défaut.
FxSpec.params = {
	flash = { size = { 1, 14, 4 }, life = { 0.05, 0.6, 0.16 } },
	ring = { radius = { 2, 36, 8 }, life = { 0.1, 1.2, 0.4 }, flat = { 0, 1, 1 } },
	shock = { radius = { 3, 30, 9 } },
	sparks = {
		count = { 3, 60, 14 },
		speed = { 8, 90, 38 },
		size = { 0.3, 2, 0.9 },
		life = { 0.1, 0.8, 0.3 },
		spread = { 5, 180, 70 },
		gravity = { -20, 80, 25 },
	},
	streaks = {
		count = { 4, 40, 14 },
		length = { 1, 10, 4 },
		spread = { 5, 180, 35 },
		speed = { 30, 140, 80 },
		life = { 0.08, 0.5, 0.2 },
	},
	slash = {
		length = { 3, 34, 12 },
		width = { 0.08, 1.6, 0.35 },
		roll = { -90, 90, 0 },
		life = { 0.08, 0.6, 0.22 },
		lift = { -2, 6, 1.4 },
	},
	cross = {
		length = { 4, 34, 14 },
		width = { 0.08, 1.2, 0.3 },
		life = { 0.12, 0.7, 0.3 },
		lift = { 0, 6, 2 },
	},
	bolt = {
		length = { 3, 40, 12 },
		count = { 1, 7, 3 },
		jitter = { 0.05, 0.6, 0.22 },
		width = { 0.1, 0.9, 0.25 },
		life = { 0.06, 0.5, 0.18 },
		spread = { 0, 180, 40 },
	},
	shards = {
		count = { 4, 40, 14 },
		length = { 1, 9, 3.5 },
		speed = { 12, 70, 34 },
		life = { 0.15, 1, 0.45 },
	},
	dust = {
		count = { 2, 30, 8 },
		size = { 1, 10, 3.5 },
		speed = { 2, 30, 9 },
		life = { 0.2, 1.4, 0.6 },
	},
	debris = { count = { 3, 40, 14 }, power = { 8, 60, 26 } },
	fissure = { length = { 4, 34, 14 }, branches = { 1, 9, 4 } },
	scorch = { radius = { 2, 14, 5 } },
	circle = { radius = { 3, 16, 7 }, life = { 0.3, 2.5, 1 } },
	afterimage = {},
	light = { range = { 8, 44, 18 }, brightness = { 1, 7, 3 }, life = { 0.06, 0.5, 0.2 } },
	shake = { power = { 0.04, 0.7, 0.2 }, life = { 0.05, 0.5, 0.18 } },
	hitstop = { life = { 0.02, 0.16, 0.06 } },
	fov = { amount = { -14, 14, 4 }, life = { 0.05, 0.5, 0.2 } },
	tint = { strength = { 0.05, 0.7, 0.25 }, life = { 0.05, 0.8, 0.25 } },
	vignette = { strength = { 0.1, 0.9, 0.5 }, life = { 0.1, 1.2, 0.4 } },
	-- Effets de zone et de portée, hérités de CombatFx (mêmes noms de paramètres que Bricks.bounds).
	wave = {
		range = { 8, 34, 20 },
		width = { 2, 10, 5 },
		speed = { 40, 140, 85 },
		cross = { 0, 1, 0 },
	},
	beam = { range = { 10, 42, 28 }, width = { 1.5, 6, 3 }, life = { 0.15, 1.2, 0.4 } },
	nova = { radius = { 5, 14, 9 } },
	meteor = { radius = { 4, 11, 7 }, fall = { 0.3, 1.2, 0.6 } },
	rain = { radius = { 5, 13, 8 }, count = { 6, 24, 14 } },
	summon = { radius = { 5, 11, 8 }, count = { 3, 12, 6 } },
	cone = { length = { 3, 16, 8 }, angle = { 25, 180, 80 } },
	projectile = { range = { 10, 60, 30 }, speed = { 40, 220, 120 }, heavy = { 0, 1, 0 } },
	charge = { life = { 0.2, 1.4, 0.6 } },
} :: { [string]: { [string]: { number } } }

local COMMON = { t = true, fx = true, at = true, c = true, c2 = true, n = true, side = true }

-- Valeur effective d'un paramètre (défaut, puis bornée).
function FxSpec.value(layer: Layer, name: string): number
	local bounds = (FxSpec.params[layer.fx] :: any)[name]
	local given = layer[name]
	if type(given) ~= "number" then
		return bounds[3]
	end
	return math.clamp(given, bounds[1], bounds[2])
end

-- Liste d'erreurs d'une couche (vide si valide).
function FxSpec.check(layer: Layer): { string }
	local errors: { string } = {}
	local bounds = FxSpec.params[layer.fx]
	if not bounds then
		return { `effet inconnu « {tostring(layer.fx)} »` }
	end
	if type(layer.t) ~= "number" or layer.t < 0 or layer.t > FxSpec.maxTime then
		table.insert(errors, `{layer.fx}: t doit être dans [0 ; {FxSpec.maxTime}]`)
	end
	if layer.at ~= nil and not FxSpec.anchors[layer.at] then
		table.insert(errors, `{layer.fx}: ancrage « {tostring(layer.at)} » inconnu`)
	end
	for _, key in { "c", "c2" } do
		if layer[key] ~= nil and not FxSpec.colors[layer[key]] then
			table.insert(errors, `{layer.fx}: couleur « {tostring(layer[key])} » inconnue`)
		end
	end
	if layer.n ~= nil and (type(layer.n) ~= "number" or layer.n < -10 or layer.n > 40) then
		table.insert(errors, `{layer.fx}: n hors bornes`)
	end
	if layer.side ~= nil and layer.side ~= "left" and layer.side ~= "right" then
		table.insert(errors, `{layer.fx}: side = "left" ou "right"`)
	end
	for key, value in layer do
		if not COMMON[key] then
			local range = (bounds :: any)[key]
			if range == nil then
				table.insert(errors, `{layer.fx}: paramètre « {key} » inconnu`)
			elseif type(value) ~= "number" or value < range[1] or value > range[2] then
				table.insert(
					errors,
					`{layer.fx}: {key} = {tostring(value)} hors de [{range[1]} ; {range[2]}]`
				)
			end
		end
	end
	return errors
end

function FxSpec.checkPhase(phase: Phase): { string }
	local errors: { string } = {}
	if phase.arc ~= nil and not FxSpec.arcs[phase.arc] then
		table.insert(errors, `arc « {tostring(phase.arc)} » inconnu`)
	end
	if type(phase.layers) ~= "table" then
		return { "layers manquant" }
	end
	if #phase.layers > FxSpec.maxLayers then
		table.insert(errors, `{#phase.layers} couches (max {FxSpec.maxLayers})`)
	end
	for _, layer in phase.layers do
		for _, message in FxSpec.check(layer) do
			table.insert(errors, message)
		end
	end
	return errors
end

return FxSpec
