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

-- Facteur d'échelle utilisable : un nombre strictement positif et fini, sinon 1 (pas de mise à l'échelle).
function ArmorMeshPlan.facteur(valeur: number): number
	if valeur > 0 and valeur < math.huge then
		return valeur
	end
	return 1
end

return ArmorMeshPlan
