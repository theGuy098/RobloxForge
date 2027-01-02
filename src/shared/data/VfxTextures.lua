--!strict
-- Textures d'effets dessinées pour le jeu (art/vfx/textures, 37 images blanches à alpha : le jeu les
-- teinte avec la couleur de signature de chaque catégorie). Données pures, aucune API Roblox.
--
-- ÉTAT : aucune n'est encore envoyée à Roblox (l'envoi attend l'accord de l'utilisateur). Tant qu'une
-- entrée a `id = ""`, le jeu garde exactement son rendu d'aujourd'hui : chaque appel de
-- logic/VfxTexture.resolve reçoit la texture actuelle du moteur comme repli et la rend telle quelle.
-- Pour activer une texture : coller son identifiant dans `id` (« rbxassetid://123456 »), rien d'autre.
-- Une valeur mal formée est ignorée par resolve (repli), jamais utilisée : pas de carré blanc.
--
-- Champs d'une entrée :
--   id         identifiant Roblox, vide tant que non envoyée
--   usage      à quoi sert la texture
--   flipbook   vrai pour une planche animée (grille `grid` x `grid`, une image par case)
--   grid       cases par côté d'une planche (4 : 16 images)
--   fallback   texture du moteur utilisée aujourd'hui à la même place
--   source     côté en pixels du fichier d'origine (art/vfx/textures, jamais modifié)
--   mobile     côté en pixels de la version réduite (art/vfx/textures_mobile, outil
--              tools/vfx/reduire_textures.py) : c'est celle qu'il faut envoyer
--
-- `uses` dit quel effet prend quelle texture : uses[site][emplacement] = clé d'entrée.

export type Entry = {
	id: string,
	usage: string,
	flipbook: boolean,
	grid: number?,
	fallback: string,
	source: number,
	mobile: number,
}

local Ids = require("./VfxTextureIds")

local E = "rbxasset://textures/particles/"
local GLOW = E .. "explosion01_implosion_main.dds"
local CORE = E .. "explosion01_core_main.dds"
local WAVE = E .. "explosion01_shockwave_main.dds"
local VORTEX = E .. "forcefield_vortex_main.dds"
local SPARKS = E .. "sparkles_main.dds"
local SMOKE = E .. "smoke_main.dds"
local FIRE = E .. "fire_main.dds"

local function entry(
	usage: string,
	fallback: string,
	source: number,
	mobile: number,
	grid: number?
): Entry
	return {
		id = "",
		usage = usage,
		flipbook = grid ~= nil,
		grid = grid,
		fallback = fallback,
		source = source,
		mobile = mobile,
	}
end

local VfxTextures = {}

-- Taille de la grille d'une planche animée : 4 x 4 = 16 images.
VfxTextures.FLIPBOOK_GRID = 4

VfxTextures.entries = {
	beam_core = entry("faisceau : coeur lumineux répété le long du trait", SPARKS, 512, 128),
	crack_ground = entry("fissures rayonnantes au sol (chocs lourds)", WAVE, 512, 512),
	crescent_a = entry("croissant de lame net (traînée fine)", SPARKS, 512, 256),
	crescent_b = entry("croissant strié (traînée double)", SPARKS, 512, 256),
	crescent_c = entry("croissant large strié (traînée lourde)", SPARKS, 512, 256),
	dust_puff = entry("volute de poussière isolée", SMOKE, 256, 128),
	energy_swirl = entry("tourbillon d'énergie (runes, orbes)", VORTEX, 512, 128),
	fire_flipbook_4x4 = entry("flammes animées", CORE, 1024, 512, 4),
	flare_star4 = entry("éclat à quatre branches (scintillement)", SPARKS, 512, 512),
	flare_star6 = entry("éclat à six branches (gros scintillement)", SPARKS, 512, 512),
	glow_core = entry("point lumineux à coeur dur", GLOW, 256, 128),
	glow_soft = entry("halo doux", GLOW, 256, 128),
	impact_burst_a = entry("éclat d'impact rayonnant", GLOW, 512, 256),
	impact_burst_b = entry("éclat d'impact court (coups lourds)", GLOW, 512, 256),
	lightning_a = entry("éclair simple", GLOW, 512, 512),
	lightning_b = entry("éclair ramifié", GLOW, 512, 512),
	lightning_c = entry("éclair tortueux", GLOW, 512, 512),
	magic_circle = entry("cercle magique au sol (bâtons)", VORTEX, 1024, 512),
	ring_double = entry("double anneau (onde axiale)", WAVE, 512, 256),
	ring_sharp = entry("anneau net (onde de choc)", WAVE, 512, 256),
	ring_soft = entry("disque doux (soin, montée de niveau)", WAVE, 512, 128),
	shard_burst = entry("gerbe d'éclats pointus (verre, glace, pierre)", SPARKS, 512, 512),
	shock_gradient = entry("onde de choc au sol, dégradé radial", WAVE, 512, 256),
	slash_streak_a = entry("trait de lame fin", SPARKS, 512, 128),
	slash_streak_b = entry("trait de lame fin décalé", SPARKS, 512, 128),
	smoke_flipbook_4x4 = entry("fumée animée", SMOKE, 1024, 256, 4),
	spark_dot = entry("étincelle ronde", SPARKS, 64, 64),
	speed_lines = entry("lignes de vitesse (esquive)", SPARKS, 512, 512),
	streak_trail = entry("traînée qui s'effile (étincelles filantes)", SPARKS, 512, 128),
	vignette_dark = entry("vignette sombre plein écran", GLOW, 512, 128),
	vortex_ribbon = entry("ruban en spirale (tourbillon des bâtons)", VORTEX, 512, 128),
	-- Météo et éclats d'armures (tools/vfx/tex.py, NOUVELLES).
	shard_single = entry("un éclat pointu (glace, pierre, métal)", SPARKS, 256, 128),
	leaf = entry("feuille", GLOW, 256, 128),
	feather = entry("plume", SPARKS, 256, 128),
	frost_flake = entry("flocon à six branches (neige, givre)", SPARKS, 256, 128),
	rain_drop = entry("goutte de pluie qui file", SPARKS, 256, 128),
	ash_flake = entry("flocon de cendre", SPARKS, 256, 128),
} :: { [string]: Entry }

-- Identifiants écrits à part (VfxTextureIds), pour que l'envoi les remplisse tout seul.
for key, item in VfxTextures.entries do
	item.id = Ids[key] or item.id
end

-- Textures du moteur qu'un repli peut désigner : la liste que le test vérifie.
VfxTextures.engineTextures = {
	GLOW,
	CORE,
	WAVE,
	VORTEX,
	SPARKS,
	SMOKE,
	FIRE,
	E .. "SquareParticle.png",
} :: { string }

-- Effet par effet. Clé = emplacement dans le code, valeur = texture voulue.
-- `fx` : particules de combat (combat/FxParticles). Les quatre dernières (crack, shards, speed,
-- vortex) n'existent qu'avec une texture dessinée : sans identifiant, rien n'est émis de plus.
-- `player` : couches des compétences, armes, armures et monstres (VfxPlayer).
-- `trail` : traînée d'arme selon le nom de traînée du thème (Themes.list[...].trail).
-- `bolt` : éclairs des briques de combat (FxKit.bolt), choisis au hasard parmi la liste.
-- `moment` : moments forts du joueur (PlayerMomentsController).
VfxTextures.uses = {
	fx = {
		flash = "impact_burst_a",
		ring = "ring_sharp",
		groundRing = "shock_gradient",
		axisRing = "ring_double",
		sigil = "magic_circle",
		spark = "streak_trail",
		glint = "flare_star4",
		mote = "glow_soft",
		dust = "smoke_flipbook_4x4",
		fire = "fire_flipbook_4x4",
		gather = "glow_core",
		crack = "crack_ground",
		shards = "shard_burst",
		speed = "speed_lines",
		vortex = "vortex_ribbon",
	},
	player = {
		spark = "spark_dot",
		smoke = "smoke_flipbook_4x4",
		flame = "fire_flipbook_4x4",
		orb = "glow_soft",
		rune = "energy_swirl",
		bolt = "slash_streak_a",
		drop = "glow_core",
		beam = "beam_core",
		trail = "streak_trail",
		shard = "shard_single",
		leaf = "leaf",
		feather = "feather",
	},
	-- Particules de météo (AtmosphereController), une par sorte de WeatherData.particles.
	weather = {
		pluie = "rain_drop",
		neige = "frost_flake",
		cendres = "ash_flake",
		sable = "dust_puff",
	},
	trail = {
		fine = "crescent_a",
		givre = "crescent_a",
		lumiere = "crescent_a",
		double = "crescent_b",
		braise = "crescent_b",
		large = "crescent_c",
		fumee = "streak_trail",
	},
	bolt = { "lightning_a", "lightning_b", "lightning_c" },
	moment = {
		ring = "ring_soft",
		halo = "glow_soft",
		star = "flare_star6",
		burst = "impact_burst_b",
	},
} :: { [string]: any }

-- Textures sans emplacement pour l'instant, avec la raison.
VfxTextures.reserved = {
	slash_streak_b = "variante de slash_streak_a, pour les compétences de dagues",
	vignette_dark = "retour d'écran plein écran (FxKit.vignette utilise une géométrie néon)",
} :: { [string]: string }

-- Ordre d'affichage stable (tableau de bord, tests).
VfxTextures.order = {} :: { string }
for key in VfxTextures.entries do
	table.insert(VfxTextures.order, key)
end
table.sort(VfxTextures.order)

return VfxTextures
