--!strict
-- Styles individuels des monstres : geste du M1, allure de déplacement, variantes de compétences
-- (cône et charge) et effet à l'impact. Données : shared/data/monstres/styles/<zone>.lua (une table
-- par zone, id d'espèce ou de boss -> style). Sans API Roblox.

local Donnees = require("../../data/monstres/styles")

export type Variante = {
	variante: string?, -- cône : balayage, souffle, jet, cri, onde, attrape, tourbillon, rayon ; charge : ruee, bond, roulade, plongeon
	effet: string?, -- brulure | gel | poison | attire | repousse | etourdit | saignement
	angle: number?,
	portee: number?,
	degats: number?, -- multiplicateur du dégât de la compétence
	preparation: number?,
	longueur: number?,
	nom: string?,
}

export type Style = {
	m1: string?,
	allure: string?,
	cone: Variante?,
	charge: Variante?,
}

local Styles = {}

Styles.GESTES = {
	"griffes",
	"morsure",
	"ecrasement",
	"coup_poing",
	"coup_queue",
	"corne",
	"piqure",
	"bec",
	"lame",
	"pince",
	"tentacule",
	"crachat",
}
Styles.ALLURES = {
	"standard",
	"trot",
	"lourd",
	"rampant",
	"bondissant",
	"glissant",
	"furtif",
	"boiteux",
	"tremblant",
}
Styles.VARIANTES_CONE = {
	"balayage",
	"souffle",
	"jet",
	"cri",
	"onde",
	"attrape",
	"tourbillon",
	"rayon",
}
Styles.VARIANTES_CHARGE = { "ruee", "bond", "roulade", "plongeon" }
Styles.EFFETS = { "brulure", "gel", "poison", "attire", "repousse", "etourdit", "saignement" }

-- Geste par défaut d'après le membre d'attaque du catalogue.
local GESTE_DU_MEMBRE: { [string]: string } = {
	Morsure = "morsure",
	Griffe = "griffes",
	Pince = "pince",
	Queue = "coup_queue",
	Tete = "corne",
	Ecrasement = "ecrasement",
	ArmeTenue = "lame",
	Tir = "crachat",
	Sort = "crachat",
}

local ZONES = (Donnees :: any) :: { [string]: { [string]: Style } }

local function trouver(id: string): Style?
	for _, zone in ZONES do
		local style = zone[id]
		if style then
			return style
		end
	end
	return nil
end

local index: { [string]: Style? } = {}

-- Style de l'espèce (ou du boss) `id`, sinon `repli` (espèce dont le boss est la variante).
function Styles.pour(id: string, repli: string?): Style?
	local cache = index[id]
	if cache == nil then
		cache = trouver(id) or (if repli then trouver(repli) else nil) or false :: any
		index[id] = cache
	end
	return if cache then cache :: Style else nil
end

function Styles.geste(style: Style?, membre: string?): string
	if style and style.m1 then
		return style.m1
	end
	return GESTE_DU_MEMBRE[membre or ""] or "griffes"
end

-- Réglages d'animation d'une espèce : le style de zone l'emporte (geste du M1 et allure), puis ce que la fiche de
-- l'espèce porte déjà dans animParams (créatures rares : style et allure de leur rig), puis le geste du membre.
-- Renvoie une copie ; nil sans définition.
function Styles.animParams(def: any, style: Style?): any
	if def == nil then
		return nil
	end
	local params = table.clone(def.animParams)
	if style and style.m1 then
		params.style = style.m1
	elseif params.style == nil then
		params.style = Styles.geste(nil, def.m1.membre)
	end
	if style and style.allure then
		params.allure = style.allure
	end
	return params
end

-- Fusionne les réglages de style dans la définition d'une espèce (copie, le catalogue reste intact).
function Styles.appliquer(def: any, style: Style?): any
	if def == nil or style == nil then
		return def
	end
	local copie = table.clone(def)
	if style.cone then
		copie.cone = table.clone(def.cone)
		for cle, valeur in style.cone :: any do
			copie.cone[cle] = valeur
		end
	end
	if style.charge then
		copie.charge = table.clone(def.charge)
		for cle, valeur in style.charge :: any do
			copie.charge[cle] = valeur
		end
	end
	return copie
end

return Styles
