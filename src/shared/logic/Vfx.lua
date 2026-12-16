--!strict
-- Format commun des effets visuels. Les effets sont des DONNÉES ; le client les joue.
-- Un effet : { layers = { couche, ... } } (1 à 5 couches).
-- Une couche :
--   kind     : "burst" (gerbe de particules), "aura" (particules continues), "ring" (anneau au sol),
--              "shockwave" (anneau qui grandit), "beam" (rayon lanceur -> cible), "trail" (traînée d'arme),
--              "orbit" (objets qui tournent), "column" (colonne de lumière), "flash" (lueur brève),
--              "projectile" (objet lancé vers la cible), "decal" (marque au sol), "shake" (secousse caméra)
--   anchor   : "caster", "target", "weapon", "area", "ground"
--   color    : { r, g, b } de 0 à 255 ; color2 facultatif (dégradé)
--   texture  : "spark", "smoke", "flame", "shard", "orb", "leaf", "rune", "bolt", "drop", "feather"
--   size     : 0.2 à 40 studs
--   duration : 0.05 à 6 secondes
--   delay    : 0 à 3 secondes (facultatif)
--   count    : entier 0 à 60 (facultatif ; pour "aura", particules par seconde, 20 au maximum)
--   speed    : 0 à 60 studs/s (facultatif)
--   loop     : true obligatoire sur chaque couche d'une aura permanente, interdit ailleurs
-- Budget mobile : somme des "count" d'un effet <= 80.
--
-- Facultatif : motif = mise en scène élaborée construite par le client (VfxMotifs.lua).
--   family  : une clé de Vfx.motifs ; variant : une des variantes de cette famille
--   color, color2 : { r, g, b }
--   tempo   : durée de l'impact, 0.2 à 0.8 s (1.5 si ultimate)
--   big     : true pour un gros coup (secousse et éclair à l'écran)
--   ultimate, boss : true facultatifs

local Vfx = {}

local function set(list: { string }): { [string]: boolean }
	local result = {}
	for _, value in list do
		result[value] = true
	end
	return result
end

Vfx.kinds = set({
	"burst",
	"aura",
	"ring",
	"shockwave",
	"beam",
	"trail",
	"orbit",
	"column",
	"flash",
	"projectile",
	"sweep",
	"decal",
	"shake",
})
Vfx.anchors = set({ "caster", "target", "weapon", "area", "ground" })
Vfx.textures =
	set({ "spark", "smoke", "flame", "shard", "orb", "leaf", "rune", "bolt", "drop", "feather" })

-- Familles de mise en scène et leurs variantes.
Vfx.motifs = {
	taille = set({ "diagonale", "croix", "triple", "verticale", "large", "cercle" }),
	seisme = set({ "crater", "faille", "pas", "ecroulement" }),
	foudre = set({ "unique", "chaine", "couronne" }),
	pluie = set({ "fleches", "eclats", "pages", "meteores", "cendres", "lames" }),
	colonne = set({ "unique", "couronne", "aurore", "chute" }),
	givre = set({ "champ", "ligne", "couronne" }),
	flammes = set({ "explosion", "brasier", "souffle", "poing" }),
	vide = set({ "implosion", "nuee", "siphon", "griffes" }),
	vent = set({ "eventail", "tornade", "rafale", "ruee" }),
	soin = set({ "croix", "spirale", "vague" }),
	trait = set({ "fleche", "carreau", "javelot", "orbe", "lame", "prisme", "lourd" }),
	egide = set({ "dome", "plaques", "mur", "aura", "sceaux" }),
	chaines = set({ "cyclone", "fouet" }),
	estoc = set({ "simple", "triple", "ligne", "perce", "eventail" }),
	runes = set({ "sceau", "brise", "orbite" }),
}

local function isColor(value: any): boolean
	if type(value) ~= "table" or #value ~= 3 then
		return false
	end
	for _, c in value do
		if type(c) ~= "number" or c < 0 or c > 255 then
			return false
		end
	end
	return true
end

local function inRange(value: any, low: number, high: number): boolean
	return type(value) == "number" and value >= low and value <= high
end

local function checkMotif(motif: any, errors: { string })
	local function check(ok: boolean, what: string)
		if not ok then
			table.insert(errors, "motif : " .. what)
		end
	end
	if type(motif) ~= "table" then
		check(false, "table attendue")
		return
	end
	local variants = (Vfx.motifs :: any)[motif.family]
	check(variants ~= nil, "family")
	check(variants ~= nil and variants[motif.variant] == true, "variant")
	check(isColor(motif.color), "color")
	check(isColor(motif.color2), "color2")
	check(inRange(motif.tempo, 0.2, if motif.ultimate then 1.5 else 0.8), "tempo")
end

-- Renvoie la liste des erreurs (vide si l'effet est valide).
function Vfx.validate(effect: any, isAura: boolean): { string }
	local errors: { string } = {}
	if type(effect) ~= "table" or type(effect.layers) ~= "table" then
		return { "layers manquant" }
	end
	if #effect.layers < 1 or #effect.layers > 5 then
		table.insert(errors, "1 à 5 couches")
	end
	if effect.motif ~= nil then
		checkMotif(effect.motif, errors)
	end
	local total = 0
	for i, layer in effect.layers do
		local function check(ok: boolean, what: string)
			if not ok then
				table.insert(errors, `couche {i} : {what}`)
			end
		end
		check(Vfx.kinds[layer.kind] == true, "kind")
		check(Vfx.anchors[layer.anchor] == true, "anchor")
		-- Un balayage est pure géométrie : il n'a pas besoin de texture.
		local geometry = layer.kind == "sweep" and layer.texture == nil
		check(geometry or Vfx.textures[layer.texture] == true, "texture")
		check(isColor(layer.color), "color")
		check(layer.color2 == nil or isColor(layer.color2), "color2")
		check(inRange(layer.size, 0.2, 40), "size")
		check(inRange(layer.duration, 0.05, 6), "duration")
		check(layer.delay == nil or inRange(layer.delay, 0, 3), "delay")
		check(layer.speed == nil or inRange(layer.speed, 0, 60), "speed")
		check(layer.count == nil or (inRange(layer.count, 0, 60) and layer.count % 1 == 0), "count")
		if isAura then
			check(layer.loop == true, "loop = true obligatoire (aura)")
			check((layer.count or 0) <= 20, "count <= 20 (aura)")
		else
			check(layer.loop == nil, "loop interdit")
		end
		total += if type(layer.count) == "number" then layer.count else 0
	end
	if total > 80 then
		table.insert(errors, "budget de particules dépassé (80)")
	end
	return errors
end

return Vfx
