--!strict
-- Identifiants Roblox des sons synthétisés du Val d'Aube (art/export/audio). Tous nil tant que le pilote
-- n'a pas envoyé les fichiers : un son sans identifiant est simplement absent, rien ne plante.
-- Noms neutres (secret d'auteur, plan §3) : aucun ne dévoile l'histoire.
-- Les numéros sont écrits dans AudioIds.lua par tools/assets/envoyer_sons.py ; rien d'autre à changer.

export type Entry = { asset: string?, loop: boolean }

local AudioIds = require("./AudioIds")
local AudioRegions = require("./AudioRegions")

local FILES: { [string]: boolean } = {
	amb_vent_herbe = true,
	amb_vent_feuilles = true,
	amb_riviere_loin = true,
	amb_riviere_pres = true,
	amb_feu = true,
	amb_forge_braise = true,
	amb_nuit_grillons = true,
	amb_cave_air = true,
	amb_colosse = true,
	amb_cloche_a = false,
	amb_cloche_b = false,
	amb_cloche_c = false,
	amb_trempe = false,
	amb_enclume_1 = false,
	amb_enclume_2 = false,
	amb_enclume_3 = false,
	amb_etincelle_1 = false,
	amb_etincelle_2 = false,
	amb_etincelle_3 = false,
	amb_goutte_1 = false,
	amb_goutte_2 = false,
	amb_goutte_3 = false,
	amb_goutte_4 = false,
}

-- Bruitages d'actions (tools/sfx/actions.py) : art/export/audio/act_*.ogg, envoyés un par un.
for _, name in
	{
		"act_refus",
		"act_boire",
		"act_soufflet",
		"act_polissage",
		"act_grille",
		"act_manger",
		"act_trinquer",
		"act_bete_alerte",
		"act_bete_attaque",
		"act_bete_mort",
	}
do
	FILES[name] = false
end

-- Moments du jeu (tools/sfx/moments.py) : art/export/audio/son_*.ogg. Vrai : boucle.
for name, loop in
	{
		son_boss_annonce = false,
		son_boss_phase = false,
		son_boss_monde = false,
		son_monture_appel = false,
		son_sabots = true,
		son_quete_finie = false,
		son_quete_rare = false,
		son_faction_rejointe = false,
		son_rang_gagne = false,
		son_recompense = false,
		son_recharge = false,
		son_pluie = true,
		son_tonnerre = false,
		son_chouette = false,
		son_clapotis = false,
		son_goutte_echo = false,
		son_echo_pierre = false,
		son_vent_grave = false,
	} :: { [string]: boolean }
do
	FILES[name] = loop
end

local STEP_FAMILIES = { "herbe", "terre", "pierre", "bois", "eau" }

local AudioAssets = {}

-- Identifiants à renseigner après envoi. Clé = nom de la boucle (amb_vent_herbe...) ou de la bande
-- (bande_pas, bande_metier, bande_cloches) : voir art/export/audio/bandes/.
AudioAssets.ids = table.clone(AudioIds)

AudioAssets.files = {} :: { [string]: Entry }
for name, loop in FILES do
	AudioAssets.files[name] = { asset = nil, loop = loop }
end
for _, family in STEP_FAMILIES do
	for index = 1, 4 do
		AudioAssets.files[`pas_{family}_{index}`] = { asset = nil, loop = false }
	end
end

-- Chemin Roblox d'un son, ou nil s'il n'est pas encore envoyé. Un son court est dans une bande :
-- son identifiant est celui de la bande (ids["bande_pas"]), à lire par `region`.
function AudioAssets.asset(name: string): string?
	local region = AudioRegions[name]
	local id = AudioAssets.ids[if region then region.band else name]
	if id == nil or id == "" then
		return nil
	end
	return id
end

-- Région de lecture (secondes) d'un son court dans sa bande ; nil pour une boucle envoyée seule.
function AudioAssets.region(name: string): { from: number, to: number }?
	return AudioRegions[name]
end

-- Même clé que Footsteps.soundId : step_<famille>_<1..4> pointe vers pas_<famille>_<1..4>.
function AudioAssets.stepName(stepId: string): string?
	local family, index = string.match(stepId, "^step_(%a+)_(%d)$")
	return if family then `pas_{family}_{index}` else nil
end

function AudioAssets.stepAsset(stepId: string): string?
	local name = AudioAssets.stepName(stepId)
	return if name then AudioAssets.asset(name) else nil
end

return AudioAssets
