--!nocheck
-- Effets visuels d'armure. Données uniquement ; le client les joue (format : shared/logic/Vfx.lua).
-- Identités : leger = tissu/cuir, feuilles et plumes, vert clair ; moyen = mailles, étincelles bleutées ;
-- lourd = métal, éclats et anneau au sol, orange/doré.

local effects = {
	-- Auras permanentes (loop = true, count <= 20, somme <= 80) : rare 1 couche, epique 2, legendaire 3.
	aura_leger_rare = {
		layers = {
			{
				kind = "aura",
				anchor = "caster",
				texture = "leaf",
				color = { 120, 220, 150 },
				size = 0.4,
				duration = 1.5,
				count = 5,
				loop = true,
			},
		},
	},
	aura_leger_epique = {
		layers = {
			{
				kind = "aura",
				anchor = "caster",
				texture = "leaf",
				color = { 120, 220, 150 },
				color2 = { 200, 255, 190 },
				size = 0.4,
				duration = 1.5,
				count = 6,
				loop = true,
			},
			{
				kind = "orbit",
				anchor = "caster",
				texture = "feather",
				color = { 170, 235, 160 },
				size = 0.3,
				duration = 2,
				count = 4,
				speed = 6,
				loop = true,
			},
		},
	},
	aura_leger_legendaire = {
		layers = {
			{
				kind = "aura",
				anchor = "caster",
				texture = "leaf",
				color = { 120, 220, 150 },
				color2 = { 200, 255, 190 },
				size = 0.4,
				duration = 1.5,
				count = 5,
				loop = true,
			},
			{
				kind = "orbit",
				anchor = "caster",
				texture = "feather",
				color = { 170, 235, 160 },
				size = 0.3,
				duration = 2,
				count = 4,
				speed = 6,
				loop = true,
			},
			{
				kind = "ring",
				anchor = "ground",
				texture = "leaf",
				color = { 220, 255, 200 },
				size = 3,
				duration = 2,
				count = 3,
				loop = true,
			},
		},
	},
	aura_moyen_rare = {
		layers = {
			{
				kind = "aura",
				anchor = "caster",
				texture = "spark",
				color = { 150, 200, 255 },
				size = 0.4,
				duration = 1.2,
				count = 6,
				loop = true,
			},
		},
	},
	aura_moyen_epique = {
		layers = {
			{
				kind = "aura",
				anchor = "caster",
				texture = "spark",
				color = { 150, 200, 255 },
				color2 = { 210, 230, 255 },
				size = 0.4,
				duration = 1.2,
				count = 6,
				loop = true,
			},
			{
				kind = "orbit",
				anchor = "caster",
				texture = "bolt",
				color = { 120, 170, 255 },
				size = 0.3,
				duration = 1.5,
				count = 4,
				speed = 8,
				loop = true,
			},
		},
	},
	aura_moyen_legendaire = {
		layers = {
			{
				kind = "aura",
				anchor = "caster",
				texture = "spark",
				color = { 150, 200, 255 },
				color2 = { 210, 230, 255 },
				size = 0.4,
				duration = 1.2,
				count = 6,
				loop = true,
			},
			{
				kind = "orbit",
				anchor = "caster",
				texture = "bolt",
				color = { 120, 170, 255 },
				size = 0.3,
				duration = 1.5,
				count = 4,
				speed = 8,
				loop = true,
			},
			{
				kind = "ring",
				anchor = "ground",
				texture = "rune",
				color = { 120, 170, 255 },
				size = 3.5,
				duration = 2,
				count = 4,
				loop = true,
			},
		},
	},
	aura_lourd_rare = {
		layers = {
			{
				kind = "aura",
				anchor = "caster",
				texture = "shard",
				color = { 255, 170, 60 },
				size = 0.5,
				duration = 1.5,
				count = 5,
				loop = true,
			},
		},
	},
	aura_lourd_epique = {
		layers = {
			{
				kind = "aura",
				anchor = "caster",
				texture = "shard",
				color = { 255, 170, 60 },
				color2 = { 255, 215, 110 },
				size = 0.5,
				duration = 1.5,
				count = 5,
				loop = true,
			},
			{
				kind = "orbit",
				anchor = "caster",
				texture = "spark",
				color = { 255, 215, 110 },
				size = 0.3,
				duration = 1.5,
				count = 4,
				speed = 8,
				loop = true,
			},
		},
	},
	aura_lourd_legendaire = {
		layers = {
			{
				kind = "aura",
				anchor = "caster",
				texture = "shard",
				color = { 255, 170, 60 },
				color2 = { 255, 215, 110 },
				size = 0.5,
				duration = 1.5,
				count = 5,
				loop = true,
			},
			{
				kind = "orbit",
				anchor = "caster",
				texture = "shard",
				color = { 255, 215, 110 },
				size = 0.4,
				duration = 2,
				count = 4,
				speed = 10,
				loop = true,
			},
			{
				kind = "ring",
				anchor = "ground",
				texture = "spark",
				color = { 255, 200, 100 },
				size = 4,
				duration = 2,
				count = 6,
				loop = true,
			},
		},
	},

	-- Coup encaissé (pas de loop).
	hit_leger = {
		layers = {
			{
				kind = "burst",
				anchor = "caster",
				texture = "leaf",
				color = { 120, 220, 150 },
				size = 0.4,
				duration = 0.4,
				count = 8,
				speed = 8,
			},
			{
				kind = "shake",
				anchor = "caster",
				texture = "leaf",
				color = { 255, 255, 255 },
				size = 0.2,
				duration = 0.12,
			},
		},
	},
	hit_moyen = {
		layers = {
			{
				kind = "burst",
				anchor = "caster",
				texture = "spark",
				color = { 150, 200, 255 },
				size = 0.4,
				duration = 0.3,
				count = 12,
				speed = 12,
			},
			{
				kind = "shake",
				anchor = "caster",
				texture = "spark",
				color = { 255, 255, 255 },
				size = 0.3,
				duration = 0.15,
			},
		},
	},
	hit_lourd = {
		layers = {
			{
				kind = "burst",
				anchor = "caster",
				texture = "spark",
				color = { 255, 200, 120 },
				size = 0.5,
				duration = 0.2,
				count = 12,
				speed = 14,
			},
			{
				kind = "shake",
				anchor = "caster",
				texture = "spark",
				color = { 255, 255, 255 },
				size = 0.4,
				duration = 0.15,
			},
		},
	},

	-- Parade (pas de loop).
	block_leger = {
		layers = {
			{
				kind = "flash",
				anchor = "caster",
				texture = "feather",
				color = { 170, 235, 160 },
				size = 2,
				duration = 0.2,
			},
		},
	},
	block_moyen = {
		layers = {
			{
				kind = "flash",
				anchor = "caster",
				texture = "spark",
				color = { 150, 200, 255 },
				size = 2.5,
				duration = 0.2,
			},
			{
				kind = "shockwave",
				anchor = "caster",
				texture = "spark",
				color = { 150, 200, 255 },
				size = 3,
				duration = 0.3,
			},
		},
	},
	block_lourd = {
		layers = {
			{
				kind = "flash",
				anchor = "caster",
				texture = "orb",
				color = { 255, 215, 110 },
				size = 3,
				duration = 0.2,
			},
			{
				kind = "shockwave",
				anchor = "caster",
				texture = "shard",
				color = { 255, 170, 60 },
				size = 4,
				duration = 0.35,
			},
			{
				kind = "shake",
				anchor = "caster",
				texture = "shard",
				color = { 255, 255, 255 },
				size = 0.4,
				duration = 0.15,
			},
		},
	},

	-- Bris d'armure (pas de loop).
	break_leger = {
		layers = {
			{
				kind = "burst",
				anchor = "caster",
				texture = "feather",
				color = { 120, 220, 150 },
				color2 = { 200, 255, 190 },
				size = 0.3,
				duration = 0.8,
				count = 15,
				speed = 10,
			},
		},
	},
	break_moyen = {
		layers = {
			{
				kind = "burst",
				anchor = "caster",
				texture = "spark",
				color = { 150, 200, 255 },
				size = 0.3,
				duration = 0.6,
				count = 20,
				speed = 14,
			},
			{
				kind = "shake",
				anchor = "caster",
				texture = "spark",
				color = { 255, 255, 255 },
				size = 0.3,
				duration = 0.2,
			},
		},
	},
	break_lourd = {
		layers = {
			{
				kind = "burst",
				anchor = "caster",
				texture = "shard",
				color = { 255, 170, 60 },
				color2 = { 255, 215, 110 },
				size = 0.5,
				duration = 0.8,
				count = 25,
				speed = 16,
			},
			{
				kind = "shockwave",
				anchor = "ground",
				texture = "shard",
				color = { 255, 200, 100 },
				size = 5,
				duration = 0.5,
			},
			{
				kind = "shake",
				anchor = "caster",
				texture = "shard",
				color = { 255, 255, 255 },
				size = 0.5,
				duration = 0.25,
			},
		},
	},
}

-- Capacités des 108 pièces : `skill_<identifiant de la pièce>`, composées d'une couleur et d'une texture par thème
-- et d'une mise en scène par emplacement (taille et secousse selon la matière).
local THEMES = {
	{ "braise", "flame", { 255, 120, 40 }, { 255, 210, 90 } },
	{ "givre", "shard", { 150, 215, 255 }, { 240, 250, 255 } },
	{ "foudre", "bolt", { 255, 235, 90 }, { 255, 255, 220 } },
	{ "ombre", "smoke", { 150, 90, 200 }, { 60, 30, 90 } },
	{ "lumiere", "orb", { 255, 240, 170 }, { 255, 255, 255 } },
	{ "sang", "drop", { 200, 30, 50 }, { 120, 10, 30 } },
	{ "vent", "feather", { 190, 240, 225 }, { 255, 255, 255 } },
	{ "nature", "leaf", { 110, 210, 110 }, { 200, 255, 150 } },
	{ "pierre", "shard", { 170, 160, 140 }, { 110, 100, 90 } },
	{ "acier", "spark", { 200, 210, 225 }, { 255, 255, 255 } },
	{ "arcane", "rune", { 140, 130, 255 }, { 220, 200, 255 } },
	{ "venin", "drop", { 120, 220, 60 }, { 40, 120, 30 } },
}
local SCALE = { tissu = 1, cuir = 1.2, plaque = 1.5 }

local function pieceEffect(material, slot, texture, color, color2)
	local k = SCALE[material]
	local function layer(kind, anchor, tex, c, size, duration, extra)
		local l = {
			kind = kind,
			anchor = anchor,
			texture = tex,
			color = c,
			size = size,
			duration = duration,
		}
		for key, value in extra or {} do
			l[key] = value
		end
		return l
	end
	local layers
	if slot == "casque" then
		layers = {
			layer("flash", "caster", texture, color2, 3 * k, 0.25),
			layer("burst", "target", texture, color, 0.8 * k, 0.6, { count = 14, speed = 14 * k }),
			layer("column", "target", texture, color, 2.2 * k, 0.6),
			layer("ring", "target", texture, color2, 6 * k, 0.5),
		}
	elseif slot == "plastron" then
		layers = {
			layer("ring", "caster", texture, color, 8 * k, 0.7),
			layer("column", "caster", texture, color2, 3 * k, 0.8),
			layer("orbit", "caster", texture, color, 0.6, 1.0, { count = 8, speed = 8 }),
			layer("burst", "caster", texture, color2, 0.7 * k, 0.7, { count = 12, speed = 10 }),
		}
	else
		layers = {
			layer("ring", "ground", texture, color, 10 * k, 0.5),
			layer("shockwave", "ground", texture, color2, 9 * k, 0.6),
			layer("burst", "ground", texture, color, 0.8 * k, 0.6, { count = 16, speed = 12 * k }),
		}
	end
	if material == "plaque" then
		table.insert(layers, layer("shake", "caster", "spark", { 255, 255, 255 }, 0.4, 0.2))
	end
	return { layers = layers }
end

for _, material in { "tissu", "cuir", "plaque" } do
	for _, slot in { "casque", "plastron", "bottes" } do
		for index, theme in THEMES do
			local id = string.format("armure_%s_%s_%02d", material, slot, index)
			effects["skill_" .. id] = pieceEffect(material, slot, theme[2], theme[3], theme[4])
		end
	end
end

return effects
