--!strict
-- Identifiants Roblox des sons synthétisés du Val d'Aube (art/export/audio). Tous nil tant que le pilote
-- n'a pas envoyé les fichiers : un son sans identifiant est simplement absent, rien ne plante.
-- Noms neutres (secret d'auteur, plan §3) : aucun ne dévoile l'histoire.
-- Après l'envoi, remplacer nil par "rbxassetid://<numéro>" ; ne rien d'autre à changer.

export type Entry = { asset: string?, loop: boolean }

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

local STEP_FAMILIES = { "herbe", "terre", "pierre", "bois", "eau" }

local AudioAssets = {}

-- Identifiants à renseigner après envoi (clé = nom du fichier sans extension).
AudioAssets.ids = {} :: { [string]: string }

AudioAssets.files = {} :: { [string]: Entry }
for name, loop in FILES do
	AudioAssets.files[name] = { asset = nil, loop = loop }
end
for _, family in STEP_FAMILIES do
	for index = 1, 4 do
		AudioAssets.files[`pas_{family}_{index}`] = { asset = nil, loop = false }
	end
end

-- Chemin Roblox d'un fichier, ou nil s'il n'est pas encore envoyé.
function AudioAssets.asset(name: string): string?
	local id = AudioAssets.ids[name]
	if id == nil or id == "" then
		return nil
	end
	return id
end

-- Même clé que Footsteps.soundId : step_<famille>_<1..4> pointe vers pas_<famille>_<1..4>.
function AudioAssets.stepAsset(stepId: string): string?
	local family, index = string.match(stepId, "^step_(%a+)_(%d)$")
	if family == nil then
		return nil
	end
	return AudioAssets.asset(`pas_{family}_{index}`)
end

return AudioAssets
