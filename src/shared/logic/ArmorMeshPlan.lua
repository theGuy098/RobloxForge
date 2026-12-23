--!strict
-- Planification pure des maillages d'armure importés (ReplicatedStorage.ArmorVisuals.<id>) : quel MeshPart
-- va sur quel os R15. Aucune API Roblox ici, pour que les tests tournent dans Lune.
-- Convention de nommage d'un MeshPart : « <id>__<Os>__<rôle> », par exemple
-- « armure_tissu_casque_01__Head__main ». <Os> est un os R15 de la liste ci-dessous, <rôle> un rôle de
-- couleur. Un seul MeshPart par couple (os, rôle) ; les doublons et les noms inconnus sont rejetés.

local ArmorMeshPlan = {}

export type Entree = {
	name: string, -- nom du MeshPart dans le modèle importé
	bone: string, -- os R15 de rattachement
	role: string, -- main | trim | glow | dark | cloth | gold | metal
}

export type Rejet = {
	name: string,
	raison: string,
}

export type Plan = {
	entrees: { Entree },
	rejets: { Rejet },
}

-- Les 15 os R15 (sans HumanoidRootPart) : seuls noms d'os acceptés.
ArmorMeshPlan.os = {
	"Head",
	"UpperTorso",
	"LowerTorso",
	"LeftUpperArm",
	"LeftLowerArm",
	"LeftHand",
	"RightUpperArm",
	"RightLowerArm",
	"RightHand",
	"LeftUpperLeg",
	"LeftLowerLeg",
	"LeftFoot",
	"RightUpperLeg",
	"RightLowerLeg",
	"RightFoot",
}

-- Rôles de couleur, identiques à ceux de ArmorLooks (col) et de tools/armor.
ArmorMeshPlan.roles = { "main", "trim", "glow", "dark", "cloth", "gold", "metal" }

local function ensemble(liste: { string }): { [string]: boolean }
	local resultat: { [string]: boolean } = {}
	for _, valeur in liste do
		resultat[valeur] = true
	end
	return resultat
end

local OS_VALIDES = ensemble(ArmorMeshPlan.os)
local ROLES_VALIDES = ensemble(ArmorMeshPlan.roles)

-- Lit « <id>__<Os>__<rôle> ». Renvoie l'os et le rôle, ou nil et la raison du rejet.
function ArmorMeshPlan.parseName(pieceId: string, name: string): (string?, string?, string?)
	local prefixe = pieceId .. "__"
	if string.sub(name, 1, #prefixe) ~= prefixe then
		return nil, nil, "le nom ne commence pas par « " .. prefixe .. " »"
	end
	local nomOs, role = string.match(string.sub(name, #prefixe + 1), "^(%a+)__(%a+)$")
	if nomOs == nil or role == nil then
		return nil, nil, "format attendu : <id>__<Os>__<rôle>"
	end
	if not OS_VALIDES[nomOs] then
		return nil, nil, "os R15 inconnu : " .. nomOs
	end
	if not ROLES_VALIDES[role] then
		return nil, nil, "rôle inconnu : " .. role
	end
	return nomOs, role, nil
end

-- Planifie une pièce à partir des noms de ses MeshPart. Un seul MeshPart par (os, rôle) : le premier gagne.
function ArmorMeshPlan.plan(pieceId: string, names: { string }): Plan
	local entrees: { Entree } = {}
	local rejets: { Rejet } = {}
	local vus: { [string]: boolean } = {}
	for _, name in names do
		local nomOs, role, raison = ArmorMeshPlan.parseName(pieceId, name)
		if nomOs == nil or role == nil then
			table.insert(rejets, { name = name, raison = raison or "nom invalide" })
		else
			local cle = nomOs .. "|" .. role
			if vus[cle] then
				table.insert(
					rejets,
					{ name = name, raison = "doublon pour " .. nomOs .. " / " .. role }
				)
			else
				vus[cle] = true
				table.insert(entrees, { name = name, bone = nomOs, role = role })
			end
		end
	end
	return { entrees = entrees, rejets = rejets }
end

-- Matières Roblox (noms d'Enum.Material) des rôles d'une armure. UNE SEULE règle pour les Parts (partFor)
-- et pour les maillages importés (recolor) : sans elle, les deux chemins donnaient des matières différentes
-- à « trim » et « dark ».
ArmorMeshPlan.corps = { tissu = "Fabric", cuir = "Leather", plaque = "Metal" }
-- Matière de la plaque propre à chaque thème (sans image envoyée) ; les 12 thèmes de ArmorData.themes.
ArmorMeshPlan.plaque = {
	braise = "CorrodedMetal",
	givre = "Ice",
	foudre = "DiamondPlate",
	ombre = "Slate",
	lumiere = "Marble",
	sang = "Granite",
	vent = "Metal",
	nature = "Basalt",
	pierre = "Rock",
	acier = "Metal",
	arcane = "Glacier",
	venin = "Pebble",
}

-- Reflet (0 à 1) des rôles brillants ; la plaque garde un léger éclat sur ses parties principales.
local REFLET_OR = 0.25
local REFLET_METAL = 0.2
local REFLET_LISERE_PLAQUE = 0.15
local REFLET_PLAQUE = 0.05

-- Matière d'un rôle (main, trim, glow, dark, cloth, gold, metal). `lueur` force le Neon (primitive lumineuse).
function ArmorMeshPlan.materialName(
	role: string,
	material: string,
	theme: string,
	lueur: boolean?
): string
	if lueur or role == "glow" then
		return "Neon"
	end
	if role == "gold" or role == "metal" then
		return "Metal"
	end
	if role == "cloth" then
		return "Fabric"
	end
	local corps = ArmorMeshPlan.corps[material] or "SmoothPlastic"
	if material == "plaque" and (role == "main" or role == "dark") then
		return ArmorMeshPlan.plaque[theme] or corps
	end
	return corps -- trim : même matière que le corps (Metal pour la plaque)
end

function ArmorMeshPlan.reflectance(role: string, material: string, lueur: boolean?): number
	if lueur or role == "glow" then
		return 0
	end
	if role == "gold" then
		return REFLET_OR
	elseif role == "metal" then
		return REFLET_METAL
	elseif material == "plaque" then
		return if role == "trim" then REFLET_LISERE_PLAQUE else REFLET_PLAQUE
	end
	return 0
end

-- Deux tons par rôle : sur une pièce qui compte beaucoup de primitives (un plastron en a 75), une seule couleur
-- par rôle donne de grandes surfaces uniformes. Les rôles de surface (main, dark, cloth) varient de quelques
-- pour cent de luminosité, selon le rang de la primitive : les plaques voisines se détachent sans changer
-- de couleur de thème. Les autres rôles (lueur, or, métal, liseré) gardent leur ton exact.
local TONES = { 1, 0.92, 1.07, 0.96, 1.04 }

-- Une armure lisible a peu de pièces et une forme forte par pièce : les petits détails (liserés, clous, gemmes
-- minuscules) la rendent chargée à 15 studs. Un détail est une pièce de rôle d'accent sous ce volume.
local DETAIL_VOLUME = 0.35 -- studs cubes ; réglé à l'image sur la planche des trois ensembles
local STRUCTURAL_ROLES: { [string]: boolean } = { main = true, dark = true, cloth = true }

-- Vrai si la pièce est un petit détail à ne pas construire. Les rôles de surface ne sont jamais retirés.
function ArmorMeshPlan.isDetail(role: string, volume: number): boolean
	return not STRUCTURAL_ROLES[role] and volume < DETAIL_VOLUME
end
local TONED_ROLES: { [string]: boolean } = { main = true, dark = true, cloth = true }

-- Multiplicateur de luminosité (1 = ton de la palette) de la primitive de rang `index` (à partir de 1).
function ArmorMeshPlan.tone(role: string, index: number): number
	if not TONED_ROLES[role] then
		return 1
	end
	return TONES[(index - 1) % #TONES + 1]
end

-- Le Fabric de Roblox est un tissu sombre : la couleur demandée sort environ deux fois plus noire à l'écran
-- (un tissu de givre bleu clair paraît marine, tous les thèmes de tissu deviennent presque noirs et se
-- confondent). On éclaircit donc la couleur d'entrée pour que le rendu retrouve la teinte du thème.
local FABRIC_LIGHT = 1.3 -- constat en Studio : tissu de givre 6688aa rendu marine (capture 1732) ; 1,8 pour la palette sombre, 1,3 pour la claire
local LIGHT: { [string]: number } = { Fabric = FABRIC_LIGHT }

-- Multiplicateur de luminosité d'entrée qui compense la matière Roblox `name` (1 = aucune compensation).
function ArmorMeshPlan.light(name: string): number
	return LIGHT[name] or 1
end

-- Facteur d'échelle utilisable : un nombre strictement positif et fini, sinon 1 (pas de mise à l'échelle).
function ArmorMeshPlan.facteur(valeur: number): number
	if valeur > 0 and valeur < math.huge then
		return valeur
	end
	return 1
end

return ArmorMeshPlan
