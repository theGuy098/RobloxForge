--!strict
-- Apparence des monstres (§3.2 et §3.3) : palettes par rôle, application au modèle et contrôles
-- de lisibilité. Fonctions pures, sauf apply qui touche aux API Roblox.
-- Les palettes sont dans shared/data/monstres/apparence.lua (un fichier par région).

local Apparences: { [string]: Fiche } = require("../../data/monstres/apparence")

type Rgb = { number }
type Fiche = {
	dominante: string,
	secondaire: string,
	accent: string,
	roles: { [string]: { rgb: Rgb, materiau: string } },
}
type Membre = { id: string, rgb: Rgb, silhouette: string? }
type Mesures = { lum: number, sombre: number, brillant: number, materiaux: number, total: number }

-- Matériaux brillants : 20 % de surface au plus (§3.3).
local BRILLANTS: { [string]: boolean } = {
	Metal = true,
	Ice = true,
	Marble = true,
	Glass = true,
	SmoothPlastic = true,
	Neon = true,
}

local VALEUR_MIN = 0.30
-- Style des vidéos de référence : pelages clairs autorisés (jusqu'au blanc), jamais noirs.
local VALEUR_MAX = 1.0
local SOMBRE_V = 0.15
local SOMBRE_MAX = 0.15
local BRILLANT_MAX = 0.20
local MATERIAUX_MIN = 2
local CONTRASTE_LUM = 0.25
local CONTRASTE_TEINTE = 30
local ECART_LUM = 0.25

-- Couleur du sol de chaque région (rgb).
local sols: { [string]: Rgb } = {
	rives = { 134, 190, 96 },
	champs_de_sel = { 134, 190, 96 },
	antique_couronne = { 134, 190, 96 },
	sylve_grise = { 112, 172, 90 },
	brume_noire = { 128, 114, 92 },
	col_noir = { 152, 150, 164 },
	sablerune = { 236, 218, 170 },
	cendres_vives = { 75, 72, 74 },
	couronne_blanche = { 238, 246, 255 },
}

local Apparence = {}

Apparence.sols = sols

-- Virgule décimale, comme dans les rapports en français.
local function decimal(valeur: number, chiffres: number): string
	local texte = string.format("%." .. chiffres .. "f", valeur)
	return (string.gsub(texte, "%.", ","))
end

local function pourcent(fraction: number): string
	return decimal(fraction * 100, 1) .. " %"
end

function Apparence.get(id: string): Fiche?
	return Apparences[id]
end

-- Luminance relative approximée (Rec. 709 sur valeurs sRGB), entre 0 et 1.
function Apparence.luminance(rgb: Rgb): number
	local r, g, b = rgb[1] / 255, rgb[2] / 255, rgb[3] / 255
	return 0.2126 * r + 0.7152 * g + 0.0722 * b
end

-- Teinte (0 à 360 degrés), saturation et valeur (0 à 1). Teinte 0 pour un gris.
function Apparence.hsv(rgb: Rgb): (number, number, number)
	local r, g, b = rgb[1] / 255, rgb[2] / 255, rgb[3] / 255
	local maximum = math.max(r, g, b)
	local minimum = math.min(r, g, b)
	local delta = maximum - minimum
	local teinte = 0
	if delta > 0 then
		if maximum == r then
			teinte = 60 * (((g - b) / delta) % 6)
		elseif maximum == g then
			teinte = 60 * ((b - r) / delta + 2)
		else
			teinte = 60 * ((r - g) / delta + 4)
		end
	end
	local saturation = if maximum > 0 then delta / maximum else 0
	return teinte, saturation, maximum
end

-- Écart relatif entre deux luminances : |a - b| / max(a, b), entre 0 et 1.
function Apparence.ecartLuminance(a: number, b: number): number
	local maximum = math.max(a, b)
	if maximum <= 0 then
		return 0
	end
	return math.abs(a - b) / maximum
end

-- Écart entre deux couleurs : teinte en degrés (plus court chemin sur le cercle) et écart
-- relatif de luminance. Un gris n'a pas de teinte réelle : son écart de teinte est indicatif.
function Apparence.ecarts(a: Rgb, b: Rgb): (number, number)
	local teinteA = Apparence.hsv(a)
	local teinteB = Apparence.hsv(b)
	local ecart = math.abs(teinteA - teinteB) % 360
	return math.min(ecart, 360 - ecart),
		Apparence.ecartLuminance(Apparence.luminance(a), Apparence.luminance(b))
end

-- Mesures d'une fiche, pondérées par surface : luminance moyenne, part sombre (V < 0,15),
-- part brillante, nombre de matériaux distincts. Les surfaces sont par rôle.
function Apparence.mesures(fiche: Fiche, surfaces: { [string]: number }): Mesures
	local total = 0
	for role in fiche.roles do
		total += surfaces[role] or 0
	end
	local mesures: Mesures = { lum = 0, sombre = 0, brillant = 0, materiaux = 0, total = total }
	if total <= 0 then
		return mesures
	end
	local materiaux: { [string]: boolean } = {}
	for role, def in fiche.roles do
		local surface = surfaces[role] or 0
		if surface > 0 then
			local part = surface / total
			local _, _, valeur = Apparence.hsv(def.rgb)
			mesures.lum += part * Apparence.luminance(def.rgb)
			if valeur < SOMBRE_V then
				mesures.sombre += part
			end
			if BRILLANTS[def.materiau] then
				mesures.brillant += part
			end
			materiaux[def.materiau] = true
		end
	end
	for _ in materiaux do
		mesures.materiaux += 1
	end
	return mesures
end

-- Contrôles d'une espèce ou d'un boss. Renvoie la liste des violations en français (vide si OK).
-- surfaces : surface de chaque rôle (monstres.json, champ area sinon tris).
-- solRgb : couleur du sol de la zone.
function Apparence.verifier(
	id: string,
	fiche: Fiche,
	surfaces: { [string]: number },
	solRgb: Rgb
): { string }
	local erreurs: { string } = {}
	local function erreur(message: string)
		table.insert(erreurs, id .. " : " .. message)
	end

	local champs = {
		{ "dominante", fiche.dominante },
		{ "secondaire", fiche.secondaire },
		{ "accent", fiche.accent },
	}
	for _, champ in champs do
		if fiche.roles[champ[2]] == nil then
			erreur(champ[1] .. " « " .. champ[2] .. " » n'est pas un rôle du modèle")
		end
	end
	for role in fiche.roles do
		if surfaces[role] == nil then
			erreur("rôle « " .. role .. " » sans surface dans monstres.json")
		end
	end
	for role in surfaces do
		if fiche.roles[role] == nil then
			erreur(
				"surface pour « "
					.. role
					.. " » absente de roles : partie du modèle non colorée"
			)
		end
	end

	local mesures = Apparence.mesures(fiche, surfaces)
	if mesures.total <= 0 then
		erreur("aucune surface")
		return erreurs
	end
	local dominante = fiche.roles[fiche.dominante]
	if dominante == nil then
		return erreurs
	end

	local _, _, valeur = Apparence.hsv(dominante.rgb)
	if valeur < VALEUR_MIN or valeur > VALEUR_MAX then
		erreur(
			"dominante « "
				.. fiche.dominante
				.. " » : valeur HSV "
				.. decimal(valeur, 2)
				.. ", attendue entre 0,30 et 1,00"
		)
	end
	if mesures.sombre > SOMBRE_MAX then
		erreur("surface sombre (V < 0,15) : " .. pourcent(mesures.sombre) .. ", maximum 15 %")
	end
	if mesures.brillant > BRILLANT_MAX then
		erreur(
			"matériaux brillants : "
				.. pourcent(mesures.brillant)
				.. " de la surface, maximum 20 %"
		)
	end
	if mesures.materiaux < MATERIAUX_MIN then
		erreur(tostring(mesures.materiaux) .. " matériau(x) distinct(s), au moins 2 requis")
	end

	-- Contraste avec le sol : luminance moyenne pondérée, ou teinte dominante nettement différente.
	local ecartLum = Apparence.ecartLuminance(mesures.lum, Apparence.luminance(solRgb))
	local ecartTeinte = Apparence.ecarts(dominante.rgb, solRgb)
	if ecartLum < CONTRASTE_LUM and ecartTeinte < CONTRASTE_TEINTE then
		erreur(
			"contraste avec le sol insuffisant : luminance moyenne à "
				.. pourcent(ecartLum)
				.. " du sol, teinte à "
				.. decimal(ecartTeinte, 0)
				.. "° du sol (il faut 25 % ou 30°)"
		)
	end
	return erreurs
end

-- Écarts entre espèces d'une même région, sur leur couleur dominante : deux espèces doivent
-- différer d'au moins 30 degrés de teinte ou de 25 % de luminance relative.
-- Raison de la restriction par silhouette : une zone compte environ 33 espèces pour 8 silhouettes. Le joueur
-- distingue d'abord les formes (un golem n'est pas pris pour un oiseau de même couleur) ; la couleur doit
-- départager les espèces de MÊME silhouette. Sans silhouette renseignée, toutes les paires sont comparées.
function Apparence.verifierRegion(region: string, membres: { Membre }): { string }
	local erreurs: { string } = {}
	for i, a in membres do
		for j = i + 1, #membres do
			local b = membres[j]
			if a.silhouette ~= b.silhouette then
				continue
			end
			local ecartTeinte, ecartLum = Apparence.ecarts(a.rgb, b.rgb)
			if ecartTeinte < CONTRASTE_TEINTE and ecartLum < ECART_LUM then
				table.insert(
					erreurs,
					region
						.. " : "
						.. a.id
						.. " et "
						.. b.id
						.. " ne se distinguent pas (teinte à "
						.. decimal(ecartTeinte, 0)
						.. "°, luminance à "
						.. pourcent(ecartLum)
						.. ")"
				)
			end
		end
	end
	return erreurs
end

-- Applique la palette à un modèle : chaque BasePart reçoit la couleur et le matériau de son rôle,
-- lu après le dernier « _ » de son nom (Monstre_<id>_<rôle> ou Monstre_<id>__<Articulation>__<rôle>).
function Apparence.apply(model: Model, id: string)
	local fiche = Apparences[id]
	assert(fiche ~= nil, "apparence inconnue : " .. id)
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") then
			local role = string.match(descendant.Name, "([^_]+)$")
			local def = if role then fiche.roles[role] else nil
			if def ~= nil then
				local rgb = def.rgb
				descendant.Color = Color3.fromRGB(rgb[1], rgb[2], rgb[3])
				descendant.Material = (Enum.Material :: any)[def.materiau]
				descendant.MaterialVariant = ""
			end
		end
	end
end

return Apparence
